import 'dart:convert';
import 'dart:io';

import 'package:adhdhin/data/after_adhan.dart';
import 'package:adhdhin/features/adhan/prayer_adhan_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The iqama card as it looks inside the adhan window, rendered so it can be
/// looked at before it is built into an APK.
Future<void> _fonts() async {
  for (final e in <String, List<String>>{
    'PlexArabic': <String>['assets/fonts/IBMPlexSansArabic-Regular.ttf'],
  }.entries) {
    final loader = FontLoader(e.key);
    for (final p in e.value) {
      final b = File(p).readAsBytesSync();
      loader.addFont(Future<ByteData>.value(ByteData.view(b.buffer)));
    }
    await loader.load();
  }
}

void main() {
  // Evidence for a human, like the screens: the countdown moves, so a pixel
  // comparison would fail on the clock rather than on the code. Made with
  // GOLDENS=1, skipped otherwise.
  final make = Platform.environment['GOLDENS'] == '1';
  testWidgets('the iqama card inside the adhan window', skip: !make, (t) async {
    await _fonts();
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{
      'auto': false,
      'place': jsonEncode(<String, Object>{
        'kind': 'city', 'cc': 'EG', 'a1': 'Cairo', 'en': 'Cairo', 'ar': 'القاهرة',
        'lat': 30.0626, 'lon': 31.2497, 'tz': 'Africa/Cairo', 'pop': 9500000,
      }),
      AfterAdhan.iqamaOnKey: true,
      'iqa.العصر.min': 15,
    });
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const <Locale>[Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: PrayerAdhanScreen(
          prayerNameAr: 'العصر',
          at: DateTime.now().subtract(const Duration(minutes: 1)),
        ),
      ),
    );
    for (var i = 0; i < 12; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    // Down to the iqama card.
    await t.drag(find.byType(SingleChildScrollView).first, const Offset(0, -760));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(PrayerAdhanScreen),
      matchesGoldenFile('proof/iqama-countdown.png'),
    );
  });
}
