import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import 'muezzins.dart';
import 'raw_audio.dart';

/// Plays one adhan, fetching the recording the first time its voice is used.
///
/// The index points at public recordings, so a voice that has never been played
/// lives on the network until the user picks it; after that the file is kept in
/// the app's own directory and plays with no network at all.
class AdhanPlayer extends ChangeNotifier {
  AdhanPlayer._();

  static final AdhanPlayer instance = AdhanPlayer._();

  static Set<String> debugDownloaded = <String>{};
  static bool debugNoDisk = false;
  static Future<bool> Function(Muezzin m)? debugPlay;

  AudioPlayer? _player;

  /// Built on first real playback: constructing the platform player is a
  /// plugin call, and nothing here should need a plugin just to be imported.
  AudioPlayer get player => _player ??= AudioPlayer();

  Muezzin? current;
  String? lastError;
  bool downloading = false;
  double downloadProgress = 0;
  Duration position = Duration.zero;
  Duration total = Duration.zero;
  bool playing = false;

  String? get playingId => playing ? current?.id : null;

  Future<Directory> _dir() async {
    final base = await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/adhan');
    if (!d.existsSync()) await d.create(recursive: true);
    return d;
  }

  Future<File?> cachedFile(String id) async {
    final d = await _dir();
    final f = File('${d.path}/$id.mp3');
    return f.existsSync() ? f : null;
  }

  Future<bool> isDownloaded(String id) async {
    if (debugNoDisk) return debugDownloaded.contains(id);
    if (debugDownloaded.contains(id)) return true;
    try {
      final f = await cachedFile(id).timeout(const Duration(seconds: 5));
      return f != null;
    } catch (_) {
      return false;
    }
  }

  /// Fetches [m] into the app directory and returns the local file.
  Future<File> download(Muezzin m) async {
    final existing = await cachedFile(m.id);
    if (existing != null) return existing;
    if (m.url == null) throw StateError('no source for ${m.id}');
    downloading = true;
    downloadProgress = 0;
    notifyListeners();
    final d = await _dir();
    final tmp = File('${d.path}/${m.id}.part');
    final client = HttpClient();
    try {
      final req = await client.getUrl(Uri.parse(m.url!));
      final res = await req.close();
      if (res.statusCode >= 400) {
        throw HttpException('HTTP ${res.statusCode}');
      }
      final len = res.contentLength;
      final sink = tmp.openWrite();
      var got = 0;
      await for (final chunk in res) {
        got += chunk.length;
        sink.add(chunk);
        if (len > 0) {
          downloadProgress = got / len;
          notifyListeners();
        }
      }
      await sink.close();
      final out = File('${d.path}/${m.id}.mp3');
      await tmp.rename(out.path);
      return out;
    } finally {
      client.close(force: true);
      downloading = false;
      notifyListeners();
    }
  }

  /// Plays [m], downloading it first when needed. Returns false when it could
  /// not be played, with [lastError] saying why.
  Future<bool> play(Muezzin m, {double volume = 0.92}) async {
    if (debugPlay != null) {
      final ok = await debugPlay!(m);
      current = m;
      playing = ok;
      notifyListeners();
      return ok;
    }
    lastError = null;
    try {
      await player.stop();
      File? file;
      if (m.bundled) {
        // One copy in the package: the recording is a raw resource, and Android
        // hands back a playable file for it.
        final name = RawAudio.resourceFor(m.id);
        var path = await RawAudio.pathFor(name);
        if (path == null) {
          // The system can clear the cache between plays, so the remembered
          // path may be stale rather than the resource missing.
          RawAudio.forget();
          path = await RawAudio.pathFor(name);
        }
        if (path == null) {
          lastError = 'تعذّر تشغيل هذا الصوت.';
          current = m;
          playing = false;
          notifyListeners();
          return false;
        }
        await player.setFilePath(path);
      } else {
        file = await download(m);
        await player.setFilePath(file.path);
      }
      await player.setVolume(volume.clamp(0.0, 1.0));
      current = m;
      position = Duration.zero;
      total = player.duration ?? Duration.zero;
      playing = true;
      notifyListeners();
      unawaited(player.play());
      player.positionStream.listen((p) {
        position = p;
        notifyListeners();
      });
      player.playerStateStream.listen((s) {
        if (s.processingState == ProcessingState.completed) stop();
      });
      return true;
    } catch (e) {
      lastError = e is SocketException
          ? 'لا يوجد اتصال بالإنترنت لتحميل هذا الصوت.'
          : 'تعذّر تشغيل هذا الصوت.';
      playing = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> stop() async {
    await player.stop();
    playing = false;
    position = Duration.zero;
    notifyListeners();
  }

  Duration get remaining {
    if (total == Duration.zero) return Duration.zero;
    final r = total - position;
    return r.isNegative ? Duration.zero : r;
  }

  Future<void> deleteDownload(String id) async {
    final f = await cachedFile(id);
    if (f != null) await f.delete();
    notifyListeners();
  }
}
