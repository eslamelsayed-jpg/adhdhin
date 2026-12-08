import 'package:material_ui/material_ui.dart';

import '../../core/tokens.dart';
import '../../data/places.dart';
import '../../widgets/mihrab.dart';
import '../home/home_screen.dart';

/// Opening screen, shown once per cold start (not when the app comes back from
/// the background, because this route is only built when the process starts).
///
/// Two seconds, tappable to skip, and it does the gazetteer load while it is on
/// screen so the wait is not wasted.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    final started = DateTime.now();
    final places = await Places.load();
    final elapsed = DateTime.now().difference(started);
    const minimum = Duration(seconds: 2);
    if (elapsed < minimum) {
      await Future<void>.delayed(minimum - elapsed);
    }
    if (!mounted) return;
    _go(places);
  }

  void _go(Places places) {
    if (_leaving) return;
    _leaving = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, _, _) => HomeScreen(places: places),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: T.bgBottom,
      body: GestureDetector(
        onTap: () => Places.load().then(_go),
        behavior: HitTestBehavior.opaque,
        child: DecoratedBox(
          decoration: const BoxDecoration(gradient: T.background),
          child: SafeArea(
            child: Center(
              child: MihrabPanel(
                width: 274,
                height: 306.7,
                glowOpacity: 0.34,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 81,
                      height: 81,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: T.iconRing, width: 0.7),
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          'assets/branding/app_icon.png',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 18),
                      child: Text(
                        'إِنَّ الصَّلَاةَ كَانَتْ عَلَى\nالْمُؤْمِنِينَ كِتَابًا مَوْقُوتًا',
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontFamily: T.nastaliq,
                          fontSize: 17,
                          height: 2.05,
                          color: T.gold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
