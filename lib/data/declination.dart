import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// The angle between magnetic north and true north, at a place.
///
/// A phone's magnetometer points at magnetic north. The qibla bearing is
/// measured from true north, and in Egypt the two are about five degrees
/// apart, which is a visible error on a dial. The numbers come from the World
/// Magnetic Model (NOAA, WMM2025) sampled on a five degree grid at epoch
/// 2026.95; between grid points the value is interpolated, which is well
/// inside a tenth of a degree over the distance a phone is used at.
class Declination {
  Declination._();

  static const double _step = 5;
  static const double _latMin = -85;
  static const double _lonMin = -180;
  static const int _rows = 35;
  static const int _cols = 72;

  static List<List<int>>? _grid;

  static bool get ready => _grid != null;

  static Future<void> load() async {
    if (_grid != null) return;
    final raw = await rootBundle.loadString('assets/data/declination.tsv');
    final rows = <List<int>>[];
    for (final line in const LineSplitter().convert(raw)) {
      if (line.isEmpty || line.startsWith('#') || line.startsWith('lat')) {
        continue;
      }
      final parts = line.split('\t');
      rows.add(parts.skip(1).map((s) => int.parse(s)).toList(growable: false));
    }
    if (rows.length == _rows && rows.first.length == _cols) _grid = rows;
  }

  /// East-positive declination in degrees. Zero when the table is missing, so
  /// a caller that forgot to load it shows an uncorrected dial rather than
  /// crashing.
  static double at(double lat, double lon) {
    final grid = _grid;
    if (grid == null) return 0;

    final la = lat.clamp(_latMin, 85.0).toDouble();
    var lo = lon;
    while (lo < _lonMin) {
      lo += 360;
    }
    while (lo >= 180) {
      lo -= 360;
    }

    final fy = (la - _latMin) / _step;
    final fx = (lo - _lonMin) / _step;
    final y0 = fy.floor().clamp(0, _rows - 1);
    final y1 = (y0 + 1).clamp(0, _rows - 1);
    final x0 = fx.floor().clamp(0, _cols - 1);
    final x1 = (x0 + 1) % _cols;
    final ty = fy - y0;
    final tx = fx - x0;

    double v(int y, int x) => grid[y][x].toDouble();
    final top = v(y0, x0) * (1 - tx) + v(y0, x1) * tx;
    final bottom = v(y1, x0) * (1 - tx) + v(y1, x1) * tx;
    return (top * (1 - ty) + bottom * ty) / 100;
  }
}
