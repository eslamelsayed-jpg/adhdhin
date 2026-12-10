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
/// `android/app/src/main/res/layout/notification_card.xml`, in the two states
/// the shade draws it: collapsed on the lock screen, and expanded.
///
/// This is NOT a device capture: Android draws the real card from the XML. It
/// exists so the card can be looked at before a build is spent on it, and so a
/// change to the remaining-time line can be seen at phone size.
void main() {
  testWidgets('render of the next-prayer card, collapsed and expanded', (t) async {
    await _loadFonts();
    ui.Image? badge;
    await t.runAsync(() async {
      final bytes = File(
        'android/app/src/main/res/drawable-xxxhdpi/ic_large_badge.png',
      ).readAsBytesSync();
      final codec = await ui.instantiateImageCodec(bytes);
      badge = (await codec.getNextFrame()).image;
    });
    t.view.devicePixelRatio = 3;
    t.view.physicalSize = const Size(411 * 3, 380 * 3);
    addTearDown(t.view.reset);

    const green = Color(0xFF173F29);
    const stroke = Color(0xFF3E7A56);
    const gold = Color(0xFFD9B66A);
    const muted = Color(0xFF8FB39C);

    Widget card({
      required String prayer,
      required String timeLabel,
      required String remaining,
      bool expanded = false,
    }) {
      return Container(
        width: 379,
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
                  Text('الصلاة القادمة · $prayer',
                      style: TextStyle(
                          fontFamily: T.arabic,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                  const SizedBox(height: 1),
                  Text(timeLabel,
                      style: TextStyle(
                          fontFamily: T.arabic, fontSize: 14, color: gold)),
                  const SizedBox(height: 4),
                  Text(remaining,
                      style: TextStyle(
                          fontFamily: T.arabic,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: gold)),
                  if (expanded) ...[
                    const SizedBox(height: 6),
                    Text('اضغط لفتح أذِّن',
                        style: TextStyle(
                            fontFamily: T.arabic,
                            fontSize: 11,
                            color: muted)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 64,
              height: 64,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: gold.withValues(alpha: 0.7), width: 1),
              ),
              child: ClipOval(child: RawImage(image: badge, fit: BoxFit.cover)),
            ),
          ],
        ),
      );
    }

    // The shade's own surface, so the card is seen against what it sits on.
    Widget shade(String label, Widget child) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 6, right: 4),
                child: Text(label,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                        fontFamily: T.arabic,
                        fontSize: 11,
                        color: const Color(0xFF6B6B6B))),
              ),
              child,
            ],
          ),
        );

    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: const Color(0xFFEDE8E0),
          body: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              shade(
                'مطوي · شاشة القفل',
                card(
                  prayer: 'العصر',
                  timeLabel: '2:35 م',
                  remaining: 'بعد ٤٧ دقيقة',
                ),
              ),
              shade(
                'موسّع',
                card(
                  prayer: 'العصر',
                  timeLabel: '2:35 م',
                  remaining: 'بعد ٤٧ دقيقة',
                  expanded: true,
                ),
              ),
            ],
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
