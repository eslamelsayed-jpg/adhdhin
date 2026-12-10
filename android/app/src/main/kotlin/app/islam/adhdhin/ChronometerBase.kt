package app.islam.adhdhin

/**
 * The one number the card's countdown and its clock are both made from.
 *
 * The card shows a prayer's time as 14:39 and counts down to it. Those two must
 * never be able to disagree, so both are derived from the same instant: the
 * label is that instant formatted, and the countdown is that instant minus now.
 *
 * A Chronometer counts from SystemClock.elapsedRealtime, not from the wall
 * clock. Handing it epoch milliseconds - which is what the card used to do -
 * makes it count down from a moment defined in the wrong timebase: the owner saw
 * ٤٩٩١٠ in the leading field, a number of hours in the hundreds of thousands,
 * because the two timebases differ by the age of the Unix epoch.
 *
 * [forInstant] translates the prayer's instant into the timebase the Chronometer
 * reads, so that the remaining time it counts is exactly [at] minus now.
 */
object ChronometerBase {
    /**
     * @param at the prayer's instant, epoch milliseconds - the same value the
     *   card's time label is formatted from.
     * @param nowWall System.currentTimeMillis() at the moment of posting.
     * @param nowElapsed SystemClock.elapsedRealtime() at the same moment.
     * @return a base for Chronometer.setChronometer that counts down to [at].
     */
    fun forInstant(at: Long, nowWall: Long, nowElapsed: Long): Long =
        nowElapsed + (at - nowWall)
}
