import 'dart:async';

import 'package:flutter/services.dart';

import 'adhan_player.dart';
import 'muezzins.dart';

/// The sound of each thing on the prayer settings screen, so every one of them
/// can be heard before it is trusted.
///
/// The owner's rule: every sound gets a preview and an off. The adhan had one;
/// the iqama, the pre-adhan alert and the du'a did not, so this is the one place
/// that knows how to play each of them without shipping a second copy of the
/// recording.
class Previews {
  Previews._();

  static const MethodChannel _native =
      MethodChannel('app.islam.adhdhin/alert');

  /// A bundled recording, played from res/raw through [AdhanPlayer], which is
  /// the same path the real adhan uses. [id] is the id the index would use, so
  /// the resource lookup is the same one the notification asks Android for.
  static Future<bool> _bundled(String id, {double volume = 0.92}) {
    return AdhanPlayer.instance.play(
      Muezzin(id: id, nameAr: '', asset: 'res/raw'),
      volume: volume,
    );
  }

  /// The iqama call, in the voice this build carries for it.
  static Future<bool> iqama({String voiceId = 'iqama-makkah', double volume = 0.92}) =>
      _bundled(voiceId, volume: volume);

  /// The du'a after the adhan: the Sheikh's voice, the same file the du'a
  /// notification plays.
  static Future<bool> dua({String voiceId = 'dua-sharawi', double volume = 0.92}) =>
      _bundled(voiceId, volume: volume);

  /// The pre-adhan alert is a notification, and its sound is the phone's own
  /// notification tone. Nothing in the package can stand in for it, so the
  /// preview asks Android to play exactly what the alert will play.
  static Future<bool> alert() async {
    try {
      return await _native.invokeMethod<bool>('play') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Stops whatever a preview started, so one tap does not play over another.
  static Future<void> stop() async {
    try {
      await _native.invokeMethod<bool>('stop');
    } catch (_) {
      // Nothing playing natively.
    }
    try {
      await AdhanPlayer.instance.stop();
    } catch (_) {
      // Nothing playing in the player.
    }
  }
}
