import 'package:adhdhin/data/notification_look.dart';
import 'package:flutter_test/flutter_test.dart';

/// The notification has to look like the app, and Android will only paint a
/// small icon that is a flat silhouette. These are the properties that were
/// wrong in the shipped build: the launcher icon as the small icon, which
/// Android renders as a white blob, and no accent colour on some details.
void main() {
  test('every notification uses the monochrome small icon', () {
    final details = <String, String?>{
      'next prayer': NotificationLook.nextPrayer(
        prayerAr: 'العصر',
        timeLabel: '3:42 م',
        at: DateTime(2026, 12, 10, 15, 42),
      ).icon,
      'adhan': NotificationLook.adhan(prayerAr: 'العصر', voiceId: 'nasr-qatami').icon,
      'dua': NotificationLook.dua(prayerAr: 'العصر').icon,
      'iqama': NotificationLook.iqama(prayerAr: 'العصر', voiceId: 'nasr-qatami').icon,
      'sunrise': NotificationLook.sunrise(soundId: 'sunrise-birds', label: 'الشروق').icon,
    };
    for (final e in details.entries) {
      expect(e.value, NotificationLook.smallIcon, reason: e.key);
      expect(e.value, isNot(contains('launcher')), reason: e.key);
    }
  });

  test('every notification carries the app accent colour', () {
    const accent = NotificationLook.accent;
    expect(
      NotificationLook.nextPrayer(
        prayerAr: 'العصر',
        timeLabel: '3:42 م',
        at: DateTime(2026, 12, 10, 15, 42),
      ).color,
      accent,
    );
    expect(NotificationLook.adhan(prayerAr: 'العصر').color, accent);
    expect(NotificationLook.dua(prayerAr: 'العصر').color, accent);
    expect(NotificationLook.sunrise(soundId: 'sunrise-birds', label: 'الشروق').color, accent);
  });

  test('the next-prayer line is ongoing and not dismissible', () {
    final d = NotificationLook.nextPrayer(
      prayerAr: 'العصر',
      timeLabel: '3:42 م',
      at: DateTime(2026, 12, 10, 15, 42),
    );
    expect(d.ongoing, isTrue);
    expect(d.autoCancel, isFalse);
    expect(d.onlyAlertOnce, isTrue);
    expect(d.usesChronometer, isTrue);
    expect(d.chronometerCountDown, isTrue);
  });
}
