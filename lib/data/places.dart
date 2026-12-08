import 'dart:convert';
import 'dart:math' as math;

import 'bundle_io.dart' if (dart.library.ui) 'bundle_ui.dart' as bundle;

/// The three levels the picker offers for every country on earth.
enum PlaceKind { country, region, city }

/// One selectable place: a country, a governorate/region, or a city.
///
/// Everything here is bundled with the app: the picker works with no network
/// at all, and the same coordinates feed the prayer-time engine.
class Place {
  const Place({
    required this.kind,
    required this.countryIso,
    required this.admin1,
    required this.nameEn,
    required this.nameAr,
    required this.lat,
    required this.lon,
    required this.tz,
    required this.population,
    this.fromDevice = false,
  });

  final PlaceKind kind;
  final String countryIso;
  final String admin1;
  final String nameEn;
  final String nameAr;
  final double lat;
  final double lon;

  /// IANA zone of the place itself (Africa/Cairo, Asia/Riyadh ...). Prayer
  /// times are shown in the place's own zone, so daylight saving is always
  /// the device's tz database, never a fixed offset.
  final String tz;
  final int population;

  /// True when the place came from the device's own position rather than a
  /// manual pick.
  final bool fromDevice;

  String get displayName => nameAr.isNotEmpty ? nameAr : nameEn;

  /// Stable key used to remember the choice across launches.
  String get key => '${kind.name}|$countryIso|$admin1|$nameEn|${lat.toStringAsFixed(3)}';

  Map<String, dynamic> toJson() => {
        'kind': kind.name,
        'cc': countryIso,
        'a1': admin1,
        'en': nameEn,
        'ar': nameAr,
        'lat': lat,
        'lon': lon,
        'tz': tz,
        'pop': population,
        'dev': fromDevice,
      };

  static Place fromJson(Map<String, dynamic> j) => Place(
        kind: PlaceKind.values.firstWhere((k) => k.name == j['kind'],
            orElse: () => PlaceKind.city),
        countryIso: j['cc'] as String,
        admin1: j['a1'] as String,
        nameEn: j['en'] as String,
        nameAr: j['ar'] as String,
        lat: (j['lat'] as num).toDouble(),
        lon: (j['lon'] as num).toDouble(),
        tz: j['tz'] as String,
        population: (j['pop'] as num?)?.toInt() ?? 0,
        fromDevice: j['dev'] as bool? ?? false,
      );
}

/// Loads and searches the bundled world gazetteer.
///
/// Source: GeoNames (cities with 15 000+ inhabitants, their governorate and
/// IANA zone) joined with CLDR Arabic country names. Built offline into three
/// tab-separated assets by tools/build_places.py in this repo.
class Places {
  Places._(this.countries, this.regions, this.cities);

  final List<Place> countries;
  final List<Place> regions;
  final List<Place> cities;

  static Places? _instance;
  static Places get instance {
    final p = _instance;
    if (p == null) {
      throw StateError('Places.load() must be awaited before use');
    }
    return p;
  }

  static Future<Places> load() async {
    if (_instance != null) return _instance!;
    final results = await Future.wait([
      bundle.loadString('assets/data/countries.tsv'),
      bundle.loadString('assets/data/regions.tsv'),
      bundle.loadString('assets/data/cities.tsv'),
    ]);
    return _instance = Places.fromTsv(results[0], results[1], results[2]);
  }

  /// Same parsing as the app, usable from a plain Dart script (the verification
  /// tool reads the assets straight off disk instead of from the bundle).
  static Places fromTsv(String countriesTsv, String regionsTsv, String citiesTsv) =>
      Places._(
        _parseCountries(countriesTsv),
        _parseRegions(regionsTsv),
        _parseCities(citiesTsv),
      );

  static List<List<String>> _rows(String raw) {
    final lines = const LineSplitter().convert(raw);
    if (lines.isEmpty) return const [];
    return lines.skip(1).map((l) => l.split('\t')).where((r) => r.length > 5).toList();
  }

  static List<Place> _parseCountries(String raw) => _rows(raw)
      .map((r) => Place(
            kind: PlaceKind.country,
            countryIso: r[0],
            admin1: '',
            nameEn: r[1],
            nameAr: r[2],
            lat: double.parse(r[3]),
            lon: double.parse(r[4]),
            tz: r[5],
            population: 0,
          ))
      .toList();

  static List<Place> _parseRegions(String raw) => _rows(raw)
      .map((r) => Place(
            kind: PlaceKind.region,
            countryIso: r[0],
            admin1: r[1],
            nameEn: r[2],
            nameAr: r[3],
            lat: double.parse(r[4]),
            lon: double.parse(r[5]),
            tz: r[6],
            population: 0,
          ))
      .toList();

  static List<Place> _parseCities(String raw) => _rows(raw)
      .map((r) => Place(
            kind: PlaceKind.city,
            countryIso: r[0],
            admin1: r[1],
            nameEn: r[2],
            nameAr: r[3],
            lat: double.parse(r[4]),
            lon: double.parse(r[5]),
            tz: r[6],
            population: int.tryParse(r[7]) ?? 0,
          ))
      .toList();

  /// Regions and cities of one country, regions first then cities by size.
  List<Place> inCountry(String iso) => [
        ...regions.where((r) => r.countryIso == iso),
        ...cities.where((c) => c.countryIso == iso),
      ];

  Place? country(String iso) {
    for (final c in countries) {
      if (c.countryIso == iso) return c;
    }
    return null;
  }

  Place? region(String iso, String admin1) {
    for (final r in regions) {
      if (r.countryIso == iso && r.admin1 == admin1) return r;
    }
    return null;
  }

  /// Used before the user has chosen anything and the device gives no fix.
  Place get defaultPlace => cities.firstWhere(
        (c) => c.countryIso == 'EG' && c.nameEn == 'Cairo',
        orElse: () => cities.first,
      );

  /// Free-text search across every country, region and city.
  ///
  /// Arabic queries match the Arabic name, Latin queries match the English
  /// one, and a query that hits the start of a name always outranks a query
  /// that only hits the middle of one.
  List<Place> search(String query, {int limit = 60}) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final hits = <(int, Place)>[];
    for (final p in _all) {
      final ar = p.nameAr.toLowerCase();
      final en = p.nameEn.toLowerCase();
      int score;
      if (ar.startsWith(q) || en.startsWith(q)) {
        score = 0;
      } else if (ar.contains(q) || en.contains(q)) {
        score = 1;
      } else {
        continue;
      }
      // cities before regions before countries, bigger places first
      final kindRank = switch (p.kind) {
        PlaceKind.city => 0,
        PlaceKind.region => 1,
        PlaceKind.country => 2,
      };
      hits.add((score * 10 + kindRank, p));
    }
    hits.sort((a, b) {
      final c = a.$1.compareTo(b.$1);
      if (c != 0) return c;
      return b.$2.population.compareTo(a.$2.population);
    });
    return hits.take(limit).map((e) => e.$2).toList();
  }

  late final List<Place> _all = [...cities, ...regions, ...countries];

  /// Great-circle distance in kilometres.
  static double distanceKm(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0;
    double rad(double d) => d * math.pi / 180.0;
    final dLat = rad(lat2 - lat1);
    final dLon = rad(lon2 - lon1);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLon / 2), 2);
    return 2 * r * math.asin(math.sqrt(a.toDouble().clamp(0.0, 1.0)));
  }

  /// The governorate/region whose published centre is closest to a point.
  Place nearestRegion(double lat, double lon) {
    var best = regions.first;
    var bestD = double.infinity;
    for (final r in regions) {
      final d = distanceKm(lat, lon, r.lat, r.lon);
      if (d < bestD) {
        bestD = d;
        best = r;
      }
    }
    return best;
  }

  /// The closest settlement to a point.
  Place nearestCity(double lat, double lon) {
    var best = cities.first;
    var bestD = double.infinity;
    for (final c in cities) {
      final d = distanceKm(lat, lon, c.lat, c.lon);
      if (d < bestD) {
        bestD = d;
        best = c;
      }
    }
    return best;
  }

  /// Offline reverse geocoding: turn a raw position into the place the app
  /// should label and the country whose calculation method applies.
  Place placeForCoordinates(double lat, double lon) {
    final region = nearestRegion(lat, lon);
    final city = nearestCity(lat, lon);
    final useCity = distanceKm(lat, lon, city.lat, city.lon) <= 60;
    return Place(
      kind: PlaceKind.city,
      countryIso: region.countryIso,
      admin1: region.admin1,
      nameEn: useCity ? city.nameEn : region.nameEn,
      nameAr: useCity ? city.nameAr : region.nameAr,
      lat: lat,
      lon: lon,
      tz: useCity ? city.tz : region.tz,
      population: useCity ? city.population : 0,
      fromDevice: true,
    );
  }
}
