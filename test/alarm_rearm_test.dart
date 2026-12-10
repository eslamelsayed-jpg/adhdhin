import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// An install that is never opened must still call the adhan.
///
/// This is the failure the owner lived through: he installed a build, did not
/// open it, and nothing sounded at Asr. The test is written against the
/// mechanism that makes the difference, not against "a function was called":
/// Android drops every pending alarm when a package is replaced or the phone
/// restarts, so something has to put them back without the app running.
void main() {
  final manifest =
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
  final alarms = File('lib/data/prayer_alarms.dart').readAsStringSync();

  test('a receiver re-arms the alarms after a restart and after an install', () {
    expect(
      manifest.contains(
        'com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver',
      ),
      isTrue,
      reason: 'nothing re-arms the scheduled alarms without the app being opened',
    );
    for (final action in <String>[
      'android.intent.action.BOOT_COMPLETED',
      'android.intent.action.MY_PACKAGE_REPLACED',
    ]) {
      expect(manifest.contains(action), isTrue,
          reason: 'the re-arm receiver does not listen for $action');
    }
    expect(manifest.contains('RECEIVE_BOOT_COMPLETED'), isTrue);
  });

  test('the plan reaches past today, so one arming covers days', () {
    // A single day of alarms is empty the moment a day passes without the app
    // being opened. The horizon is what makes the re-arm worth anything.
    expect(alarms.contains('horizonDays'), isTrue);
    final m = RegExp(r'horizonDays\s*=\s*(\d+)').firstMatch(alarms);
    expect(m, isNotNull, reason: 'the horizon is not a number any more');
    expect(int.parse(m!.group(1)!), greaterThan(1));
  });

  test('the alarms are exact, and a failure is not silent', () {
    expect(alarms.contains('AndroidScheduleMode.exactAllowWhileIdle'), isTrue);
    expect(alarms.contains('requestExactAlarmsPermission'), isTrue);
    // The swallow that hid the missed adhan. Keeping the app running is fine;
    // doing only that is not, so a failure has to be recorded where the
    // settings screen can show it.
    expect(alarms.contains('lastErrorKey'), isTrue,
        reason: 'a scheduling failure is invisible again');
    expect(alarms.contains('failedToArm'), isTrue);
  });
}
