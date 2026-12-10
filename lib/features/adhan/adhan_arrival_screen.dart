import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/tokens.dart';
import '../../data/adhan_arrival.dart';
import '../../data/adhan_player.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/live_line.dart';

/// What comes up over the lock screen when a prayer arrives.
///
/// This is the activity a full-screen intent opens: the mark, the prayer, the
/// line being called, and one way out. Nothing here is private, so it is drawn
/// before the owner unlocks anything.
///
/// The line is the same one he approved, at the same size and depth. Until a
/// verified timing table exists for each recording it holds the opening takbir
/// rather than pretending to follow the voice.
class AdhanArrivalScreen extends StatefulWidget {
  const AdhanArrivalScreen({super.key, required this.call});

  final AdhanCall call;

  @override
  State<AdhanArrivalScreen> createState() => _AdhanArrivalScreenState();
}

class _AdhanArrivalScreenState extends State<AdhanArrivalScreen> {
  bool _stopped = false;

  /// The way out: cancel the notification, which is what is making the sound.
  /// Cancelling stops the recording and takes the screen down with it.
  Future<void> _stop() async {
    if (_stopped) return;
    setState(() => _stopped = true);
    try {
      await FlutterLocalNotificationsPlugin()
          .cancel(id: widget.call.notificationId);
    } catch (_) {
      // The notification is gone already; nothing left to silence.
    }
    try {
      if (AdhanPlayer.instance.playing) await AdhanPlayer.instance.stop();
    } catch (_) {
      // Only a preview plays inside the app.
    }
    AdhanArrival.clear();
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: T.bgBottom,
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            child: DecoratedBox(decoration: BoxDecoration(gradient: T.background)),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.42),
                  radius: 0.8,
                  colors: <Color>[
                    T.gold.withValues(alpha: 0.18),
                    T.gold.withValues(alpha: 0.05),
                    Colors.transparent,
                  ],
                  stops: const <double>[0.0, 0.42, 1.0],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(180)),
                  border: Border.all(color: T.archBorder, width: 1),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              child: Column(
                children: <Widget>[
                  const BrandMark(size: 84),
                  const SizedBox(height: 22),
                  Text(
                    'أذان ${widget.call.prayerAr} الآن',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: T.arabic,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: T.gold,
                    ),
                  ),
                  const Spacer(),
                  const LiveLine(text: 'اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ'),
                  const Spacer(),
                  Text(
                    'إِنَّ الصَّلَاةَ كَانَتْ عَلَى الْمُؤْمِنِينَ كِتَابًا مَّوْقُوتًا',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: T.uthmani,
                      fontSize: 14,
                      height: 1.9,
                      color: T.goldDim,
                    ),
                  ),
                  const SizedBox(height: 26),
                  FilledButton(
                    onPressed: _stopped ? null : _stop,
                    style: FilledButton.styleFrom(
                      backgroundColor: T.gold,
                      foregroundColor: T.bgBottom,
                      minimumSize: const Size.fromHeight(56),
                    ),
                    child: Text(
                      _stopped ? 'تم الإيقاف' : 'إيقاف الأذان',
                      style: TextStyle(
                        fontFamily: T.arabic,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
