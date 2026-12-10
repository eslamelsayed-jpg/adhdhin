package app.islam.adhdhin

import android.os.Build
import java.util.Date

/**
 * The Hijri date the card carries, from the phone's own calendar.
 *
 * This is deliberately not a conversion of our own. `ar-SA` in Android's ICU is
 * the Umm al-Qura calendar the rest of the phone uses, so the card cannot
 * disagree by a day with the date in his calendar app or his lock screen, which
 * a hand-rolled conversion with an offset can and did.
 *
 * Below API 24 there is no ICU, and a fallback that is a day out is worse than
 * no line at all: the card simply shows no date there.
 */
object HijriToday {
    private const val LOCALE = "ar-SA-u-ca-islamic-umalqura-nu-arab"
    private const val PATTERN = "EEEE d MMMM y"

    fun label(atMillis: Long = System.currentTimeMillis()): String {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) return ""
        return try {
            val fmt = android.icu.text.SimpleDateFormat(
                PATTERN,
                android.icu.util.ULocale.forLanguageTag(LOCALE),
            )
            fmt.timeZone = android.icu.util.TimeZone.getDefault()
            fmt.format(Date(atMillis))
        } catch (e: Exception) {
            ""
        }
    }
}
