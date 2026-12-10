import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import 'adhan_settings.dart';
import 'after_adhan.dart';
import 'muezzins.dart';
import 'adhan_arrival.dart';
import 'notification_look.dart';
import 'places.dart';
import 'prayer_card.dart';
import 'prayer_engine.dart';

/// One reminder the phone should raise, worked out before anything is
/// scheduled so the arithmetic can be tested without a platform plugin.
class AlarmPlan {
  const AlarmPlan({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    this.kind = AlarmKind.reminder,
    this.voiceId,
  });

  final int id;
  final DateTime at;
  final String title;
  final String body;

  /// Which sound the alert carries: a plain reminder, or the iqama call.
  final AlarmKind kind;

  /// The iqama voice, when [kind] is [AlarmKind.iqama].
  final String? voiceId;

  @override
  String toString() => '$id @ $at: $title';
}

/// What an alert sounds like. The iqama is a call of its own, not a reminder.
enum AlarmKind { reminder, iqama, sunrise }

/// One prayer time and what has to happen at it: the adhan, and the shade
/// line that names the prayer after it.
class PrayerMoment {
  const PrayerMoment({
    required this.id,
    required this.at,
    required this.prayer,
    required this.adhan,
    required this.nextPrayer,
    required this.nextAt,
    this.voiceId,
  });

  final int id;
  final DateTime at;
  final String prayer;

  /// False for sunrise, which has no adhan, and for a prayer the user turned
  /// the call off for.
  final bool adhan;
  final String nextPrayer;
  final DateTime nextAt;

  /// The voice chosen for this prayer, when that voice is bundled: the sound
  /// the alarm plays is this prayer's own muezzin, not one shared recording.
  /// Null for a prayer with no call, and for a voice that is still online,
  /// which has no file inside the APK to sound.
  final String? voiceId;

  @override
  String toString() => '$prayer @ $at -> $nextPrayer${adhan ? ' +adhan' : ''}';
}

/// Whether a reminder is on for one prayer, and how many minutes from the
/// adhan it sits.
class Reminder {
  const Reminder({required this.on, required this.minutes});

  final bool on;
  final int minutes;

  static const Reminder off = Reminder(on: false, minutes: 0);
}

/// Everything the phone has to do at a prayer time: the pre-adhan reminder,
/// the iqama reminder, the adhan itself, and the rollover of the shade line.
///
/// A reminder is scheduled from the times already computed for the day, so it
/// can never fire at a minute the screen is not showing. Ids are stable per
/// prayer and kind, so re-planning replaces rather than piles up.
class PrayerAlarms {
  PrayerAlarms._();

  static final PrayerAlarms instance = PrayerAlarms._();

  static const int _base = 2000;

  /// A channel id that carries a sound. It is versioned because Android fixes
  /// a channel's sound when the channel is created: an install that already
  /// has the old silent channel keeps it, and only a new id gets the adhan.
  static const String _reminderChannelId = NotificationLook.reminderChannelId;
  static const int _nextId = 1001;

  /// Set once the ids the shade card has ever used have been swept of cards
  /// left behind by an older build.
  static const String _sweptKey = 'shade.swept.v1';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  /// Which bundled iqama recording belongs to a prayer. The files the owner
  /// sent are per prayer, so the id is the prayer's, not one shared id.
  static String? iqamaVoiceFor(String prayerAr) {
    const byPrayer = <String, String>{
      'الفجر': 'iqama-fajr',
      'الظهر': 'iqama-dhuhr',
      'العصر': 'iqama-asr',
      'المغرب': 'iqama-maghrib',
      'العشاء': 'iqama-isha',
    };
    return byPrayer[prayerAr];
  }

  /// The pure part: the pre-adhan and iqama reminders.
  ///
  /// Sunrise is not a prayer, so it gets no iqama; it does get a pre-adhan
  /// warning when the Fajr reminder is on, because that is the moment Fajr's
  /// window closes.
  static List<AlarmPlan> planFor({
    required List<PrayerEntry> entries,
    required Map<String, Reminder> preAdhan,
    required Map<String, Reminder> iqama,
    String iqamaVoiceId = 'iqama-makkah',
    bool iqamaEnabled = true,
    bool sunriseOn = false,
    int sunriseOffsetMinutes = 0,
    String sunriseSoundId = 'sunrise-birds',
  }) {
    final plans = <AlarmPlan>[];
    for (var i = 0; i < entries.length; i++) {
      final e = entries[i];
      final pre = preAdhan[e.nameAr] ?? Reminder.off;
      if (pre.on && pre.minutes > 0) {
        plans.add(
          AlarmPlan(
            id: _base + i * 10,
            at: e.at.subtract(Duration(minutes: pre.minutes)),
            title: 'اقترب وقت ${e.nameAr}',
            body: 'بعد ${pre.minutes} دقيقة يدخل وقت ${e.nameAr}.',
          ),
        );
      }
      // Sunrise is not a prayer: it gets its own sound at its own moment,
      // shifted by whatever offset he set, and nothing else.
      if (e.nameAr == 'الشروق' && sunriseOn) {
        plans.add(
          AlarmPlan(
            id: _base + i * 10 + 2,
            at: e.at.add(Duration(minutes: sunriseOffsetMinutes)),
            title: 'الشروق',
            body: 'صوت الشروق.',
            kind: AlarmKind.sunrise,
            voiceId: sunriseSoundId,
          ),
        );
      }
      final iqa = iqama[e.nameAr] ?? Reminder.off;
      if (iqamaEnabled && iqa.on && iqa.minutes > 0 && i != 1) {
        plans.add(
          AlarmPlan(
            id: _base + i * 10 + 1,
            at: e.at.add(Duration(minutes: iqa.minutes)),
            title: 'الإقامة · ${e.nameAr}',
            body: 'أقيمت صلاة ${e.nameAr}.',
            kind: AlarmKind.iqama,
            // Each prayer has its own iqama recording, so the voice is the
            // prayer's own and not one file shared by all five.
            voiceId: iqamaVoiceFor(e.nameAr) ?? iqamaVoiceId,
          ),
        );
      }
    }
    return plans;
  }

  /// The other pure part: what has to exist at every prayer time.
  ///
  /// The adhan is skipped for sunrise and for a prayer the user silenced. The
  /// rollover is placed at the same minute as the adhan, so the shade line
  /// names the following prayer the moment this one begins, with no timer
  /// left to be killed.
  static List<PrayerMoment> momentsFor({
    required List<PrayerEntry> entries,
    required DateTime nextFajr,
    required Set<String> adhanOn,
    Map<String, String> voiceByPrayer = const <String, String>{},
  }) {
    final out = <PrayerMoment>[];
    for (var i = 0; i < entries.length; i++) {
      final e = entries[i];
      final next = i + 1 < entries.length ? entries[i + 1] : null;
      out.add(
        PrayerMoment(
          id: _base + 500 + i,
          at: e.at,
          prayer: e.nameAr,
          adhan: e.nameAr != 'الشروق' && adhanOn.contains(e.nameAr),
          nextPrayer: next?.nameAr ?? 'الفجر',
          nextAt: next?.at ?? nextFajr,
          voiceId: voiceByPrayer[e.nameAr],
        ),
      );
    }
    return out;
  }

  static Map<String, Reminder> settingsFrom(
    SharedPreferences prefs,
    String kind,
  ) {
    final out = <String, Reminder>{};
    for (final name in const [
      'الفجر',
      'الشروق',
      'الظهر',
      'العصر',
      'المغرب',
      'العشاء',
    ]) {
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
        android: AndroidInitializationSettings('@drawable/ic_stat_adhan'),
      ),
      // A tap on the adhan while the app is open, and a tap that starts it from
      // cold, both have to reach the same screen.
      onDidReceiveNotificationResponse: (response) {
        AdhanArrival.raise(AdhanCall.decode(response.payload));
      },
      onDidReceiveBackgroundNotificationResponse: adhanTappedInBackground,
    );
    // Opened by the adhan's full-screen intent: the activity is up but the
    // screen the owner sees would otherwise be the home screen.
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true) {
      AdhanArrival.raise(AdhanCall.decode(launch?.notificationResponse?.payload));
    }
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _reminderChannelId,
        'تذكير الصلاة',
        description: 'تنبيه قبل الأذان وتنبيه الإقامة.',
        importance: Importance.high,
      ),
    );
    await android?.createNotificationChannel(NotificationLook.nextChannel);
    // The adhan channel carries the sound itself, at alarm volume, so it is
    // heard with the screen off and the phone locked.
    await android?.createNotificationChannel(NotificationLook.adhanChannel);
    // Both variants exist up front: with the recording when the build has one,
    // and the text-only one when it does not, so the du'a never arrives on a
    // channel that promises a sound the package cannot play.
    await android?.createNotificationChannel(NotificationLook.duaChannel());
    await android?.createNotificationChannel(
      NotificationLook.duaChannel(withSound: false),
    );
    await android?.createNotificationChannel(
      NotificationLook.iqamaChannelFor('iqama-makkah', withSound: false),
    );
    // One channel per bundled voice: Android keeps the sound a channel was
    // created with, so the only way a prayer can sound its own muezzin is a
    // channel of its own for each voice.
    try {
      final voices = await MuezzinIndex.load();
      for (final m in voices) {
        if (!m.bundled) continue;
        await android?.createNotificationChannel(
          NotificationLook.adhanChannelFor(m.id),
        );
      }
    } catch (_) {
      // No voice index (tests): the shared channel still exists.
    }
    await android?.requestNotificationsPermission();
    // Without this the system may slide an alarm by minutes or drop it, which
    // is what "the adhan did not sound" looks like from the outside.
    await android?.requestExactAlarmsPermission();
    _ready = true;
  }

  /// Replaces every reminder with the plan for [day]. Failures are swallowed:
  /// a missing notification platform must not take the screen down.
  /// How many days ahead the plan is armed for.
  ///
  /// A prayer app that only arms today's alarms is silent the moment the phone
  /// restarts, the app is updated, or a day passes without the app being
  /// opened - and every one of those is normal use. A week of alarms survives
  /// all three, and the app re-arms the week whenever it is opened.
  static const int horizonDays = 7;

  Future<void> schedule({
    required PrayerDay day,
    required SharedPreferences prefs,
    required String tzName,
    DateTime? nextFajr,
    Place? place,
  }) async {
    try {
      await _init();
      final plans = planFor(
        entries: day.entries,
        preAdhan: settingsFrom(prefs, 'pre'),
        iqama: settingsFrom(prefs, 'iqa'),
        iqamaVoiceId: AfterAdhan.iqamaVoiceId(prefs),
        iqamaEnabled: AfterAdhan.iqamaOn(prefs),
        sunriseOn: prefs.getBool('sunrise.on') ?? false,
        sunriseOffsetMinutes: prefs.getInt('sunrise.offset') ?? 0,
        sunriseSoundId: prefs.getString('sunrise.sound') ?? 'sunrise-birds',
      );
      final location = tz.getLocation(tzName);
      final now = DateTime.now();
      // Today's plan, then the rest of the horizon. The ids of the later days
      // sit in their own thousands so a day can be cleared without touching
      // another, and the same pure planFor decides every one of them.
      final days = <List<AlarmPlan>>[plans];
      if (place != null) {
        for (var d = 1; d < horizonDays; d++) {
          final next = PrayerEngine.forPlace(
            place,
            onDate: day.day.add(Duration(days: d)),
          );
          days.add(
            planFor(
              entries: next.entries,
              preAdhan: settingsFrom(prefs, 'pre'),
              iqama: settingsFrom(prefs, 'iqa'),
              iqamaVoiceId: AfterAdhan.iqamaVoiceId(prefs),
              iqamaEnabled: AfterAdhan.iqamaOn(prefs),
              sunriseOn: prefs.getBool('sunrise.on') ?? false,
              sunriseOffsetMinutes: prefs.getInt('sunrise.offset') ?? 0,
              sunriseSoundId:
                  prefs.getString('sunrise.sound') ?? 'sunrise-birds',
            ),
          );
        }
      }

      // Clear the slots this feature owns, then place the new ones.
      for (var i = 0; i < day.entries.length; i++) {
        await _plugin.cancel(id: _base + i * 10);
        await _plugin.cancel(id: _base + i * 10 + 1);
        await _plugin.cancel(id: _base + i * 10 + 2);
      }
      for (var d = 0; d < days.length; d++) {
        for (var i = 0; i < day.entries.length; i++) {
          final shift = d * 1000;
          await _plugin.cancel(id: _base + shift + i * 10);
          await _plugin.cancel(id: _base + shift + i * 10 + 1);
          await _plugin.cancel(id: _base + shift + i * 10 + 2);
        }
      }
      for (var d = 0; d < days.length; d++) {
        final shift = d * 1000;
        for (final p in days[d]) {
          if (!p.at.isAfter(now)) continue;
          // The iqama alert exists to sound the iqama. With no recording in the
          // package it would arrive silent, so it is not placed at all rather
          // than posted as an empty card.
          if (p.kind == AlarmKind.iqama &&
              !await _hasAudio('iqama-${p.voiceId ?? 'iqama-makkah'}')) {
            continue;
          }
          await _plugin.zonedSchedule(
            id: p.id + shift,
            title: p.title,
            body: p.body,
            scheduledDate: tz.TZDateTime.from(p.at, location),
            notificationDetails: p.kind == AlarmKind.sunrise
                ? NotificationDetails(
                    android: NotificationLook.sunrise(
                      soundId: p.voiceId ?? 'sunrise-birds',
                      label: 'الشروق',
                    ),
                  )
                : p.kind == AlarmKind.iqama
                ? NotificationDetails(
                    android: NotificationLook.iqama(
                      prayerAr: p.title.replaceAll('الإقامة · ', ''),
                      voiceId: p.voiceId ?? 'iqama-makkah',
                      withSound: await _hasAudio(
                        'iqama-${p.voiceId ?? 'iqama-makkah'}',
                      ),
                    ),
                  )
                : const NotificationDetails(
                    android: AndroidNotificationDetails(
                      _reminderChannelId,
                      'تذكير الصلاة',
                      channelDescription: 'تنبيه قبل الأذان وتنبيه الإقامة.',
                      importance: Importance.high,
                      priority: Priority.high,
                      category: AndroidNotificationCategory.reminder,
                    ),
                  ),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          );
        }

        await clearFailure(prefs);
        await _schedulePrayerMoments(
          day: d == 0
              ? day
              : PrayerEngine.forPlace(
                  place!,
                  onDate: day.day.add(Duration(days: d)),
                ),
          prefs: prefs,
          location: location,
          now: now,
          nextFajr: d == 0 ? nextFajr : null,
          idShift: shift,
        );
      }
    } catch (e) {
      // A missing notification platform (tests, desktop) must not take the
      // screen down - but a failure to arm the adhan must never be invisible
      // again: that is how a missed Asr reached the owner with no trace. The
      // reason is kept where the settings screen can show it.
      await prefs.setString(lastErrorKey, e.toString());
      await prefs.setInt(lastErrorAtKey, DateTime.now().millisecondsSinceEpoch);
    }
  }

  /// Where the last failure to arm the alarms is kept, and when it happened.
  static const String lastErrorKey = 'alarms.lastError';
  static const String lastErrorAtKey = 'alarms.lastErrorAt';

  /// True when the last attempt to arm the alarms failed: the adhan will not
  /// sound, and the settings screen has to say so.
  static bool failedToArm(SharedPreferences prefs) =>
      (prefs.getString(lastErrorKey) ?? '').isNotEmpty;

  /// Clears the record after a successful arming.
  static Future<void> clearFailure(SharedPreferences prefs) async {
    await prefs.remove(lastErrorKey);
    await prefs.remove(lastErrorAtKey);
  }

  /// The adhan and the rollover, both placed at the prayer's own minute.
  Future<void> _schedulePrayerMoments({
    required PrayerDay day,
    required SharedPreferences prefs,
    required tz.Location location,
    required DateTime now,
    DateTime? nextFajr,
    int idShift = 0,
  }) async {
    final tomorrow =
        nextFajr ?? day.entries.first.at.add(const Duration(days: 1));
    final on = <String>{
      for (final e in day.entries)
        if (prefs.getBool('adhan.${e.nameAr}.on') ?? true) e.nameAr,
    };
    final moments = momentsFor(
      entries: day.entries,
      nextFajr: tomorrow,
      adhanOn: on,
      voiceByPrayer: await _bundledVoicesFor(day.entries, prefs),
    );
    final duaOn = AfterAdhan.duaOn(prefs);
    final gap = AfterAdhan.duaGapSeconds(prefs);
    // Is the du'a recording actually inside this package? The build measures
    // every bundled file into durations.json, so its absence there is the same
    // fact as its absence from res/raw.
    final duaAudio = await _hasAudio('dua-sharawi');
    for (var i = 0; i < moments.length; i++) {
      final m = moments[i];
      await _plugin.cancel(id: m.id + idShift);
      await _plugin.cancel(id: _base + 700 + i + idShift);
      if (!m.at.isAfter(now)) continue;
      final when = tz.TZDateTime.from(m.at, location);
      if (m.adhan) {
        await _plugin.zonedSchedule(
          id: m.id + idShift,
          title: 'أذان ${m.prayer}',
          body: 'حان وقت ${m.prayer}.',
          scheduledDate: when,
          notificationDetails: NotificationDetails(
            android: NotificationLook.adhan(
              prayerAr: m.prayer,
              voiceId: m.voiceId,
              notificationId: m.id + idShift,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          // The payload is how the screen knows it was opened for an adhan,
          // which prayer, and which notification to cancel when he stops it.
          payload: AdhanCall.encode(
            notificationId: m.id + idShift,
            prayerAr: m.prayer,
          ),
        );
      }
      // The du'a, when he wants it: it starts only after the adhan has ended,
      // plus the quiet gap he chose. The adhan's own length comes from the file
      // that will actually play, so the two can never overlap.
      // No recording inside the package means no du'a alert at all: a card that
      // arrives silent is exactly what he does not want. The du'a itself stays
      // a feature of the app; only its alert waits for a file.
      if (duaOn && m.adhan && duaAudio) {
        final seconds = await _adhanSeconds(m.voiceId);
        final at = AfterAdhan.duaAt(
          adhanStart: m.at,
          adhanLength: Duration(seconds: seconds),
          gapSeconds: gap,
        );
        if (at.isAfter(now)) {
          await _plugin.zonedSchedule(
            id: _base + 700 + i,
            title: 'دعاء بعد الأذان',
            body: 'الدعاء بعد أذان ${m.prayer}.',
            scheduledDate: tz.TZDateTime.from(at, location),
            notificationDetails: NotificationDetails(
              android: NotificationLook.dua(
                prayerAr: m.prayer,
                withSound: duaAudio,
              ),
            ),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          );
        }
      }
    }
    // The shade card is Android's own layout now (NotificationLook.nextPrayer
    // cannot draw a green card), so it is posted by the Android side from a
    // queue of coming prayers, and Android moves it at each prayer time. The
    // old template line is cancelled so the two can never both be up.
    await _plugin.cancel(id: _nextId);
    // And the leftover: an install that ran a build where the Dart side also
    // posted the next-prayer line can still have that one sitting in the shade,
    // because a notification outlives the update that stopped posting it. One
    // sweep of the ids the shade card has ever used, once per install.
    if (!(prefs.getBool(_sweptKey) ?? false)) {
      for (var id = _nextId - 2; id <= _nextId + 2; id++) {
        await _plugin.cancel(id: id);
      }
      await prefs.setBool(_sweptKey, true);
    }
    // A week of coming prayers, not a day. The card has to appear on its own
    // while he is outside the app, and after a reboot, without the app being
    // opened to write tomorrow's queue: a one-day horizon ran dry the second
    // day he did not open it, and the card would simply stop moving.
    final queue = <PrayerCardEntry>[];
    for (var d = 0; d < 7; d++) {
      final PrayerDay pd;
      try {
        pd = PrayerEngine.forPlace(
          day.place,
          onDate: now.add(Duration(days: d)),
        );
      } catch (_) {
        continue;
      }
      for (final e in pd.entries) {
        if (e.nameAr == 'الشروق') continue;
        if (!e.at.isAfter(now)) continue;
        queue.add(
          PrayerCardEntry(
            prayer: e.nameAr,
            timeLabel: _clock(e.at, location),
            muezzin: '',
            at: e.at,
          ),
        );
      }
    }
    queue.sort((a, b) => a.at.compareTo(b.at));
    // The old shape of the queue (today plus tomorrow's Fajr) is what a build
    // before this one wrote; if the week could not be computed, fall back to it
    // rather than post nothing.
    if (queue.isEmpty) {
      for (final m in moments) {
        if (m.prayer == 'الشروق' || !m.at.isAfter(now)) continue;
        queue.add(
          PrayerCardEntry(
            prayer: m.prayer,
            timeLabel: _clock(m.at, location),
            muezzin: MuezzinIndex.byId(m.voiceId)?.nameAr ?? '',
            at: m.at,
          ),
        );
      }
    }
    await PrayerCard.sync(queue);
  }

  /// How long the recording that will play actually runs, in seconds, so the
  /// du'a can start after it rather than on top of it. The build measures every
  /// bundled file; a voice with no measurement falls back to three minutes.
  static Map<String, int> _seconds = const <String, int>{};

  static Future<int> _adhanSeconds(String? voiceId) async {
    if (_seconds.isEmpty) {
      try {
        final raw = await rootBundle.loadString('assets/data/durations.json');
        _seconds = (jsonDecode(raw) as Map).map(
          (k, v) => MapEntry<String, int>('$k', (v as num).round()),
        );
      } catch (_) {
        // No table in this build: the fallback below stands.
      }
    }
    return _seconds[voiceId ?? ''] ?? 180;
  }

  /// Whether this build carries that recording at all. A missing du'a or iqama
  /// file must not become a silent alarm: the caller asks first.
  static Future<bool> _hasAudio(String id) async {
    await _adhanSeconds(null);
    return _seconds.containsKey(id);
  }

  /// Each prayer's own muezzin, kept only when that voice ships inside the
  /// APK. An online voice has no raw resource to sound, so it falls back to the
  /// shipped recording rather than to silence.
  static Future<Map<String, String>> _bundledVoicesFor(
    List<PrayerEntry> entries,
    SharedPreferences prefs,
  ) async {
    final out = <String, String>{};
    try {
      final voices = await MuezzinIndex.load();
      for (final e in entries) {
        final id = AdhanSettings.voiceId(prefs, e.nameAr, voices);
        final m = MuezzinIndex.byId(id);
        if (m != null && m.bundled) out[e.nameAr] = m.id;
      }
    } catch (_) {
      // No index: every prayer uses the shared recording.
    }
    return out;
  }

  static String _clock(DateTime at, tz.Location location) {
    final t = tz.TZDateTime.from(at, location);
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}
