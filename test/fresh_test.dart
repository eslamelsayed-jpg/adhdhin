import 'dart:convert';
import 'package:adhdhin/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('phone size, stored place', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{
      'auto': false,
      'place': jsonEncode(<String, Object>{
        'kind': 'city', 'cc': 'EG', 'a1': 'Cairo', 'en': 'Cairo', 'ar': 'القاهرة',
        'lat': 30.0626, 'lon': 31.2497, 'tz': 'Africa/Cairo', 'pop': 9500000,
      }),
    });
    await t.pumpWidget(const AdhdhinApp());
    for (var i = 0; i < 40; i++) {
      await t.pump(const Duration(milliseconds: 250));
    }
    debugPrint('NAVBAR: ${find.byType(NavigationBar).evaluate().length}');
    debugPrint('TEXTS: ${t.widgetList<Text>(find.byType(Text)).map((w) => w.data).take(6).toList()}');
  });
}
