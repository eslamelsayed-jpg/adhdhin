import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/tokens.dart';
import 'data/adhan_settings.dart';
import 'data/muezzins.dart';
import 'data/prayer_engine.dart';
import 'features/splash/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  PrayerEngine.init();
  // Settle each prayer's own muezzin before any screen reads one.
  final prefs = await SharedPreferences.getInstance();
  final voices = await MuezzinIndex.load();
  await AdhanSettings.migrate(prefs, voices);
  runApp(const AdhdhinApp());
}

class AdhdhinApp extends StatefulWidget {
  const AdhdhinApp({super.key});

  @override
  State<AdhdhinApp> createState() => _AdhdhinAppState();
}

class _AdhdhinAppState extends State<AdhdhinApp> {
  @override
  void initState() {
    super.initState();
    kLightMode.addListener(_modeChanged);
    _restore();
  }

  // The stored choice lives in the app rather than in main(), so the widget
  // test can boot the real app and still see it come back.
  Future<void> _restore() async {
    final prefs = await SharedPreferences.getInstance();
    final light = prefs.getBool('light');
    if (light != null) kLightMode.value = light;
  }

  @override
  void dispose() {
    kLightMode.removeListener(_modeChanged);
    super.dispose();
  }

  void _modeChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    T.useDark(!kLightMode.value);
    return MaterialApp(
      title: 'أذِّن',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        fontFamily: T.arabic,
        scaffoldBackgroundColor: T.bgBottom,
        colorScheme: ColorScheme.dark(
          primary: T.gold,
          surface: T.surface,
          onSurface: T.textPrimary,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
