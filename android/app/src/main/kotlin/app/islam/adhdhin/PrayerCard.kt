package app.islam.adhdhin

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.view.View
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import org.json.JSONArray

/**
 * The ongoing next-prayer card.
 *
 * Android's own template draws a white card whatever the app asks for, so the
 * card he asked for - our green, our ornament, our text - is a RemoteViews
 * layout of our own. The countdown inside it is a Chronometer: the notification
 * process ticks it from the base time handed over here, so it keeps counting
 * with the app closed, the same way the system template's counter does.
 *
 * The card has to name the *next* prayer at every prayer time. A Dart timer
 * cannot do that with the app closed, so the app writes the coming prayer times
 * here and an alarm wakes [PrayerCardReceiver] at each one, which posts the
 * following prayer and arms the alarm for the one after it.
 */
object PrayerCard {
    const val ID = 1001

    private const val CHANNEL = "next_prayer_card_v1"
    private const val PREFS = "adhdhin_card"
    private const val KEY_QUEUE = "queue"
    private const val ACCENT = 0xFF1B4D32.toInt()


    fun ensureChannel(ctx: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = ctx.getSystemService(NotificationManager::class.java) ?: return
        if (nm.getNotificationChannel(CHANNEL) != null) return
        val ch = NotificationChannel(CHANNEL, "الصلاة القادمة", NotificationManager.IMPORTANCE_LOW)
        ch.description = "شريط دائم يعرض الصلاة القادمة والوقت المتبقي لها."
        ch.setShowBadge(false)
        ch.enableVibration(false)
        ch.setSound(null, null)
        nm.createNotificationChannel(ch)
    }

    /** Stores the queue the app computed and brings the card up to date now. */
    fun sync(ctx: Context, entries: List<Entry>) {
        val arr = JSONArray()
        for (e in entries) {
            val o = org.json.JSONObject()
            o.put("p", e.prayer)
            o.put("t", e.timeLabel)
            o.put("m", e.muezzin)
            o.put("at", e.at)
            arr.put(o)
        }
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putString(KEY_QUEUE, arr.toString()).apply()
        onAlarm(ctx)
    }

    fun hide(ctx: Context) {
        val nm = ctx.getSystemService(NotificationManager::class.java) ?: return
        nm.cancel(ID)
        disarm(ctx)
    }

    /**
     * The one entry point that both the app and the alarm use: post the first
     * prayer still ahead of us and arm the alarm for it. Calling it at a
     * prayer's own minute therefore moves the card to the following prayer.
     */
    fun onAlarm(ctx: Context) {
        // The tested rule, not an inline comparison: the card may only ever name
        // a prayer that is still ahead, however late this alarm arrives.
        val next = PrayerQueue.next(readQueue(ctx), System.currentTimeMillis())
        if (next == null) {
            // Nothing known ahead: leave whatever is up rather than replace it
            // with a prayer that has already passed.
            return
        }
        post(ctx, next)
        arm(ctx, next.at)
        // A second, later alarm: if the first one is ever delayed by Doze, this
        // one still moves the card forward instead of leaving it on a prayer
        // that has begun.
        armAt(ctx, next.at + SAFETY_DELAY_MS, SAFETY_REQUEST)
    }

    private fun readQueue(ctx: Context): List<PrayerQueue.Entry> {
        val raw = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getString(KEY_QUEUE, null) ?: return emptyList()
        return try {
            val arr = JSONArray(raw)
            (0 until arr.length()).map { i ->
                val o = arr.getJSONObject(i)
                PrayerQueue.Entry(
                    prayer = o.optString("p"),
                    timeLabel = o.optString("t"),
                    muezzin = o.optString("m"),
                    at = o.optLong("at"),
                )
            }.sortedBy { it.at }
        } catch (e: Exception) {
            emptyList()
        }
    }

    private fun post(ctx: Context, e: PrayerQueue.Entry) {
        ensureChannel(ctx)
        val v = RemoteViews(ctx.packageName, R.layout.notification_card)
        v.setTextViewText(R.id.card_app, ctx.getString(R.string.app_name))
        v.setTextViewText(R.id.card_title, "الصلاة القادمة · ${e.prayer}")
        v.setTextViewText(R.id.card_time, e.timeLabel)
        if (e.muezzin.isBlank()) {
            v.setViewVisibility(R.id.card_muezzin, View.GONE)
        } else {
            v.setViewVisibility(R.id.card_muezzin, View.VISIBLE)
            v.setTextViewText(R.id.card_muezzin, e.muezzin)
        }
        v.setChronometer(R.id.card_chrono, e.at, null, true)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            v.setChronometerCountDown(R.id.card_chrono, true)
        }

        val open = PendingIntent.getActivity(
            ctx, 0,
            Intent(ctx, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val n = NotificationCompat.Builder(ctx, CHANNEL)
            .setSmallIcon(R.drawable.ic_stat_adhan)
            .setColor(ACCENT)
            .setCustomContentView(v)
            .setCustomBigContentView(v)
            .setOngoing(true)
            .setAutoCancel(false)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setSilent(true)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setContentIntent(open)
            .build()

        val nm = ctx.getSystemService(NotificationManager::class.java) ?: return
        nm.notify(ID, n)
    }

    private const val SAFETY_DELAY_MS = 120_000L
    private const val SAFETY_REQUEST = 1002

    private fun arm(ctx: Context, at: Long) = armAt(ctx, at, 1001)

    private fun armAt(ctx: Context, at: Long, request: Int) {
        val am = ctx.getSystemService(AlarmManager::class.java) ?: return
        val pi = PendingIntent.getBroadcast(
            ctx, request,
            Intent(ctx, PrayerCardReceiver::class.java).setAction(PrayerCardReceiver.ACTION_TICK),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        try {
            am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        } catch (e: SecurityException) {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        }
    }

    private fun disarm(ctx: Context) {
        val am = ctx.getSystemService(AlarmManager::class.java) ?: return
        val pi = PendingIntent.getBroadcast(
            ctx, 1001,
            Intent(ctx, PrayerCardReceiver::class.java).setAction(PrayerCardReceiver.ACTION_TICK),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        am.cancel(pi)
    }
}
