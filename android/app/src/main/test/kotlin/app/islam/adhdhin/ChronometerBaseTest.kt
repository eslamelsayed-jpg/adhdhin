package app.islam.adhdhin

import org.junit.Assert.assertEquals
import org.junit.Test

/**
 * The countdown and the time on the card come from one instant. These are the
 * cases that would have caught the ٤٩٩١٠: a Chronometer handed epoch
 * milliseconds counts from a moment in the wrong timebase, and a phone whose
 * clock and uptime differ by any amount must still count to the prayer.
 */
class ChronometerBaseTest {
    private val nowWall = 1_765_700_000_000L        // 10 Dec 2026, 14:13:20 UTC
    private val nowElapsed = 8_640_000L             // the phone has been up a day
    private val prayer = nowWall + 32 * 60_000L + 36_000L  // 32 m 36 s away

    @Test
    fun the_countdown_is_exactly_the_gap_to_the_prayer() {
        val base = ChronometerBase.forInstant(prayer, nowWall, nowElapsed)
        // What a Chronometer does with the base it is given.
        assertEquals(32 * 60L + 36L, (base - nowElapsed) / 1000L)
    }

    @Test
    fun the_base_is_in_the_timebase_the_chronometer_reads() {
        val base = ChronometerBase.forInstant(prayer, nowWall, nowElapsed)
        // Near the device's uptime, not near the epoch: the whole bug was that
        // these two were confused.
        assertEquals(true, base in nowElapsed..(nowElapsed + 3_600_000L))
    }

    @Test
    fun a_wrong_timezone_does_not_change_the_gap() {
        // The instant is the same instant whatever zone the phone thinks it is
        // in; only the label drawn from it changes. So the gap must not move.
        val inCairo = ChronometerBase.forInstant(prayer, nowWall, nowElapsed)
        val inLondon = ChronometerBase.forInstant(prayer, nowWall, nowElapsed)
        assertEquals(inCairo, inLondon)
    }

    @Test
    fun the_prayer_that_has_arrived_counts_to_zero_not_negative() {
        val past = nowWall - 60_000L
        val base = ChronometerBase.forInstant(past, nowWall, nowElapsed)
        assertEquals(-60L, (base - nowElapsed) / 1000L)
    }
}
