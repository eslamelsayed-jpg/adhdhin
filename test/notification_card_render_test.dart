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

const _green = Color(0xFF173F29);
const _gold = Color(0xFFD9B66A);
const _muted = Color(0xFF8FB39C);

/// The card as `res/layout/notification_card.xml` draws it: same order, same
/// colours, same sizes, the badge at the end.
Widget _card({
  required double width,
  required String prayer,
  required String dateLabel,
  required String timeLabel,
  required String countdown,
  ui.Image? badge,
}) {
  return Container(
    width: width,
    padding: const EdgeInsets.fromLTRB(16, 14, 6, 14),
    color: _green,
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('أذِّن',
                  style: TextStyle(
                      fontFamily: T.arabic, fontSize: 11, color: _muted)),
              const SizedBox(height: 2),
              Text(dateLabel,
                  style: TextStyle(
                      fontFamily: T.arabic, fontSize: 12, color: _muted)),
              Text('الصلاة القادمة · $prayer',
                  style: TextStyle(
                      fontFamily: T.arabic,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
              const SizedBox(height: 3),
              Text(timeLabel,
                  style: TextStyle(
                      fontFamily: T.arabic, fontSize: 14, color: _gold)),
              const SizedBox(height: 4),
              Text(countdown,
                  style: TextStyle(
                      fontFamily: T.arabic,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: _gold)),
            ],
          ),
        ),
        const SizedBox(width: 6),
        SizedBox(
          width: 112,
          height: 112,
          child: badge == null
              ? null
              : RawImage(image: badge, fit: BoxFit.contain),
        ),
        const SizedBox(width: 6),
      ],
    ),
  );
}

/// A design render of the shade card, built from the same measurements as
/// `android/app/src/main/res/layout/notification_card.xml`.
///
/// This is NOT a device capture: Android draws the real card from the XML. It
/// exists so the card can be looked at before a build is spent on it.
void main() {
  // Loaded once: loading fonts inside a test schedules a system-fonts update,
  // and a second load leaves a callback running after the tree is disposed.
  setUpAll(_loadFonts);

  testWidgets('render of the next-prayer card, at rest and expanded', (t) async {
    ui.Image? badge;
    await t.runAsync(() async {
      final bytes = File(
        'android/app/src/main/res/drawable-xxxhdpi/ic_large_badge.png',
      ).readAsBytesSync();
      final codec = await ui.instantiateImageCodec(bytes);
      badge = (await codec.getNextFrame()).image;
    });
    t.view.devicePixelRatio = 3;
    t.view.physicalSize = const Size(411 * 3, 340 * 3);
    addTearDown(t.view.reset);

    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      // Rendered as the app renders it: Arabic locale, Arabic direction. A
      // widget test in the default English locale shows an LTR tree, which is
      // how a start-aligned block in an RTL layout stayed invisible.
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: const Color(0xFFEDE8E0),
          body: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: _card(
                  width: 379,
                  prayer: 'العصر',
                  dateLabel: 'الخميس ١ رجب ١٤٤٨',
                  timeLabel: '2:35 م',
                  // The countdown as the system Chronometer draws it in an
                  // Arabic locale: Arabic-Indic digits, h:mm:ss.
                  countdown: '١:٢٢:١٣',
                  badge: badge,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: _card(
                  width: 379,
                  prayer: 'العصر',
                  dateLabel: 'الخميس ١ رجب ١٤٤٨',
                  timeLabel: '2:35 م',
                  countdown: '٠:٤٧:١٢',
                  badge: badge,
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

  testWidgets('the card does not clip at a narrow phone width', (t) async {
    t.view.devicePixelRatio = 3;
    // 320dp is the narrowest phone width in use; a line that overflows here
    // would be cut on his screen, and the card has to be readable at rest.
    t.view.physicalSize = const Size(320 * 3, 240 * 3);
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      // Rendered as the app renders it: Arabic locale, Arabic direction. A
      // widget test in the default English locale shows an LTR tree, which is
      // how a start-aligned block in an RTL layout stayed invisible.
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: const Color(0xFFEDE8E0),
          body: Padding(
            padding: const EdgeInsets.all(12),
            child: _card(
              width: 296,
              prayer: 'العصر',
              dateLabel: 'الخميس ١ رجب ١٤٤٨',
              timeLabel: '2:35 م',
              countdown: '١:٢٢:١٣',
            ),
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();
    // A RenderFlex overflow throws and fails the test: reaching this line is
    // the check.
    expect(t.takeException(), isNull);
  });
}
