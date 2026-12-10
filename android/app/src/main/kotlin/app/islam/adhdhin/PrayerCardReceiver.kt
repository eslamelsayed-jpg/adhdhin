package app.islam.adhdhin

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Wakes at each prayer time to move the card to the following prayer, and at
 * boot to put it back: a reboot clears every notification, and the queue the app
 * wrote is what lets the card return without the app being opened.
 */
class PrayerCardReceiver : BroadcastReceiver() {
    companion object {
        const val ACTION_TICK = "app.islam.adhdhin.CARD_TICK"
    }

    override fun onReceive(context: Context, intent: Intent) {
        PrayerCard.onAlarm(context)
    }
}
