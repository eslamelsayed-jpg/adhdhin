import 'dart:io';

import 'package:flutter/services.dart';

/// Plays the bundled recordings without shipping them twice.
///
/// A notification can only sound a resource that is inside the APK, so every
/// bundled recording lives in res/raw. Flutter's own asset bundle would be a
/// second copy of the same bytes, and that second copy was 81 MiB of a 189 MiB
/// package. So the app plays the resource itself: Android copies it out of the
/// APK once, into the cache, and hands back a path. One copy in the package,
/// one copy on disk, nothing played twice.
///
/// A failure here is never silent: [pathFor] answers null and the caller says
/// so, rather than looking like it is playing something.
class RawAudio {
  RawAudio._();

  static const MethodChannel _channel = MethodChannel('app.islam.adhdhin/raw');

  /// Resolved paths, including the nulls, so a resource that is missing from
  /// this build is not asked for again on every tap.
  static final Map<String, String?> _paths = <String, String?>{};

  /// The extension a name was written into res/raw with. The six files that
  /// were repaired here stay mp3 at their original quality; every voice that
  /// is re-encoded for size is Opus in an Ogg container.
  static String extensionFor(String name) {
    if (name == 'dua' || name.startsWith('iqama_') || name.startsWith('qiyam_')) {
      return 'mp3';
    }
    return 'ogg';
  }

  /// The res/raw name for a voice id, matching what tool/measure_audio.py
  /// writes and what the notification sounds ask Android for.
  static String resourceFor(String voiceId) {
    if (voiceId == 'dua-sharawi' || voiceId == 'dua') return 'dua';
    if (voiceId.startsWith('iqama-')) {
      return 'iqama_${voiceId.substring('iqama-'.length).replaceAll('-', '_')}';
    }
    if (voiceId.startsWith('iqama_')) return voiceId;
    if (voiceId.startsWith('qiyam-')) {
      return 'qiyam_${voiceId.substring('qiyam-'.length).replaceAll('-', '_')}';
    }
    if (voiceId.startsWith('sunrise-')) {
      return 'sunrise_${voiceId.substring('sunrise-'.length).replaceAll('-', '_')}';
    }
    return 'adhan_${voiceId.replaceAll('-', '_')}';
  }

  /// A playable file for res/raw/[name], or null when this build cannot
  /// produce one.
  static Future<String?> pathFor(String name) async {
    if (_paths.containsKey(name)) return _paths[name];
    try {
      final result = await _channel.invokeMethod<String>('path', <String, String>{
        'name': name,
        'ext': extensionFor(name),
      });
      final path = (result != null && File(result).existsSync()) ? result : null;
      _paths[name] = path;
      return path;
    } catch (_) {
      // Not remembered: a failure can be transient, and the next tap should
      // get a real attempt rather than a cached "no".
      return null;
    }
  }

  /// Forgets every resolved path, so the next play asks Android again. Used
  /// when a file the app thought it had turns out to be gone, which happens
  /// when the system clears the cache.
  static void forget() => _paths.clear();
}
