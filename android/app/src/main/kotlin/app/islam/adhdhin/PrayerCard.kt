package app.islam.adhdhin

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.SystemClock
import androidx.core.app.NotificationCompat
import org.json.JSONArray

/**
 * The ongoing next-prayer card.
 *
 * The card is the system's own notification template, not a layout of our own:
 * on Android 12 and later a custom content view is cut to 48dp when collapsed,
 * which is how the owner came to see a white card with only the app's name and
 * badge on it. The countdown is the template's Chronometer, which the system
 * ticks every second with the app closed. It is handed an elapsedRealtime base: a
 * Chronometer handed a wall-clock base counts from the wrong timebase, which is
 * how the owner came to see "4991:01:29" under the prayer name.
 *
 * The card has to name the *next* prayer at every prayer time. A Dart timer
 * cannot do that with the app closed, so the app writes the coming prayer times
 * here and an alarm wakes [PrayerCardReceiver] at each one, which posts the
 * following prayer and arms the alarm for the one after it.
 */
object PrayerCard {
    const val ID = 1001

    /**
     * A new channel id on purpose. Android never changes a channel's importance
     * once it exists on the phone, and the first card channel was created at
     * IMPORTANCE_LOW - which the shade draws as a minimised, one-line silent
     * entry. The card he compares it with is the Islam app's, and that one is
     * the standard template on a high-importance channel, silent, ongoing. This
     * is the same shape, so the two cards look alike on the same phone.
     */
    private const val CHANNEL = "next_prayer_card_v2"
    private const val OLD_CHANNEL = "next_prayer_card_v1"
    private const val PREFS = "adhdhin_card"
    private const val KEY_QUEUE = "queue"

    fun ensureChannel(ctx: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = ctx.getSystemService(NotificationManager::class.java) ?: return
        if (nm.getNotificationChannel(CHANNEL) != null) return
        val ch = NotificationChannel(
            CHANNEL,
            "الصلاة القادمة",
            NotificationManager.IMPORTANCE_HIGH,
        )
        ch.description = "شريط دائم يعرض الصلاة القادمة والوقت المتبقي لها."
        ch.setShowBadge(false)
        ch.enableVibration(false)
        ch.enableLights(false)
        // The card is information, not an alert: no sound, and the notification
        // itself is posted silent, so it is never heard on every update.
        ch.setSound(null, null)
        nm.createNotificationChannel(ch)
    }

    /** Stores the queue the app computed and brings the card up to date now. */
    fun sync(ctx: Context, entries: List<PrayerQueue.Entry>) {
        val arr = JSONArray()
        for (e in entries) {
            val o = org.json.JSONObject()
            o.put("p", e.prayer)
            o.put("t", e.timeLabel)
            o.put("m", e.muezzin)
            o.put("at", e.at)
            o.put("i", e.iqamaAt)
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
        val now = System.currentTimeMillis()
        val queue = readQueue(ctx)
        // A prayer whose adhan is being called right now: the card says «الآن»
        // for as long as the call lasts, then goes back to the next prayer and
        // its countdown.
        // The window a man actually counts in: the adhan has begun and the
        // iqama has not. The card counts down to the iqama there, and to the
        // next prayer everywhere else.
        val inIqamaWindow = queue.lastOrNull {
            it.iqama > 0 && now >= it.at && now < it.iqama
        }
        if (inIqamaWindow != null) {
            val calling = now < inIqamaWindow.at + ADHAN_WINDOW_MS
            post(ctx, inIqamaWindow, calling = calling, countTo = inIqamaWindow.iqama)
            armAt(ctx, inIqamaWindow.iqama, SAFETY_REQUEST)
            return
        }
        val next = PrayerQueue.next(queue, now)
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
                    iqama = o.optLong("i"),
                )
            }.sortedBy { it.at }
        } catch (e: Exception) {
            emptyList()
        }
    }

    /**
     * The card itself.
     *
     * It used to be our own RemoteViews layout. On Android 12 and later a
     * notification with a custom content view is put inside the system frame
     * and its collapsed height is cut to 48dp, so a card that needs four lines
     * and a 112dp mark lost everything below the first strip: the owner saw the
     * app's name and its badge on a white card, with no prayer, no date and no
     * countdown - "not the notification we agreed on".
     *
     * So the card is the system's own template now, which every phone draws in
     * full: title, time, sub-text and a Chronometer the system ticks every
     * second with the app closed. The mark rides as the large icon beside the
     * text, the way the card he compared it with does.
     */
    private fun post(
        ctx: Context,
        e: PrayerQueue.Entry,
        calling: Boolean = false,
        countTo: Long? = null,
    ) {
        ensureChannel(ctx)
        // A card left behind on the old low-importance channel would sit under
        // the new one, which is the second bar he would see.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            ctx.getSystemService(NotificationManager::class.java)
                ?.deleteNotificationChannel(OLD_CHANNEL)
        }
        val base = ChronometerBase.forInstant(
            at = countTo ?: e.at,
            nowWall = System.currentTimeMillis(),
            nowElapsed = SystemClock.elapsedRealtime(),
        )

        val open = PendingIntent.getActivity(
            ctx, 0,
            Intent(ctx, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val title = when {
            calling -> "الآن · ${e.prayer}"
            countTo != null -> "الإقامة · ${e.prayer}"
            else -> "الصلاة القادمة · ${e.prayer}"
        }
        val b = NotificationCompat.Builder(ctx, CHANNEL)
            .setSmallIcon(R.drawable.ic_stat_adhan)
            // One app, one mark: the same circular badge every other
            // notification from this app shows, set beside the text.
            .setLargeIcon(
                android.graphics.BitmapFactory.decodeResource(
                    ctx.resources, R.drawable.ic_large_badge
                )
            )
            .setContentTitle(title)
            .setContentText(countTo?.let { clockLabel(it) } ?: e.timeLabel)
            // The Hijri date and the weekday, from the phone's own calendar, so
            // the card never disagrees with the rest of the phone by a day.
            .setSubText(HijriToday.label())
            .setOngoing(true)
            .setAutoCancel(false)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setContentIntent(open)

        if (calling) {
            // While the adhan is being called there is nothing to count down
            // to: the card says so and carries the prayer's own time.
            b.setShowWhen(false)
        } else {
            // The ticking countdown, in the system's own chronometer: it keeps
            // running with the app closed, and it is handed an elapsedRealtime
            // base, the timebase it counts from.
            b.setWhen(base).setShowWhen(true).setUsesChronometer(true)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                b.setChronometerCountDown(true)
            }
        }

        val nm = ctx.getSystemService(NotificationManager::class.java) ?: return
        nm.notify(ID, b.build())
    }

    /**
     * How long «الآن» stays on the card: the length of a call, with the room the
     * longest bundled recording takes. It only decides how long the card says
     * "now"; the adhan's own notification is not affected.
     */
    private const val ADHAN_WINDOW_MS = 300_000L

    /** A prayer's time on the card, in the phone's Arabic numerals. */
    private fun clockLabel(at: Long): String {
        val fmt = java.text.SimpleDateFormat("h:mm a", java.util.Locale("ar", "EG"))
        return fmt.format(java.util.Date(at))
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
