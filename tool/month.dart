// Prints a whole month of the app's own times, one CSV row per day:
//
//   dart run tool/month.dart EG:القاهرة 2026-12
//
// Same code path as the app, same place lookup as tool/verify.dart, so the
// numbers can be diffed against a published table.
import 'dart:io';

import 'package:adhdhin/data/places.dart';
import 'package:adhdhin/data/prayer_engine.dart';
import 'package:timezone/timezone.dart' as tz;

void main(List<String> args) {
  if (args.length < 2) {
    stderr.writeln('usage: dart run tool/month.dart CC:city yyyy-mm');
    exit(64);
  }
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

  final match = places.cities.where((c) {
    if (c.countryIso != iso) return false;
    return c.nameAr == name || c.nameEn.toLowerCase() == name.toLowerCase();
  }).toList();
  if (match.isEmpty) {
    stderr.writeln('not found: ${args[0]}');
    exit(66);
  }
  final place = match.first;
  final location = tz.getLocation(place.tz);
  final days = DateTime(year, month + 1, 0).day;

  for (var d = 1; d <= days; d++) {
    final onDate = tz.TZDateTime(location, year, month, d, 12);
    final day = PrayerEngine.forPlace(place, onDate: onDate);
    final times = <tz.TZDateTime>[
      for (final e in day.entries) tz.TZDateTime.from(e.at, location),
    ].map((t) =>
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:${t.second.toString().padLeft(2, '0')}');
    final stamp = '$year-${month.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
    stdout.writeln([stamp, ...times].join(','));
  }
}
