import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

/// One voice in the index.
///
/// A voice is either bundled in the build (`asset` set) or fetched from [url]
/// the first time it is chosen. [bytes] is the size of the file the user will
/// download, so the list can say how much a voice costs before it is fetched.
class Muezzin {
  const Muezzin({
    required this.id,
    required this.nameAr,
    this.asset,
    this.url,
    this.bytes = 0,
    this.kbps = 0,
    this.hz = 0,
    this.fajr = false,
    this.featured = false,
    this.source = const {},
  });

  final String id;
  final String nameAr;
  final String? asset;
  final String? url;
  final int bytes;

  /// Measured from the file that ships in the build, not from a catalogue
  /// listing: ffprobe on the actual mp3. 0 means not measured.
  final int kbps;

  /// Sample rate in Hz, measured the same way.
  final int hz;

  /// A recording made for the Fajr call, which carries the extra lines Fajr
  /// has. The Fajr settings screen offers only these.
  final bool fajr;

  /// One of the voices the owner named: the ones a fresh install offers first
  /// and the ones every build carries.
  final bool featured;
  final Map<String, String> source;

  bool get bundled => asset != null;

  /// Below the bar the owner set for what the list may show at all: a source
  /// that measures under 64 kbps or under 22.05 kHz is not surfaced. The four
  /// old Fajr rips (32-40 kbps, 11-22 kHz) are what this removes.
  bool get belowFloor => kbps > 0 && (kbps < 64 || hz < 22050);

  /// Below the quality bar the owner set for the list (192 kbps): shown, with
  /// its measured bitrate next to the name so the trade is visible.
  bool get belowBar => kbps > 0 && kbps < 192;

  String get qualityLabel => kbps <= 0 ? '' : '$kbps kbps';

  String get sizeLabel {
    if (bytes <= 0) return '';
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} م.ب';
  }

  factory Muezzin.fromJson(Map<String, dynamic> j) => Muezzin(
        id: j['id'] as String,
        nameAr: j['nameAr'] as String,
        asset: j['asset'] as String?,
        url: j['url'] as String?,
        bytes: (j['bytes'] as num?)?.toInt() ?? 0,
        kbps: (j['kbps'] as num?)?.toInt() ?? 0,
        hz: (j['hz'] as num?)?.toInt() ?? 0,
        fajr: j['fajr'] == true,
        featured: j['featured'] == true,
        source: (j['source'] as Map?)?.map((k, v) => MapEntry('$k', '$v')) ?? const {},
      );
}

/// The voice index, read from `assets/data/muezzins.json`.
///
/// The file is the single source of truth for the count the app shows: it is
/// never written by hand in a screen, so the number on screen is the number of
/// voices that actually exist and have a working source.
class MuezzinIndex {
  MuezzinIndex._();

  static List<Muezzin> _all = const [];
  static bool _loaded = false;

  static List<Muezzin> get all => _all;

  static Future<List<Muezzin>> load() async {
    if (_loaded) return _all;
    final raw = await rootBundle.loadString('assets/data/muezzins.json');
    final map = jsonDecode(raw) as Map<String, dynamic>;
    var local = const <String, String>{};
    try {
      final b = jsonDecode(await rootBundle.loadString('assets/data/bundled.json'))
          as Map<String, dynamic>;
      local = (b['voices'] as Map).map((k, v) => MapEntry('$k', '$v'));
    } catch (_) {
      // nothing bundled in this build: every voice downloads on first pick
    }
    _all = (map['voices'] as List).map((e) {
      final j = Map<String, dynamic>.from(e as Map<String, dynamic>);
      final asset = local[j['id']];
      if (asset != null) {
        j['asset'] = asset;
        j['bundled'] = true;
      }
      return Muezzin.fromJson(j);
    }).toList(growable: false);
    // The named voices lead the list; everything else keeps its order behind
    // them. Sorting is stable, so nothing else moves.
    final led = <Muezzin>[
      ..._all.where((m) => m.featured),
      ..._all.where((m) => !m.featured),
    ];
    _all = led;
    _loaded = true;
    return _all;
  }

  static Muezzin? byId(String? id) {
    if (id == null) return null;
    for (final m in _all) {
      if (m.id == id) return m;
    }
    return null;
  }

  static List<Muezzin> search(String q) {
    final t = q.trim();
    if (t.isEmpty) return _all;
    return _all.where((m) => m.nameAr.contains(t) || m.id.contains(t)).toList();
  }
}
