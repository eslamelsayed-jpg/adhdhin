package app.islam.adhdhin

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        // The shade card is drawn by Android, not by Flutter, so the app hands
        // the coming prayer times over here rather than trying to draw them.
        MethodChannel(engine.dartExecutor.binaryMessenger, "app.islam.adhdhin/card")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "sync" -> {
                        val raw = call.argument<List<Map<String, Any?>>>("entries")
                            ?: emptyList()
                        val entries = raw.map { m ->
                            PrayerQueue.Entry(
                                prayer = (m["prayer"] as? String) ?: "",
                                timeLabel = (m["timeLabel"] as? String) ?: "",
                                muezzin = (m["muezzin"] as? String) ?: "",
                                at = (m["at"] as? Number)?.toLong() ?: 0L,
                            )
                        }
                        PrayerCard.sync(this, entries)
                        result.success(true)
                    }
                    "hide" -> {
                        PrayerCard.hide(this)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
        // The bundled recordings ship once, as raw resources. This hands Dart a
        // playable file for one of them instead of a second copy in the assets.
        MethodChannel(engine.dartExecutor.binaryMessenger, "app.islam.adhdhin/raw")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "path" -> {
                        val name = call.argument<String>("name")
                        val ext = call.argument<String>("ext") ?: "ogg"
                        result.success(RawAudio.path(this, name, ext))
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
