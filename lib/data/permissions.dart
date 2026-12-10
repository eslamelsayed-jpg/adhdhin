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
    if (!notifications) {
      return 'الإشعارات غير مسموحة: لن يظهر الأذان ولن يصدر الصوت.';
    }
    if (!exact) {
      return 'التنبيهات الدقيقة غير مسموحة: قد يتأخر الأذان عن وقته.';
    }
    if (!battery) {
      return 'التطبيق غير مستثنى من توفير الطاقة: قد يتأخر الأذان أو لا يصدر.';
    }
    return null;
  }
}
