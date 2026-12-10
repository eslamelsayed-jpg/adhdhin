import 'package:shared_preferences/shared_preferences.dart';

/// What happens after the adhan: the du'a, and the iqama.
///
/// Both are the user's choice and both are off unless he turns them on, except
/// the du'a, which he asked to be on by default. The one number that needs care
/// is the du'a's gap: it is counted from the end of the adhan, not from its
/// start, so the setting means what he would expect it to mean — "twenty
/// seconds of quiet after the call finishes".
class AfterAdhan {
  AfterAdhan._();

  static const String duaOnKey = 'dua.on';
  static const String duaGapKey = 'dua.gap';
  static const String duaVoiceKey = 'dua.voice';
  static const String iqamaOnKey = 'iqama.on';
  static const String iqamaVoiceKey = 'iqama.voice';

  /// The gaps Egyptian mosques actually keep, in minutes after the adhan:
  /// Fajr is the longest because people are getting up and praying at home,
  /// then Dhuhr and Asr, Maghrib is the shortest because it is prayed soon
  /// after the call, and Isha sits between.
  static const Map<String, int> defaultIqamaMinutes = <String, int>{
    'الفجر': 25,
    'الظهر': 15,
    'العصر': 15,
    'المغرب': 5,
    'العشاء': 15,
  };

  /// The du'a is on by default: he corrected an earlier build that had it off.
  static bool duaOn(SharedPreferences p) => p.getBool(duaOnKey) ?? true;

  /// Seconds of quiet between the end of the adhan and the du'a.
  static int duaGapSeconds(SharedPreferences p) => p.getInt(duaGapKey) ?? 20;

  static String duaVoiceId(SharedPreferences p) =>
      p.getString(duaVoiceKey) ?? 'dua-sharawi';

  static bool iqamaOn(SharedPreferences p) => p.getBool(iqamaOnKey) ?? false;

  /// The fallback when a prayer has no recording of its own; each prayer's own
  /// id is resolved by PrayerAlarms.iqamaVoiceFor.
  static String iqamaVoiceId(SharedPreferences p) =>
      p.getString(iqamaVoiceKey) ?? 'iqama-makkah';

  /// The per-prayer gap, stored under the same key the alarm planner reads.
  static int iqamaMinutes(SharedPreferences p, String prayer) =>
      p.getInt('iqa.$prayer.min') ?? defaultIqamaMinutes[prayer] ?? 15;

  static Future<void> setIqamaMinutes(
    SharedPreferences p,
    String prayer,
    int minutes,
  ) async {
    await p.setInt('iqa.$prayer.min', minutes);
    // A gap the user has set is a gap he wants: the per-prayer reminder flag
    // follows the switch, and the minutes are his.
    await p.setBool('iqa.$prayer', p.getBool(iqamaOnKey) ?? false);
  }

  static Future<void> setIqamaOn(SharedPreferences p, bool on) async {
    await p.setBool(iqamaOnKey, on);
    for (final prayer in defaultIqamaMinutes.keys) {
      await p.setBool('iqa.$prayer', on);
    }
  }

  static Future<void> setDuaOn(SharedPreferences p, bool on) =>
      p.setBool(duaOnKey, on);

  static Future<void> setDuaGap(SharedPreferences p, int seconds) =>
      p.setInt(duaGapKey, seconds);

  /// When the du'a starts, given when the adhan started and how long it runs.
  ///
  /// The gap is measured from the end of the adhan. If the adhan was stopped
  /// early, [adhanLength] is what actually played, so the du'a still waits the
  /// same quiet gap after the voice stopped rather than starting on top of it.
  static DateTime duaAt({
    required DateTime adhanStart,
    required Duration adhanLength,
    required int gapSeconds,
  }) =>
      adhanStart.add(adhanLength).add(Duration(seconds: gapSeconds));

  /// When the iqama is called for a prayer.
  static DateTime iqamaAt({
    required DateTime adhanStart,
    required int minutes,
  }) =>
      adhanStart.add(Duration(minutes: minutes));
}
