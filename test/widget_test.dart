import 'package:adhan/adhan.dart' show CalculationMethod;
import 'package:adhdhin/data/places.dart';
import 'package:adhdhin/data/prayer_engine.dart';
import 'package:adhdhin/features/about/about_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Place _place({
  required String cc,
  required String name,
  required double lat,
  required double lon,
  required String tz,
}) =>
    Place(
      kind: PlaceKind.city,
      countryIso: cc,
      admin1: '',
      nameEn: name,
      nameAr: '',
      lat: lat,
      lon: lon,
      tz: tz,
      population: 0,
    );

void main() {
  setUpAll(PrayerEngine.init);

  test('each country gets its own calculation method', () {
    final cases = {
      'EG': CalculationMethod.egyptian,
      'SA': CalculationMethod.umm_al_qura,
      'AE': CalculationMethod.dubai,
      'US': CalculationMethod.north_america,
      'GB': CalculationMethod.moon_sighting_committee,
      'PK': CalculationMethod.karachi,
      'TR': CalculationMethod.turkey,
      'DE': CalculationMethod.muslim_world_league,
    };
    cases.forEach((iso, expected) {
      expect(PrayerMethods.methodFor(iso), expected, reason: iso);
    });
  });

  test('Cairo returns six entries in the Egyptian method', () {
    final day = PrayerEngine.forPlace(
      _place(cc: 'EG', name: 'Cairo', lat: 30.0444, lon: 31.2357, tz: 'Africa/Cairo'),
      onDate: DateTime.utc(2026, 12, 8, 9),
    );
    expect(day.entries.length, 6);
    expect(day.method, CalculationMethod.egyptian);
    expect(day.entries.first.nameAr, 'الفجر');
    for (var i = 1; i < day.entries.length; i++) {
      expect(day.entries[i].at.isAfter(day.entries[i - 1].at), isTrue);
    }
  });

  test('summer and winter are read from the tz database, not an offset', () {
    final cairo = _place(
        cc: 'EG', name: 'Cairo', lat: 30.0444, lon: 31.2357, tz: 'Africa/Cairo');
    final winter = PrayerEngine.forPlace(cairo, onDate: DateTime.utc(2026, 1, 15, 9));
    final summer = PrayerEngine.forPlace(cairo, onDate: DateTime.utc(2026, 7, 15, 9));
    // Egypt runs DST in 2026: the same wall-clock rule yields a different UTC
    // offset in July than in January.
    final winterOffset = winter.local(2).timeZoneOffset;
    final summerOffset = summer.local(2).timeZoneOffset;
    expect(winterOffset, isNot(equals(summerOffset)));
  });

  testWidgets('About screen renders the locked copy', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const AboutScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('عن التطبيق'), findsOneWidget);
    expect(find.text('أذِّن'), findsOneWidget);
    expect(find.text('A D H D H I N'), findsOneWidget);
    expect(find.text('فيسبوك'), findsOneWidget);
  });
}
