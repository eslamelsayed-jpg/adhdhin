import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart' show Color;

/// The ongoing "next prayer" line in the notification shade.
///
/// Android draws the remaining time itself: the notification is posted with a
/// future timestamp and `usesChronometer`, so the countdown ticks every second
/// in the shade without the app running and without a background service. The
/// app only re-posts it when the next prayer changes.
class NextPrayerNotification {
  NextPrayerNotification._();

  static final NextPrayerNotification instance = NextPrayerNotification._();

  static const int _id = 1001;
  static const String _channelId = 'next_prayer';

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> _init() async {
    if (_ready) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        'الصلاة القادمة',
        description: 'شريط دائم يعرض الصلاة القادمة والوقت المتبقي لها.',
        importance: Importance.low,
        playSound: false,
        showBadge: false,
      ),
    );
    await android?.requestNotificationsPermission();
    _ready = true;
  }

  /// Posts the ongoing notification for [prayerNameAr] at [at].
  Future<void> show({required String prayerNameAr, required DateTime at}) async {
    try {
      await _show(prayerNameAr: prayerNameAr, at: at);
    } catch (_) {
      // No notification platform here (unit tests, desktop): the screen still
      // works, so a missing shade is not worth an error.
    }
  }

  Future<void> _show({required String prayerNameAr, required DateTime at}) async {
    await _init();
    final when = at.millisecondsSinceEpoch;
    final time = _clock(at);
    await _plugin.show(
      id: _id,
      title: 'الصلاة القادمة · $prayerNameAr',
      body: time,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'الصلاة القادمة',
          channelDescription: 'شريط دائم يعرض الصلاة القادمة والوقت المتبقي لها.',
          importance: Importance.low,
          priority: Priority.low,
          ongoing: true,
          autoCancel: false,
          onlyAlertOnce: true,
          showWhen: true,
          when: when,
          usesChronometer: true,
          chronometerCountDown: true,
          playSound: false,
          enableVibration: false,
          category: AndroidNotificationCategory.service,
          color: const Color(0xFFD9B66A),
          colorized: true,
          largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
          styleInformation: BigTextStyleInformation(
            '$time — $prayerNameAr',
          ),
        ),
      ),
      payload: 'next',
    );
  }

  Future<void> cancel() async {
    try {
      await _init();
      await _plugin.cancel(id: _id);
    } catch (_) {
      // See show().
    }
  }

  static String _clock(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m ${t.hour < 12 ? 'ص' : 'م'}';
  }
}
