import 'dart:io';
import 'dart:ui' as ui;

import 'package:adhdhin/core/tokens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The app's own font, loaded the way the app loads it, so the render shows the
/// real letterforms rather than the test harness's fallback boxes.
Future<void> _loadFonts() async {
  for (final entry in <String, List<String>>{
    'PlexArabic': <String>[
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    ],
    'PlexArabicBold': <String>['assets/fonts/IBMPlexSansArabic-Bold.ttf'],
  }.entries) {
    final loader = FontLoader(entry.key);
    for (final path in entry.value) {
      final data = File(path).readAsBytesSync();
      loader.addFont(Future<ByteData>.value(ByteData.view(data.buffer)));
    }
    await loader.load();
  }
}

/// A design render of the shade card, built from the same measurements as
/// `android/app/src/main/res/layout/notification_card.xml`.
///
/// This is NOT a device capture: Android draws the real card from the XML. This
/// render exists so the owner can look at the design before a build is spent on
/// it, with the app's own Arabic font and the same dp values, colours and
/// hierarchy.
void main() {
  testWidgets('render of the next-prayer card', (t) async {
    await _loadFonts();
    // The badge, decoded up front: a golden captured before the image decoder
    // has run shows an empty ring.
    ui.Image? badge;
    await t.runAsync(() async {
      final bytes = File(
        'android/app/src/main/res/drawable-xxxhdpi/ic_large_badge.png',
      ).readAsBytesSync();
      final codec = await ui.instantiateImageCodec(bytes);
      badge = (await codec.getNextFrame()).image;
    });
    t.view.devicePixelRatio = 3;
    t.view.physicalSize = const Size(411 * 3, 200 * 3);
    addTearDown(t.view.reset);

    // Straight from the badge: a green a shade deeper than the badge's disc,
    // the badge's own gold, and the muted green of its rim.
    const green = Color(0xFF173F29);
    const stroke = Color(0xFF3E7A56);
    const gold = Color(0xFFD9B66A);
    const muted = Color(0xFF8FB39C);

    Widget card = Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        width: 411,
        padding: const EdgeInsets.fromLTRB(10, 11, 14, 11),
        decoration: BoxDecoration(
          color: green,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: stroke, width: 1),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('أذِّن',
                      style: TextStyle(
                          fontFamily: T.arabic, fontSize: 10, color: muted)),
                  const SizedBox(height: 1),
                  Text('الصلاة القادمة · الظهر',
                      style: TextStyle(
                          fontFamily: T.arabic,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                  const SizedBox(height: 1),
                  Text('11:49 ص',
                      style: TextStyle(
                          fontFamily: T.arabic, fontSize: 14, color: gold)),
                  const SizedBox(height: 4),
                  Text('02:14:07',
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                          fontFamily: T.arabic,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: gold)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            // The app's own badge, with the gold hairline the layout uses.
            Container(
              width: 64,
              height: 64,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: gold.withValues(alpha: 0.7), width: 1),
              ),
              child: ClipOval(
                child: RawImage(image: badge, fit: BoxFit.cover),
              ),
            ),
          ],
        ),
      ),
    );

    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: const Color(0xFFE9E4DA),
          body: Center(
            child: Padding(padding: const EdgeInsets.all(16), child: card),
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();

    if (Platform.environment['GOLDENS'] != null) {
      await expectLater(
        find.byType(Scaffold),
        matchesGoldenFile('proof/notification-card.png'),
      );
    }
  });
}
