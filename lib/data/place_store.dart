import 'package:material_ui/material_ui.dart';

import 'places.dart';

/// The place every tab agrees on.
///
/// Home resolves the position (device fix, or the manual pick), and the other
/// tabs read it from here, so switching governorate in one place cannot leave
/// the timetable on the old city.
class PlaceStore {
  PlaceStore._();

  static final PlaceStore instance = PlaceStore._();

  final ValueNotifier<Place?> place = ValueNotifier<Place?>(null);

  void set(Place p) {
    final current = place.value;
    final same = current != null &&
        current.lat == p.lat &&
        current.lon == p.lon &&
        current.displayName == p.displayName;
    if (!same) place.value = p;
  }
}
