import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../core/tokens.dart';
import '../../data/locator.dart';
import '../../data/hijri_date.dart';
import '../../data/place_store.dart';
import '../../data/places.dart';
import '../../data/prayer_engine.dart';
import '../../widgets/primitives.dart';
import '../about/about_screen.dart';
import '../location/location_screen.dart';

/// Today's prayer times for the chosen place.
///
/// By default the place follows the device: if the phone moves to another
/// governorate or another country, the next launch (or return to the app)
/// picks up the new position, its governorate, its timezone and its country's
/// calculation method. A manual pick overrides that until the user asks for
/// the device position again.
class HomeScreen extends StatefulWidget {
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) => _tick());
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
  }

  /// Keeps the countdown and the day rollover honest without a rebuild storm.
  void _tick() {
    final day = _day;
    if (day == null || _place == null) return;
    final now = DateTime.now();
    final location = tz.getLocation(_place!.tz);
    final today = tz.TZDateTime.from(now, location);
    if (today.day != day.day.day || today.month != day.day.month) {
      setState(() => _day = PrayerEngine.forPlace(_place!));
    } else {
      setState(() {});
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
    if (d.inHours > 0) return 'بعد ${d.inHours} س و ${d.inMinutes % 60} د';
    return 'بعد ${d.inMinutes} دقيقة';
  }

  @override
  Widget build(BuildContext context) {
    final place = _place;
    final day = _day;
    return Scaffold(
      backgroundColor: T.bgBottom,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: T.background),
        child: SafeArea(
          child: _busy || place == null || day == null
              ? const Center(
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
    final now = DateTime.now();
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
                              style: const TextStyle(
                                fontFamily: T.arabic,
                                fontSize: 22,
                                fontWeight: FontWeight.w600,
                                color: T.textPrimary,
                                height: 1.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Chevron(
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
                        style: const TextStyle(
                          fontFamily: T.arabic,
                          fontSize: 11.5,
                          color: T.textMuted,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        HijriDate.fromGregorian(
                          DateTime.now(),
                          shift: _prefs?.getInt('hijri_shift') ?? 0,
                        ).label,
                        style: const TextStyle(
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
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  child: Icon(Icons.info_outline, size: 22, color: T.goldDim),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        ...[
          const Text(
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
            next.$1.nameAr,
            textAlign: TextAlign.center,
            style: const TextStyle(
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
            style: const TextStyle(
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
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: T.arabic,
              fontSize: 12,
              color: T.textMuted,
              height: 1.4,
            ),
          ),
        ],
        const SizedBox(height: 24),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: T.pagePadding),
          child: Hairline(color: T.dividerFull),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(
              horizontal: T.pagePadding,
              vertical: 4,
            ),
            itemCount: day.entries.length,
            separatorBuilder: (_, _) => const Hairline(color: T.dividerFull),
            itemBuilder: (_, i) {
              final e = day.entries[i];
              final isNext = next != null && identical(e, next.$1);
              final color = isNext ? T.gold : T.textPrimary;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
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
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(T.pagePadding, 6, T.pagePadding, 14),
          child: Column(
            children: [
              Text(
                'طريقة الحساب: ${day.methodNameAr}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: T.arabic,
                  fontSize: 10.5,
                  color: T.textMuted,
                  height: 1.5,
                ),
              ),
              Text(
                'التوقيت: ${place.tz}',
                textAlign: TextAlign.center,
                style: const TextStyle(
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
