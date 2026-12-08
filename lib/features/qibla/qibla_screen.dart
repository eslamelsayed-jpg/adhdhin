import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/tokens.dart';
import '../../data/places.dart';

/// Which way the Kaaba is from here, on a dial.
///
/// The dial is fixed to true north, not to the phone's heading: without a
/// compass reading the honest thing is to show the bearing and let the person
/// turn the phone until the arrow points away from them, rather than pretend
/// to know which way the phone is facing.
class QiblaScreen extends StatelessWidget {
  const QiblaScreen({super.key, required this.place});

  final Place place;

  static const double _kaabaLat = 21.4225;
  static const double _kaabaLon = 39.8262;

  double get bearing {
    final phi1 = place.lat * math.pi / 180;
    final phi2 = _kaabaLat * math.pi / 180;
    final dLon = (_kaabaLon - place.lon) * math.pi / 180;
    final y = math.sin(dLon);
    final x = math.cos(phi1) * math.tan(phi2) - math.sin(phi1) * math.cos(dLon);
    return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
  }

  /// Great-circle distance to the Kaaba, in kilometres.
  double get distanceKm {
    const r = 6371.0;
    final dLat = (_kaabaLat - place.lat) * math.pi / 180;
    final dLon = (_kaabaLon - place.lon) * math.pi / 180;
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(place.lat * math.pi / 180) *
            math.cos(_kaabaLat * math.pi / 180) *
            math.pow(math.sin(dLon / 2), 2);
    return 2 * r * math.asin(math.sqrt(a));
  }

  @override
  Widget build(BuildContext context) {
    final b = bearing;
    return Scaffold(
      backgroundColor: T.bgBottom,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: T.background),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.chevron_right, color: T.goldDim),
                    ),
                    Expanded(
                      child: Text(
                        'اتجاه القبلة',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: T.arabic,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: T.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              const Spacer(),
              SizedBox(
                width: 280,
                height: 280,
                child: CustomPaint(painter: _DialPainter(bearing: b)),
              ),
              const Spacer(),
              Text(
                '${b.round()}° من الشمال',
                style: const TextStyle(
                  fontFamily: T.arabic,
                  fontSize: 24,
                  fontWeight: FontWeight.w500,
                  color: T.gold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'المسافة إلى الكعبة ${distanceKm.round()} كم',
                style: const TextStyle(
                  fontFamily: T.arabic,
                  fontSize: 13,
                  color: T.textMuted,
                ),
              ),
              const SizedBox(height: 28),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 36),
                child: Text(
                  'وجّه الهاتف حتى يشير السهم إلى الأمام. الاتجاه من ${place.displayName}.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: T.arabic,
                    fontSize: 12,
                    height: 1.7,
                    color: T.textMuted,
                  ),
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  const _DialPainter({required this.bearing});

  final double bearing;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 6;

    canvas.drawCircle(
      centre,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = T.archBorder,
    );
    canvas.drawCircle(
      centre,
      radius * 0.72,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6
        ..color = T.dividerFull,
    );

    // Degree ticks every 15 degrees, longer every 45.
    for (var deg = 0; deg < 360; deg += 15) {
      final a = (deg - 90) * math.pi / 180;
      final inner = radius * (deg % 45 == 0 ? 0.86 : 0.92);
      canvas.drawLine(
        centre + Offset(math.cos(a), math.sin(a)) * inner,
        centre + Offset(math.cos(a), math.sin(a)) * radius,
        Paint()
          ..strokeWidth = deg % 45 == 0 ? 1.1 : 0.6
          ..color = deg % 45 == 0 ? T.goldDim : T.dividerFull,
      );
    }

    // The needle: a slim gold arrow from the centre to the rim.
    final a = (bearing - 90) * math.pi / 180;
    final tip = centre + Offset(math.cos(a), math.sin(a)) * (radius * 0.78);
    final left = centre +
        Offset(math.cos(a + 2.6), math.sin(a + 2.6)) * (radius * 0.12);
    final right = centre +
        Offset(math.cos(a - 2.6), math.sin(a - 2.6)) * (radius * 0.12);
    final needle = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(left.dx, left.dy)
      ..lineTo(centre.dx, centre.dy)
      ..lineTo(right.dx, right.dy)
      ..close();
    canvas.drawPath(needle, Paint()..color = T.gold);

    // North marker.
    final n = centre - Offset(0, radius * 0.80);
    final tp = TextPainter(
      text: const TextSpan(
        text: 'ش',
        style: TextStyle(fontFamily: T.arabic, fontSize: 13, color: T.textMuted),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    tp.paint(canvas, n - Offset(tp.width / 2, tp.height / 2));

    canvas.drawCircle(centre, 3.5, Paint()..color = T.gold);
  }

  @override
  bool shouldRepaint(_DialPainter old) => old.bearing != bearing;
}
