import 'dart:math' as math;

/// The arithmetic of the qibla, kept apart from the screen so it can be tested
/// without a sensor.
class Qibla {
  Qibla._();

  static const double kaabaLat = 21.4225;
  static const double kaabaLon = 39.8262;

  static double _rad(double d) => d * math.pi / 180;

  /// Great-circle initial bearing from a place to the Kaaba, degrees from true
  /// north, clockwise.
  static double bearing(double lat, double lon) {
    final phi1 = _rad(lat);
    final phi2 = _rad(kaabaLat);
    final dLon = _rad(kaabaLon - lon);
    final y = math.sin(dLon);
    final x = math.cos(phi1) * math.tan(phi2) - math.sin(phi1) * math.cos(dLon);
    return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
  }

  /// Great-circle distance to the Kaaba, kilometres.
  static double distanceKm(double lat, double lon) {
    const r = 6371.0;
    final dLat = _rad(kaabaLat - lat);
    final dLon = _rad(kaabaLon - lon);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(_rad(lat)) * math.cos(_rad(kaabaLat)) *
            math.pow(math.sin(dLon / 2), 2);
    return 2 * r * math.asin(math.sqrt(a));
  }

  /// A magnetic heading corrected to true north.
  static double trueHeading(double magnetic, double declination) =>
      (magnetic + declination + 360) % 360;

  /// Where the needle points on the screen, given the way the phone is facing.
  /// Zero means straight up the screen.
  static double needleOnScreen(double bearing, double trueHeading) =>
      (bearing - trueHeading + 360) % 360;

  /// Shortest way round from [from] to [to], in (-180, 180].
  static double shortestTurn(double from, double to) {
    var d = (to - from) % 360;
    if (d > 180) d -= 360;
    if (d < -180) d += 360;
    return d;
  }

  /// One step of a low-pass filter on a heading, so the needle does not shake
  /// with every magnetometer sample.
  static double smooth(double previous, double sample, [double weight = 0.25]) =>
      (previous + shortestTurn(previous, sample) * weight + 360) % 360;
}
