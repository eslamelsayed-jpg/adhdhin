import 'dart:convert';
import 'dart:io';

import 'package:adhdhin/main.dart';
import 'package:adhdhin/core/tokens.dart';
import 'package:adhdhin/data/adhan_player.dart';
import 'package:adhdhin/data/muezzins.dart';
import 'package:adhdhin/features/adhan/adhan_playing_screen.dart';
import 'package:adhdhin/features/qibla/qibla_screen.dart';
import 'package:adhdhin/features/qiyam/qiyam_screen.dart';
import 'package:adhdhin/features/sunrise/sunrise_screen.dart';
import 'package:adhdhin/data/prayer_engine.dart';
import 'package:adhdhin/features/location/location_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Renders the real app at a phone-shaped viewport and writes a PNG per screen
/// into test/screens/. Run with:
///
///   flutter test test/screens_test.dart --update-goldens
///
/// This is evidence for a human to look at, not a correctness gate: the
/// screens show a live countdown, so the pixels change every minute and a
/// pixel comparison would fail on the clock rather than on the code. The test
/// therefore only runs when GOLDENS=1 is set, which is how the PNGs are made.
/// A plain `flutter test` skips it and the suite stays honest.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // The test harness has no location plugin, so the app is given a stored
    // place instead of asking the device. Everything else is the real app.
    SharedPreferences.setMockInitialValues(<String, Object>{
      'auto': false,
      'place': jsonEncode(<String, Object>{
        'kind': 'city',
        'cc': 'EG',
        'a1': 'Cairo',
        'en': 'Cairo',
        'ar': 'القاهرة',
        'lat': 30.0626,
        'lon': 31.2497,
        'tz': 'Africa/Cairo',
        'pop': 9500000,
      }),
    });
    await _loadFonts();
    PrayerEngine.init();
  });

  setUp(() => kLightMode.value = false);

  testWidgets('every screen', skip: Platform.environment['GOLDENS'] == null, (t) async {
    await _tour(t);
  });

  // The same tour with the light mode on, so the palette is judged on the real
  // screens rather than on a swatch.
  testWidgets('every screen in light mode', skip: Platform.environment['GOLDENS'] == null, (t) async {
    kLightMode.value = true;
    await _tour(t);
  });
}

Future<void> _tour(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);

    await t.pumpWidget(const AdhdhinApp());
    await t.pump(const Duration(milliseconds: 200));
    await _shot(t, '01-opening');

    // The opening screen leaves on its own after two seconds.
    await t.pump(const Duration(seconds: 3));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 400));
    }
    await _shot(t, '02-home');

    // The place in the header opens the picker, which is the screen with the
    // search field.
    await t.tap(find.text('القاهرة').first);
    await t.pump();
    await t.pump(const Duration(milliseconds: 900));
    await _shot(t, '02b-location');
    // Back to the shell. The picker has no back button of its own to tap, so
    // the route is popped directly.
    Navigator.of(t.element(find.byType(LocationScreen))).pop();
    await t.pump();
    await t.pump(const Duration(milliseconds: 700));

    await _tap(t, 'المواقيت');
    await _shot(t, '03-month');

    // The Hijri calendar lives on the second tab inside المواقيت.
    await t.tap(find.text('التقويم').last);
    await t.pump();
    await t.pump(const Duration(milliseconds: 900));
    await _shot(t, '03b-hijri');

    await _tap(t, 'المؤذن');
    await _shot(t, '04-muezzin');

    // The qibla dial and the sunrise screen live on the home tab.
    await _tap(t, 'الرئيسية');

    // The qibla dial with a compass heading in it, so the golden shows a
    // turned dial rather than the no-sensor fallback.
    QiblaScreen.debugHeading = 100;
    await t.tap(find.text('اتجاه القبلة').first);
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    await _shot(t, '11-qibla');
    QiblaScreen.debugHeading = null;
    Navigator.of(t.element(find.byType(QiblaScreen))).pop();
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));

    // Sunrise has no adhan: its own screen, with natural sounds.
    await t.tap(find.byKey(const Key('prayer-الشروق')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    await _shot(t, '12-sunrise');
    Navigator.of(t.element(find.byType(SunriseScreen))).pop();
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));

    await _tap(t, 'المزيد');
    await _shot(t, '05-more');

    await t.tap(find.text('عن التطبيق'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 900));
    await _shot(t, '06-about');

    // The two screens the owner asked to see before a release: one prayer's
    // settings, and the voice list with a voice already on the phone next to
    // ones that are not. The app is started fresh so the shots begin from the
    // home screen rather than from wherever the tour above left off.
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
    await t.pumpWidget(const AdhdhinApp());
    await t.pump(const Duration(seconds: 3));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 400));
    }
    await t.tap(find.byKey(const Key('prayer-الفجر')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 900));
    await _shot(t, '07-fajr-settings');
    // Scrolled to the bottom: the iqama's time, its countdown and its own
    // preview live below the fold, and that is the half he was looking at.
    await t.drag(find.byType(SingleChildScrollView).first, const Offset(0, -700));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await _shot(t, '07b-fajr-settings-bottom');

    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
    AdhanPlayer.debugNoDisk = true;
    AdhanPlayer.debugDownloaded = <String>{'makkah-haram'};
    await t.pumpWidget(const AdhdhinApp());
    await t.pump(const Duration(seconds: 3));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 400));
    }
    await _tap(t, 'المؤذن');
    await t.pump(const Duration(milliseconds: 400));
    await _shot(t, '08-muezzin-list');

    // The screen that opens while the adhan sounds.
    final voices = await MuezzinIndex.load();
    AdhanPlayer.debugNoDisk = true;
    AdhanPlayer.debugPlay = (m) async => true;
    await AdhanPlayer.instance.play(voices.first);
    await t.pumpWidget(MaterialApp(
      theme: ThemeData(
        brightness: T.palette.brightness,
        fontFamily: T.arabic,
        scaffoldBackgroundColor: T.bgBottom,
      ),
      home: AdhanPlayingScreen(muezzin: voices.first, prayerNameAr: 'العصر'),
    ));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    await expectLater(
      find.byType(AdhanPlayingScreen),
      matchesGoldenFile('${_dir()}/09-adhan-playing.png'),
    );

    await t.pumpWidget(MaterialApp(
      theme: ThemeData(
        brightness: T.palette.brightness,
        fontFamily: T.arabic,
        scaffoldBackgroundColor: T.bgBottom,
      ),
      home: const QiyamScreen(),
    ));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(QiyamScreen),
      matchesGoldenFile('${_dir()}/10-qiyam.png'),
    );
}

Future<void> _tap(WidgetTester t, String label) async {
  final target = find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(label),
  );
  await t.tap(target);
  await t.pump();
  await t.pump(const Duration(milliseconds: 900));
}

String _dir() => kLightMode.value ? 'screens/light' : 'screens';

Future<void> _shot(WidgetTester t, String name) async {
  await expectLater(find.byType(AdhdhinApp), matchesGoldenFile('${_dir()}/$name.png'));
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
