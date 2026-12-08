import 'package:material_ui/material_ui.dart';

import 'core/tokens.dart';
import 'data/prayer_engine.dart';
import 'features/splash/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  PrayerEngine.init();
  runApp(const AdhdhinApp());
}

class AdhdhinApp extends StatelessWidget {
  const AdhdhinApp({super.key});

  @override
  Widget build(BuildContext context) {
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
        colorScheme: const ColorScheme.dark(
          primary: T.gold,
          surface: T.surface,
          onSurface: T.textPrimary,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
