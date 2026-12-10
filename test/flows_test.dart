// The gate that was missing: pumps the real app and asserts what a tap does.
// Every assertion here corresponds to something that shipped broken once.
import 'dart:convert';

import 'package:adhdhin/data/adhan_player.dart';
import 'package:adhdhin/data/muezzins.dart';
import 'package:adhdhin/features/about/about_screen.dart';
import 'package:adhdhin/features/adhan/adhan_playing_screen.dart';
import 'package:adhdhin/features/adhan/prayer_adhan_screen.dart';
import 'package:adhdhin/features/home/home_screen.dart';
import 'package:adhdhin/features/qibla/qibla_screen.dart';
import 'package:adhdhin/features/qiyam/qiyam_screen.dart';
import 'package:adhdhin/core/tokens.dart';
import 'package:adhdhin/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> boot(WidgetTester t, {Map<String, Object> extra = const <String, Object>{}}) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3.0;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues(<String, Object>{
    'auto': false,
    'place': jsonEncode(<String, Object>{
      'kind': 'city', 'cc': 'EG', 'a1': 'Cairo', 'en': 'Cairo', 'ar': 'القاهرة',
      'lat': 30.0626, 'lon': 31.2497, 'tz': 'Africa/Cairo', 'pop': 9500000,
    }),
    ...extra,
  });
  await t.pumpWidget(const AdhdhinApp());
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 800)));
  for (var i = 0; i < 40; i++) {
    await t.pump(const Duration(milliseconds: 250));
  }
  expect(find.byType(NavigationBar), findsOneWidget, reason: 'the shell never appeared');
}

Future<void> tab(WidgetTester t, String label) async {
  await t.tap(find.descendant(
      of: find.byType(NavigationBar), matching: find.text(label)));
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final k in <String>[
      'assets/data/countries.tsv',
      'assets/data/regions.tsv',
      'assets/data/cities.tsv',
      'assets/data/muezzins.json',
    ]) {
      await rootBundle.load(k);
    }
  });

  setUp(() {
    AdhanPlayer.debugDownloaded = <String>{};
    AdhanPlayer.debugNoDisk = true;
    AdhanPlayer.debugPlay = (m) async => true;
    HomeScreen.debugNow = null;
  });

  testWidgets('the four tabs each put their own screen on top', (t) async {
    await boot(t);
    await tab(t, 'المواقيت');
    expect(find.text('التقويم'), findsWidgets);
    await tab(t, 'المؤذن');
    expect(find.text('المؤذنون'), findsWidgets);
    await tab(t, 'المزيد');
    expect(find.text('عن التطبيق'), findsWidgets);
    await tab(t, 'الرئيسية');
    expect(find.text('الصلاة القادمة'), findsWidgets);
  });

  testWidgets('tapping the Fajr row opens that prayer\'s adhan settings', (t) async {
    await boot(t);
    expect(find.byType(PrayerAdhanScreen), findsNothing);
    await t.tap(find.byKey(const Key('prayer-الفجر')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(PrayerAdhanScreen), findsOneWidget,
        reason: 'the Fajr row did not open the per-prayer settings');
    expect(find.text('أذان الفجر'), findsWidgets);
  });

  testWidgets('tapping the qibla card opens the dial', (t) async {
    await boot(t);
    expect(find.byType(QiblaScreen), findsNothing);
    await t.tap(find.text('اتجاه القبلة').hitTestable().first);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(QiblaScreen), findsOneWidget,
        reason: 'the qibla card did not open anything');
  });

  testWidgets('tapping a muezzin previews it, marks it, and opens the player',
      (t) async {
    await boot(t);
    await tab(t, 'المؤذن');
    final voices = await MuezzinIndex.load();
    expect(voices, isNotEmpty, reason: 'the voice index is empty');
    final target = voices.first;
    await t.tap(find.text(target.nameAr).hitTestable().first);
    await t.pump();
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(AdhanPlayer.instance.playing, isTrue,
        reason: 'tapping a muezzin did not start a preview');
    expect(AdhanPlayer.instance.current?.id, target.id);
    expect(find.byType(AdhanPlayingScreen), findsOneWidget,
        reason: 'the adhan-playing screen did not open');
  });

  testWidgets('the muezzin list shows a downloaded row and an untouched one',
      (t) async {
    await boot(t);
    final voices = await MuezzinIndex.load();
    AdhanPlayer.debugDownloaded = <String>{voices.first.id};
    // The shell builds every tab up front, so the list has already loaded
    // once; leaving and coming back makes it read the state we just set.
    await tab(t, 'الرئيسية');
    await tab(t, 'المؤذن');
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('على الجهاز'), findsWidgets,
        reason: 'no row showed as already downloaded');
    expect(
      find.textContaining('غير محمّل'),
      findsWidgets,
      reason: 'no row showed as not downloaded',
    );
  });

  testWidgets('the countdown moves when the clock moves', (t) async {
    var now = DateTime(2026, 12, 9, 15, 30, 0);
    HomeScreen.debugNow = () => now;
    await boot(t);
    await tab(t, 'الرئيسية');
    String? countdown() {
      final f = find.byKey(const Key('countdown'));
      if (f.evaluate().isEmpty) return null;
      return t.widget<Text>(f).data;
    }

    final before = countdown();
    expect(before, isNotNull, reason: 'no countdown on the home screen');
    now = now.add(const Duration(seconds: 3));
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(seconds: 1));
    }
    final after = countdown();
    expect(after, isNot(equals(before)),
        reason: 'the countdown sat still while the clock moved');
  });

  testWidgets('the More list opens قيام الليل', (t) async {
    await boot(t);
    await tab(t, 'المزيد');
    await t.tap(find.text('قيام الليل').first);
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byType(QiyamScreen), findsOneWidget,
        reason: 'the قيام الليل row did not open its screen');
  });

  testWidgets('About shows drawn social marks and an Arabic line', (t) async {
    await boot(t);
    await tab(t, 'المزيد');
    await t.tap(find.text('عن التطبيق').first);
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byType(AboutScreen), findsOneWidget);
    final marks = t
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .where((w) => w.painter.runtimeType.toString().contains('SocialPainter'))
        .length;
    expect(marks, 3, reason: 'the three social marks are not drawn');
    expect(find.text('مواقيتُ الصلاة والأذانُ في كلِّ مكان'), findsOneWidget,
        reason: 'the Arabic line under the name is missing');
    expect(find.text('1448 هـ · 2026 م'), findsOneWidget);
  });

  // The owner asked for a light mode; this is the check that the switch is
  // wired to the palette rather than drawn on top of a dark app.
  testWidgets('the light switch repaints the app and is remembered', (t) async {
    kLightMode.value = false;
    addTearDown(() => kLightMode.value = false);
    await boot(t);
    final darkBg = T.bgBottom;
    await tab(t, 'المزيد');
    expect(find.text('الوضع الفاتح'), findsOneWidget);
    await t.tap(find.text('الوضع الفاتح'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(kLightMode.value, isTrue);
    expect(T.bgBottom, isNot(darkBg), reason: 'the palette did not switch');
    expect(t.widget<SwitchListTile>(find.byType(SwitchListTile)).value, isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('light'), isTrue);
  });

  // A stored choice has to survive a cold start, or the switch is a lie.
  testWidgets('the stored light choice comes back on the next launch', (t) async {
    kLightMode.value = false;
    addTearDown(() => kLightMode.value = false);
    await boot(t, extra: <String, Object>{'light': true});
    expect(kLightMode.value, isTrue, reason: 'the stored choice was not applied');
    expect(T.palette.brightness, Brightness.light);
  });

  // His standing rule for the screen: every sound gets a preview and an off.
  // It was said for the alert, then for the iqama, and neither was there.
  testWidgets('every sound on the prayer screen can be heard first', (t) async {
    await boot(t);
    await t.tap(find.byKey(const Key('prayer-الفجر')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));

    expect(find.text('اسمع الأذان'), findsOneWidget);
    expect(find.text('اسمع الإقامة'), findsOneWidget,
        reason: 'the iqama had no preview while every other sound did');
    expect(find.text('اسمع التنبيه'), findsOneWidget,
        reason: 'the pre-adhan alert had a switch and nothing to hear');
    expect(find.text('اسمع الدعاء'), findsOneWidget,
        reason: 'the du\'a had a switch and timing chips and nothing to hear');

    // The iqama's time and countdown are on the card even with its switch off:
    // that is what he asked for, and it was hidden behind the switch.
    expect(find.text('وقت الإقامة'), findsOneWidget);
  });

  // Sunrise must not offer an adhan at all. It opens its own screen, and it
  // starts with the sound: the owner asked for the explanatory block to be
  // deleted, not reworded.
  testWidgets('the sunrise row opens sunrise sounds, not an adhan', (t) async {
    await boot(t);
    await t.tap(find.byKey(const Key('prayer-الشروق')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));

    expect(find.textContaining('ليس صلاة'), findsNothing,
        reason: 'he asked for that sentence to be gone, not reworded');
    expect(find.text('صوت الشروق'), findsOneWidget);
    expect(find.text('اسمع الأذان'), findsNothing);
    expect(find.text('تغيير المؤذن'), findsNothing);
    expect(find.text('عصافير الفجر'), findsOneWidget);
    expect(find.text('اسمع الصوت'), findsOneWidget);

    // Choosing a sound and switching the alert on is stored, not just drawn.
    await t.tap(find.text('جوقة الفجر'));
    await t.pump();
    await t.tap(find.byKey(const Key('sunrise-on')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('sunrise.sound'), 'sunrise-dawn');
    expect(prefs.getBool('sunrise.on'), isTrue);
  });
}
