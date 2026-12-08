import 'package:adhdhin/data/places.dart';
import 'package:adhdhin/data/prayer_engine.dart';
import 'package:adhdhin/features/about/about_screen.dart';
import 'package:adhdhin/features/home/home_screen.dart';
import 'package:adhdhin/features/location/location_screen.dart';
import 'package:adhdhin/features/splash/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' show rootBundle;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Renders each screen at a phone-shaped viewport and writes a PNG next to this
/// test. Run with `flutter test test/screens_test.dart --update-goldens`; the
/// images land in test/screens/ for a human to look at.
late Places _places;

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await _loadFonts();
    PrayerEngine.init();
    final places = await Places.load();
    _places = places;
  });

  Future<void> shoot(WidgetTester tester, String name, Widget child,
      {bool settle = true}) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: child,
    ));
    if (settle) {
      await tester.pump(const Duration(seconds: 3));
    } else {
      await tester.pump();
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screens/$name.png'),
    );
  }

  testWidgets('opening screen', (t) async {
    await shoot(t, '01-opening', const SplashScreen(), settle: false);
    // The opening screen leaves on a two second timer; let it fire so the test
    // does not fail on a pending timer, and swallow whatever it navigates into.
    await t.pump(const Duration(seconds: 3));
    t.takeException();
  });

  testWidgets('home', (t) async {
    await shoot(t, '02-home', HomeScreen(places: _places));
  });

  testWidgets('location', (t) async {
    await shoot(t, '03-location', LocationScreen(places: _places));
  });

  testWidgets('about', (t) async {
    await shoot(t, '04-about', const AboutScreen());
  });
}

/// flutter_test starts with no fonts, so text renders as boxes unless the real
/// ones are loaded here.
Future<void> _loadFonts() async {
  const families = {
    'PlexArabic': [
      'IBMPlexSansArabic-Regular.ttf',
      'IBMPlexSansArabic-Medium.ttf',
      'IBMPlexSansArabic-SemiBold.ttf',
      'IBMPlexSansArabic-Bold.ttf',
    ],
    'Nastaliq': ['NotoNastaliqUrdu.ttf'],
  };
  for (final entry in families.entries) {
    final loader = FontLoader(entry.key);
    for (final file in entry.value) {
      final data = await rootBundle.load('assets/fonts/$file');
      loader.addFont(Future.value(data));
    }
    await loader.load();
  }
}
