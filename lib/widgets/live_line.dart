import 'package:material_ui/material_ui.dart';

import '../core/tokens.dart';

/// The line being called, in the app's own face, at the size and depth the
/// owner signed off: one light, a wide gold bloom with a tighter one inside it,
/// and a soft dark shadow tucked under the strokes for depth.
///
/// This is the single copy of that styling. The proof test and the adhan screen
/// both draw from here, so what he approved is what ships.
class LiveLine extends StatelessWidget {
  const LiveLine({
    super.key,
    required this.text,
    this.size = 46,
    this.maxLines = 2,
    this.family = 'Nastaliq',
  });

  final String text;
  final double size;
  final int maxLines;

  /// The face. Nastaliq is the one the owner signed off; the proof also renders
  /// the alternatives so a future choice is one line, not a rewrite.
  final String family;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      maxLines: maxLines,
      style: TextStyle(
        fontFamily: family,
        fontSize: size,
        height: 1.7,
        color: T.gold,
        shadows: <Shadow>[
          Shadow(color: T.gold.withValues(alpha: 0.60), blurRadius: 30),
          Shadow(color: T.gold.withValues(alpha: 0.28), blurRadius: 10),
          Shadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
    );
  }
}
