import 'package:adhan/src/extensions/datetime.dart';

import 'date_components.dart';

/// See [CalendarUtil.rounding].
enum MinuteRounding {
  up,
  down,
  nearest,

  /// No rounding at all: the exact computed instant, seconds kept. Used by the
  /// calibration tools that compare this engine against a published table.
  none,
}

class CalendarUtil {
  /// Whether or not a year is a leap year (has 366 days)
  ///
  /// [year] the year
  /// return [bool] whether or not its a leap year
  static bool isLeapYear(int year) {
    return year % 4 == 0 && !(year % 100 == 0 && year % 400 != 0);
  }

  /// Date and time with a rounded minute
  ///
  /// This returns a date with the seconds rounded and added to the minute
  /// [when] the date and time
  /// return [DateTime] and time with 0 seconds and minutes including rounded seconds
  /// How a published table turns a computed instant into the minute it prints.
  ///
  /// Authorities differ. Egypt, Saudi Arabia and Turkey print the minute the
  /// time begins, so 11:47:38 is published as 11:47. Others round to nearest.
  /// The default here is [MinuteRounding.up]: a table that shows a prayer a
  /// minute before it has actually entered is a worse error than one that
  /// shows it a minute after, so anything unverified errs late.
  static MinuteRounding rounding = MinuteRounding.up;

  static DateTime roundedMinute(DateTime when) {
    final base = when.copyWith(second: 0, millisecond: 0, microsecond: 0);
    final hasFraction = when.second != 0 || when.millisecond != 0 || when.microsecond != 0;
    switch (rounding) {
      case MinuteRounding.down:
        return base;
      case MinuteRounding.up:
        return hasFraction ? base.add(const Duration(minutes: 1)) : base;
      case MinuteRounding.nearest:
        return when.second >= 30 ? base.add(const Duration(minutes: 1)) : base;
      case MinuteRounding.none:
        return when;
    }
  }

  /// Gets a UTC DateTime for the particular date
  ///
  /// [components] the date components
  /// return [DateTime] with a time set to 00:00:00 at utc
  static DateTime resolveTimeByDateComponents(DateComponents components) {
    return resolveTime(components.year, components.month, components.day);
  }

  /// Gets UTC DateTime for the particular date
  ///
  /// [year] the year
  /// [month] the month
  /// [day] the day
  /// return [DateTime] with a time set to 00:00:00 at utc
  static DateTime resolveTime(int year, int month, int day) {
    return DateTime.utc(year, month, day, 0, 0, 0);
  }
}
