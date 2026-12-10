import 'package:shared_preferences/shared_preferences.dart';

import 'muezzins.dart';

/// Which muezzin calls which prayer.
///
/// Each prayer owns its choice under its own key. Earlier builds kept one
/// global `muezzin` key and let every prayer fall back to it, so choosing a
/// voice for one prayer quietly changed the others; [migrate] copies that
/// single old choice into each prayer exactly once, and after that no prayer
/// reads another's value.
class AdhanSettings {
  AdhanSettings._();

  static const List<String> prayers = <String>[
    'الفجر',
    'الظهر',
    'العصر',
    'المغرب',
    'العشاء',
  ];

  /// Sunrise is not a prayer and has no muezzin: it carries a sound instead.
  static const String sunrise = 'الشروق';

  static String keyFor(String prayer) => 'adhan.$prayer';

  static bool _fits(String prayer, Muezzin m) =>
      prayer != 'الفجر' || m.fajr;

  /// The voice a fresh install starts each prayer on. The owner named seven
  /// voices as the defaults; five of them seed the five prayers and the other
  /// two lead the list. Fajr takes a recording made for the Fajr call, because
  /// a general adhan does not carry Fajr's extra lines.
  static const Map<String, String> seeded = <String, String>{
    'الفجر': 'fajr-makkah-hd',
    'الظهر': 'abdulbasit',
    'العصر': 'nasr-qatami',
    'المغرب': 'hamad-daghriri',
    'العشاء': 'ahmad-alnafees',
  };

  /// The first voice that is allowed for this prayer: Fajr only takes the
  /// recordings made for the Fajr call, which carry its extra lines, and a
  /// source under the floor is never chosen for the user.
  static String _fallbackId(String prayer, List<Muezzin> voices) {
    final seed = seeded[prayer];
    if (seed != null) {
      for (final m in voices) {
        if (m.id == seed && _fits(prayer, m) && !m.belowFloor) return m.id;
      }
    }
    for (final m in voices) {
      if (_fits(prayer, m) && !m.belowFloor) return m.id;
    }
    for (final m in voices) {
      if (_fits(prayer, m)) return m.id;
    }
    return voices.isEmpty ? '' : voices.first.id;
  }

  /// Seeds every prayer's own key once, from the single choice older builds
  /// stored. Safe to call on every launch: a prayer that already has its own
  /// key is left alone.
  static Future<void> migrate(
    SharedPreferences prefs,
    List<Muezzin> voices,
  ) async {
    if (voices.isEmpty) return;
    final legacyId = prefs.getString('muezzin');
    Muezzin? legacy;
    for (final m in voices) {
      if (m.id == legacyId) legacy = m;
    }
    for (final prayer in prayers) {
      if (prefs.containsKey(keyFor(prayer))) continue;
      final id = legacy != null && _fits(prayer, legacy)
          ? legacy.id
          : _fallbackId(prayer, voices);
      await prefs.setString(keyFor(prayer), id);
    }
  }

  /// This prayer's muezzin. Never another prayer's.
  static String voiceId(
    SharedPreferences prefs,
    String prayer,
    List<Muezzin> voices,
  ) {
    final own = prefs.getString(keyFor(prayer));
    if (own != null) {
      for (final m in voices) {
        if (m.id == own) {
          if (_fits(prayer, m)) return own;
          break;
        }
      }
    }
    return _fallbackId(prayer, voices);
  }

  static Future<void> setVoice(
    SharedPreferences prefs,
    String prayer,
    String id,
  ) =>
      prefs.setString(keyFor(prayer), id);

  /// Every prayer's choice at once, for the screens that show them together.
  static Map<String, String> all(
    SharedPreferences prefs,
    List<Muezzin> voices,
  ) =>
      <String, String>{
        for (final p in prayers) p: voiceId(prefs, p, voices),
      };
}
