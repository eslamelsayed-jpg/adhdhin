import 'package:geolocator/geolocator.dart';

import 'places.dart';

/// Resolves the device's own position into a [Place].
///
/// The coordinates used for the calculation are the device's real ones; the
/// bundled gazetteer is only asked which governorate/country that point falls
/// in, so the country's calculation method and the local timezone come with
/// it. No network and no geocoding service is involved.
class Locator {
  Locator._();

  static Future<Place?> devicePlace(Places places) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return places.placeForCoordinates(position.latitude, position.longitude);
    } catch (_) {
      return null;
    }
  }
}
