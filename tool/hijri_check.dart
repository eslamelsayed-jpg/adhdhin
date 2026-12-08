// Prints the Hijri date this app shows for the given Gregorian dates, plus
// the start and length of the Hijri months around them.
import 'package:adhdhin/data/hijri_date.dart';

void main(List<String> args) {
  for (final a in args) {
    final d = DateTime.parse(a);
    final h = HijriDate.fromGregorian(d);
    print('$a -> ${h.label}  (month length ${h.monthLength})');
  }
  final today = HijriDate.fromGregorian(DateTime.now());
  for (var m = today.month; m <= today.month + 2; m++) {
    final mm = m > 12 ? m - 12 : m;
    final yy = m > 12 ? today.year + 1 : today.year;
    final start = HijriDate.startOfMonth(yy, mm);
    final len = HijriDate.lengthOfMonth(yy, mm);
    print('month $yy-$mm starts ${start.toIso8601String().substring(0, 10)} and is $len days');
  }
}
