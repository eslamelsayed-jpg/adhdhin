// Prints what the app itself computes, for the accuracy check.
//
//   dart run tool/verify.dart 2026-12-08 EG:القاهرة,EG:الإسكندرية,SA:مكة المكرمة
//
// It uses the exact same code path as the app (PrayerEngine + the bundled
// gazetteer), never a separate library call, so the numbers it prints are the
// numbers the phone shows.
import 'dart:io';

import 'package:adhdhin/data/places.dart';
import 'package:adhdhin/data/prayer_engine.dart';
import 'package:timezone/timezone.dart' as tz;

void main(List<String> args) {
  final date = args.isNotEmpty ? DateTime.parse(args[0]) : DateTime.now();
  final queries = args.length > 1 ? args[1].split(',') : const <String>[];

  final places = Places.fromTsv(
    File('assets/data/countries.tsv').readAsStringSync(),
    File('assets/data/regions.tsv').readAsStringSync(),
    File('assets/data/cities.tsv').readAsStringSync(),
  );
  PrayerEngine.init();

  final rows = <String>[];
  for (final q in queries) {
    final parts = q.split(':');
    final iso = parts[0];
    final name = parts.length > 1 ? parts[1] : '';
    final match = places.cities.where((c) {
      if (c.countryIso != iso) return false;
      return c.nameAr == name || c.nameEn.toLowerCase() == name.toLowerCase();
    }).toList();
    if (match.isEmpty) {
      stderr.writeln('not found: $q');
      continue;
    }
    final place = match.first;
    // The date is the place's own calendar date, not the machine's: build
    // noon in the place's zone so a machine in another timezone cannot shift
    // the day and quietly change the numbers.
    final onDate = tz.TZDateTime(tz.getLocation(place.tz), date.year, date.month, date.day, 12);
    final day = PrayerEngine.forPlace(place, onDate: onDate);
    final times = [
      for (final e in day.entries)
        tz.TZDateTime.from(e.at, tz.getLocation(place.tz)),
    ];
    String hm(tz.TZDateTime t) =>
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    rows.add([
      iso,
      place.nameEn,
      place.nameAr,
      place.tz,
      PrayerMethods.arabicName[day.method] ?? day.method.name,
      place.lat.toStringAsFixed(4),
      place.lon.toStringAsFixed(4),
      times.map(hm).join(','),
    ].join('\t'));
  }
  stdout.writeln('iso\tcity_en\tcity_ar\ttz\tmethod\tlat\tlon\tfajr,sunrise,dhuhr,asr,maghrib,isha');
  for (final r in rows) {
    stdout.writeln(r);
  }
}
