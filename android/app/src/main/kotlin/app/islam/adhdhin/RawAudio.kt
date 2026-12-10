package app.islam.adhdhin

import android.content.Context
import java.io.File

/**
 * Hands Dart a playable file for a recording that lives in res/raw.
 *
 * A notification can only sound a resource inside the APK, so every bundled
 * recording has to be a raw resource. Flutter's asset bundle would be a second
 * copy of the same bytes - 81 MiB of the package - so the app plays the
 * resource itself: it is copied out of the APK once, into the cache, and the
 * path is returned. A name that is not in this build returns null, which the
 * app reports rather than playing silence.
 */
object RawAudio {
    fun path(ctx: Context, name: String?, ext: String): String? {
        if (name.isNullOrEmpty()) return null
        val id = ctx.resources.getIdentifier(name, "raw", ctx.packageName)
        if (id == 0) return null
        val dir = File(ctx.cacheDir, "raw")
        if (!dir.exists() && !dir.mkdirs()) return null
        val out = File(dir, "$name.$ext")
        if (out.exists() && out.length() > 0L) return out.absolutePath
        val tmp = File(dir, "$name.$ext.part")
        try {
            ctx.resources.openRawResource(id).use { input ->
                tmp.outputStream().use { output -> input.copyTo(output) }
            }
        } catch (e: Exception) {
            tmp.delete()
            return null
        }
        if (!tmp.renameTo(out)) {
            tmp.delete()
            return null
        }
        return out.absolutePath
    }
}
