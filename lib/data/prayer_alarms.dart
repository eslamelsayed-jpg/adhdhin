import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import 'prayer_engine.dart';

/// One reminder the phone should raise, worked out before anything is
/// scheduled so the arithmetic can be tested without a platform plugin.
class AlarmPlan {
  const AlarmPlan({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
  });

  final int id;
  final DateTime at;
  final String title;
  final String body;

  @override
  String toString() => '$id @ $at: $title';
}

/// Whether a reminder is on for one prayer, and how many minutes from the
/// adhan it sits.
class Reminder {
  const Reminder({required this.on, required this.minutes});

  final bool on;
  final int minutes;

  static const Reminder off = Reminder(on: false, minutes: 0);
}

/// Pre-adhan and iqama reminders for the five prayers.
///
/// A reminder is scheduled from the times already computed for the day, so it
/// can never fire at a minute the screen is not showing. Ids are stable per
/// prayer and kind, so re-planning replaces rather than piles up.
class PrayerAlarms {
  PrayerAlarms._();

  static final PrayerAlarms instance = PrayerAlarms._();

  static const int _base = 2000;
  static const String _channelId = 'prayer_reminders';

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  /// The pure part: what should be scheduled, given the day and the choices.
  ///
  /// Sunrise is not a prayer, so it gets no iqama; it does get a pre-adhan
  /// warning when the Fajr reminder is on, because that is the moment Fajr's
  /// window closes.
  static List<AlarmPlan> planFor({
    required List<PrayerEntry> entries,
    required Map<String, Reminder> preAdhan,
    required Map<String, Reminder> iqama,
  }) {
    final plans = <AlarmPlan>[];
    for (var i = 0; i < entries.length; i++) {
      final e = entries[i];
      final pre = preAdhan[e.nameAr] ?? Reminder.off;
      if (pre.on && pre.minutes > 0) {
        plans.add(AlarmPlan(
          id: _base + i * 10,
          at: e.at.subtract(Duration(minutes: pre.minutes)),
          title: 'اقترب وقت ${e.nameAr}',
          body: 'بعد ${pre.minutes} دقيقة يدخل وقت ${e.nameAr}.',
        ));
      }
      final iqa = iqama[e.nameAr] ?? Reminder.off;
      if (iqa.on && iqa.minutes > 0 && i != 1) {
        plans.add(AlarmPlan(
          id: _base + i * 10 + 1,
          at: e.at.add(Duration(minutes: iqa.minutes)),
          title: 'الإقامة · ${e.nameAr}',
          body: 'أقيمت صلاة ${e.nameAr}.',
        ));
      }
    }
    return plans;
  }

  static Map<String, Reminder> settingsFrom(SharedPreferences prefs, String kind) {
    final out = <String, Reminder>{};
    for (final name in const ['الفجر', 'الشروق', 'الظهر', 'العصر', 'المغرب', 'العشاء']) {
      out[name] = Reminder(
        on: prefs.getBool('$kind.$name') ?? false,
        minutes: prefs.getInt('$kind.$name.min') ?? (kind == 'pre' ? 10 : 15),
      );
    }
    return out;
  }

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
        'تذكير الصلاة',
        description: 'تنبيه قبل الأذان وتنبيه الإقامة.',
        importance: Importance.high,
      ),
    );
    await android?.requestNotificationsPermission();
    _ready = true;
  }

  /// Replaces every reminder with the plan for [day]. Failures are swallowed:
  /// a missing notification platform must not take the screen down.
  Future<void> schedule({
    required PrayerDay day,
    required SharedPreferences prefs,
    required String tzName,
  }) async {
    try {
      await _init();
      final plans = planFor(
        entries: day.entries,
        preAdhan: settingsFrom(prefs, 'pre'),
        iqama: settingsFrom(prefs, 'iqa'),
      );
      // Clear the slots this feature owns, then place the new ones.
      for (var i = 0; i < day.entries.length; i++) {
        await _plugin.cancel(id: _base + i * 10);
        await _plugin.cancel(id: _base + i * 10 + 1);
      }
      final location = tz.getLocation(tzName);
      final now = DateTime.now();
      for (final p in plans) {
        if (!p.at.isAfter(now)) continue;
        await _plugin.zonedSchedule(
          id: p.id,
          title: p.title,
          body: p.body,
          scheduledDate: tz.TZDateTime.from(p.at, location),
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              _channelId,
              'تذكير الصلاة',
              channelDescription: 'تنبيه قبل الأذان وتنبيه الإقامة.',
              importance: Importance.high,
              priority: Priority.high,
              category: AndroidNotificationCategory.reminder,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (_) {
      // No notification platform (tests, desktop): the screen still works.
    }
  }
}
