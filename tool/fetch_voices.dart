// Pulls a slice of the voice index into the build so the app has adhans with
// no internet at all. Run in CI before `flutter build apk`; the audio is never
// committed (assets/audio/*.mp3 is ignored), only fetched at build time.
//
//   dart run tool/fetch_voices.dart [budgetMb]
import 'dart:convert';
import 'dart:io';

Future<void> main(List<String> args) async {
  final budget = (int.tryParse(args.isEmpty ? '' : args.first) ?? 60) * 1024 * 1024;
  final index = jsonDecode(File('assets/data/muezzins.json').readAsStringSync())
      as Map<String, dynamic>;
  final voices = (index['voices'] as List).cast<Map<String, dynamic>>();

  final out = Directory('assets/audio')..createSync(recursive: true);
  final bundled = <String, String>{};
  final client = HttpClient();
  var used = 0;

  // Fajr first, then the rest in index order: the Fajr list is the shortest
  // and the one that looks broken fastest when it is empty offline.
  final ordered = <Map<String, dynamic>>[
    ...voices.where((v) => v['fajr'] == true),
    ...voices.where((v) => v['fajr'] != true),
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
  const qiyam = <String, String>{
    'qiyam-32-16': 'https://everyayah.com/data/Minshawy_Murattal_128kbps/032016.mp3',
    'qiyam-32-17': 'https://everyayah.com/data/Minshawy_Murattal_128kbps/032017.mp3',
  };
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
