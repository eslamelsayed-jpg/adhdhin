import 'package:flutter/services.dart';

/// One coming prayer, as the shade card needs it.
class PrayerCardEntry {
  const PrayerCardEntry({
    required this.prayer,
    required this.timeLabel,
    required this.muezzin,
    required this.at,
    this.iqamaAt,
  });

  final String prayer;
  final String timeLabel;
  final String muezzin;
  final DateTime at;

  /// When this prayer's iqama is due, when it is on. The card counts down to
  /// it between the adhan and the iqama, which is the only window where that
  /// number is what a man wants to know.
  final DateTime? iqamaAt;
}

/// The ongoing next-prayer card in the notification shade.
///
/// Android's own template draws a white card no matter what the app asks for,
/// so the card is a layout of ours drawn by Android. Flutter cannot draw it and
/// cannot keep it current with the app closed, so this hands Android the coming
/// prayer times and lets it move the card at each one.
class PrayerCard {
  PrayerCard._();

  static const MethodChannel _channel = MethodChannel('app.islam.adhdhin/card');

  /// Hands over the coming prayers, soonest first. Android posts the first one
  /// still ahead of now and wakes itself at each of the rest.
  static Future<void> sync(List<PrayerCardEntry> entries) async {
    try {
      await _channel.invokeMethod<bool>('sync', <String, Object>{
        'entries': <Map<String, Object>>[
          for (final e in entries)
            <String, Object>{
              'prayer': e.prayer,
              'timeLabel': e.timeLabel,
              'muezzin': e.muezzin,
              'at': e.at.millisecondsSinceEpoch,
              'iqama': e.iqamaAt?.millisecondsSinceEpoch ?? 0,
            },
        ],
      });
    } catch (_) {
      // No card on a platform that has no Android side (tests, desktop).
    }
  }

  static Future<void> hide() async {
    try {
      await _channel.invokeMethod<bool>('hide');
    } catch (_) {
      // Same.
    }
  }
}
