import 'package:material_ui/material_ui.dart';

import '../../core/tokens.dart';
import '../../data/places.dart';
import '../home/home_screen.dart';
import '../more/more_screen.dart';
import '../muezzin/muezzin_screen.dart';
import '../times/month_screen.dart';

/// The four tabs the owner settled on, in his order: home first, About inside
/// المزيد.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.places});

  final Places places;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  /// Bumped every time the muezzin tab is opened, so the list re-reads which
  /// voices are on the phone instead of showing what was true at app start.
  int _muezzinEpoch = 0;

  void _select(int i) {
    setState(() {
      if (i == 2 && _index != 2) _muezzinEpoch++;
      _index = i;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: T.bgBottom,
      body: IndexedStack(
        index: _index,
        children: <Widget>[
          HomeScreen(places: widget.places),
          MonthScreen(places: widget.places),
          MuezzinScreen(key: ValueKey<int>(_muezzinEpoch)),
          MoreScreen(places: widget.places),
        ],
      ),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: T.surface,
          indicatorColor: T.tile,
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => TextStyle(
              fontFamily: T.arabic,
              fontSize: 11.5,
              height: 1.3,
              color: states.contains(WidgetState.selected) ? T.gold : T.textMuted,
            ),
          ),
          iconTheme: WidgetStateProperty.resolveWith(
            (states) => IconThemeData(
              size: 22,
              color: states.contains(WidgetState.selected) ? T.gold : T.textMuted,
            ),
          ),
        ),
        child: NavigationBar(
          height: 64,
          selectedIndex: _index,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          onDestinationSelected: _select,
          destinations: const <NavigationDestination>[
            NavigationDestination(
              icon: Icon(Icons.access_time_outlined),
              selectedIcon: Icon(Icons.access_time_filled),
              label: 'الرئيسية',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month),
              label: 'المواقيت',
            ),
            NavigationDestination(
              icon: Icon(Icons.record_voice_over_outlined),
              selectedIcon: Icon(Icons.record_voice_over),
              label: 'المؤذن',
            ),
            NavigationDestination(
              icon: Icon(Icons.more_horiz),
              selectedIcon: Icon(Icons.more_horiz),
              label: 'المزيد',
            ),
          ],
        ),
      ),
    );
  }
}
