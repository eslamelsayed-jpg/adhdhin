package app.islam.adhdhin

import org.junit.Assert.assertEquals
import org.junit.Test

/**
 * The remaining-time sentence. The owner saw "4991:01:29" under the prayer name
 * and asked what it meant, so these are the cases that decide whether a line is
 * a sentence or a clock string.
 */
class RemainingTest {
    @Test
    fun under_a_minute_is_its_own_sentence() {
        assertEquals("بعد أقل من دقيقة", Remaining.line(30_000))
        assertEquals("بعد أقل من دقيقة", Remaining.line(59_999))
    }

    @Test
    fun the_arabic_plurals_are_the_arabic_ones() {
        assertEquals("بعد دقيقة", Remaining.line(60_000))
        assertEquals("بعد دقيقتين", Remaining.line(2 * 60_000L))
        assertEquals("بعد ٥ دقائق", Remaining.line(5 * 60_000L))
        assertEquals("بعد ١٠ دقائق", Remaining.line(10 * 60_000L))
        assertEquals("بعد ١١ دقيقة", Remaining.line(11 * 60_000L))
        assertEquals("بعد ٤٧ دقيقة", Remaining.line(47 * 60_000L))
    }

    @Test
    fun hours_read_as_words_too() {
        assertEquals("بعد ساعة", Remaining.line(60 * 60_000L))
        assertEquals("بعد ساعتين", Remaining.line(120 * 60_000L))
        assertEquals("بعد ٣ ساعات", Remaining.line(180 * 60_000L))
        assertEquals("بعد ساعتين و٥ دقائق", Remaining.line(125 * 60_000L))
    }

    @Test
    fun the_line_never_contains_a_colon_or_a_latin_digit() {
        for (minutes in 0..60 * 30) {
            val line = Remaining.line(minutes * 60_000L)
            assertEquals("colon in: $line", false, line.contains(":"))
            assertEquals("latin digit in: $line", false, line.any { it in '0'..'9' })
        }
    }

    @Test
    fun a_prayer_that_has_arrived_is_said_plainly() {
        assertEquals("حان الوقت الآن", Remaining.line(0))
        assertEquals("حان الوقت الآن", Remaining.line(-5_000))
    }
}
