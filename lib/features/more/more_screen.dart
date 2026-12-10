import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/tokens.dart';
import '../../core/version.dart';
import '../../data/permissions.dart';
import '../../data/place_store.dart';
import '../../data/prayer_alarms.dart';
import '../../data/places.dart';
import '../../data/prayer_engine.dart';
import '../../widgets/primitives.dart';
import '../about/about_screen.dart';
import '../qiyam/qiyam_screen.dart';
import '../location/location_screen.dart';

/// The fourth tab: the settings, and the way into About.
class MoreScreen extends StatefulWidget {
  const MoreScreen({super.key, required this.places});

  final Places places;

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  Place? _place;
  bool _auto = true;

  /// The one line that says the adhan will not arrive as it should, or null.
  String? _alarmLine;

  @override
  void initState() {
    super.initState();
    _place = PlaceStore.instance.place.value;
    PlaceStore.instance.place.addListener(_onPlace);
    _load();
  }

  void _onPlace() {
    if (!mounted) return;
    setState(() => _place = PlaceStore.instance.place.value);
  }

  @override
  void dispose() {
    PlaceStore.instance.place.removeListener(_onPlace);
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final state = await Permissions.state();
    if (!mounted) return;
    setState(() {
      _auto = prefs.getBool('auto') ?? true;
      _alarmLine = AlarmStatus.line(
        failedToArm: PrayerAlarms.failedToArm(prefs),
        state: state,
      );
    });
  }

  Future<void> _pickPlace() async {
    final choice = await Navigator.of(context).push<LocationChoice>(
      MaterialPageRoute(builder: (_) => LocationScreen(places: widget.places)),
    );
    if (choice == null) return;
    final prefs = await SharedPreferences.getInstance();
    if (choice.useDevice) {
      await prefs.setBool('auto', true);
    } else {
      final place = choice.place!;
      await prefs.setBool('auto', false);
      await prefs.setString('place', jsonEncode(place.toJson()));
    }
    if (!mounted) return;
    setState(() => _auto = choice.useDevice);
  }

  @override
  Widget build(BuildContext context) {
    final place = _place;
    final method = place == null
        ? ''
        : (PrayerMethods.arabicName[PrayerMethods.methodFor(place.countryIso)] ?? '');
    return DecoratedBox(
      decoration: BoxDecoration(gradient: T.background),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(T.pagePadding, 14, T.pagePadding, 24),
          children: <Widget>[
            Text(
              'المزيد',
              style: TextStyle(
                fontFamily: T.arabic,
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: T.textPrimary,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 14),
            _row(
              icon: Icons.place_outlined,
              title: 'الموقع',
              subtitle: place == null
                  ? 'جارٍ التحديد'
                  : '${place.displayName} · ${_auto ? 'يتبع الجهاز' : 'اختيار يدوي'}',
              onTap: _pickPlace,
            ),
            Hairline(color: T.dividerFull),
            _row(
              icon: Icons.calculate_outlined,
              title: 'طريقة الحساب',
              subtitle: place == null ? '' : '$method · تتبع بلد الموقع',
              onTap: () => _explain(
                context,
                'طريقة الحساب',
                'لكل بلد طريقتها في حساب الفجر والعشاء، والتطبيق يستخدم طريقة '
                    'الهيئة الرسمية في بلد الموقع. في مصر: الهيئة المصرية العامة '
                    'للمساحة، في السعودية: أم القرى، في تركيا: رئاسة الشؤون الدينية. '
                    'الوقت المعروض يتبع الجدول المنشور في البلد نفسه.',
              ),
            ),
            Hairline(color: T.dividerFull),
            _row(
              icon: Icons.notifications_active_outlined,
              title: 'الأذان والإشعارات',
              // When something is wrong this row says what, in one line, every
              // time the settings are opened - a refused permission must not be
              // something the owner has to remember.
              subtitle: _alarmLine ??
                  'التنبيه يحتاج إذنًا من النظام حتى يصل والتطبيق مغلق',
              onTap: () => _explain(
                context,
                'الأذان والإشعارات',
                'التطبيق يجدول الأذان لكل صلاة. بعض الهواتف توقف التطبيقات في '
                    'الخلفية لتوفير البطارية، فيحتاج التطبيق إلى استثناء من تحسين '
                    'البطارية وإلى السماح بالإشعارات، وإلا لن يصل الأذان والتطبيق مغلق.',
              ),
            ),
            Hairline(color: T.dividerFull),
            _row(
              icon: Icons.nightlight_outlined,
              title: 'قيام الليل',
              subtitle: 'تلاوة وتذكير ليلي في وقت تختاره',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const QiyamScreen()),
              ),
            ),
            Hairline(color: T.dividerFull),
            SwitchListTile.adaptive(
              contentPadding: const EdgeInsets.symmetric(horizontal: T.pagePadding),
              value: kLightMode.value,
              activeThumbColor: T.gold,
              onChanged: (v) async {
                kLightMode.value = v;
                final prefs = await SharedPreferences.getInstance();
                await prefs.setBool('light', v);
              },
              title: Text(
                'الوضع الفاتح',
                style: TextStyle(
                  fontFamily: T.arabic,
                  fontSize: 15,
                  color: T.textPrimary,
                ),
              ),
              subtitle: Text(
                'ورق دافئ وحبر أخضر، لا شاشة بيضاء.',
                style: TextStyle(
                  fontFamily: T.arabic,
                  fontSize: 11,
                  color: T.textMuted,
                ),
              ),
            ),
            Hairline(color: T.dividerFull),
            _row(
              icon: Icons.info_outline,
              title: 'عن التطبيق',
              subtitle: 'أذِّن · الإصدار $kVersion',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AboutScreen()),
              ),
            ),
            Hairline(color: T.dividerFull),
            const SizedBox(height: 20),
            Text(
              'أذِّن مجاني بالكامل، بدون إعلانات ولا نسخة مدفوعة، وبدون أي '
              'تتبّع للاستخدام.',
              style: TextStyle(
                fontFamily: T.arabic,
                fontSize: 10.5,
                color: T.textMuted,
                height: 1.7,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 21, color: T.goldDim),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: T.arabic,
                      fontSize: 15,
                      color: T.textPrimary,
                      height: 1.3,
                    ),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontFamily: T.arabic,
                        fontSize: 10.5,
                        color: T.textMuted,
                        height: 1.5,
                      ),
                    ),
                ],
              ),
            ),
            Chevron(width: 8, height: 14, stroke: 1.4, color: T.chevronMuted),
          ],
        ),
      ),
    );
  }

  void _explain(BuildContext context, String title, String body) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: T.surface,
      showDragHandle: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: TextStyle(
                fontFamily: T.arabic,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: T.gold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: TextStyle(
                fontFamily: T.arabic,
                fontSize: 12.5,
                color: T.textPrimary,
                height: 1.8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
