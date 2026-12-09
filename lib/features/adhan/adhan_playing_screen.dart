import 'package:material_ui/material_ui.dart';

import '../../core/tokens.dart';
import '../../data/adhan_player.dart';
import '../../data/muezzins.dart';
import '../../widgets/primitives.dart';

/// What the phone shows while the adhan is actually sounding: who is calling,
/// how much of the call is left, and one way out of it.
class AdhanPlayingScreen extends StatefulWidget {
  const AdhanPlayingScreen({super.key, required this.muezzin, this.prayerNameAr});

  final Muezzin muezzin;
  final String? prayerNameAr;

  @override
  State<AdhanPlayingScreen> createState() => _AdhanPlayingScreenState();
}

class _AdhanPlayingScreenState extends State<AdhanPlayingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    AdhanPlayer.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    AdhanPlayer.instance.removeListener(_refresh);
    _pulse.dispose();
    super.dispose();
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {});
    if (!AdhanPlayer.instance.playing) {
      Navigator.of(context).maybePop();
    }
  }

  String _mmss(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final p = AdhanPlayer.instance;
    final remaining = p.remaining;
    return Scaffold(
      backgroundColor: T.bgBottom,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: T.background),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: T.pagePadding),
            child: Column(
              children: [
                const SizedBox(height: 18),
                Text(
                  widget.prayerNameAr == null ? 'الأذان' : 'أذان ${widget.prayerNameAr}',
                  style: const TextStyle(
                    fontFamily: T.arabic,
                    fontSize: 14,
                    letterSpacing: 1.5,
                    color: T.goldDim,
                  ),
                ),
                const SizedBox(height: 14),
                AnimatedBuilder(
                  animation: _pulse,
                  builder: (context, child) {
                    final scale = 1 + _pulse.value * 0.06;
                    return Transform.scale(
                      scale: scale,
                      child: Container(
                        width: 168,
                        height: 168,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: T.surface,
                          border: Border.all(color: T.archBorder, width: 1),
                          boxShadow: [
                            BoxShadow(
                              color: T.gold.withValues(alpha: 0.10 + _pulse.value * 0.10),
                              blurRadius: 42,
                              spreadRadius: 6,
                            ),
                          ],
                        ),
                        child: const Center(
                          child: Icon(Icons.graphic_eq, size: 50, color: T.gold),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 22),
                Text(
                  widget.muezzin.nameAr,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: T.arabic,
                    fontSize: 21,
                    fontWeight: FontWeight.w600,
                    color: T.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  remaining == Duration.zero ? '—' : _mmss(remaining),
                  style: const TextStyle(
                    fontFamily: T.arabic,
                    fontSize: 30,
                    fontWeight: FontWeight.w300,
                    color: T.gold,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'المتبقي من الأذان',
                  style: TextStyle(fontFamily: T.arabic, fontSize: 11.5, color: T.textMuted),
                ),
                const SizedBox(height: 10),
                // The words of the call, in the order they are said. The
                // recording's own phrase timings are not published with it,
                // so nothing here pretends to know which line is sounding.
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        for (final line in _adhanLines)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Text(
                              line,
                              textAlign: TextAlign.center,
                              textDirection: TextDirection.rtl,
                              style: const TextStyle(
                                fontFamily: T.uthmani,
                                fontSize: 15,
                                height: 1.9,
                                color: T.textMuted,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.headphones_outlined, size: 18),
                    label: const Text(
                      'متابعة في الخلفية',
                      style: TextStyle(fontFamily: T.arabic, fontSize: 13.5),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: T.textPrimary,
                      side: const BorderSide(color: T.dividerFull, width: 0.7),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await AdhanPlayer.instance.stop();
                      if (context.mounted) Navigator.of(context).maybePop();
                    },
                    icon: const Icon(Icons.stop_rounded, size: 20),
                    label: const Text(
                      'إيقاف الأذان',
                      style: TextStyle(fontFamily: T.arabic, fontSize: 15),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: T.gold,
                      side: const BorderSide(color: T.goldDim, width: 0.8),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Hairline(color: T.dividerFull),
                const SizedBox(height: 12),
                const Text(
                  'يمكن إيقاف الصوت من هنا في أي لحظة.',
                  style: TextStyle(fontFamily: T.arabic, fontSize: 11, color: T.textMuted),
                ),
                const SizedBox(height: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The call itself, line by line.
const List<String> _adhanLines = <String>[
  'اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ',
  'اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ',
  'أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ',
  'أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ',
  'أَشْهَدُ أَنَّ مُحَمَّدًا رَسُولُ اللَّهِ',
  'أَشْهَدُ أَنَّ مُحَمَّدًا رَسُولُ اللَّهِ',
  'حَيَّ عَلَى الصَّلَاةِ',
  'حَيَّ عَلَى الصَّلَاةِ',
  'حَيَّ عَلَى الْفَلَاحِ',
  'حَيَّ عَلَى الْفَلَاحِ',
  'اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ',
  'لَا إِلَهَ إِلَّا اللَّهُ',
];
