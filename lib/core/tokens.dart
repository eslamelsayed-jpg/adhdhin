import 'package:material_ui/material_ui.dart';

/// Design tokens sampled directly from the locked About mockup
/// (design/about-mihrab-glow.png). Do not eyeball these values: they were
/// measured from the 1080x2072 mockup and divided by 3 to reach logical dp.
class T {
  T._();

  // ---- colours
  static const Color bgTop = Color(0xFF0E1812);
  static const Color bgBottom = Color(0xFF050907);
  static const Color surface = Color(0xFF141E18); // arch fill + link cards
  static const Color tile = Color(0xFF1D2A22); // brand glyph tile inside a card
  static const Color textPrimary = Color(0xFFEEF2EF);
  static const Color textMuted = Color(0xFF6A726D);
  static const Color gold = Color(0xFFD9B66A);
  static const Color goldDim = Color(0xFFA28852);
  static const Color archBorder = Color(0xFF4A5E42);
  static const Color iconRing = Color(0xFF606E4C);
  static const Color dividerFull = Color(0xFF1B251F);
  static const Color dividerShort = Color(0xFF3A483C);
  static const Color dividerName = Color(0xFF4C5C4E);
  static const Color chevronMuted = Color(0xFF78827C);

  static const LinearGradient background = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [bgTop, bgBottom],
  );

  // ---- fonts
  static const String arabic = 'PlexArabic';
  static const String nastaliq = 'Nastaliq';

  /// Mushaf face for Quranic text; see pubspec.
  static const String uthmani = 'Uthmani';

  // ---- shared metrics
  static const double pagePadding = 20;
  static const double hairline = 0.7;
}
