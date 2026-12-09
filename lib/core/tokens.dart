import 'package:material_ui/material_ui.dart';

/// One palette's worth of colours. Two of these exist: the dark one the app
/// was designed on, and a light one built to sit close to it — muted paper and
/// deep green ink, not a white screen.
class Palette {
  const Palette({
    required this.bgTop,
    required this.bgBottom,
    required this.surface,
    required this.tile,
    required this.textPrimary,
    required this.textMuted,
    required this.gold,
    required this.goldDim,
    required this.archBorder,
    required this.iconRing,
    required this.dividerFull,
    required this.dividerShort,
    required this.dividerName,
    required this.chevronMuted,
    required this.brightness,
  });

  final Color bgTop;
  final Color bgBottom;
  final Color surface;
  final Color tile;
  final Color textPrimary;
  final Color textMuted;
  final Color gold;
  final Color goldDim;
  final Color archBorder;
  final Color iconRing;
  final Color dividerFull;
  final Color dividerShort;
  final Color dividerName;
  final Color chevronMuted;
  final Brightness brightness;

  LinearGradient get background => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [bgTop, bgBottom],
      );
}

/// Sampled from the locked About mockup (design/about-mihrab-glow.png).
const Palette kDark = Palette(
  bgTop: Color(0xFF0E1812),
  bgBottom: Color(0xFF050907),
  surface: Color(0xFF141E18),
  tile: Color(0xFF1D2A22),
  textPrimary: Color(0xFFEEF2EF),
  textMuted: Color(0xFF6A726D),
  gold: Color(0xFFD9B66A),
  goldDim: Color(0xFFA28852),
  archBorder: Color(0xFF4A5E42),
  iconRing: Color(0xFF606E4C),
  dividerFull: Color(0xFF1B251F),
  dividerShort: Color(0xFF3A483C),
  dividerName: Color(0xFF4C5C4E),
  chevronMuted: Color(0xFF78827C),
  brightness: Brightness.dark,
);

/// The light mode, kept close to the dark one: warm paper rather than white,
/// the same gold, and ink instead of near-black so the contrast stays gentle.
const Palette kLight = Palette(
  bgTop: Color(0xFFF3EFE4),
  bgBottom: Color(0xFFE7E2D3),
  surface: Color(0xFFFBF8F0),
  tile: Color(0xFFEFE9DA),
  textPrimary: Color(0xFF1E2A20),
  textMuted: Color(0xFF6B7468),
  gold: Color(0xFF9C7B33),
  goldDim: Color(0xFFB08F46),
  archBorder: Color(0xFFA9B39A),
  iconRing: Color(0xFFB4BFA6),
  dividerFull: Color(0xFFDCD5C4),
  dividerShort: Color(0xFFC9C2AF),
  dividerName: Color(0xFFBDB6A3),
  chevronMuted: Color(0xFF8B9186),
  brightness: Brightness.light,
);

/// Which mode the app is in. A notifier so the whole tree rebuilds when the
/// user switches, without threading a theme object through every screen.
final ValueNotifier<bool> kLightMode = ValueNotifier<bool>(false);

/// The token names every screen already uses. They read from the palette that
/// is currently selected, so switching mode switches the whole app.
class T {
  T._();

  static Palette _p = kDark;

  static Palette get palette => _p;
  static bool get isDark => _p.brightness == Brightness.dark;

  static void use(Palette p) => _p = p;
  static void useDark(bool dark) => _p = dark ? kDark : kLight;

  static Color get bgTop => _p.bgTop;
  static Color get bgBottom => _p.bgBottom;
  static Color get surface => _p.surface;
  static Color get tile => _p.tile;
  static Color get textPrimary => _p.textPrimary;
  static Color get textMuted => _p.textMuted;
  static Color get gold => _p.gold;
  static Color get goldDim => _p.goldDim;
  static Color get archBorder => _p.archBorder;
  static Color get iconRing => _p.iconRing;
  static Color get dividerFull => _p.dividerFull;
  static Color get dividerShort => _p.dividerShort;
  static Color get dividerName => _p.dividerName;
  static Color get chevronMuted => _p.chevronMuted;
  static LinearGradient get background => _p.background;

  // ---- fonts
  static const String arabic = 'PlexArabic';
  static const String nastaliq = 'Nastaliq';

  /// Mushaf face for Quranic text; see pubspec.
  static const String uthmani = 'Uthmani';

  // ---- shared metrics
  static const double pagePadding = 20;
  static const double hairline = 0.7;
}
