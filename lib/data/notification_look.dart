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

  /// The notification small icon. Android paints it from its alpha channel
  /// only, so it is the flat mihrab silhouette, never the launcher icon: the
  /// launcher icon has a background of its own and lands as a white blob.
  static const String smallIcon = 'ic_stat_adhan';

  /// One app, one mark. Every notification this app posts draws the same
  /// circular أذِّن badge as its large icon; the square launcher art used to
  /// appear on some of them and the round badge on others, which read as two
  /// different apps in the shade.
  static const String largeIcon = 'ic_large_badge';

  /// The app's deep green, the same family as the dark screens.
  static const Color accent = Color(0xFF1B4D32);
  static const Color gold = Color(0xFFD9B66A);

  static const String nextChannelId = 'next_prayer_v2';
  static const String nextChannelName = 'الصلاة القادمة';
  static const String adhanChannelId = 'adhan_alarm_v2';
  static const String adhanChannelName = 'الأذان';
  static const String reminderChannelId = 'prayer_reminders';
  static const String reminderChannelName = 'تذكير الصلاة';

  static const AndroidNotificationChannel nextChannel =
      AndroidNotificationChannel(
        nextChannelId,
        nextChannelName,
        description: 'شريط دائم يعرض الصلاة القادمة والوقت المتبقي لها.',
        importance: Importance.low,
        playSound: false,
        showBadge: false,
      );

  /// Android fixes a channel's sound the first time that channel is created,
  /// so a channel cannot change voice afterwards. Each bundled voice therefore
  /// owns a channel of its own, named after it, and the sound inside it is that
  /// voice's own recording. [adhanChannel] stays as the channel for a voice
  /// that is not bundled, which sounds the recording shipped as `adhan`.
  static String adhanResourceFor(String voiceId) =>
      'adhan_${voiceId.replaceAll('-', '_')}';

  static String adhanChannelIdFor(String voiceId) =>
      'adhan_${voiceId.replaceAll('-', '_')}_v2';

  static AndroidNotificationChannel adhanChannelFor(String voiceId) =>
      AndroidNotificationChannel(
        adhanChannelIdFor(voiceId),
        adhanChannelName,
        description: 'صوت الأذان عند دخول وقت الصلاة.',
        importance: Importance.max,
        playSound: true,
        sound: RawResourceAndroidNotificationSound(adhanResourceFor(voiceId)),
        audioAttributesUsage: AudioAttributesUsage.alarm,
        enableVibration: true,
      );

  // The du'a after the adhan and the iqama call carry their own sound, so each
  // needs a channel of its own for the same reason the voices do.
  static const String duaChannelId = 'dua_after_adhan_v1';
  static const String duaChannelIdText = 'dua_after_adhan_text_v1';
  static const String iqamaChannelId = 'iqama_call_v1';

  static String sunriseResourceFor(String soundId) =>
      'sunrise_${soundId.replaceAll('-', '_')}';

  static AndroidNotificationChannel sunriseChannelFor(String soundId) =>
      AndroidNotificationChannel(
        'sunrise_${soundId.replaceAll('-', '_')}_v1',
        'الشروق',
        description: 'صوت طبيعي عند الشروق.',
        importance: Importance.max,
        playSound: true,
        sound: RawResourceAndroidNotificationSound(sunriseResourceFor(soundId)),
        audioAttributesUsage: AudioAttributesUsage.alarm,
        enableVibration: false,
      );

  static AndroidNotificationDetails sunrise({
    required String soundId,
    required String label,
  }) => AndroidNotificationDetails(
    'sunrise_${soundId.replaceAll('-', '_')}_v1',
    'الشروق',
    channelDescription: 'صوت طبيعي عند الشروق.',
    importance: Importance.max,
    priority: Priority.max,
    icon: smallIcon,
    color: accent,
    colorized: true,
    largeIcon: const DrawableResourceAndroidBitmap(largeIcon),
    category: AndroidNotificationCategory.alarm,
    autoCancel: true,
    playSound: true,
    sound: RawResourceAndroidNotificationSound(sunriseResourceFor(soundId)),
    audioAttributesUsage: AudioAttributesUsage.alarm,
    enableVibration: false,
    styleInformation: BigTextStyleInformation(
      'حان وقت الشروق.',
      contentTitle: label,
    ),
  );

  /// The du'a channel. A channel's sound is fixed when it is created, so a
  /// build with no du'a recording gets its own silent-channel name rather than
  /// a channel that claims a sound it does not have. That is the difference
  /// between a du'a that arrives silently and one that never pretends to speak.
  static AndroidNotificationChannel duaChannel({bool withSound = true}) =>
      AndroidNotificationChannel(
        withSound ? duaChannelId : duaChannelIdText,
        'الدعاء بعد الأذان',
        description: 'الدعاء بعد انتهاء الأذان.',
        importance: Importance.max,
        playSound: withSound,
        sound: withSound
            ? const RawResourceAndroidNotificationSound('dua')
            : null,
        audioAttributesUsage: withSound
            ? AudioAttributesUsage.alarm
            : AudioAttributesUsage.notification,
        enableVibration: false,
      );

  static String iqamaResourceFor(String voiceId) =>
      'iqama_${voiceId.replaceAll('-', '_')}';

  static AndroidNotificationChannel iqamaChannelFor(
    String voiceId, {
    bool withSound = true,
  }) => AndroidNotificationChannel(
    '${iqamaChannelId}_${voiceId.replaceAll('-', '_')}${withSound ? '' : '_text'}',
    'الإقامة',
    description: 'نداء الإقامة في وقتها.',
    importance: Importance.max,
    playSound: withSound,
    sound: withSound
        ? RawResourceAndroidNotificationSound(iqamaResourceFor(voiceId))
        : null,
    audioAttributesUsage: withSound
        ? AudioAttributesUsage.alarm
        : AudioAttributesUsage.notification,
    enableVibration: withSound,
  );

  static AndroidNotificationDetails dua({
    required String prayerAr,
    bool withSound = true,
  }) => AndroidNotificationDetails(
    withSound ? duaChannelId : duaChannelIdText,
    'الدعاء بعد الأذان',
    channelDescription: 'الدعاء بعد انتهاء الأذان.',
    importance: Importance.max,
    priority: Priority.max,
    icon: smallIcon,
    color: accent,
    colorized: true,
    largeIcon: const DrawableResourceAndroidBitmap(largeIcon),
    category: withSound
        ? AndroidNotificationCategory.alarm
        : AndroidNotificationCategory.reminder,
    autoCancel: true,
    playSound: withSound,
    sound: withSound ? const RawResourceAndroidNotificationSound('dua') : null,
    audioAttributesUsage: withSound
        ? AudioAttributesUsage.alarm
        : AudioAttributesUsage.notification,
    enableVibration: false,
    styleInformation: BigTextStyleInformation(
      'الدعاء بعد أذان $prayerAr.',
      contentTitle: 'دعاء بعد الأذان',
    ),
  );

  static AndroidNotificationDetails iqama({
    required String prayerAr,
    required String voiceId,
    bool withSound = true,
  }) => AndroidNotificationDetails(
    '${iqamaChannelId}_${voiceId.replaceAll('-', '_')}${withSound ? '' : '_text'}',
    'الإقامة',
    channelDescription: 'نداء الإقامة في وقتها.',
    importance: Importance.max,
    priority: Priority.max,
    icon: smallIcon,
    color: accent,
    colorized: true,
    largeIcon: const DrawableResourceAndroidBitmap(largeIcon),
    category: withSound
        ? AndroidNotificationCategory.alarm
        : AndroidNotificationCategory.reminder,
    fullScreenIntent: withSound,
    autoCancel: true,
    playSound: withSound,
    sound: withSound
        ? RawResourceAndroidNotificationSound(iqamaResourceFor(voiceId))
        : null,
    audioAttributesUsage: AudioAttributesUsage.alarm,
    enableVibration: true,
    styleInformation: BigTextStyleInformation(
      'أقيمت صلاة $prayerAr.',
      contentTitle: 'الإقامة · $prayerAr',
    ),
  );

  static const AndroidNotificationChannel adhanChannel =
      AndroidNotificationChannel(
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
      icon: smallIcon,
      color: accent,
      colorized: true,
      // The circular badge: the app's mark in a green disc, drawn the way the
      // reference notification draws it, instead of the square launcher art.
      largeIcon: const DrawableResourceAndroidBitmap('ic_large_badge'),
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
  static AndroidNotificationDetails adhan({
    required String prayerAr,
    String? voiceId,
    int? notificationId,
  }) {
    final bundled = voiceId != null && voiceId.isNotEmpty;
    return AndroidNotificationDetails(
      bundled ? adhanChannelIdFor(voiceId) : adhanChannelId,
      adhanChannelName,
      channelDescription: 'صوت الأذان عند دخول وقت الصلاة.',
      importance: Importance.max,
      priority: Priority.max,
      icon: smallIcon,
      color: accent,
      colorized: true,
      largeIcon: const DrawableResourceAndroidBitmap(largeIcon),
      category: AndroidNotificationCategory.alarm,
      fullScreenIntent: true,
      autoCancel: true,
      playSound: true,
      sound: RawResourceAndroidNotificationSound(
        bundled ? adhanResourceFor(voiceId) : 'adhan',
      ),
      audioAttributesUsage: AudioAttributesUsage.alarm,
      enableVibration: true,
      styleInformation: BigTextStyleInformation(
        'حان وقت $prayerAr.',
        contentTitle: 'أذان $prayerAr',
      ),
    );
  }
}
