import 'package:material_ui/material_ui.dart';

import '../../core/tokens.dart';
import '../../data/places.dart';
import '../../widgets/primitives.dart';

/// What the picker hands back: a concrete place, or "follow the device".
class LocationChoice {
  const LocationChoice.place(Place this.place) : useDevice = false;
  const LocationChoice.device()
      : place = null,
        useDevice = true;

  final Place? place;
  final bool useDevice;
}

/// Pick any country, then any governorate/region or city inside it, or search
/// the whole world at once. Everything is bundled, so it works offline.
class LocationScreen extends StatefulWidget {
  const LocationScreen({super.key, required this.places});

  final Places places;

  @override
  State<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends State<LocationScreen> {
  final _controller = TextEditingController();
  String _query = '';
  Place? _openCountry;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _subtitleFor(Place p) {
    final country = widget.places.country(p.countryIso);
    switch (p.kind) {
      case PlaceKind.country:
        return '${widget.places.inCountry(p.countryIso).length} مدينة ومنطقة';
      case PlaceKind.region:
        return country?.displayName ?? p.countryIso;
      case PlaceKind.city:
        final region = widget.places.region(p.countryIso, p.admin1);
        return [
          if (region != null) region.displayName,
          if (country != null) country.displayName,
        ].join('، ');
    }
  }

  List<Place> get _items {
    if (_query.trim().isNotEmpty) return widget.places.search(_query);
    if (_openCountry != null) {
      return widget.places.inCountry(_openCountry!.countryIso);
    }
    return widget.places.countries;
  }

  bool get _showDeviceRow => _query.trim().isEmpty && _openCountry == null;

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final offset = _showDeviceRow ? 1 : 0;

    return Scaffold(
      backgroundColor: T.bgBottom,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: T.background),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 60,
                child: Stack(
                  children: [
                    Center(
                      child: Text(
                        _openCountry == null || _query.isNotEmpty
                            ? 'اختر الموقع'
                            : _openCountry!.displayName,
                        style: const TextStyle(
                          fontFamily: T.arabic,
                          fontSize: 17,
                          fontWeight: FontWeight.w500,
                          color: T.textPrimary,
                          height: 1.2,
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      end: 16,
                      top: 0,
                      bottom: 0,
                      child: GestureDetector(
                        onTap: () {
                          if (_openCountry != null && _query.isEmpty) {
                            setState(() => _openCountry = null);
                          } else {
                            Navigator.of(context).maybePop();
                          }
                        },
                        behavior: HitTestBehavior.opaque,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8),
                          child: Center(
                            child: Chevron(
                              width: 10,
                              height: 19,
                              stroke: 1.6,
                              color: T.textPrimary,
                              pointsLeft: false,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: T.pagePadding),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: T.surface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.search, size: 18, color: T.textMuted),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          onChanged: (v) => setState(() => _query = v),
                          style: const TextStyle(
                            fontFamily: T.arabic,
                            fontSize: 14,
                            color: T.textPrimary,
                          ),
                          cursorColor: T.gold,
                          decoration: const InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            hintText: 'ابحث عن مدينة أو دولة',
                            hintStyle: TextStyle(
                              fontFamily: T.arabic,
                              fontSize: 13,
                              color: T.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    T.pagePadding,
                    4,
                    T.pagePadding,
                    24,
                  ),
                  itemCount: items.length + offset,
                  separatorBuilder: (_, _) => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 2),
                    child: Hairline(color: T.dividerFull),
                  ),
                  itemBuilder: (_, i) {
                    if (offset == 1 && i == 0) {
                      return _row(
                        title: 'موقعي الحالي',
                        subtitle: 'يتابع الجهاز تلقائيًا',
                        icon: Icons.my_location,
                        onTap: () => Navigator.of(context)
                            .pop(const LocationChoice.device()),
                      );
                    }
                    final p = items[i - offset];
                    return _row(
                      title: p.displayName,
                      subtitle: _subtitleFor(p),
                      trailing: p.kind == PlaceKind.country,
                      onTap: () {
                        if (p.kind == PlaceKind.country) {
                          setState(() {
                            _openCountry = p;
                            _controller.clear();
                            _query = '';
                          });
                        } else {
                          Navigator.of(context).pop(LocationChoice.place(p));
                        }
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row({
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    IconData? icon,
    bool trailing = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: T.goldDim),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: T.arabic,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: T.textPrimary,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontFamily: T.arabic,
                      fontSize: 11,
                      color: T.textMuted,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing)
              const Chevron(
                width: 6,
                height: 11,
                stroke: 1.4,
                color: T.chevronMuted,
                pointsLeft: true,
              ),
          ],
        ),
      ),
    );
  }
}
