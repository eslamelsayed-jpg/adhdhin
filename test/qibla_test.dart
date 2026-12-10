// The qibla screen he said did nothing. These tests hold the parts that make
// it do something: the bearing, the declination, the needle, and what the
// screen says when the phone has no compass at all.
import 'package:adhdhin/data/declination.dart';
import 'package:adhdhin/data/places.dart';
import 'package:adhdhin/data/qibla_math.dart';
import 'package:adhdhin/features/qibla/qibla_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('bearing to the Kaaba', () {
    void near(String name, double lat, double lon, double expected) {
      test(name, () {
        expect(Qibla.bearing(lat, lon), closeTo(expected, 0.3));
      });
    }

    near('Cairo', 30.0626, 31.2497, 136.2);
    near('Alexandria', 31.2, 29.9187, 135.4);
    near('Jakarta', -6.2, 106.8, 295.2);
    near('New York', 40.7128, -74.006, 58.5);
    near('London', 51.5074, -0.1278, 119.0);

    test('distance from Cairo is about 1290 km', () {
      expect(Qibla.distanceKm(30.0626, 31.2497), closeTo(1290, 30));
    });
  });

  group('heading and needle', () {
    test('declination is added to a magnetic heading', () {
      expect(Qibla.trueHeading(100, 4.7), closeTo(104.7, 0.001));
      expect(Qibla.trueHeading(357, 4.7), closeTo(1.7, 0.001));
    });

    test('the needle sits at the bearing minus the way the phone faces', () {
      expect(Qibla.needleOnScreen(136.2, 104.7), closeTo(31.5, 0.001));
      expect(Qibla.needleOnScreen(20, 350), closeTo(30, 0.001));
    });

    test('smoothing follows the short way round, not through zero', () {
      expect(Qibla.shortestTurn(350, 10), closeTo(20, 0.001));
      expect(Qibla.shortestTurn(10, 350), closeTo(-20, 0.001));
      final s = Qibla.smooth(350, 10);
      expect(s > 350 || s < 10, isTrue, reason: 'smoothed to $s');
    });
  });

  group('magnetic declination', () {
    test('before the table is loaded it is zero, not a guess', () {
      expect(Declination.ready, isFalse);
      expect(Declination.at(30.06, 31.25), 0);
    });

    test('after loading it matches the world magnetic model', () async {
      await Declination.load();
      expect(Declination.ready, isTrue);
      // Egypt sits a few degrees east of magnetic north; this is the error an
      // uncorrected needle shows.
      expect(Declination.at(30.0626, 31.2497), closeTo(4.8, 0.4));
      expect(Declination.at(31.2, 29.9187), closeTo(4.8, 0.5));
      expect(Declination.at(51.5074, -0.1278), closeTo(1.2, 0.6));
      expect(Declination.at(40.7128, -74.006), closeTo(-12.5, 0.7));
      // The poles are clamped rather than extrapolated wildly.
      expect(Declination.at(89.9, 0).isFinite, isTrue);
    });
  });

  testWidgets('with no compass the screen gives the number, not a dead needle',
      (t) async {
    const place = Place(
      kind: PlaceKind.city,
      countryIso: 'EG',
      admin1: 'Cairo',
      nameEn: 'Cairo',
      nameAr: 'القاهرة',
      lat: 30.0626,
      lon: 31.2497,
      tz: 'Africa/Cairo',
      population: 9500000,
    );
    await t.pumpWidget(const MaterialApp(home: QiblaScreen(place: place)));
    await t.pump(const Duration(seconds: 5));
    await t.pump();

    expect(find.text('136° من الشمال'), findsOneWidget);
    expect(
      find.textContaining('لا يرسل قراءة بوصلة'),
      findsOneWidget,
      reason: 'the fallback instruction never appeared',
    );
  });

  testWidgets('a compass heading turns the dial and can reach alignment',
      (t) async {
    const place = Place(
      kind: PlaceKind.city,
      countryIso: 'EG',
      admin1: 'Cairo',
      nameEn: 'Cairo',
      nameAr: 'القاهرة',
      lat: 30.0626,
      lon: 31.2497,
      tz: 'Africa/Cairo',
      population: 9500000,
    );
    addTearDown(() => QiblaScreen.debugHeading = null);

    // Facing the qibla: the screen says so, and nothing tells the user to turn
    // the phone by hand.
    QiblaScreen.debugHeading = 136.2;
    await t.pumpWidget(const MaterialApp(home: QiblaScreen(place: place)));
    await t.pump(const Duration(milliseconds: 200));
    expect(find.text('أنت في اتجاه القبلة'), findsOneWidget);
    expect(find.text('مضبوط'), findsOneWidget);
    expect(find.textContaining('لا يرسل قراءة بوصلة'), findsNothing);

    // Facing somewhere else: the dial is live, the needle is off-centre, and
    // the screen does not claim alignment.
    QiblaScreen.debugHeading = 100;
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
    await t.pumpWidget(const MaterialApp(home: QiblaScreen(place: place)));
    await t.pump(const Duration(milliseconds: 200));
    expect(find.text('أنت في اتجاه القبلة'), findsNothing);
    expect(find.text('يدور مع الهاتف'), findsOneWidget);
    expect(find.text('136° من الشمال'), findsOneWidget);
  });
}
