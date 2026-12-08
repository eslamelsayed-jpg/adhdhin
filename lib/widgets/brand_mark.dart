import 'package:material_ui/material_ui.dart';

import '../core/tokens.dart';

/// The app's mark: a crescent inside a hairline ring, drawn rather than
/// loaded from a file so it renders at any size and in the test harness too.
///
/// A crescent is built from two circles, the second one offset and cut out of
/// the first. No star, no polygon, nothing geometric.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, required this.size, this.ring = true});

  final double size;
  final bool ring;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _BrandMarkPainter(ring: ring)),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  const _BrandMarkPainter({required this.ring});

  final bool ring;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final outer = size.width / 2;

    if (ring) {
      canvas.drawCircle(
        centre,
        outer - 0.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7
          ..color = T.iconRing,
      );
    }

    // The crescent: the disc, minus a second disc shifted to the right and up,
    // which leaves a lit sliver on the left. 0.62 of the radius keeps it from
    // closing into a full circle at small sizes.
    final r = outer * 0.62;
    final offset = Offset(centre.dx + r * 0.42, centre.dy - r * 0.16);
    final crescent = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: centre, radius: r)),
      Path()..addOval(Rect.fromCircle(center: offset, radius: r * 0.94)),
    );

    canvas.drawPath(
      crescent,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [T.gold, T.goldDim],
        ).createShader(Rect.fromCircle(center: centre, radius: r)),
    );

    // A soft warm bloom behind the mark, so it sits in the arch rather than on
    // top of it.
    final bloom = Paint()
      ..shader = RadialGradient(
        colors: [T.gold.withValues(alpha: 0.16), T.gold.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: centre, radius: outer * 1.35));
    canvas.drawCircle(centre, outer * 1.35, bloom);
  }

  @override
  bool shouldRepaint(_BrandMarkPainter old) => old.ring != ring;
}
