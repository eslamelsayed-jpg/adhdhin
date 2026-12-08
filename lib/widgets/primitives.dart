import 'package:material_ui/material_ui.dart';

import '../../core/tokens.dart';

/// A chevron drawn to the exact size and weight measured on the mockup
/// instead of an icon glyph (icons come with their own padding and optical
/// weight, which never matches a locked design).
class Chevron extends StatelessWidget {
  const Chevron({
    super.key,
    required this.width,
    required this.height,
    required this.stroke,
    required this.color,
    this.pointsLeft = true,
  });

  final double width;
  final double height;
  final double stroke;
  final Color color;
  final bool pointsLeft;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _ChevronPainter(
          stroke: stroke,
          color: color,
          pointsLeft: pointsLeft,
        ),
      ),
    );
  }
}

class _ChevronPainter extends CustomPainter {
  _ChevronPainter({
    required this.stroke,
    required this.color,
    required this.pointsLeft,
  });

  final double stroke;
  final Color color;
  final bool pointsLeft;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final path = Path();
    if (pointsLeft) {
      path.moveTo(size.width, stroke / 2);
      path.lineTo(0, size.height / 2);
      path.lineTo(size.width, size.height - stroke / 2);
    } else {
      path.moveTo(0, stroke / 2);
      path.lineTo(size.width, size.height / 2);
      path.lineTo(0, size.height - stroke / 2);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_ChevronPainter old) =>
      old.stroke != stroke || old.color != color || old.pointsLeft != pointsLeft;
}

/// A hairline that stays exactly one hairline wide on every screen.
class Hairline extends StatelessWidget {
  const Hairline({
    super.key,
    required this.color,
    this.width,
    this.thickness = T.hairline,
  });

  final Color color;
  final double? width;
  final double thickness;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: thickness,
      color: color,
    );
  }
}
