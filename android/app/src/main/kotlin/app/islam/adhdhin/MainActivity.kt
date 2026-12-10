package app.islam.adhdhin

import android.annotation.SuppressLint
import android.app.AlarmManager
import android.app.NotificationManager
import android.media.Ringtone
import android.media.RingtoneManager
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.view.WindowManager
import androidx.core.app.NotificationManagerCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    /**
     * The adhan payload of the notification that started this activity, if one
     * did. Read straight out of the intent instead of relying on the plugin's
     * launch details, because the plugin only reports a launch it handled
     * itself: a full-screen intent that brings an already-running app forward
     * arrives through onNewIntent, and without this the screen stays on the
     * home tab - which is exactly the failure the owner reported.
     */
    private var adhanPayload: String? = null
    private var arrivalChannel: MethodChannel? = null

    private fun adhanFrom(intent: Intent?): String? {
        val extras = intent?.extras ?: return null
        for (key in extras.keySet()) {
            val value = extras.get(key)
            if (value is String && value.startsWith("adhan|")) return value
        }
        return null
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val payload = adhanFrom(intent) ?: return
        adhanPayload = payload
        // The engine is already running here, so the screen can be asked for
        // immediately; the Dart side keeps it until a navigator exists.
        arrivalChannel?.invokeMethod("adhanArrival", payload)
    }
    /**
     * The adhan screen has to come up over the lock screen with the phone
     * locked and the display off, because that is when a prayer arrives. A
     * full-screen intent only *asks* Android to show this activity; whether it
     * appears over the lock is decided here.
     *
     * Nothing on the adhan screen is private - a prayer name, a clock, and one
     * button that stops the sound - so it is safe to draw without the owner
     * having unlocked anything.
     */
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON,
            )
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        adhanPayload = adhanFrom(intent)
    }

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        // The shade card is drawn by Android, not by Flutter, so the app hands
        // the coming prayer times over here rather than trying to draw them.
        MethodChannel(engine.dartExecutor.binaryMessenger, "app.islam.adhdhin/card")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "sync" -> {
                        val raw = call.argument<List<Map<String, Any?>>>("entries")
                            ?: emptyList()
                        val entries = raw.map { m ->
                            PrayerQueue.Entry(
                                prayer = (m["prayer"] as? String) ?: "",
                                timeLabel = (m["timeLabel"] as? String) ?: "",
                                muezzin = (m["muezzin"] as? String) ?: "",
                                at = (m["at"] as? Number)?.toLong() ?: 0L,
                            )
                        }
                        PrayerCard.sync(this, entries)
                        result.success(true)
                    }
                    "hide" -> {
                        PrayerCard.hide(this)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
        // The bundled recordings ship once, as raw resources. This hands Dart a
        // playable file for one of them instead of a second copy in the assets.
        MethodChannel(engine.dartExecutor.binaryMessenger, "app.islam.adhdhin/raw")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "path" -> {
                        val name = call.argument<String>("name")
                        val ext = call.argument<String>("ext") ?: "ogg"
                        result.success(RawAudio.path(this, name, ext))
                    }
                    else -> result.notImplemented()
                }
            }
        // The adhan that opened this activity, handed to Dart when it asks.
        arrivalChannel =
            MethodChannel(engine.dartExecutor.binaryMessenger, "app.islam.adhdhin/arrival")
                .also { channel ->
                    channel.setMethodCallHandler { call, result ->
                        when (call.method) {
                            "take" -> {
                                val payload = adhanPayload
                                adhanPayload = null
                                result.success(payload)
                            }
                            else -> result.notImplemented()
                        }
                    }
                }
        // The pre-adhan alert's own sound, played on request so the settings
        // screen can let the owner hear it before he trusts it. It is the
        // phone's notification tone, because that is what the alert is.
        MethodChannel(engine.dartExecutor.binaryMessenger, "app.islam.adhdhin/alert")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "play" -> result.success(playAlertSound())
                    "stop" -> {
                        alertRingtone?.stop()
                        alertRingtone = null
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
        // What the adhan needs from the system, and asking for the one part of
        // it Android will not grant silently.
        MethodChannel(engine.dartExecutor.binaryMessenger, "app.islam.adhdhin/perm")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "state" -> result.success(permissionState())
                    "requestBattery" -> {
                        requestBatteryExemption()
                        result.success(true)
                    }
                    "requestFullScreen" -> {
                        requestFullScreenIntent()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private var alertRingtone: Ringtone? = null

    /** The notification tone, which is what the pre-adhan alert sounds. */
    private fun playAlertSound(): Boolean {
        return try {
            alertRingtone?.stop()
            val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                ?: return false
            alertRingtone = RingtoneManager.getRingtone(this, uri) ?: return false
            alertRingtone?.play()
            true
        } catch (e: Exception) {
            false
        }
    }

    /** What is granted right now, so the app can say plainly what will not work. */
    private fun permissionState(): Map<String, Boolean> {
        val notifications =
            NotificationManagerCompat.from(this).areNotificationsEnabled()
        val exact = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            (getSystemService(AlarmManager::class.java))
                ?.canScheduleExactAlarms() ?: false
        } else {
            true
        }
        val battery = (getSystemService(PowerManager::class.java))
            ?.isIgnoringBatteryOptimizations(packageName) ?: false
        // Android 14 lets the owner refuse a full-screen intent even when the
        // notification itself is allowed. The adhan still sounds and still
        // notifies then; only the screen that comes over the lock is gone, and
        // the app has to be able to say so.
        val fullScreen = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            (getSystemService(NotificationManager::class.java))
                ?.canUseFullScreenIntent() ?: true
        } else {
            true
        }
        return mapOf(
            "notifications" to notifications,
            "exactAlarm" to exact,
            "battery" to battery,
            "fullScreen" to fullScreen,
        )
    }

    /**
     * The battery dialog. Android will not grant this silently, so the most the
     * app can do is put the system's own question in front of the owner with
     * our reason next to it.
     */
    @SuppressLint("BatteryLife")
    private fun requestBatteryExemption() {
        val pm = getSystemService(PowerManager::class.java)
        if (pm?.isIgnoringBatteryOptimizations(packageName) == true) return
        val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS)
        intent.data = Uri.parse("package:$packageName")
        try {
            startActivity(intent)
        } catch (e: Exception) {
            startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
        }
    }

    /**
     * The Android 14 screen where the owner allows the adhan to come up over
     * the lock. Refusing it costs the screen, never the sound.
     */
    private fun requestFullScreenIntent() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return
        val nm = getSystemService(NotificationManager::class.java)
        if (nm?.canUseFullScreenIntent() == true) return
        val intent = Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT)
        intent.data = Uri.parse("package:$packageName")
        try {
            startActivity(intent)
        } catch (e: Exception) {
            try {
                startActivity(Intent(Settings.ACTION_MANAGE_APPLICATIONS_SETTINGS))
            } catch (_: Exception) {
                // Nothing left to open; the line in the app still says it.
            }
        }
    }
}
