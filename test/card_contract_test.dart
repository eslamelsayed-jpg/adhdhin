import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// What the shade card has to be true about itself before a build is worth
/// spending, given that nobody here can install the APK and look.
///
/// The card is drawn by Android from res/layout/notification_card.xml, so these
/// read the files that end up in the package: every field the owner needs is in
/// the layout and is filled by the code, the card is posted by one content view
/// only (a big content view as well is what put an expand chevron on it), and
/// the alarm that reposts it after a restart is declared.
void main() {
  final layout = File(
    'android/app/src/main/res/layout/notification_card.xml',
  ).readAsStringSync();
  final card = File(
    'android/app/src/main/kotlin/app/islam/adhdhin/PrayerCard.kt',
  ).readAsStringSync();
  final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

  test('every field the card shows at rest is in the layout', () {
    for (final id in <String>[
      'card_app',
      'card_title',
      'card_time',
      'card_chrono',
      'card_icon',
    ]) {
      expect(layout.contains('@+id/$id'), isTrue, reason: 'layout is missing $id');
      // The badge is drawn by the layout itself; every text field is written
      // by the code at each post.
      if (id != 'card_icon') {
        expect(card.contains('R.id.$id'), isTrue, reason: 'the card never fills $id');
      }
    }
  });

  test('the card is one content view, so there is nothing behind a chevron', () {
    expect(card.contains('setCustomContentView(v)'), isTrue);
    expect(card.contains('setCustomBigContentView'), isFalse,
        reason: 'a big content view makes the card expandable, which is the chevron');
  });

  test('the countdown is a system Chronometer, on the timebase it counts from', () {
    // Real ticking at rest: the system draws and advances it, not a string we
    // write once. And its base is elapsedRealtime, not epoch milliseconds -
    // the wrong timebase is what printed 4991:01:29.
    expect(layout.contains('<Chronometer'), isTrue);
    expect(card.contains('setChronometer(R.id.card_chrono'), isTrue);
    expect(card.contains('SystemClock.elapsedRealtime()'), isTrue);
    expect(card.contains('setChronometerCountDown(R.id.card_chrono, true)'), isTrue);
  });

  test('the card comes back after a restart', () {
    expect(manifest.contains('RECEIVE_BOOT_COMPLETED'), isTrue);
    expect(manifest.contains('.PrayerCardReceiver'), isTrue);
    expect(manifest.contains('android.intent.action.BOOT_COMPLETED'), isTrue);
  });

  test('our own frame is gone: no border, no radius of our own', () {
    final bg = File(
      'android/app/src/main/res/drawable/notification_card_bg.xml',
    ).readAsStringSync();
    expect(bg.contains('<stroke'), isFalse);
    expect(bg.contains('android:radius'), isFalse);
  });
}
