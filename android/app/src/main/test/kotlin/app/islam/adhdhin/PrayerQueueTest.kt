package app.islam.adhdhin

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * The boundary he is afraid of, tested rather than hoped for.
 *
 * The old app left the shade card on a prayer whose time had passed, with the
 * countdown running negative. These tests pin the rule that makes that
 * impossible: the card may only ever name a prayer that is still ahead.
 */
class PrayerQueueTest {

    private fun q(vararg pairs: Pair<String, Long>) =
        pairs.map { PrayerQueue.Entry(it.first, "time", "", it.second) }

    private val dhuhr = 1_000_000L
    private val asr = dhuhr + 3 * 60 * 60 * 1000L
    private val maghrib = asr + 3 * 60 * 60 * 1000L

    @Test
    fun `one second before the prayer the card still names it`() {
        val next = PrayerQueue.next(q("الظهر" to dhuhr, "العصر" to asr), dhuhr - 1_000)
        assertEquals("الظهر", next?.prayer)
        assertTrue("the countdown base must be ahead of now", next!!.at > dhuhr - 1_000)
    }

    @Test
    fun `at the exact moment the card rolls to the following prayer`() {
        val next = PrayerQueue.next(q("الظهر" to dhuhr, "العصر" to asr), dhuhr)
        assertEquals("العصر", next?.prayer)
        assertFalse("the card must never name the prayer that just entered", next!!.prayer == "الظهر")
    }

    @Test
    fun `one second after the prayer it is still on the following one`() {
        val next = PrayerQueue.next(q("الظهر" to dhuhr, "العصر" to asr), dhuhr + 1_000)
        assertEquals("العصر", next?.prayer)
    }

    @Test
    fun `an alarm five minutes late still rolls forward`() {
        val now = dhuhr + 5 * 60 * 1000L
        val next = PrayerQueue.next(q("الظهر" to dhuhr, "العصر" to asr), now)
        assertEquals("العصر", next?.prayer)
        assertTrue(next!!.at > now)
    }

    @Test
    fun `an alarm two hours late skips to the next prayer, not the missed one`() {
        val now = dhuhr + 2 * 60 * 60 * 1000L
        val next = PrayerQueue.next(q("الظهر" to dhuhr, "العصر" to asr, "المغرب" to maghrib), now)
        assertEquals("العصر", next?.prayer)
    }

    @Test
    fun `a spent queue names nothing rather than a prayer in the past`() {
        assertNull(PrayerQueue.next(q("الظهر" to dhuhr), dhuhr + 1))
    }

    @Test
    fun `a card naming a prayer that has begun is recognised as stale`() {
        assertTrue(PrayerQueue.stale(dhuhr, dhuhr + 1))
        assertTrue(PrayerQueue.stale(dhuhr, dhuhr))
        assertFalse(PrayerQueue.stale(dhuhr, dhuhr - 1))
    }

    @Test
    fun `an unordered queue is still read in time order`() {
        val next = PrayerQueue.next(q("المغرب" to maghrib, "الظهر" to dhuhr, "العصر" to asr), dhuhr + 1)
        assertEquals("العصر", next?.prayer)
    }
}
