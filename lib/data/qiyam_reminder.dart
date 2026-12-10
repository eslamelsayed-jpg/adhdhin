import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// The nightly قيام الليل reminder: one notification, every night, at the time
/// the user picks. A notification cannot start audio by itself, so this only
/// calls the person to the app, where the recitation is played.
class QiyamReminder {
  QiyamReminder._();

  static final QiyamReminder instance = QiyamReminder._();

  static const String keyOn = 'qiyam.on';
  static const String keyHour = 'qiyam.hour';
  static const String keyMinute = 'qiyam.minute';

  /// The ayah, recited by المنشاوي, fetched at build time by
  /// tool/fetch_voices.dart and placed in res/raw by tool/measure_audio.py.
  /// The app plays it from there, like every other recording: the package
  /// carries one copy of each file, not two.
  static const String rawName = 'qiyam_25_64';

  static const int _id = 3001;
  static const String _channelId = 'qiyam';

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
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        'قيام الليل',
        description: 'تذكير ليلي في الوقت الذي تختاره.',
        importance: Importance.high,
      ),
    );
    await android?.requestNotificationsPermission();
    _ready = true;
  }

  Future<void> schedule({
    required int hour,
    required int minute,
    required bool on,
    String tzName = 'Africa/Cairo',
  }) async {
    try {
      await _init();
      await _plugin.cancel(id: _id);
      if (!on) return;
      final location = tz.getLocation(tzName);
      final now = tz.TZDateTime.now(location);
      var at = tz.TZDateTime(location, now.year, now.month, now.day, hour, minute);
      if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
      await _plugin.zonedSchedule(
        id: _id,
        title: 'قيام الليل',
        body: 'تَتَجَافَىٰ جُنُوبُهُمْ عَنِ الْمَضَاجِعِ',
        scheduledDate: at,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            'قيام الليل',
            channelDescription: 'تذكير ليلي في الوقت الذي تختاره.',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {
      // No notification platform here: the screen still works.
    }
  }
}
