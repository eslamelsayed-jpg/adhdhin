// Pulls a slice of the voice index into the build so the app has adhans with
// no internet at all. Run in CI before `flutter build apk`; the audio is never
// committed (assets/audio/*.mp3 is ignored), only fetched at build time.
//
//   dart run tool/fetch_voices.dart [budgetMb]
import 'dart:convert';
import 'dart:io';

Future<void> main(List<String> args) async {
  final budget = (int.tryParse(args.isEmpty ? '' : args.first) ?? 95) * 1024 * 1024;
  final index = jsonDecode(File('assets/data/muezzins.json').readAsStringSync())
      as Map<String, dynamic>;
  final voices = (index['voices'] as List).cast<Map<String, dynamic>>();

  final out = Directory('assets/audio')..createSync(recursive: true);
  final bundled = <String, String>{};
  final client = HttpClient();
  var used = 0;

  // The voices the owner named by name come first, then Fajr, then the rest in
  // index order: the list he asked for must never be the part a budget cut
  // takes away.
  // The seven voices the owner named as the defaults. ياسر الدوسري stays among
  // them at his measured 67 kbps mono: the owner chose to keep him as he is and
  // to let the list show the number, rather than swap him out.
  const named = <String>[
    'ahmad-alnafees',
    'nasr-qatami',
    'yasser-dosari',
    'naqshabandi',
    'hamad-daghriri',
    'abdulbasit',
    'makkah-haram',
  ];
  bool isNamed(Map<String, dynamic> v) => named.contains(v['id']);
  final ordered = <Map<String, dynamic>>[
    ...voices.where(isNamed),
    ...voices.where((v) => !isNamed(v) && v['fajr'] == true),
    ...voices.where((v) => !isNamed(v) && v['fajr'] != true),
  ];

  try {
    for (final v in ordered) {
      final id = v['id'] as String;
      final size = (v['bytes'] as num?)?.toInt() ?? 0;
      if (size > 0 && used + size > budget) continue;
      final path = '${out.path}/$id.mp3';
      final file = File(path);
      if (!file.existsSync()) {
        try {
          final req = await client.getUrl(Uri.parse(v['url'] as String));
          // Some hosts only serve the file to a request that names the page it
          // belongs to; without it they answer with an HTML error page.
          final referer = v['referer'];
          if (referer is String && referer.isNotEmpty) {
            req.headers.set(HttpHeaders.refererHeader, referer);
          }
          final res = await req.close();
          if (res.statusCode >= 400) {
            stdout.writeln('skip $id: HTTP ${res.statusCode}');
            continue;
          }
          final sink = file.openWrite();
          await res.pipe(sink);
        } catch (e) {
          stdout.writeln('skip $id: $e');
          if (file.existsSync()) file.deleteSync();
          continue;
        }
      }
      final got = file.lengthSync();
      if (got < 100000) {
        file.deleteSync();
        continue;
      }
      bundled[id] = 'assets/audio/$id.mp3';
      used += got;
      stdout.writeln('bundled $id (${(got / 1048576).toStringAsFixed(1)} MB)');
    }
  } finally {
    client.close(force: true);
  }

  // The قيام الليل ayah, recited by المنشاوي. Small enough to always bundle;
  // it is what the nightly reminder opens.
  // The verse as its own file, at the best bitrate everyayah carries for
  // المنشاوي: his murattal exists there only at 128 kbps, his mujawwad at 192,
  // and the verse is a verse either way, so the higher-quality recording wins
  // over transcoding the lower one up.
  const qiyam = <String, String>{
    'qiyam-25-64':
        'https://everyayah.com/data/Minshawy_Mujawwad_192kbps/025064.mp3',
  };
  // Sunrise is not a prayer and has no adhan: it gets a natural sound. The
  // birds are bundled because that is the one every phone should have even
  // with no network; the second sound is fetched on first pick in the app.
  const sunrise = <String, String>{
    'sunrise-birds':
        'https://archive.org/download/NightingaleSongMay2012/NightingaleMay12.mp3',
  };
  final client3 = HttpClient();
  for (final e in sunrise.entries) {
    final f = File('${out.path}/${e.key}.mp3');
    if (f.existsSync() && f.lengthSync() > 100000) continue;
    try {
      final req = await client3.getUrl(Uri.parse(e.value));
      final res = await req.close();
      if (res.statusCode >= 400) {
        stdout.writeln('skip ${e.key}: HTTP ${res.statusCode}');
        continue;
      }
      await res.pipe(f.openWrite());
      stdout.writeln('bundled ${e.key} (${(f.lengthSync() / 1048576).toStringAsFixed(1)} MB)');
    } catch (err) {
      stdout.writeln('skip ${e.key}: $err');
    }
  }
  client3.close(force: true);

  // A fresh client: the one above is closed in the finally block.
  final client2 = HttpClient();
  for (final e in qiyam.entries) {
    final f = File('${out.path}/${e.key}.mp3');
    if (f.existsSync()) continue;
    try {
      final req = await client2.getUrl(Uri.parse(e.value));
      final res = await req.close();
      if (res.statusCode >= 400) continue;
      await res.pipe(f.openWrite());
      stdout.writeln('bundled ${e.key}');
    } catch (err) {
      stdout.writeln('skip ${e.key}: $err');
    }
  }
  client2.close(force: true);

  File('assets/data/bundled.json').writeAsStringSync(
      const JsonEncoder.withIndent(' ').convert({'voices': bundled}));
  stdout.writeln('bundled ${bundled.length} voices, '
      '${(used / 1048576).toStringAsFixed(1)} MB');
}
