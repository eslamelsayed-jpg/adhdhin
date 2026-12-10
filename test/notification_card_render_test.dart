import 'dart:io';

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
    t.view.devicePixelRatio = 3;
    t.view.physicalSize = const Size(411 * 3, 200 * 3);
    addTearDown(t.view.reset);

    const green = Color(0xFF1B4D32);
    const stroke = Color(0xFF3A6B4E);
    const gold = Color(0xFFD9B66A);
    const muted = Color(0xFF8FB39C);
    const soft = Color(0xFFA9CBB7);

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
                  const SizedBox(height: 1),
                  Text('ناصر القطامي',
                      style: TextStyle(
                          fontFamily: T.arabic, fontSize: 11, color: soft)),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Text('02:14:07',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                              fontFamily: T.arabic,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: gold)),
                      const SizedBox(width: 6),
                      Text('الوقت المتبقي',
                          style: TextStyle(
                              fontFamily: T.arabic, fontSize: 10, color: muted)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // The ornament: mihrab and crescent, faint, at the end of the row.
            SizedBox(
              width: 72,
              height: 72,
              child: CustomPaint(painter: _OrnamentPainter()),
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

class _OrnamentPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = const Color(0x66A9CBB7);
    final arch = Path()
      ..moveTo(w * 0.25, h * 0.83)
      ..lineTo(w * 0.25, h * 0.42)
      ..cubicTo(w * 0.25, h * 0.18, w * 0.36, h * 0.18, w * 0.5, h * 0.18)
      ..cubicTo(w * 0.64, h * 0.18, w * 0.75, h * 0.18, w * 0.75, h * 0.42)
      ..lineTo(w * 0.75, h * 0.83);
    canvas.drawPath(arch, line);
    canvas.drawLine(Offset(w * 0.19, h * 0.83), Offset(w * 0.81, h * 0.83), line);
    final outer = Path()
      ..addOval(Rect.fromCircle(center: Offset(w * 0.5, h * 0.5), radius: w * 0.125));
    final inner = Path()
      ..addOval(Rect.fromCircle(
          center: Offset(w * 0.56, h * 0.48), radius: w * 0.12));
    canvas.drawPath(
      Path.combine(PathOperation.difference, outer, inner),
      Paint()..color = const Color(0x59D9B66A),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
