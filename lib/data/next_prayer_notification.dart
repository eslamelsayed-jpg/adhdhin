import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'notification_look.dart';

/// The ongoing "next prayer" line in the notification shade.
///
/// Android draws the remaining time itself: the notification is posted with a
/// future timestamp and `usesChronometer`, so the countdown ticks every second
/// in the shade without the app running and without a background service.
///
/// The line is replaced at the moment each prayer's time passes, by a
/// notification scheduled for that minute (see PrayerAlarms), so it never sits
/// on a prayer that has already begun and never counts negative.
class NextPrayerNotification {
  NextPrayerNotification._();

  static final NextPrayerNotification instance = NextPrayerNotification._();

  /// The same id the scheduled rollovers use: one line, one slot.
  static const int id = 1001;

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> _init() async {
    if (_ready) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_stat_adhan'),
      ),
    );
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(NotificationLook.nextChannel);
    await android?.requestNotificationsPermission();
    _ready = true;
  }

  /// Posts the ongoing notification for [prayerNameAr] at [at].
  Future<void> show({
    required String prayerNameAr,
    required DateTime at,
    String? tzName,
  }) async {
    try {
      await _init();
      await _plugin.show(
        id: id,
        title: 'الصلاة القادمة · $prayerNameAr',
        body: clock(at, tzName),
        notificationDetails: NotificationDetails(
          android: NotificationLook.nextPrayer(
            prayerAr: prayerNameAr,
            timeLabel: clock(at, tzName),
            at: at,
          ),
        ),
        payload: 'next',
      );
    } catch (_) {
      // No notification platform here (unit tests, desktop): the screen still
      // works, so a missing shade is not worth an error.
    }
  }

  Future<void> cancel() async {
    try {
      await _init();
      await _plugin.cancel(id: id);
    } catch (_) {
      // See show().
    }
  }

  /// 12-hour clock in the place's own zone, which is the zone the timetable on
  /// screen uses. Formatting the instant in the device's zone instead is how a
  /// notification ends up showing a time the screen never shows.
  static String clock(DateTime at, String? tzName) {
    var t = at;
    if (tzName != null && tzName.isNotEmpty) {
      try {
        t = tz.TZDateTime.from(at, tz.getLocation(tzName));
      } catch (_) {
        // Unknown zone: fall back to the instant as given.
      }
    }
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m ${t.hour < 12 ? 'ص' : 'م'}';
  }
}
