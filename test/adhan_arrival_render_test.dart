import 'dart:io';

import 'package:adhdhin/core/tokens.dart';
import 'package:adhdhin/data/adhan_arrival.dart';
import 'package:adhdhin/features/adhan/adhan_arrival_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The screen that comes up over the lock, rendered at the phone's own size so
/// it can be looked at before it is built into an APK.
Future<void> _fonts() async {
  for (final e in <String, List<String>>{
    'PlexArabic': <String>['assets/fonts/IBMPlexSansArabic-Regular.ttf'],
    'Nastaliq': <String>['assets/fonts/NotoNastaliqUrdu.ttf'],
    'Uthmani': <String>['assets/fonts/UthmanicHafs1Ver09.otf'],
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
  testWidgets('the arrival screen, as he will see it', (tester) async {
    await _fonts();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const <Locale>[Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          fontFamily: T.arabic,
          scaffoldBackgroundColor: T.bgBottom,
        ),
        home: const AdhanArrivalScreen(
          call: AdhanCall(notificationId: 1, prayerAr: 'العصر'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(AdhanArrivalScreen),
      matchesGoldenFile('proof/adhan-arrival.png'),
    );
  });
}
