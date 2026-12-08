// Prints the engine's exact instants (no minute rounding) for one month, so a
// published table can be compared second by second:
//
//   dart run tool/raw.dart EG:القاهرة 2026-12
import 'dart:io';

import 'package:adhan/adhan.dart';
import 'package:adhdhin/data/places.dart';
import 'package:adhdhin/data/prayer_engine.dart';
import 'package:timezone/timezone.dart' as tz;

void main(List<String> args) {
  final parts = args[0].split(':');
  final iso = parts[0];
  final name = parts.length > 1 ? parts[1] : '';
  final ym = args[1].split('-');
  final year = int.parse(ym[0]);
  final month = int.parse(ym[1]);

  final places = Places.fromTsv(
    File('assets/data/countries.tsv').readAsStringSync(),
    File('assets/data/regions.tsv').readAsStringSync(),
    File('assets/data/cities.tsv').readAsStringSync(),
  );
  PrayerEngine.init();
  final place = places.cities.firstWhere((c) => c.countryIso == iso && (c.nameAr == name || c.nameEn.toLowerCase() == name.toLowerCase()));
  final location = tz.getLocation(place.tz);
  CalendarUtil.rounding = MinuteRounding.none;
  final params = PrayerMethods.methodFor(iso).getParameters();
  params.madhab = PrayerMethods.madhabFor(iso);
  params.highLatitudeRule = PrayerEngine.highLatitudeRuleFor(place.lat);
  final coordinates = Coordinates(place.lat, place.lon, validate: true);
  final days = DateTime(year, month + 1, 0).day;
  for (var d = 1; d <= days; d++) {
    final times = PrayerTimes(coordinates, DateComponents(year, month, d), params);
    final raw = [times.fajr, times.sunrise, times.dhuhr, times.asr, times.maghrib, times.isha];
    final cells = raw.map((t) {
      final l = tz.TZDateTime.from(t, location);
      return '${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}:${l.second.toString().padLeft(2, '0')}';
    });
    stdout.writeln(['$year-${month.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}', ...cells].join(','));
  }
}
