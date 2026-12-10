import 'dart:io';
import 'dart:ui' as ui;

import 'package:adhdhin/core/tokens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// A render of the adhan screen while the call is playing, for the owner to
/// look at before it is built: the accepted screen, the word أذِّن gone, and the
/// line being called alone in its place.
Future<void> _fonts() async {
  for (final e in <String, List<String>>{
    'PlexArabic': <String>['assets/fonts/IBMPlexSansArabic-Regular.ttf'],
    'PlexArabicBold': <String>['assets/fonts/IBMPlexSansArabic-Bold.ttf'],
    'Amiri': <String>['assets/fonts/Amiri-Regular.ttf'],
    'Uthmanic': <String>['assets/fonts/UthmanicHafs1Ver09.otf'],
  }.entries) {
    final loader = FontLoader(e.key);
    for (final p in e.value) {
      final b = File(p).readAsBytesSync();
      loader.addFont(Future<ByteData>.value(ByteData.view(b.buffer)));
    }
    await loader.load();
  }
}

Widget _arch({required Widget child}) {
  return Container(
    margin: const EdgeInsets.symmetric(horizontal: 18),
    decoration: BoxDecoration(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(180)),
      border: Border.all(color: T.archBorder, width: 1),
    ),
    child: child,
  );
}

void main() {
  setUpAll(_fonts);

  testWidgets('the adhan screen with the line being called', (t) async {
    ui.Image? mark;
    await t.runAsync(() async {
      final b = File(
        'android/app/src/main/res/drawable-xxxhdpi/ic_large_badge.png',
      ).readAsBytesSync();
      final codec = await ui.instantiateImageCodec(b);
      mark = (await codec.getNextFrame()).image;
    });
    t.view.devicePixelRatio = 2.5;
    t.view.physicalSize = const Size(411 * 2.5, 915 * 2.5);
    addTearDown(t.view.reset);

    // The longest line in the call, with its tashkeel: if this fits without
    // shrinking, every other line does.
    const line = 'أَشْهَدُ أَنْ لَا إِلَٰهَ إِلَّا اللَّهُ';

    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: T.bgBottom,
          body: DecoratedBox(
            decoration: BoxDecoration(gradient: T.background),
            child: SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 24),
                  Expanded(
                    child: _arch(
                      child: Column(
                        children: [
                          const SizedBox(height: 84),
                          SizedBox(
                            width: 150,
                            height: 150,
                            child: mark == null
                                ? null
                                : RawImage(image: mark, fit: BoxFit.contain),
                          ),
                          const SizedBox(height: 26),
                          Text('A D H D H I N',
                              style: TextStyle(
                                  fontFamily: T.arabic,
                                  fontSize: 13,
                                  letterSpacing: 6,
                                  color: T.gold)),
                          const SizedBox(height: 12),
                          Text('أوقات الصلاة والأذان',
                              style: TextStyle(
                                  fontFamily: T.arabic,
                                  fontSize: 15,
                                  color: T.goldDim)),

                          const SizedBox(height: 34),
                          // The live line: fixed box of two rows, so a long
                          // phrase wraps rather than shrinking, and the screen
                          // does not resize between phrases.
                          SizedBox(
                            height: 168,
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 22),
                                child: Text(
                                  line,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontSize: 40,
                                    height: 1.75,
                                    color: T.gold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const Spacer(),
                          const Spacer(),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(width: 46, height: 1, color: T.dividerShort),
                  const SizedBox(height: 22),
                  Text(
                    'إِنَّ الصَّلَاةَ كَانَتْ عَلَى الْمُؤْمِنِينَ كِتَابًا مَّوْقُوتًا',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Uthmanic',
                      fontSize: 21,
                      height: 1.9,
                      color: T.gold,
                    ),
                  ),
                  const SizedBox(height: 34),
                ],
              ),
            ),
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('proof/adhan-line.png'),
    );
  });
}
