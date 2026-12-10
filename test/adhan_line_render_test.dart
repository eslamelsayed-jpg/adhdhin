import 'dart:io';
import 'dart:ui' as ui;

import 'package:adhdhin/core/tokens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Renders of the adhan screen for the owner to look at before it is built.
///
/// The background is the screen he already has on his phone - the gradient, the
/// arch outline, the warm light behind the mark, the darkening at the edges -
/// and the only thing new is the line being called, in the space the word أذِّن
/// used to take.
Future<void> _fonts() async {
  for (final e in <String, List<String>>{
    'PlexArabic': <String>['assets/fonts/IBMPlexSansArabic-Regular.ttf'],
    'Amiri': <String>['assets/fonts/Amiri-Regular.ttf'],
    'Nastaliq': <String>['assets/fonts/NotoNastaliqUrdu.ttf'],
    'Scheherazade': <String>['assets/fonts/ScheherazadeNew-Regular.ttf'],
    'NotoNaskh': <String>['assets/fonts/NotoNaskhArabic-Regular.ttf'],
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

/// The live line: gold, with light behind it and a soft dark lift underneath,
/// so it sits in the screen rather than on it. No outline, no emboss.
Widget _liveLine(String text, {String family = 'Nastaliq', double size = 46}) {
  // Depth kept to what survives at this size in Nastaliq: the gold bloom that
  // puts the line in its own light, a tighter one, and a soft dark contact
  // shadow under the strokes. A gradient fill with a specular highlight was
  // tried and pulled back - at 46sp in Nastaliq it left a pale patch under the
  // letters where the mask and the shadow met, and that reads as damage.
  return Text(
    text,
    textAlign: TextAlign.center,
    maxLines: 2,
    style: TextStyle(
      fontFamily: family,
      fontSize: size,
      height: 1.7,
      color: T.gold,
      shadows: <Shadow>[
        Shadow(color: T.gold.withValues(alpha: 0.60), blurRadius: 30),
        Shadow(color: T.gold.withValues(alpha: 0.28), blurRadius: 10),
        Shadow(
          color: Colors.black.withValues(alpha: 0.55),
          blurRadius: 5,
          offset: const Offset(0, 2),
        ),
      ],
    ),
  );
}

Widget _background(Widget child) {
  return Stack(
    children: [
      Positioned.fill(
        child: DecoratedBox(decoration: BoxDecoration(gradient: T.background)),
      ),
      // The warm light behind the mark.
      Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.42),
              radius: 0.8,
              colors: <Color>[
                T.gold.withValues(alpha: 0.18),
                T.gold.withValues(alpha: 0.05),
                Colors.transparent,
              ],
              stops: const <double>[0.0, 0.42, 1.0],
            ),
          ),
        ),
      ),
      // And the edges darkening away from it.
      Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.center,
              radius: 1.0,
              colors: <Color>[
                Colors.transparent,
                T.bgBottom.withValues(alpha: 0.60),
              ],
              stops: const <double>[0.5, 1.0],
            ),
          ),
        ),
      ),
      // The mihrab arch.
      Positioned.fill(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 0),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(180)),
              border: Border.all(color: T.archBorder, width: 1),
            ),
          ),
        ),
      ),
      Positioned.fill(child: child),
    ],
  );
}

void main() {
  setUpAll(_fonts);

  testWidgets('the adhan screen, with the prayer named and the line called',
      (t) async {
    ui.Image? mark;
    await t.runAsync(() async {
      final b = File(
        'test/proof/badge-lifted.png',
      ).readAsBytesSync();
      final codec = await ui.instantiateImageCodec(b);
      mark = (await codec.getNextFrame()).image;
    });
    t.view.devicePixelRatio = 2.5;
    t.view.physicalSize = const Size(411 * 2.5, 915 * 2.5);
    addTearDown(t.view.reset);

    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: T.bgBottom,
          body: _background(
            SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 28),
                  Container(
                    width: 164,
                    height: 164,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: T.gold.withValues(alpha: 0.30),
                        width: 0.8,
                      ),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: T.gold.withValues(alpha: 0.16),
                          blurRadius: 54,
                          spreadRadius: 0,
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(8),
                    child: mark == null
                        ? null
                        : RawImage(image: mark, fit: BoxFit.contain),
                  ),
                  const SizedBox(height: 18),
                  Text('A D H D H I N',
                      style: TextStyle(
                          fontFamily: T.arabic,
                          fontSize: 13,
                          letterSpacing: 6,
                          color: T.gold)),
                  const Spacer(flex: 2),
                  // Which adhan this is. Reserved space, so a longer prayer
                  // name does not move anything else.
                  SizedBox(
                    height: 32,
                    child: Center(
                      child: Text('أذان العصر الآن',
                          style: TextStyle(
                              fontFamily: T.arabic,
                              fontSize: 21,
                              fontWeight: FontWeight.w600,
                              color: T.gold.withValues(alpha: 0.85))),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 170,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: _liveLine('أَشْهَدُ أَنْ لَا إِلَٰهَ إِلَّا اللَّهُ'),
                      ),
                    ),
                  ),
                  const Spacer(flex: 2),
                  const SizedBox(height: 20),
                  Container(width: 46, height: 1, color: T.dividerShort),
                  const SizedBox(height: 20),
                  Text(
                    'إِنَّ الصَّلَاةَ كَانَتْ عَلَى الْمُؤْمِنِينَ كِتَابًا مَّوْقُوتًا',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: 'Uthmanic',
                        fontSize: 21,
                        height: 1.9,
                        color: T.gold),
                  ),
                  const SizedBox(height: 46),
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

  testWidgets('three faces for the live line', (t) async {
    t.view.devicePixelRatio = 2.5;
    t.view.physicalSize = const Size(411 * 2.5, 460 * 2.5);
    addTearDown(t.view.reset);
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
          body: _background(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final f in const <List<String>>[
                    <String>['Amiri', 'AMIRI'],
                    <String>['Scheherazade', 'SCHEHERAZADE NEW'],
                    <String>['NotoNaskh', 'NOTO NASKH ARABIC'],
                  ]) ...[
                    Text(f[1],
                        style: TextStyle(
                            fontFamily: T.arabic,
                            fontSize: 10,
                            letterSpacing: 1.4,
                            color: T.textMuted)),
                    const SizedBox(height: 4),
                    _liveLine(line, family: f[0], size: 30),
                    const SizedBox(height: 20),
                  ],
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
      matchesGoldenFile('proof/adhan-fonts.png'),
    );
  });
}
