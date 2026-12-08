import 'package:material_ui/material_ui.dart';

import '../core/tokens.dart';

/// The arched panel shared by the app's identity screens: a semicircular top,
/// straight sides, a flat bottom, a hairline border and a warm glow behind the
/// icon. Same shape as the locked About mockup.
class MihrabPanel extends StatelessWidget {
  const MihrabPanel({
    super.key,
    required this.width,
    required this.height,
    required this.child,
    this.borderWidth = 0.7,
    this.glowAlignment = const Alignment(0, -0.6),
    this.glowRadius = 0.55,
    this.glowOpacity = 0.30,
  });

  final double width;
  final double height;
  final Widget child;
  final double borderWidth;
  final Alignment glowAlignment;
  final double glowRadius;
  final double glowOpacity;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _MihrabPainter(
                borderWidth: borderWidth,
                glowAlignment: glowAlignment,
                glowRadius: glowRadius,
                glowOpacity: glowOpacity,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _MihrabPainter extends CustomPainter {
  const _MihrabPainter({
    required this.borderWidth,
    required this.glowAlignment,
    required this.glowRadius,
    required this.glowOpacity,
  });

  final double borderWidth;
  final Alignment glowAlignment;
  final double glowRadius;
  final double glowOpacity;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.width / 2;
    final arch = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, radius)
      ..arcToPoint(Offset(size.width, radius),
          radius: Radius.circular(radius), clockwise: true)
      ..lineTo(size.width, size.height)
      ..close();

    canvas.save();
    canvas.clipPath(arch);
    canvas.drawPath(arch, Paint()..color = T.surface);
    final glow = Paint()
      ..shader = RadialGradient(
        center: glowAlignment,
        radius: glowRadius,
        colors: [
          T.gold.withValues(alpha: glowOpacity),
          T.gold.withValues(alpha: glowOpacity * 0.45),
          T.gold.withValues(alpha: glowOpacity * 0.12),
          T.gold.withValues(alpha: 0),
        ],
        stops: const [0.0, 0.3, 0.62, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), glow);
    canvas.restore();

    canvas.drawPath(
      arch,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth
        ..color = T.archBorder,
    );
  }

  @override
  bool shouldRepaint(_MihrabPainter old) =>
      old.borderWidth != borderWidth ||
      old.glowAlignment != glowAlignment ||
      old.glowRadius != glowRadius ||
      old.glowOpacity != glowOpacity;
}
