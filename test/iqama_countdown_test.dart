// His last item, by voice: the iqama countdown, directly under the iqama time.
//
// It has to be a clock, not a sentence frozen at the moment the screen was
// built, and it only exists in the window where it means something: the adhan
// has begun and the iqama has not.
import 'dart:convert';

import 'package:adhdhin/data/after_adhan.dart';
import 'package:adhdhin/features/adhan/prayer_adhan_screen.dart';
import 'package:adhdhin/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _prefs({required bool iqamaOn}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'auto': false,
    'place': jsonEncode(<String, Object>{
      'kind': 'city', 'cc': 'EG', 'a1': 'Cairo', 'en': 'Cairo', 'ar': 'القاهرة',
      'lat': 30.0626, 'lon': 31.2497, 'tz': 'Africa/Cairo', 'pop': 9500000,
    }),
    AfterAdhan.iqamaOnKey: iqamaOn,
  });
}

Future<void> _pumpScreen(WidgetTester t, DateTime at) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3.0;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: PrayerAdhanScreen(prayerNameAr: 'العصر', at: at),
    ),
  );
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  testWidgets('inside the window the time carries a countdown that moves',
      (t) async {
    await _prefs(iqamaOn: true);
    // The adhan began a minute ago, the iqama is fifteen minutes after it.
    await _pumpScreen(t, DateTime.now().subtract(const Duration(minutes: 1)));

    expect(find.text('وقت الإقامة'), findsOneWidget);
    final first = t
        .widgetList<Text>(find.textContaining(RegExp(r'بعد [٠-٩]+:')))
        .map((w) => w.data)
        .toList();
    expect(first, isNotEmpty,
        reason: 'the iqama time had no countdown under it');

    // Three real seconds later the number is not the one it was. Real time,
    // not fake time: the countdown reads the clock, which is the point.
    await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 3)));
    await t.pump(const Duration(seconds: 1));
    final second = t
        .widgetList<Text>(find.textContaining(RegExp(r'بعد [٠-٩]+:')))
        .map((w) => w.data)
        .toList();
    expect(second, isNot(equals(first)),
        reason: 'the countdown was frozen, not ticking');
  });

  testWidgets('with the iqama off the time is there and nothing counts',
      (t) async {
    await _prefs(iqamaOn: false);
    await _pumpScreen(t, DateTime.now().subtract(const Duration(minutes: 1)));
    expect(find.text('وقت الإقامة'), findsOneWidget,
        reason: 'the time belongs to the prayer, not to the switch');
    expect(find.textContaining(RegExp(r'بعد [٠-٩]+:')), findsNothing);
  });
}
