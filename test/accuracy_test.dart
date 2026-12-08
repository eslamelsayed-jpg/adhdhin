// The rule this file guards: a prayer time is never shown before it has
// entered. Rounding may only move a shown minute later, or at most half a
// minute earlier, and never by a whole minute. It is checked at Egypt's two
// daylight-saving edges, at ordinary latitudes, and at two high latitudes
// where the night is divided instead of an angle being used.
import 'package:adhan/adhan.dart';
import 'package:adhdhin/data/places.dart';
import 'package:adhdhin/data/prayer_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/timezone.dart' as tz;

const _names = ['Fajr', 'Sunrise', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];

Place _p(String iso, String en, double lat, double lon, String zone) => Place(
      kind: PlaceKind.city,
      countryIso: iso,
      admin1: '',
      nameEn: en,
      nameAr: en,
      lat: lat,
      lon: lon,
      tz: zone,
      population: 1,
    );

final _places = <Place>[
  _p('EG', 'Cairo', 30.0626, 31.2497, 'Africa/Cairo'),
  _p('EG', 'Alexandria', 31.2001, 29.9187, 'Africa/Cairo'),
  _p('EG', 'Aswan', 24.0889, 32.8998, 'Africa/Cairo'),
  _p('SA', 'Makkah', 21.4225, 39.8262, 'Asia/Riyadh'),
  _p('GB', 'London', 51.5072, -0.1276, 'Europe/London'),
  _p('US', 'New York', 40.7128, -74.0060, 'America/New_York'),
  _p('IS', 'Reykjavik', 64.1466, -21.9426, 'Atlantic/Reykjavik'),
  _p('NO', 'Tromso', 69.6492, 18.9553, 'Europe/Oslo'),
];

// The two Egyptian daylight-saving edges, both sides, plus ordinary dates and
// midsummer/midwinter at the high latitudes.
final _dates = <DateTime>[
  DateTime(2026, 4, 23),
  DateTime(2026, 4, 30),
  DateTime(2026, 6, 21),
  DateTime(2026, 10, 29),
  DateTime(2026, 11, 5),
  DateTime(2026, 12, 21),
];

List<tz.TZDateTime> _times(Place place, DateTime date, MinuteRounding rounding) {
  CalendarUtil.rounding = rounding;
  final location = tz.getLocation(place.tz);
  final onDate = tz.TZDateTime(location, date.year, date.month, date.day, 12);
  final day = PrayerEngine.forPlace(place, onDate: onDate);
  return [for (var i = 0; i < 6; i++) day.local(i)];
}

void main() {
  PrayerEngine.init();

  test('a shown prayer time is never a whole minute before the exact instant', () {
    final rows = <String>[];
    for (final place in _places) {
      for (final date in _dates) {
        final raw = _times(place, date, MinuteRounding.none);
        final shown = _times(place, date, PrayerMethods.roundingFor(place.countryIso));
        for (var i = 0; i < 6; i++) {
          final drift = shown[i].difference(raw[i]).inSeconds;
          // Half a minute of rounding slack, and only ever on the early side
          // by that much. A whole minute early is the failure this catches.
          expect(drift, greaterThanOrEqualTo(-30),
              reason: '${place.nameEn} ${_names[i]} ${date.toIso8601String()} '
                  'shown ${shown[i]} before exact ${raw[i]}');
          expect(drift, lessThan(60),
              reason: '${place.nameEn} ${_names[i]} shown a minute late');
          if (place.countryIso != 'EG' && place.countryIso != 'SD') {
            // Everywhere else rounds up, so the shown minute is the exact
            // instant or later, never earlier.
            expect(drift, greaterThanOrEqualTo(0),
                reason: '${place.nameEn} ${_names[i]} rounds up, so it may not be early');
          }
          if (i > 0) {
            expect(shown[i].isAfter(shown[i - 1]), isTrue,
                reason: '${place.nameEn} ${date.toIso8601String()} out of order at ${_names[i]}');
          }
        }
        final offH = tz
                .getLocation(place.tz)
                .timeZone(date.millisecondsSinceEpoch)
                .offset
                .inMinutes /
            60;
        rows.add('${place.nameEn.padRight(11)} ${date.toIso8601String().substring(0, 10)} '
            'UTC${offH >= 0 ? '+' : ''}${offH.toStringAsFixed(0).padLeft(2, '0')} '
            '${shown.map((t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}').join(' ')}');
      }
    }
    // ignore: avoid_print
    print(rows.join('\n'));
  });

  test('Egypt switches offset at both edges and the zone is read per date', () {
    final cairo = _places.first;
    final summer = _times(cairo, DateTime(2026, 6, 21), MinuteRounding.nearest);
    final winter = _times(cairo, DateTime(2026, 12, 21), MinuteRounding.nearest);
    expect(summer.first.timeZoneOffset, const Duration(hours: 3));
    expect(winter.first.timeZoneOffset, const Duration(hours: 2));
    // The 23rd and the 30th of April sit on either side of the change, so the
    // Fajr hour moves by one while the clock itself stays put.
    final before = _times(cairo, DateTime(2026, 4, 23), MinuteRounding.nearest);
    final after = _times(cairo, DateTime(2026, 4, 30), MinuteRounding.nearest);
    expect(before.first.timeZoneOffset, const Duration(hours: 2));
    expect(after.first.timeZoneOffset, const Duration(hours: 3));
    final lateOct = _times(cairo, DateTime(2026, 10, 29), MinuteRounding.nearest);
    final earlyNov = _times(cairo, DateTime(2026, 11, 5), MinuteRounding.nearest);
    expect(lateOct.first.timeZoneOffset, const Duration(hours: 3));
    expect(earlyNov.first.timeZoneOffset, const Duration(hours: 2));
  });

  test('a polar day yields times instead of failing, and says it is approximate', () {
    final tromso = _places.last;
    final cairo = _places.first;
    for (final date in [DateTime(2026, 6, 21), DateTime(2026, 7, 15), DateTime(2026, 12, 21)]) {
      CalendarUtil.rounding = MinuteRounding.up;
      final location = tz.getLocation(tromso.tz);
      final day = PrayerEngine.forPlace(tromso,
          onDate: tz.TZDateTime(location, date.year, date.month, date.day, 12));
      expect(day.approximate, isTrue,
          reason: 'Tromso ${date.toIso8601String().substring(0, 10)} has no night and must be marked approximate');
      final shown = [for (var i = 0; i < 6; i++) day.local(i)];
      for (var i = 1; i < 6; i++) {
        expect(shown[i].isAfter(shown[i - 1]), isTrue,
            reason: 'Tromso ${date.toIso8601String().substring(0, 10)} out of order at ${_names[i]}');
      }
    }
    CalendarUtil.rounding = MinuteRounding.nearest;
    final cairoDay = PrayerEngine.forPlace(cairo,
        onDate: tz.TZDateTime(tz.getLocation(cairo.tz), 2026, 6, 21, 12));
    expect(cairoDay.approximate, isFalse, reason: 'Cairo must never take the fallback');
  });
}
