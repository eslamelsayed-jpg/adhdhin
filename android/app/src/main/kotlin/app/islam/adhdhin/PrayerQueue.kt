package app.islam.adhdhin

/**
 * The rule that decides what the shade card names, kept free of Android so it
 * can be tested on the JVM at the exact boundary: a prayer time one second
 * away, the moment itself, and an alarm that arrives minutes late.
 *
 * The rule is one line on purpose. The card may only ever name a prayer whose
 * time is still ahead, so its countdown can never be handed a start in the
 * past, and it can never show a negative number.
 */
object PrayerQueue {
    data class Entry(
        val prayer: String,
        val timeLabel: String,
        val muezzin: String,
        val at: Long,
        /** When this prayer's iqama is due; 0 when it is off. */
        val iqama: Long = 0,
    )

    /** The first prayer still ahead of [now], or null when the queue is spent. */
    fun next(entries: List<Entry>, now: Long): Entry? =
        entries.sortedBy { it.at }.firstOrNull { it.at > now }

    /**
     * True when the card currently up is naming a prayer that has begun: the
     * case that must never survive, however late the alarm arrives.
     */
    fun stale(cardAt: Long, now: Long): Boolean = cardAt <= now
}
