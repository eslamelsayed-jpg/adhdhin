import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/tokens.dart';
import '../../data/places.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/mihrab.dart';
import '../../data/permissions.dart';
import '../permissions/permission_screen.dart';
import '../shell/app_shell.dart';

/// Opening screen, shown once per cold start (not when the app comes back from
/// the background, because this route is only built when the process starts).
///
/// Two seconds, tappable to skip, and it does the gazetteer load while it is on
/// screen so the wait is not wasted.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.onSettled});

  /// Called once the shell is the screen the owner is looking at. The adhan
  /// screen waits for this: pushed any earlier, the splash's own replacement
  /// would take it back down and the prayer would land on the home tab.
  final VoidCallback? onSettled;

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
        pageBuilder: (_, _, _) => _Entry(places: places),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
    // The route is on the stack now; the shell is what the owner will be
    // looking at once the fade finishes. A pending adhan is pushed after that
    // frame, so it lands on top of the shell rather than on the splash.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onSettled?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: T.bgBottom,
      body: GestureDetector(
        onTap: () => Places.load().then(_go),
        behavior: HitTestBehavior.opaque,
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: T.background),
          child: LayoutBuilder(
            builder: (context, box) {
              // The arch is the screen. It runs from near the top edge to the
              // bottom edge, so the opening reads as a doorway rather than a
              // card floating in a dark field.
              final archWidth = box.maxWidth * 0.92;
              final archHeight = box.maxHeight * 0.88;
              return Stack(
                children: [
                  Positioned(
                    left: (box.maxWidth - archWidth) / 2,
                    bottom: -1,
                    width: archWidth,
                    height: archHeight,
                    child: MihrabPanel(
                      width: archWidth,
                      height: archHeight,
                      glowOpacity: 0.30,
                      glowAlignment: const Alignment(0, -0.35),
                      glowRadius: 0.6,
                      child: SizedBox.expand(
                        child: Padding(
                        // Everything sits below the curve: the arch's top half
                        // circle is archWidth/2 tall, so the content starts
                        // just under it.
                        padding: EdgeInsets.only(
                          top: archWidth * 0.40,
                          left: 26,
                          right: 26,
                          bottom: 34,
                        ),
                        child: Column(
                          children: [
                            const BrandMark(size: 92),
                            const SizedBox(height: 20),
                            Text(
                              'أذِّن',
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontFamily: T.nastaliq,
                                fontSize: 52,
                                height: 1.5,
                                color: T.gold,
                              ),
                            ),
                            const SizedBox(height: 22),
                            Text(
                              'ADHDHIN',
                              style: TextStyle(
                                fontSize: 10.5,
                                letterSpacing: 4.6,
                                fontWeight: FontWeight.w500,
                                color: T.gold.withValues(alpha: 0.55),
                              ),
                            ),
                            const SizedBox(height: 18),
                            Text(
                              'أوقات الصلاة والأذان',
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.4,
                                color: T.gold.withValues(alpha: 0.42),
                              ),
                            ),
                            const Spacer(flex: 4),
                            Container(
                              width: 34,
                              height: 0.7,
                              color: T.gold.withValues(alpha: 0.30),
                            ),
                            const SizedBox(height: 30),
                            Text(
                              'إِنَّ ٱلصَّلَوٰةَ كَانَتْ عَلَى\nٱلْمُؤْمِنِينَ كِتَٰبًا مَّوْقُوتًا',
                              textAlign: TextAlign.center,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontFamily: T.uthmani,
                                fontSize: 23,
                                height: 2.15,
                                color: T.gold,
                              ),
                            ),
                            const Spacer(flex: 2),
                          ],
                        ),
                      ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The first thing after the opening screen: the one place the app asks for
/// what the adhan needs, once per install, and then never again.
class _Entry extends StatefulWidget {
  const _Entry({required this.places});

  final Places places;

  @override
  State<_Entry> createState() => _EntryState();
}

class _EntryState extends State<_Entry> {
  static const String _askedKey = 'perm.asked.v1';

  bool _asked = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    // No native permission side means no Android underneath - a widget test or
    // a desktop run - and there is nothing to ask for there.
    final state = await Permissions.state();
    if (!mounted) return;
    setState(() => _asked = (prefs.getBool(_askedKey) ?? false) || state.isEmpty);
  }

  Future<void> _done() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_askedKey, true);
    if (mounted) setState(() => _asked = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_asked) return AppShell(places: widget.places);
    return PermissionScreen(onDone: _done);
  }
}
