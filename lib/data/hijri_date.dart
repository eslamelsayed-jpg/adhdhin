import 'package:hijri/hijri_calendar.dart';

/// Hijri dates from the Umm al-Qura calendar, the one Saudi Arabia publishes
/// and the one printed on Saudi calendars. HijriCalendar keeps the month
/// lengths for the range it covers, so this is a real calendar, not an
/// arithmetic approximation.
class HijriDate {
  const HijriDate({
    required this.year,
    required this.month,
    required this.day,
    required this.monthName,
    required this.monthLength,
  });

  final int year;
  final int month;
  final int day;
  final String monthName;
  final int monthLength;

  static bool _ready = false;

  static void init() {
    if (_ready) return;
    HijriCalendar.setLocal('ar');
    _ready = true;
  }

  /// [shift] moves the date by whole days, which is the ±1 the moon sighting
  /// sometimes needs. It is applied to the Gregorian date, not to the Hijri
  /// number, so month boundaries stay consistent.
  factory HijriDate.fromGregorian(DateTime gregorian, {int shift = 0}) {
    init();
    final g = DateTime(gregorian.year, gregorian.month, gregorian.day)
        .add(Duration(days: shift));
    final c = HijriCalendar.fromDate(g);
    return HijriDate(
      year: c.hYear,
      month: c.hMonth,
      day: c.hDay,
      monthName: c.longMonthName,
      monthLength: c.lengthOfMonth,
    );
  }

  String get label => '$day $monthName $year هـ';

  /// The Gregorian date a given Hijri month starts on.
  ///
  /// Found by walking day by day from today rather than by a conversion call,
  /// so it uses exactly the same calendar the rest of the app reads and cannot
  /// drift from it.
  static DateTime startOfMonth(int year, int month, {int shift = 0}) {
    init();
    final today = DateTime.now();
    // Walk backwards first: the month the calendar is showing has usually
    // already started, and walking forward from today would only ever find a
    // month that has not begun yet and fall through to today's date. A year
    // and a half of days covers every month of this Hijri year and the next.
    var probe = DateTime(today.year, today.month, today.day);
    for (var i = 0; i < 800; i++) {
      final c = HijriCalendar.fromDate(probe);
      if (c.hYear == year && c.hMonth == month && c.hDay == 1) {
        return probe.add(Duration(days: shift));
      }
      probe = probe.subtract(const Duration(days: 1));
    }
    probe = DateTime(today.year, today.month, today.day);
    for (var i = 0; i < 800; i++) {
      final c = HijriCalendar.fromDate(probe);
      if (c.hYear == year && c.hMonth == month && c.hDay == 1) {
        return probe.add(Duration(days: shift));
      }
      probe = probe.add(const Duration(days: 1));
    }
    return today;
  }

  /// How many days the given Hijri month has, measured between the first day
  /// of this month and the first day of the next one.
  static int lengthOfMonth(int year, int month) {
    init();
    final start = startOfMonth(year, month);
    final nextYear = month == 12 ? year + 1 : year;
    final nextMonth = month == 12 ? 1 : month + 1;
    final next = startOfMonth(nextYear, nextMonth);
    final days = DateTime(next.year, next.month, next.day)
        .difference(DateTime(start.year, start.month, start.day))
        .inDays;
    return days == 29 || days == 30 ? days : HijriCalendar.fromDate(start).lengthOfMonth;
  }
}
