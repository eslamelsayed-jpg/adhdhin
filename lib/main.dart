import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/tokens.dart';
import 'data/adhan_arrival.dart';
import 'data/adhan_settings.dart';
import 'data/muezzins.dart';
import 'data/prayer_engine.dart';
import 'features/adhan/adhan_arrival_screen.dart';
import 'features/splash/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  PrayerEngine.init();
  // Settle each prayer's own muezzin before any screen reads one.
  final prefs = await SharedPreferences.getInstance();
  final voices = await MuezzinIndex.load();
  await AdhanSettings.migrate(prefs, voices);
  // If a full-screen adhan opened this process, take it before the first frame
  // so the screen comes up instead of the home tab.
  await AdhanArrival.attach();
  runApp(const AdhdhinApp());
}

class AdhdhinApp extends StatefulWidget {
  const AdhdhinApp({super.key});

  @override
  State<AdhdhinApp> createState() => _AdhdhinAppState();
}

class _AdhdhinAppState extends State<AdhdhinApp> {
  /// The adhan screen has to be able to come up from anywhere in the app, and
  /// from a cold start, so the navigator is reachable by key.
  final GlobalKey<NavigatorState> _nav = GlobalKey<NavigatorState>();

  /// False until the splash has handed over to the shell. An adhan that arrives
  /// before that is held, not pushed: the splash replaces the route it was
  /// pushed on, and the screen would disappear with it.
  bool _shellReady = false;

  @override
  void initState() {
    super.initState();
    kLightMode.addListener(_modeChanged);
    AdhanArrival.pending.addListener(_showAdhan);
    // The adhan can already be waiting: a tap that started the app from cold is
    // taken before runApp, when no listener exists yet, and a ValueNotifier
    // does not replay a value to a listener that arrives later.
    if (AdhanArrival.pending.value != null) _showAdhan();
    _restore();
  }

  /// A prayer arrived: put the adhan screen up, over whatever is showing.
  void _showAdhan() {
    final call = AdhanArrival.pending.value;
    if (call == null) return;
    if (!_shellReady) return;
    final nav = _nav.currentState;
    if (nav == null) {
      // Still on the splash: try again once a frame has been laid out.
      WidgetsBinding.instance.addPostFrameCallback((_) => _showAdhan());
      return;
    }
    if (nav.canPop() && _adhanShowing) return;
    _adhanShowing = true;
    AdhanArrival.clear();
    nav
        .push(
          MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (_) => AdhanArrivalScreen(call: call),
          ),
        )
        .whenComplete(() => _adhanShowing = false);
  }

  bool _adhanShowing = false;

  // The stored choice lives in the app rather than in main(), so the widget
  // test can boot the real app and still see it come back.
  Future<void> _restore() async {
    final prefs = await SharedPreferences.getInstance();
    final light = prefs.getBool('light');
    if (light != null) kLightMode.value = light;
  }

  @override
  void dispose() {
    AdhanArrival.pending.removeListener(_showAdhan);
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
      navigatorKey: _nav,
      home: SplashScreen(
        onSettled: () {
          _shellReady = true;
          _showAdhan();
        },
      ),
    );
  }
}
