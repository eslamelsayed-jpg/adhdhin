import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart' show Color;

/// How the app's notifications look, in one place.
///
/// He asked for the next-prayer line to read as part of the app rather than as
/// a system default: the app's icon as the large icon, a deep green card, the
/// prayer named, its time, and a countdown the system itself draws. The colour
/// is fixed, not taken from the theme, so it looks the same in dark and light.
class NotificationLook {
  NotificationLook._();

  /// The app's deep green, the same family as the dark screens.
  static const Color accent = Color(0xFF1B4D32);
  static const Color gold = Color(0xFFD9B66A);

  static const String nextChannelId = 'next_prayer_v2';
  static const String nextChannelName = 'الصلاة القادمة';
  static const String adhanChannelId = 'adhan_alarm_v2';
  static const String adhanChannelName = 'الأذان';
  static const String reminderChannelId = 'prayer_reminders';
  static const String reminderChannelName = 'تذكير الصلاة';

  static const AndroidNotificationChannel nextChannel = AndroidNotificationChannel(
    nextChannelId,
    nextChannelName,
    description: 'شريط دائم يعرض الصلاة القادمة والوقت المتبقي لها.',
    importance: Importance.low,
    playSound: false,
    showBadge: false,
  );

  static const AndroidNotificationChannel adhanChannel = AndroidNotificationChannel(
    adhanChannelId,
    adhanChannelName,
    description: 'صوت الأذان عند دخول وقت الصلاة.',
    importance: Importance.max,
    playSound: true,
    sound: RawResourceAndroidNotificationSound('adhan'),
    audioAttributesUsage: AudioAttributesUsage.alarm,
    enableVibration: true,
  );

  /// The shade line: the prayer that is coming, its time, and the system's own
  /// countdown to it. The countdown is rendered by Android from [at], so it
  /// keeps ticking with the app closed and it is replaced at each prayer time
  /// rather than being allowed to run negative.
  static AndroidNotificationDetails nextPrayer({
    required String prayerAr,
    required String timeLabel,
    required DateTime at,
  }) {
    return AndroidNotificationDetails(
      nextChannelId,
      nextChannelName,
      channelDescription: 'شريط دائم يعرض الصلاة القادمة والوقت المتبقي لها.',
      importance: Importance.low,
      priority: Priority.low,
      color: accent,
      colorized: true,
      largeIcon: const DrawableResourceAndroidBitmap('ic_notification'),
      ongoing: true,
      autoCancel: false,
      onlyAlertOnce: true,
      showWhen: true,
      when: at.millisecondsSinceEpoch,
      usesChronometer: true,
      chronometerCountDown: true,
      playSound: false,
      enableVibration: false,
      category: AndroidNotificationCategory.service,
      styleInformation: BigTextStyleInformation(
        timeLabel,
        contentTitle: 'الصلاة القادمة · $prayerAr',
        summaryText: 'الوقت المتبقي',
      ),
      subText: timeLabel,
    );
  }

  /// The adhan itself, at the prayer's minute, over the lock screen.
  static AndroidNotificationDetails adhan({required String prayerAr}) {
    return AndroidNotificationDetails(
      adhanChannelId,
      adhanChannelName,
      channelDescription: 'صوت الأذان عند دخول وقت الصلاة.',
      importance: Importance.max,
      priority: Priority.max,
      color: accent,
      colorized: true,
      largeIcon: const DrawableResourceAndroidBitmap('ic_notification'),
      category: AndroidNotificationCategory.alarm,
      fullScreenIntent: true,
      autoCancel: true,
      playSound: true,
      sound: const RawResourceAndroidNotificationSound('adhan'),
      audioAttributesUsage: AudioAttributesUsage.alarm,
      enableVibration: true,
      styleInformation: BigTextStyleInformation(
        'حان وقت $prayerAr.',
        contentTitle: 'أذان $prayerAr',
      ),
    );
  }
}
