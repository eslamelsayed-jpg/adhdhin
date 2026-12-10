import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_compass/flutter_compass.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/tokens.dart';
import '../../data/declination.dart';
import '../../data/places.dart';
import '../../data/qibla_math.dart';

/// Which way the Kaaba is from here, and which way the phone is pointing.
///
/// Three things have to be true for the dial to be worth looking at:
///  * the bearing is a great-circle bearing to the Kaaba, measured from true
///    north;
///  * the phone's magnetic heading is corrected to true north with the local
///    declination, which in Egypt is about five degrees;
///  * when the phone has no usable compass the screen says so and gives the
///    number to follow, instead of drawing a needle that does not move.
class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key, required this.place});

  final Place place;

  /// A heading to use instead of the sensor, for the widget test: a phone in a
  /// test harness has no magnetometer.
  static double? debugHeading;

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  StreamSubscription<CompassEvent>? _sub;
  Timer? _watchdog;
  double? _heading;
  double _declination = 0;
  bool _sensorGaveUp = false;
  bool _weakSensor = false;

  double get _bearing => Qibla.bearing(widget.place.lat, widget.place.lon);
  double get _distanceKm => Qibla.distanceKm(widget.place.lat, widget.place.lon);

  @override
  void initState() {
    super.initState();
    _startDeclination();
    _startCompass();
  }

  Future<void> _startDeclination() async {
    try {
      await Declination.load();
      if (!mounted) return;
      setState(() => _declination = Declination.at(widget.place.lat, widget.place.lon));
    } catch (_) {
      // No table: the dial still works, it is just not corrected.
    }
  }

  void _startCompass() {
    final forced = QiblaScreen.debugHeading;
    if (forced != null) {
      _heading = forced;
      return;
    }
    // If nothing arrives within a few seconds the phone has no compass we can
    // use, and the screen switches to the number-only instruction.
    _watchdog = Timer(const Duration(seconds: 4), () {
      if (!mounted) return;
      setState(() => _sensorGaveUp = _heading == null);
    });
    try {
      _sub = FlutterCompass.events?.listen(
        (event) {
          final h = event.heading;
          if (h == null) return;
          _watchdog?.cancel();
          setState(() {
            _heading = _heading == null ? h : Qibla.smooth(_heading!, h);
            _sensorGaveUp = false;
            final a = event.accuracy;
            _weakSensor = a != null && a > 20;
          });
        },
        onError: (_) => setState(() => _sensorGaveUp = true),
        cancelOnError: false,
      );
    } catch (_) {
      _sensorGaveUp = true;
    }
    if (_sub == null) _sensorGaveUp = true;
  }

  @override
  void dispose() {
    _sub?.cancel();
    _watchdog?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bearing = _bearing;
    final heading = _heading;
    final trueHeading = heading == null ? null : Qibla.trueHeading(heading, _declination);
    final needle = trueHeading == null ? bearing : Qibla.needleOnScreen(bearing, trueHeading);

    return Scaffold(
      backgroundColor: T.bgBottom,
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: T.background),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.chevron_right, color: T.goldDim),
                    ),
                    Expanded(
                      child: Text(
                        'اتجاه القبلة',
                        textAlign: TextAlign.center,
                        style: TextStyle(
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
                child: CustomPaint(
                  painter: _DialPainter(
                    needle: needle,
                    dialTurn: trueHeading ?? 0,
                    live: trueHeading != null,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '${bearing.round()}° من الشمال',
                style: TextStyle(
                  fontFamily: T.arabic,
                  fontSize: 24,
                  fontWeight: FontWeight.w500,
                  color: T.gold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'المسافة إلى الكعبة ${_distanceKm.round()} كم',
                style: TextStyle(
                  fontFamily: T.arabic,
                  fontSize: 13,
                  color: T.textMuted,
                ),
              ),
              const SizedBox(height: 18),
              if (trueHeading != null && !_sensorGaveUp)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _aligned ? Icons.check_circle : Icons.my_location,
                        size: 16,
                        color: _aligned ? T.gold : T.chevronMuted,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _aligned ? 'مضبوط' : 'يدور مع الهاتف',
                        style: TextStyle(
                          fontFamily: T.arabic,
                          fontSize: 11.5,
                          color: _aligned ? T.gold : T.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  _advice(trueHeading),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: T.arabic,
                    fontSize: 12.5,
                    height: 1.8,
                    color: _sensorGaveUp ? T.goldDim : T.textMuted,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  'من ${widget.place.displayName} · التصحيح المغناطيسي '
                  '${_declination.toStringAsFixed(1)}°',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: T.arabic,
                    fontSize: 11,
                    height: 1.6,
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

  /// True when the phone is held pointing at the Kaaba, within five degrees.
  bool get _aligned {
    final h = _heading;
    if (h == null) return false;
    final n = Qibla.needleOnScreen(_bearing, Qibla.trueHeading(h, _declination));
    return n <= 5 || n >= 355;
  }

  String _advice(double? trueHeading) {
    if (_sensorGaveUp) {
      return 'هذا الهاتف لا يرسل قراءة بوصلة. خُذ الشمال من أي بوصلة أو من '
          'شمس الظهيرة، ثم اتجه ${_bearing.round()}° يمينًا من الشمال.';
    }
    if (_weakSensor) {
      return 'البوصلة تحتاج معايرة: حرّك الهاتف في الهواء على شكل رقم ٨ '
          'ثلاث مرات، وأبعده عن المعادن. وإن لم تستقر فالرقم '
          '${_bearing.round()}° هو المرجع.';
    }
    if (trueHeading == null) {
      return 'جارٍ قراءة البوصلة…';
    }
    // The phone turns itself now, so there is nothing to tell the user to do
    // by hand: the screen says only whether they are on the line yet.
    return _aligned ? 'أنت في اتجاه القبلة' : '';
  }
}

class _DialPainter extends CustomPainter {
  const _DialPainter({
    required this.needle,
    required this.dialTurn,
    required this.live,
  });

  /// Where the needle points on screen, degrees clockwise from straight up.
  final double needle;

  /// How far the dial has to turn so its zero sits at true north.
  final double dialTurn;
  final bool live;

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

    // The dial turns with the phone: everything drawn inside this save/restore
    // is in world coordinates, with zero at true north.
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    canvas.rotate(-dialTurn * math.pi / 180);

    for (var deg = 0; deg < 360; deg += 15) {
      final a = (deg - 90) * math.pi / 180;
      final inner = radius * (deg % 45 == 0 ? 0.86 : 0.92);
      canvas.drawLine(
        Offset(math.cos(a), math.sin(a)) * inner,
        Offset(math.cos(a), math.sin(a)) * radius,
        Paint()
          ..strokeWidth = deg % 45 == 0 ? 1.1 : 0.6
          ..color = deg % 45 == 0 ? T.goldDim : T.dividerFull,
      );
    }

    final n = Offset(0, -radius * 0.80);
    final tp = TextPainter(
      text: TextSpan(
        text: 'ش',
        style: TextStyle(fontFamily: T.arabic, fontSize: 13, color: T.textMuted),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    tp.paint(canvas, n - Offset(tp.width / 2, tp.height / 2));
    canvas.restore();

    // The needle is drawn in screen space, at the angle it would be seen at
    // when the phone is held the way the compass says it is.
    final a = (needle - 90) * math.pi / 180;
    final tip = centre + Offset(math.cos(a), math.sin(a)) * (radius * 0.78);
    final left = centre + Offset(math.cos(a + 2.6), math.sin(a + 2.6)) * (radius * 0.12);
    final right = centre + Offset(math.cos(a - 2.6), math.sin(a - 2.6)) * (radius * 0.12);
    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(left.dx, left.dy)
      ..lineTo(centre.dx, centre.dy)
      ..lineTo(right.dx, right.dy)
      ..close();
    canvas.drawPath(path, Paint()..color = T.gold);

    // The Kaaba sits at the head of the needle: a small dark square, the way
    // the house is drawn on a map.
    final marker = RRect.fromRectAndRadius(
      Rect.fromCenter(center: tip, width: 15, height: 15),
      const Radius.circular(2.5),
    );
    canvas.drawRRect(marker, Paint()..color = T.bgBottom);
    canvas.drawRRect(
      marker,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = T.gold,
    );
    canvas.drawLine(
      tip.translate(-7.5, -2.5),
      tip.translate(7.5, -2.5),
      Paint()
        ..strokeWidth = 1
        ..color = T.gold,
    );

    canvas.drawCircle(centre, 3.5, Paint()..color = T.gold);

    if (!live) {
      // A still dial must not look like a working one.
      canvas.drawCircle(
        centre,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = T.goldDim.withValues(alpha: 0.35),
      );
    }
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.needle != needle || old.dialTurn != dialTurn || old.live != live;
}
