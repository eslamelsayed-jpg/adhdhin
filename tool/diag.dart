import 'package:adhan/adhan.dart';
import 'package:adhdhin/data/places.dart';
import 'package:adhdhin/data/prayer_engine.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  PrayerEngine.init();
  final cases = <List<Object>>[
    ['Tromso', 69.6492, 18.9553, 'Europe/Oslo', 'NO'],
    ['Reykjavik', 64.1466, -21.9426, 'Atlantic/Reykjavik', 'IS'],
    ['Cairo', 30.0626, 31.2497, 'Africa/Cairo', 'EG'],
    ['London', 51.5072, -0.1276, 'Europe/London', 'GB'],
  ];
  for (final c in cases) {
    final p = Place(kind: PlaceKind.city, countryIso: c[4] as String, admin1: '', nameEn: c[0] as String, nameAr: '', lat: c[1] as double, lon: c[2] as double, tz: c[3] as String, population: 1);
    for (final d in [DateTime(2026, 6, 21), DateTime(2026, 12, 21), DateTime(2026, 5, 1), DateTime(2026, 7, 15)]) {
      for (final r in [MinuteRounding.none, MinuteRounding.up]) {
        CalendarUtil.rounding = r;
        try {
          final day = PrayerEngine.forPlace(p, onDate: tz.TZDateTime(tz.getLocation(p.tz), d.year, d.month, d.day, 12));
          final s = [for (var i = 0; i < 6; i++) day.local(i)].map((t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}').join(' ');
          print('${c[0]} ${d.toIso8601String().substring(0, 10)} ${r.name}: $s');
        } catch (e) {
          print('${c[0]} ${d.toIso8601String().substring(0, 10)} ${r.name}: THREW $e');
        }
      }
    }
  }
}
