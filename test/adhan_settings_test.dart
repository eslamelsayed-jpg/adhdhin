// The bug he reported: changing one prayer's muezzin changed the rest.
// These tests hold the rule that makes that impossible.
import 'package:adhdhin/data/adhan_settings.dart';
import 'package:adhdhin/data/muezzins.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _voices = <Muezzin>[
  Muezzin(id: 'fajr-a', nameAr: 'أبو حازم', fajr: true),
  Muezzin(id: 'fajr-b', nameAr: 'أذان الفجر — مكة', fajr: true),
  Muezzin(id: 'any-a', nameAr: 'الحرم المكي'),
  Muezzin(id: 'any-b', nameAr: 'ناصر القطامي'),
];

Future<SharedPreferences> _prefs([Map<String, Object> seed = const {}]) async {
  SharedPreferences.setMockInitialValues(seed);
  return SharedPreferences.getInstance();
}

void main() {
  test('each prayer starts with its own key, copied from the old single choice',
      () async {
    final prefs = await _prefs(<String, Object>{'muezzin': 'any-a'});
    await AdhanSettings.migrate(prefs, _voices);

    for (final p in AdhanSettings.prayers) {
      expect(prefs.getString(AdhanSettings.keyFor(p)), isNotNull, reason: p);
    }
    expect(prefs.getString('adhan.العصر'), 'any-a');
    // Fajr never takes a voice that was not recorded for the Fajr call.
    expect(prefs.getString('adhan.الفجر'), 'fajr-a');
  });

  test('changing one prayer leaves every other prayer exactly as it was',
      () async {
    final prefs = await _prefs(<String, Object>{'muezzin': 'any-a'});
    await AdhanSettings.migrate(prefs, _voices);
    final before = AdhanSettings.all(prefs, _voices);

    await AdhanSettings.setVoice(prefs, 'العصر', 'any-b');

    final after = AdhanSettings.all(prefs, _voices);
    expect(after['العصر'], 'any-b');
    for (final p in AdhanSettings.prayers) {
      if (p == 'العصر') continue;
      expect(after[p], before[p], reason: '$p changed when العصر did');
    }
  });

  test('a voice picked for Fajr never leaks into the other prayers', () async {
    final prefs = await _prefs(<String, Object>{'muezzin': 'any-b'});
    await AdhanSettings.migrate(prefs, _voices);
    await AdhanSettings.setVoice(prefs, 'الفجر', 'fajr-b');

    expect(AdhanSettings.voiceId(prefs, 'الفجر', _voices), 'fajr-b');
    expect(AdhanSettings.voiceId(prefs, 'الظهر', _voices), 'any-b');
    expect(AdhanSettings.voiceId(prefs, 'العشاء', _voices), 'any-b');
  });

  test('a non-Fajr voice stored for Fajr is refused, not played', () async {
    final prefs = await _prefs(<String, Object>{'adhan.الفجر': 'any-a'});
    expect(AdhanSettings.voiceId(prefs, 'الفجر', _voices), 'fajr-a');
  });

  test('migration runs again without overwriting a prayer that has a choice',
      () async {
    final prefs = await _prefs(<String, Object>{
      'muezzin': 'any-a',
      'adhan.المغرب': 'any-b',
    });
    await AdhanSettings.migrate(prefs, _voices);
    await AdhanSettings.migrate(prefs, _voices);
    expect(prefs.getString('adhan.المغرب'), 'any-b');
  });
}
