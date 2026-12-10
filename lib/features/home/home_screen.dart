import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../data/adhan_settings.dart';
import '../sunrise/sunrise_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../core/tokens.dart';
import '../../data/locator.dart';
import '../../data/hijri_date.dart';
import '../../data/place_store.dart';
import '../../data/places.dart';
import '../../data/next_prayer_notification.dart';
import '../../data/prayer_alarms.dart';
import '../../data/prayer_engine.dart';
import '../../widgets/primitives.dart';
import '../about/about_screen.dart';
import '../adhan/prayer_adhan_screen.dart';
import '../qibla/qibla_screen.dart';
import '../location/location_screen.dart';

/// Today's prayer times for the chosen place.
///
/// By default the place follows the device: if the phone moves to another
/// governorate or another country, the next launch (or return to the app)
/// picks up the new position, its governorate, its timezone and its country's
/// calculation method. A manual pick overrides that until the user asks for
/// the device position again.
class HomeScreen extends StatefulWidget {
  /// Lets a widget test move the clock forward and watch the countdown move
  /// with it; null in the app, which uses the device clock.
  static DateTime Function()? debugNow;

  const HomeScreen({super.key, required this.places});

  final Places places;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  Place? _place;
  PrayerDay? _day;
  bool _busy = true;
  SharedPreferences? _prefs;
  Timer? _ticker;
  String _notified = '';

  DateTime _now() => HomeScreen.debugNow?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
    // Every second, because the countdown shows seconds: a timer that fires
    // every half minute leaves the number sitting still long enough that it
    // reads as frozen.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && (_prefs?.getBool('auto') ?? true)) {
      _resolve();
    }
  }

  Future<void> _init() async {
    _prefs = await SharedPreferences.getInstance();
    await _resolve();
  }

  Future<void> _resolve() async {
    final prefs = _prefs!;
    Place? place;
    if (!(prefs.getBool('auto') ?? true)) {
      final raw = prefs.getString('place');
      if (raw != null) {
        place = Place.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      }
    }
    place ??= await Locator.devicePlace(widget.places);
    place ??= widget.places.defaultPlace;
    PlaceStore.instance.set(place);
    if (!mounted) return;
    setState(() {
      _place = place;
      _day = PrayerEngine.forPlace(place!);
      _busy = false;
    });
    _syncNotification();
    _syncReminders();
  }

  /// Re-plans the pre-adhan and iqama reminders for the day. They are derived
  /// from the same instants the screen shows, so a reminder can never land on
  /// a minute the app is not displaying.
  Future<void> _syncReminders() async {
    final day = _day;
    final place = _place;
    final prefs = _prefs;
    if (day == null || place == null || prefs == null) return;
    // Tomorrow's Fajr comes from the same engine as today's table, so the
    // last rollover of the day points at a time the screen would also show.
    final tomorrow = PrayerEngine.forPlace(
      place,
      onDate: day.day.add(const Duration(days: 1)),
    );
    await PrayerAlarms.instance.schedule(
      day: day,
      prefs: prefs,
      tzName: place.tz,
      nextFajr: tomorrow.entries.first.at,
    );
  }

  /// Posts the ongoing "next prayer" line, and re-posts only when the prayer
  /// it names changes. Android draws the remaining time itself from the
  /// notification's timestamp, so nothing has to keep running for it to tick.
  Future<void> _syncNotification() async {
    final day = _day;
    final place = _place;
    if (day == null || place == null) return;
    final location = tz.getLocation(place.tz);
    final now = tz.TZDateTime.now(location);
    for (final e in day.entries) {
      if (e.at.isAfter(now)) {
        final key = '${e.nameAr}-${e.at.millisecondsSinceEpoch}';
        if (key == _notified) return;
        _notified = key;
        await NextPrayerNotification.instance
            .show(prayerNameAr: e.nameAr, at: e.at);
        return;
      }
    }
    // Past Isha: the next call is tomorrow's Fajr.
    final tomorrow = PrayerEngine.forPlace(place, onDate: day.day.add(const Duration(days: 1)));
    final fajr = tomorrow.entries.first;
    final key = 'غد-${fajr.nameAr}-${fajr.at.millisecondsSinceEpoch}';
    if (key == _notified) return;
    _notified = key;
    await NextPrayerNotification.instance.show(prayerNameAr: 'فجر الغد', at: fajr.at);
  }

  /// Keeps the countdown and the day rollover honest without a rebuild storm.
  void _tick() {
    final day = _day;
    if (day == null || _place == null) return;
    final now = _now();
    final location = tz.getLocation(_place!.tz);
    final today = tz.TZDateTime.from(now, location);
    if (today.day != day.day.day || today.month != day.day.month) {
      setState(() => _day = PrayerEngine.forPlace(_place!));
      _syncNotification();
      _syncReminders();
    } else {
      setState(() {});
      _syncNotification();
    }
  }

  Future<void> _pickPlace() async {
    final choice = await Navigator.of(context).push<LocationChoice>(
      MaterialPageRoute(builder: (_) => LocationScreen(places: widget.places)),
    );
    if (choice == null) return;
    final prefs = _prefs!;
    if (choice.useDevice) {
      await prefs.setBool('auto', true);
      await _resolve();
      return;
    }
    final place = choice.place!;
    await prefs.setBool('auto', false);
    await prefs.setString('place', jsonEncode(place.toJson()));
    PlaceStore.instance.set(place);
    if (!mounted) return;
    setState(() {
      _place = place;
      _day = PrayerEngine.forPlace(place);
    });
  }

  /// 24-hour clock, the same as the timetable, so the two tabs never show the
  /// same prayer in two different formats.
  String _fmt(DateTime at) {
    final t = tz.TZDateTime.from(at, tz.getLocation(_place!.tz));
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _countdown(Duration d) {
    final s = d.inSeconds % 60;
    if (d.inHours > 0) {
      return 'بعد ${d.inHours} س و ${d.inMinutes % 60} د و $s ث';
    }
    if (d.inMinutes > 0) return 'بعد ${d.inMinutes} د و $s ث';
    return 'بعد $s ث';
  }


  /// One line of the timetable. The prayer that is coming is the only one in
  /// gold, so the eye lands on it first.
  Widget _prayerRow(PrayerEntry e, PrayerEntry? next, {bool highlight = false}) {
    final isNext = highlight || (next != null && identical(e, next));
    // A prayer whose time has gone by is dimmed, so the eye can tell what is
    // still ahead without reading every number.
    final passed = e.at.isBefore(_now());
    final color = isNext ? T.gold : (passed ? T.textMuted : T.textPrimary);
    return GestureDetector(
      key: Key('prayer-${e.nameAr}'),
      behavior: HitTestBehavior.opaque,
      // Sunrise has no adhan and no muezzin: it opens its own screen, where
      // the only choice is a natural sound.
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => e.nameAr == AdhanSettings.sunrise
              ? const SunriseScreen()
              : PrayerAdhanScreen(prayerNameAr: e.nameAr, at: e.at),
        ),
      ),
      child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Text(
            e.nameAr,
            style: TextStyle(
              fontFamily: T.arabic,
              fontSize: 16,
              fontWeight: isNext ? FontWeight.w600 : FontWeight.w400,
              color: color,
              height: 1.2,
            ),
          ),
          const Spacer(),
          Text(
            _fmt(e.at),
            style: TextStyle(
              fontFamily: T.arabic,
              fontSize: 16,
              fontWeight: isNext ? FontWeight.w600 : FontWeight.w400,
              color: color,
              height: 1.2,
            ),
          ),
        ],
      ),
      ),
    );
  }

  /// Bearing from the place to the Kaaba, in degrees from true north.
  double _qibla(Place place) {
    const kaabaLat = 21.4225;
    const kaabaLon = 39.8262;
    final phi1 = place.lat * math.pi / 180;
    final phi2 = kaabaLat * math.pi / 180;
    final dLon = (kaabaLon - place.lon) * math.pi / 180;
    final y = math.sin(dLon);
    final x = math.cos(phi1) * math.tan(phi2) - math.sin(phi1) * math.cos(dLon);
    final bearing = math.atan2(y, x) * 180 / math.pi;
    return (bearing + 360) % 360;
  }

  /// The lower half of the screen: how far the wait to the next prayer has
  /// run, where the qibla is from here, and how long the daylight lasts.
  Widget _lowerHalf(Place place, PrayerDay day, (PrayerEntry, Duration)? next) {
    if (next == null) return const SizedBox.shrink();
    final entries = day.entries;
    final index = entries.indexWhere((e) => identical(e, next.$1));
    // Before today's Fajr there is no earlier prayer on this page, and after
    // Isha the next one is tomorrow's Fajr, whose predecessor is tonight's
    // Isha. Both cases still get a real span to measure.
    final previous = index > 0
        ? entries[index - 1]
        : (index < 0 ? entries.last : null);
    final span = previous == null
        ? next.$2
        : next.$1.at.difference(previous.at);
    final elapsed = previous == null
        ? Duration.zero
        : _now().difference(previous.at);
    final fraction = span.inSeconds <= 0
        ? 0.0
        : (elapsed.inSeconds / span.inSeconds).clamp(0.0, 1.0);
    final sunrise = entries[1].at;
    final maghrib = entries[4].at;
    final daylight = maghrib.difference(sunrise);
    final qibla = _qibla(place).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 11, 16, 13),
          decoration: BoxDecoration(
            color: T.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: T.dividerFull, width: 0.7),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                    'الوقت منذ ${previous?.nameAr ?? next.$1.nameAr}',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: T.arabic,
                      fontSize: 11.5,
                      color: T.textMuted,
                      height: 1.4,
                    ),
                  ),
                  ),
                  const Spacer(),
                  Text(
                    'حتى ${next.$1.nameAr}',
                    style: TextStyle(
                      fontFamily: T.arabic,
                      fontSize: 11.5,
                      color: T.textMuted,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: fraction,
                  minHeight: 3,
                  backgroundColor: T.dividerFull,
                  valueColor: AlwaysStoppedAnimation<Color>(T.gold),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _tile(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => QiblaScreen(place: place)),
                ),
                label: 'اتجاه القبلة',
                value: '$qibla°',
                trailing: Transform.rotate(
                  angle: qibla * math.pi / 180,
                  child: Icon(Icons.navigation_outlined, size: 18, color: T.goldDim),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _tile(
                label: 'طول النهار',
                value: '${daylight.inHours} س ${daylight.inMinutes % 60} د',
                trailing: Icon(Icons.wb_sunny_outlined, size: 18, color: T.goldDim),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _tile({
    required String label,
    required String value,
    required Widget trailing,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: T.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: T.dividerFull, width: 0.7),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: T.arabic,
                    fontSize: 11.5,
                    color: T.textMuted,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              trailing,
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: T.arabic,
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: T.textPrimary,
              height: 1.3,
            ),
          ),
        ],
      ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final place = _place;
    final day = _day;
    return Scaffold(
      backgroundColor: T.bgBottom,
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: T.background),
        child: SafeArea(
          child: _busy || place == null || day == null
              ? Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 1.5, color: T.goldDim),
                  ),
                )
              : _body(place, day),
        ),
      ),
    );
  }

  Widget _body(Place place, PrayerDay day) {
    final now = _now();
    var next = day.next(now);
    if (next == null) {
      // After Isha there is no prayer left today, so show tomorrow's Fajr
      // rather than an empty space where the countdown belongs.
      final tomorrow = PrayerEngine.forPlace(
        place,
        onDate: day.day.add(const Duration(hours: 36)),
      );
      final fajr = tomorrow.entries.first;
      next = (fajr, fajr.at.difference(now));
    }
    // After Isha the next prayer is tomorrow's Fajr, which is not one of the
    // rows on this page, so the list highlights today's Fajr row and the card
    // says whose time it is showing.
    final isTomorrowFajr = !day.entries.any((e) => identical(e, next!.$1));
    final country = widget.places.country(place.countryIso);
    final region = widget.places.region(place.countryIso, place.admin1);
    final subtitle = [
      if (region != null) region.displayName,
      if (country != null) country.displayName,
    ].join('، ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: T.pagePadding),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: _pickPlace,
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              place.displayName,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: T.arabic,
                                fontSize: 22,
                                fontWeight: FontWeight.w600,
                                color: T.textPrimary,
                                height: 1.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Chevron(
                            width: 9,
                            height: 16,
                            stroke: 1.5,
                            color: T.goldDim,
                            pointsLeft: true,
                          ),
                        ],
                      ),
                      Text(
                        place.fromDevice ? 'موقعك الحالي · $subtitle' : subtitle,
                        style: TextStyle(
                          fontFamily: T.arabic,
                          fontSize: 11.5,
                          color: T.textMuted,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        HijriDate.fromGregorian(
                          _now(),
                          shift: _prefs?.getInt('hijri_shift') ?? 0,
                        ).label,
                        style: TextStyle(
                          fontFamily: T.arabic,
                          fontSize: 11.5,
                          color: T.goldDim,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AboutScreen()),
                ),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: EdgeInsets.all(6),
                  child: Icon(Icons.info_outline, size: 22, color: T.goldDim),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        ...[
          Text(
            'الصلاة القادمة',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: T.arabic,
              fontSize: 12,
              color: T.textMuted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isTomorrowFajr ? 'فجر الغد' : next.$1.nameAr,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: T.arabic,
              fontSize: 30,
              fontWeight: FontWeight.w600,
              color: T.gold,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _fmt(next.$1.at),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: T.arabic,
              fontSize: 34,
              fontWeight: FontWeight.w300,
              color: T.textPrimary,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _countdown(next.$2),
            key: const Key('countdown'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: T.arabic,
              fontSize: 12,
              color: T.textMuted,
              height: 1.4,
            ),
          ),
        ],
        const SizedBox(height: 24),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: T.pagePadding),
          child: Hairline(color: T.dividerFull),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(
              horizontal: T.pagePadding,
              vertical: 4,
            ),
            children: [
              for (var i = 0; i < day.entries.length; i++) ...[
                _prayerRow(day.entries[i], next.$1,
                    highlight: isTomorrowFajr && i == 0),
                if (i < day.entries.length - 1)
                  Hairline(color: T.dividerFull),
              ],
              const SizedBox(height: 12),
              _lowerHalf(place, day, next),
              const SizedBox(height: 10),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(T.pagePadding, 6, T.pagePadding, 14),
          child: Column(
            children: [
              Text(
                'طريقة الحساب: ${day.methodNameAr}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: T.arabic,
                  fontSize: 10.5,
                  color: T.textMuted,
                  height: 1.5,
                ),
              ),
              Text(
                'التوقيت: ${place.tz}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: T.arabic,
                  fontSize: 10.5,
                  color: T.textMuted,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
