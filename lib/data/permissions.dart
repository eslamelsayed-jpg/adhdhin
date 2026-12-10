import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// What the adhan needs from Android, and what is still missing.
///
/// Three things have to be true for a prayer to be called on time: the app may
/// post notifications, it may set an exact alarm, and Doze may not defer it.
/// Android grants none of them silently, so the app asks once, on first launch,
/// and afterwards says in one line what will not work.
class Permissions {
  Permissions._();

  static const MethodChannel _native =
      MethodChannel('app.islam.adhdhin/perm');

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _inited = false;

  static Future<AndroidFlutterLocalNotificationsPlugin?> _android() async {
    if (!_inited) {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_stat_adhan'),
        ),
      );
      _inited = true;
    }

    return _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
  }

  /// What is granted now. Everything true means the adhan will sound on time.
  static Future<Map<String, bool>> state() async {
    try {
      final raw = await _native.invokeMapMethod<String, dynamic>('state');
      return <String, bool>{
        for (final e in (raw ?? const <String, dynamic>{}).entries)
          e.key: e.value == true,
      };
    } catch (_) {
      // No native side (tests, desktop): nothing to report.
      return const <String, bool>{};
    }
  }

  /// Asks for the notification permission. Returns whether it was granted.
  static Future<bool> requestNotifications() async {
    try {
      final a = await _android();
      return await a?.requestNotificationsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Sends the owner to the system's exact-alarm screen. Returns whether it is
  /// granted after they come back.
  static Future<bool> requestExactAlarms() async {
    try {
      final a = await _android();
      return await a?.requestExactAlarmsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Sends the owner to the Android 14 screen that allows the adhan to come up
  /// over the lock. Refusing it costs the screen, never the sound.
  static Future<void> requestFullScreen() async {
    try {
      await _native.invokeMethod<bool>('requestFullScreen');
    } catch (_) {
      // Nothing to open on this phone; the line keeps saying what is missing.
    }
  }

  /// Opens the battery dialog. Android answers on its own screen, so the answer
  /// is read afterwards rather than returned here.
  static Future<void> requestBattery() async {
    try {
      await _native.invokeMethod<bool>('requestBattery');
    } catch (_) {
      // Nothing to do: the line in the app will keep saying it is missing.
    }
  }

  /// The one line the app shows when something is missing, in Arabic, saying
  /// what will actually go wrong rather than naming a setting.
  static String? problemFrom(Map<String, bool> s) {
    if (s.isEmpty) return null;
    final notifications = s['notifications'] ?? false;
    final exact = s['exactAlarm'] ?? true;
    final battery = s['battery'] ?? false;
    final fullScreen = s['fullScreen'] ?? true;
    if (!notifications) {
      return 'الإشعارات غير مسموحة: لن يظهر الأذان ولن يصدر الصوت.';
    }
    if (!exact) {
      return 'التنبيهات الدقيقة غير مسموحة: قد يتأخر الأذان عن وقته.';
    }
    if (!battery) {
      return 'التطبيق غير مستثنى من توفير الطاقة: قد يتأخر الأذان أو لا يصدر.';
    }
    // Last, because it costs the least: the sound and the notification still
    // arrive, only the screen over the lock does not.
    if (!fullScreen) {
      return 'الشاشة فوق القفل غير مسموحة: سيصل الأذان بالصوت والإشعار، لكن الشاشة لن تظهر.';
    }
    return null;
  }
}

/// The single line the app shows when the adhan will not arrive as it should.
///
/// Two different failures reach the same place: something the owner declined,
/// and an attempt to arm the alarms that threw. Both are shown in one line
/// rather than two, because a second warning is the one people stop reading.
class AlarmStatus {
  AlarmStatus._();

  /// The line for the current state, or null when nothing is wrong.
  ///
  /// [failedToArm] wins over a missing permission: an arming failure means the
  /// alarms are not set at all, which is worse than a permission that will only
  /// delay them.
  static String? line({required bool failedToArm, required Map<String, bool> state}) {
    if (failedToArm) {
      return 'لم يُضبط منبّه الأذان في آخر محاولة: اضبط ما يطلبه التطبيق ثم أعد فتحه.';
    }
    return Permissions.problemFrom(state);
  }
}
