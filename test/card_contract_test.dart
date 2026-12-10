import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// What the shade card has to be true about itself before a build is worth
/// spending, given that nobody here can install the APK and look.
///
/// This file exists because the card was wrong twice. First it was a RemoteViews
/// layout of our own, which Android 12 and later cut to 48dp when collapsed, so
/// the owner saw a white card with the app's name and badge and nothing else.
/// The card is the system template now, and these assertions hold it there.
void main() {
  final card = File(
    'android/app/src/main/kotlin/app/islam/adhdhin/PrayerCard.kt',
  ).readAsStringSync();
  final manifest =
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

  test('the card names the next prayer and shows its time', () {
    expect(card.contains('الصلاة القادمة · '), isTrue,
        reason: 'the card must name the prayer it is counting to');
    expect(card.contains('.setContentTitle(title)'), isTrue);
    expect(card.contains('setContentText(countTo?.let { clockLabel(it) } ?: e.timeLabel)'), isTrue,
        reason: 'the card shows the time it is counting to, prayer or iqama');
    expect(card.contains('HijriToday.label()'), isTrue,
        reason: 'the Hijri date sits under the title, from the phone calendar');
  });

  test('no custom content view: the system template draws the whole card', () {
    // The exact defect: a custom view is confined to 48dp when collapsed, so
    // everything below the first strip never reaches the shade.
    expect(card.contains('setCustomContentView'), isFalse);
    expect(card.contains('setCustomBigContentView'), isFalse);
  });

  test('the countdown is the template chronometer, on the timebase it counts from', () {
    expect(card.contains('.setUsesChronometer(true)'), isTrue,
        reason: 'the system must tick it, not a string written once');
    expect(card.contains('setChronometerCountDown(true)'), isTrue);
    expect(card.contains('ChronometerBase.forInstant('), isTrue);
    expect(card.contains('SystemClock.elapsedRealtime()'), isTrue,
        reason: 'the wrong timebase is what printed 4991:01:29');
  });

  test('«الآن» belongs to the call, not to the resting card', () {
    expect(card.contains('الآن · '), isTrue);
    // It is chosen by the clock, not by a flag someone sets and forgets.
    expect(card.contains('ADHAN_WINDOW_MS'), isTrue);
    expect(card.contains('now < inIqamaWindow.at + ADHAN_WINDOW_MS'), isTrue,
        reason: '«الآن» must end when the call ends');
    // And the resting card counts down again afterwards.
    expect(card.contains('setUsesChronometer(true)'), isTrue);
  });

  test('the card sits where the Islam app\'s card sits', () {
    // The reference is the owner's other app: the standard template, on a
    // high-importance channel, posted silent and ongoing. A low-importance
    // channel draws as a minimised one-line entry, which is the small card he
    // keeps rejecting.
    expect(card.contains('NotificationManager.IMPORTANCE_HIGH'), isTrue);
    expect(card.contains('next_prayer_card_v2'), isTrue,
        reason: 'a channel\'s importance cannot be changed after it exists');
    expect(card.contains('deleteNotificationChannel(OLD_CHANNEL)'), isTrue,
        reason: 'the old low-importance card would stay as a second bar');
    expect(card.contains('.setSilent(true)'), isTrue,
        reason: 'high importance must not mean it makes a sound on every update');
  });

  test('between the adhan and the iqama the card counts to the iqama', () {
    // He named this window himself: the adhan has begun and the iqama has not,
    // which is the only time that number is what a man wants to know.
    expect(card.contains('it.iqama > 0 && now >= it.at && now < it.iqama'), isTrue);
    expect(card.contains('countTo = inIqamaWindow.iqama'), isTrue);
    expect(card.contains('"الإقامة · \${e.prayer}"'), isTrue);
    // And it is still the system chronometer, so it ticks with the app closed.
    expect(card.contains('at = countTo ?: e.at'), isTrue);
  });

  test('the card comes back after a restart, a clock change and a new timezone', () {
    expect(manifest.contains('RECEIVE_BOOT_COMPLETED'), isTrue);
    expect(manifest.contains('.PrayerCardReceiver'), isTrue);
    expect(manifest.contains('android.intent.action.BOOT_COMPLETED'), isTrue);
    expect(manifest.contains('android.intent.action.TIME_SET'), isTrue);
    expect(manifest.contains('android.intent.action.TIMEZONE_CHANGED'), isTrue);
  });

  test('exactly one thing posts the shade card', () {
    final dart = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final f in dart) {
      expect(f.readAsStringSync().contains('NextPrayerNotification'), isFalse,
          reason: '${f.path} posts the shade card a second time');
    }
    expect(card.contains('nm.notify(ID,'), isTrue);
    final alarms = File('lib/data/prayer_alarms.dart').readAsStringSync();
    expect(alarms.contains('_sweptKey'), isTrue,
        reason: 'an old card survives an update unless it is cancelled once');
  });
}
