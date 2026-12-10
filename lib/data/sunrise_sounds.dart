import 'muezzins.dart';

/// What plays at sunrise.
///
/// Sunrise is not a prayer: it has no adhan and no iqama, so it gets natural
/// sounds instead of a muezzin. The first one is bundled in the build; the
/// second is fetched the first time it is chosen, the same way a voice is.
const List<Muezzin> kSunriseSounds = <Muezzin>[
  Muezzin(
    id: 'sunrise-birds',
    nameAr: 'عصافير الفجر',
    asset: 'assets/audio/sunrise-birds.mp3',
    bytes: 5765664,
    source: <String, String>{
      'site': 'archive.org',
      'page': 'https://archive.org/details/NightingaleSongMay2012',
      'license': 'CC0 1.0',
    },
  ),
  Muezzin(
    id: 'sunrise-dawn',
    nameAr: 'جوقة الفجر',
    url: 'https://archive.org/download/aporee_58524_77236/'
        '2204200428vclsngalethroughoutblkbrdclstramedit.mp3',
    bytes: 9838464,
    source: <String, String>{
      'site': 'archive.org',
      'page': 'https://archive.org/details/aporee_58524_77236',
      'license': 'Public Domain Mark 1.0',
    },
  ),
];

/// The stored choice, defaulting to the bundled birds.
String sunriseSoundId(String? stored) {
  for (final s in kSunriseSounds) {
    if (s.id == stored) return s.id;
  }
  return kSunriseSounds.first.id;
}

Muezzin sunriseSound(String? stored) {
  final id = sunriseSoundId(stored);
  for (final s in kSunriseSounds) {
    if (s.id == id) return s;
  }
  return kSunriseSounds.first;
}
