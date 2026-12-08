// The Hijri date the app shows must agree with Umm al-Qura, and the ±1 day
// adjustment a moon-sighting difference calls for must move the date by
// exactly one day in both directions, across a month boundary too.
//
// The dates below were read from an independent Umm al-Qura calendar service
// (aladhan.com gToH, method HJCoSA) on 2026-12-08 and are the expected values.
import 'package:adhdhin/data/hijri_date.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('known Gregorian dates convert to the published Umm al-Qura date', () {
    const cases = <String, String>{
      '2026-06-06': '20 ذو الحجة 1447',
      '2026-11-20': '10 جمادى الثاني 1448',
      '2026-12-08': '28 جمادى الثاني 1448',
      '2026-12-09': '29 جمادى الثاني 1448',
      '2026-12-10': '1 رجب 1448',
      '2027-02-18': '11 رمضان 1448',
      '2027-03-19': '11 شوال 1448',
    };
    cases.forEach((date, expected) {
      final h = HijriDate.fromGregorian(DateTime.parse(date));
      expect('${h.day} ${h.monthName} ${h.year}', expected, reason: date);
    });
  });

  test('the one-day adjustment moves both ways, including over a month end', () {
    final d = DateTime(2026, 12, 9); // 29 Jumada al-Thani 1448
    final back = HijriDate.fromGregorian(d, shift: -1);
    final fwd = HijriDate.fromGregorian(d, shift: 1);
    expect('${back.day} ${back.month}', '28 6');
    expect('${fwd.day} ${fwd.month}', '1 7', reason: 'the 29th is the last day of the month');
    expect(fwd.year, 1448);
  });

  test('every month start is really the first day, and is 29 or 30 days', () {
    final today = HijriDate.fromGregorian(DateTime.now());
    for (var m = 1; m <= 12; m++) {
      final start = HijriDate.startOfMonth(today.year, m);
      final at = HijriDate.fromGregorian(start);
      expect(at.day, 1, reason: 'month $m starts on day ${at.day}');
      expect(at.month, m);
      expect(HijriDate.lengthOfMonth(today.year, m), anyOf(29, 30));
    }
  });
}
