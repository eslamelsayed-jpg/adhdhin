package app.islam.adhdhin

/**
 * How long until the next prayer, in words a person reads rather than a clock
 * string.
 *
 * The card used to print the remaining time as a Chronometer, and a Chronometer
 * that is given a wall-clock base counts from the wrong timebase: the owner saw
 * "4991:01:29" under the prayer name and asked what it meant. A duration is
 * never printed here as digits and colons. It is Arabic: بعد ٤٧ دقيقة,
 * بعد ساعتين و٥ دقائق.
 *
 * The rules are the Arabic ones, not English ones with Arabic words swapped in:
 * one minute is دقيقة, two are دقيقتين, three to ten are دقائق, eleven and up go
 * back to دقيقة. The same for hours.
 */
object Remaining {
    private val DIGITS = charArrayOf('٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩')

    /** Arabic-Indic digits, which is how the rest of the app writes numbers. */
    fun digits(n: Int): String {
        val s = n.toString()
        val b = StringBuilder(s.length)
        for (c in s) b.append(if (c in '0'..'9') DIGITS[c - '0'] else c)
        return b.toString()
    }

    /**
     * The whole line for [millis] left. Under a minute is its own sentence: a
     * card that says بعد ٠ دقيقة is a card that is lying politely.
     */
    fun line(millis: Long): String {
        if (millis <= 0) return "حان الوقت الآن"
        val totalMinutes = millis / 60_000L
        if (totalMinutes < 1L) return "بعد أقل من دقيقة"
        val hours = (totalMinutes / 60L).toInt()
        val minutes = (totalMinutes % 60L).toInt()
        if (hours == 0) return "بعد " + minutes(minutes)
        if (minutes == 0) return "بعد " + hours(hours)
        return "بعد " + hours(hours) + " و" + minutes(minutes)
    }

    private fun hours(n: Int): String = when (n) {
        1 -> "ساعة"
        2 -> "ساعتين"
        in 3..10 -> digits(n) + " ساعات"
        else -> digits(n) + " ساعة"
    }

    private fun minutes(n: Int): String = when (n) {
        1 -> "دقيقة"
        2 -> "دقيقتين"
        in 3..10 -> digits(n) + " دقائق"
        else -> digits(n) + " دقيقة"
    }
}
