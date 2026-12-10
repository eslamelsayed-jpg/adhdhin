package app.islam.adhdhin

import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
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
    }
}
