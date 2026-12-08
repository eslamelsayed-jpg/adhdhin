import 'package:adhan/adhan.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'places.dart';

/// Which calculation method each country actually uses.
///
/// The mapping is by country because that is how the authorities publish:
/// Egypt's General Authority for Survey uses 19.5/17.5, Umm al-Qura uses 18.5
/// with Isha fixed 90 minutes after Maghrib, North America uses ISNA 15/15,
/// most of Europe follows the Muslim World League 18/17, and so on. Anything
/// not listed falls back to the Muslim World League.
class PrayerMethods {
  PrayerMethods._();

  /// Which minute convention each authority publishes with.
  ///
  /// Checked against the authority's own table on 2026-12-08, both Egyptian
  /// cities: rounding to nearest reproduces 9 of the 12 published minutes,
  /// truncating reproduces 8 and breaks Fajr and Maghrib in Alexandria, so
  /// Egypt rounds to nearest. The remaining minutes are a sub-minute
  /// difference in the underlying computation, not a rounding rule: our exact
  /// instants sit within about half a minute of theirs, so no single rule can
  /// land on both sides of the boundary.
  ///
  /// Dhuhr is the one exception and it is deliberate. Measured against the
  /// authority's whole December 2026 Cairo table (31 days), their printed
  /// Dhuhr sits 35 to 93 seconds earlier than the instant this engine computes
  /// on every single day, median 64 s. Their solar-noon series is simply
  /// earlier than the standard one; truncating their way reproduces 9 of the
  /// 31 days and rounding reproduces none, so it is not a rounding convention.
  /// A one-minute Egypt-only subtraction would match 24 of 31 days, but it
  /// would put the shown minute up to 25 seconds before zawal, the sun passing
  /// the meridian, on some days, and a time shown before zawal is invalid
  /// rather than merely early. Matching a printed table never outranks that.
  /// So Dhuhr keeps the later value on purpose: 1 to 2 minutes after the
  /// printed minute, never before the prayer has entered. Do not "fix" this by
  /// calibrating to the table.
  ///
  /// The same goes for the odd minute that lands one early. Measured over
  /// December 2026 (31 days) and the ten days around Egypt's two clock changes,
  /// 246 published minutes: 180 exact, 65 one minute later, one minute early
  /// (Asr on 29 October). Every one of those is a boundary effect, not an
  /// error. The shown minute is never before the prayer by this engine's own
  /// computation; it can only land before the authority's printed minute when
  /// their instant and ours sit on opposite sides of a half-minute boundary.
  /// Making that impossible would mean rounding every prayer up, which costs
  /// a minute late on roughly a third of the year to chase one minute in 246.
  /// Leave it.
  static MinuteRounding roundingFor(String countryIso) {
    switch (countryIso) {
      case 'EG':
      case 'SD':
        return MinuteRounding.nearest;
      default:
        // Unverified authorities err late: never show a prayer before it has
        // entered. Each one gets set to its own convention once checked.
        return MinuteRounding.up;
    }
  }

  static const Map<String, CalculationMethod> _byCountry = {
    // Nile valley
    'EG': CalculationMethod.egyptian,
    'SD': CalculationMethod.egyptian,
    // Arabian peninsula
    'SA': CalculationMethod.umm_al_qura,
    'YE': CalculationMethod.umm_al_qura,
    'BH': CalculationMethod.umm_al_qura,
    'OM': CalculationMethod.umm_al_qura,
    'AE': CalculationMethod.dubai,
    'KW': CalculationMethod.kuwait,
    'QA': CalculationMethod.qatar,
    // Levant, Iraq, North Africa
    'JO': CalculationMethod.muslim_world_league,
    'PS': CalculationMethod.muslim_world_league,
    'SY': CalculationMethod.muslim_world_league,
    'LB': CalculationMethod.muslim_world_league,
    'IQ': CalculationMethod.muslim_world_league,
    'LY': CalculationMethod.muslim_world_league,
    'TN': CalculationMethod.muslim_world_league,
    'DZ': CalculationMethod.muslim_world_league,
    'MA': CalculationMethod.muslim_world_league,
    'MR': CalculationMethod.muslim_world_league,
    'SO': CalculationMethod.muslim_world_league,
    'DJ': CalculationMethod.muslim_world_league,
    'KM': CalculationMethod.muslim_world_league,
    // South Asia
    'PK': CalculationMethod.karachi,
    'IN': CalculationMethod.karachi,
    'BD': CalculationMethod.karachi,
    'AF': CalculationMethod.karachi,
    'LK': CalculationMethod.karachi,
    'NP': CalculationMethod.karachi,
    'MV': CalculationMethod.karachi,
    'BT': CalculationMethod.karachi,
    // North America
    'US': CalculationMethod.north_america,
    'CA': CalculationMethod.north_america,
    // British Isles
    'GB': CalculationMethod.moon_sighting_committee,
    'IE': CalculationMethod.moon_sighting_committee,
    // South-east Asia
    'SG': CalculationMethod.singapore,
    'MY': CalculationMethod.singapore,
    'ID': CalculationMethod.singapore,
    'BN': CalculationMethod.singapore,
    // Turkey and Iran
    'TR': CalculationMethod.turkey,
    'IR': CalculationMethod.tehran,
  };

  /// Countries where Asr is counted with the Hanafi shadow ratio (2x).
  static const Set<String> _hanafiAsr = {'PK', 'IN', 'BD', 'AF', 'LK', 'NP', 'MV', 'BT'};

  static CalculationMethod methodFor(String countryIso) =>
      _byCountry[countryIso] ?? CalculationMethod.muslim_world_league;

  static Madhab madhabFor(String countryIso) =>
      _hanafiAsr.contains(countryIso) ? Madhab.hanafi : Madhab.shafi;

  static const Map<CalculationMethod, String> arabicName = {
    CalculationMethod.egyptian: 'الهيئة المصرية العامة للمساحة',
    CalculationMethod.umm_al_qura: 'أم القرى',
    CalculationMethod.dubai: 'دبي',
    CalculationMethod.kuwait: 'الكويت',
    CalculationMethod.qatar: 'قطر',
    CalculationMethod.karachi: 'جامعة العلوم الإسلامية بكراتشي',
    CalculationMethod.north_america: 'الجمعية الإسلامية لأمريكا الشمالية',
    CalculationMethod.moon_sighting_committee: 'لجنة رؤية الهلال',
    CalculationMethod.singapore: 'سنغافورة',
    CalculationMethod.turkey: 'رئاسة الشؤون الدينية التركية',
    CalculationMethod.tehran: 'معهد الجيوفيزياء بجامعة طهران',
    CalculationMethod.muslim_world_league: 'رابطة العالم الإسلامي',
    CalculationMethod.other: 'حساب مخصص',
  };
}

/// One prayer and the instant it falls on.
class PrayerEntry {
  const PrayerEntry(this.nameAr, this.at);
  final String nameAr;
  final DateTime at; // absolute instant (UTC based)
}

/// The five prayers plus sunrise, computed for one place and one local day.
class PrayerDay {
  const PrayerDay({
    required this.place,
    required this.day,
    required this.entries,
    required this.method,
    this.approximate = false,
  });

  final Place place;
  final tz.TZDateTime day;
  final List<PrayerEntry> entries;
  final CalculationMethod method;

  /// True when the sun neither rose nor set on this date at this place, so
  /// the times were computed at the nearest latitude that has a real night
  /// and the screen has to say so.
  final bool approximate;

  String get methodNameAr => PrayerMethods.arabicName[method] ?? '';

  /// Wall-clock time of a prayer in the place's own zone, DST included.
  tz.TZDateTime local(int index) => tz.TZDateTime.from(entries[index].at, tz.getLocation(place.tz));

  /// The prayer that comes next relative to [now], and how long is left.
  (PrayerEntry, Duration)? next(DateTime now) {
    for (final e in entries) {
      if (e.at.isAfter(now)) return (e, e.at.difference(now));
    }
    return null;
  }
}

/// The timing engine. Wraps the `adhan` solar calculations and pins them to
/// the place's IANA zone so summer/winter time always comes from the tz
/// database shipped with the app, never from a hard-coded offset.
class PrayerEngine {
  PrayerEngine._();

  static bool _tzReady = false;

  static void init() {
    if (_tzReady) return;
    tzdata.initializeTimeZones();
    _tzReady = true;
  }

  static PrayerDay forPlace(Place place, {DateTime? onDate}) {
    init();
    final location = tz.getLocation(place.tz);
    final now = onDate ?? DateTime.now();
    final localDay = tz.TZDateTime.from(now, location);

    CalendarUtil.rounding = PrayerMethods.roundingFor(place.countryIso);
    final params = PrayerMethods.methodFor(place.countryIso).getParameters();
    params.madhab = PrayerMethods.madhabFor(place.countryIso);
    params.highLatitudeRule = highLatitudeRuleFor(place.lat);

    final components = DateComponents(localDay.year, localDay.month, localDay.day);

    // Inside the polar circles the sun can stay up or stay down for the whole
    // day. Then there is no sunset to divide the night from, the angles have
    // no solution, and the calculation cannot produce a number at all. Rather
    // than throw at the user, the day is computed at the nearest latitude
    // that does have a night, which is the rule high-latitude communities
    // publish with, and the day is marked so the screen can say it is an
    // approximation. This is the only place the app departs from the place's
    // own coordinates, and it never happens in Egypt.
    var approximate = false;
    late final PrayerTimes times;
    try {
      times = PrayerTimes(Coordinates(place.lat, place.lon, validate: true), components, params);
    } catch (_) {
      approximate = true;
      final fallbackLat = place.lat.isNegative ? -48.5 : 48.5;
      times = PrayerTimes(Coordinates(fallbackLat, place.lon, validate: true), components, params);
    }

    final entries = <PrayerEntry>[
      PrayerEntry('الفجر', times.fajr),
      PrayerEntry('الشروق', times.sunrise),
      PrayerEntry('الظهر', times.dhuhr),
      PrayerEntry('العصر', times.asr),
      PrayerEntry('المغرب', times.maghrib),
      PrayerEntry('العشاء', times.isha),
    ];
    return PrayerDay(
      place: place,
      day: tz.TZDateTime(location, localDay.year, localDay.month, localDay.day),
      entries: entries,
      method: params.method,
      approximate: approximate,
    );
  }

  /// Above 48 degrees the sun may not dip far enough for a real Fajr/Isha
  /// angle, so the night is divided instead. This is the rule most European
  /// communities publish with.
  static HighLatitudeRule highLatitudeRuleFor(double latitude) {
    final abs = latitude.abs();
    if (abs >= 55) return HighLatitudeRule.middle_of_the_night;
    if (abs >= 48) return HighLatitudeRule.seventh_of_the_night;
    return HighLatitudeRule.middle_of_the_night;
  }
}
