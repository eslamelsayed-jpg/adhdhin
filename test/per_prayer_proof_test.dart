// Proof that one prayer's muezzin is that prayer's alone.
//
// He has asked three times whether changing one prayer changes the others, so
// this is the evidence: it opens Fajr's own screen, changes Fajr's voice
// through the real picker, and then reads the stored values back for all five
// prayers. The PNGs are the before and after a person can look at; the JSON is
// the state behind them. Run with:
//
//   GOLDENS=1 flutter test test/per_prayer_proof_test.dart --update-goldens
//
// Without GOLDENS the pixel comparison is skipped, but the state assertions
// still run, so a plain `flutter test` catches a regression.
import 'dart:convert';
import 'dart:io';

import 'package:adhdhin/data/adhan_player.dart';
import 'package:adhdhin/data/adhan_settings.dart';
import 'package:adhdhin/data/muezzins.dart';
import 'package:adhdhin/features/adhan/prayer_adhan_screen.dart';
import 'package:flutter/services.dart' show ByteData, FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const List<String> _prayers = <String>['الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء'];

/// The starting state: a different voice for every prayer, so a change to one
/// is visible against the other four rather than hidden by them matching.
const Map<String, String> _seed = <String, String>{
  'الفجر': 'abu-hazim',
  'الظهر': 'afasy',
  'العصر': 'nasr-qatami',
  'المغرب': 'makkah-haram',
  'العشاء': 'yasser-dosari',
};

Map<String, Object> _prefs() => <String, Object>{
      for (final p in _prayers) 'adhan.$p': _seed[p]!,
      'muezzin': 'afasy',
    };

String _dir() => 'screens/proof';

/// The muezzin list shows a progress spinner while a voice loads, so a
/// settle-until-quiet pump never goes quiet. Pump a fixed number of frames
/// instead: enough for the list to build, without waiting on an animation that
/// is meant to keep turning.
Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 120));
  }
}

Future<Map<String, String>> _state() async {
  final prefs = await SharedPreferences.getInstance();
  final voices = await MuezzinIndex.load();
  return <String, String>{
    for (final p in _prayers) p: AdhanSettings.voiceId(prefs, p, voices),
  };
}

Future<void> _loadFonts() async {
  const families = <String, List<String>>{
    'PlexArabic': <String>[
      'IBMPlexSansArabic-Regular.ttf',
      'IBMPlexSansArabic-Medium.ttf',
      'IBMPlexSansArabic-SemiBold.ttf',
      'IBMPlexSansArabic-Bold.ttf',
    ],
    'Nastaliq': <String>['NotoNastaliqUrdu.ttf'],
    'Uthmani': <String>['UthmanicHafs1Ver09.otf'],
    'MaterialIcons': <String>['MaterialIcons-Regular.otf'],
  };
  for (final entry in families.entries) {
    final loader = FontLoader(entry.key);
    for (final file in entry.value) {
      final path = entry.key == 'MaterialIcons'
          ? 'fonts/$file'
          : 'assets/fonts/$file';
      final data = await rootBundle.load(path);
      loader.addFont(Future<ByteData>.value(data));
    }
    await loader.load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  testWidgets('changing Fajr leaves the other four exactly as they were', (t) async {
    SharedPreferences.setMockInitialValues(_prefs());
    // Previewing must not touch the network or a plugin: this test is about
    // which value each prayer holds, not about playing a file.
    AdhanPlayer.debugPlay = (_) async => true;
    // No disk check either: it arms a timeout timer, and this test is about
    // stored choices rather than about what is downloaded.
    AdhanPlayer.debugNoDisk = true;
    AdhanPlayer.debugDownloaded = <String>{};
    addTearDown(() {
      AdhanPlayer.debugPlay = null;
      AdhanPlayer.debugNoDisk = false;
    });

    final before = await _state();
    expect(before, _seed);

    await t.pumpWidget(const MaterialApp(home: PrayerAdhanScreen(prayerNameAr: 'الفجر')));
    await _settle(t);

    if (Platform.environment['GOLDENS'] != null) {
      await expectLater(
        find.byType(PrayerAdhanScreen),
        matchesGoldenFile('${_dir()}/01-fajr-before.png'),
      );
    }

    // The real picker, opened the way a tap opens it.
    await t.tap(find.text('تغيير المؤذن'));
    await _settle(t);

    // A Fajr-legal voice that is not the one Fajr started on.
    // Fajr-legal, not the one Fajr started on, and actually offered in the
    // list: a source under the quality floor is not on screen to tap.
    final target = (await MuezzinIndex.load()).firstWhere(
      (m) => m.fajr && m.id != _seed['الفجر'] && !m.belowFloor,
      orElse: () => MuezzinIndex.all.firstWhere((m) => !m.belowFloor),
    );
    await t.tap(find.text(target.nameAr).first);
    await _settle(t);

    final after = await _state();
    // The one that was chosen moved.
    expect(after['الفجر'], target.id);
    // The other four did not, and the old global key changed nothing.
    for (final p in _prayers.where((p) => p != 'الفجر')) {
      expect(after[p], before[p], reason: '$p must not follow Fajr');
    }

    if (Platform.environment['GOLDENS'] != null) {
      // Re-open Fajr and one of the prayers that must not have moved, and
      // capture both: the one that changed, and one that did not.
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      await t.pumpWidget(
        const MaterialApp(home: PrayerAdhanScreen(prayerNameAr: 'الفجر')),
      );
      await _settle(t);
      await expectLater(
        find.byType(PrayerAdhanScreen),
        matchesGoldenFile('${_dir()}/02-fajr-after.png'),
      );
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      await t.pumpWidget(
        const MaterialApp(home: PrayerAdhanScreen(prayerNameAr: 'الظهر')),
      );
      await _settle(t);
      await expectLater(
        find.byType(PrayerAdhanScreen),
        matchesGoldenFile('${_dir()}/03-dhuhr-untouched.png'),
      );
    }

    // A state readout a person can read without opening the code.
    final rows = <String, Object>{
      'before': before,
      'after': after,
      'changed': <String>['الفجر'],
      'unchanged': _prayers.where((p) => p != 'الفجر').toList(),
      'chosen': target.nameAr,
    };
    Directory('test/proof').createSync(recursive: true);
    File('test/proof/per_prayer.json')
        .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(rows));
    // ignore: avoid_print
    print('PER-PRAYER PROOF ${jsonEncode(rows)}');

    // Tear the tree down inside the test so no timer outlives it.
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('every prayer keeps its own voice after all five are read back', (t) async {
    SharedPreferences.setMockInitialValues(_prefs());
    final state = await _state();
    expect(state, _seed);
    expect(state.values.toSet().length, _prayers.length);
  });
}
