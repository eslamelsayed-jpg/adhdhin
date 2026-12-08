import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../core/tokens.dart';
import '../../data/hijri_date.dart';
import '../../data/place_store.dart';
import '../../data/places.dart';
import '../../data/prayer_engine.dart';
import '../../widgets/primitives.dart';

/// The second tab: the month's timetable, and the Hijri calendar.
class MonthScreen extends StatefulWidget {
  const MonthScreen({super.key, required this.places});

  final Places places;

  @override
  State<MonthScreen> createState() => _MonthScreenState();
}

class _MonthScreenState extends State<MonthScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  int _shift = 0;
  Place? _place;

  static const List<String> _monthNamesAr = <String>[
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];

  @override
  void initState() {
    super.initState();
    _place = PlaceStore.instance.place.value;
    PlaceStore.instance.place.addListener(_onPlace);
    _loadPrefs();
  }

  void _onPlace() {
    if (!mounted) return;
    setState(() => _place = PlaceStore.instance.place.value);
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _shift = prefs.getInt('hijri_shift') ?? 0);
  }

  Future<void> _setShift(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('hijri_shift', value);
    if (!mounted) return;
    setState(() => _shift = value);
  }

  @override
  void dispose() {
    PlaceStore.instance.place.removeListener(_onPlace);
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final place = _place;
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: T.background),
      child: SafeArea(
        child: Column(
          children: <Widget>[
            const SizedBox(height: 8),
            Text(
              place?.displayName ?? 'جارٍ تحديد الموقع',
              style: const TextStyle(
                fontFamily: T.arabic,
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: T.textPrimary,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 10),
            TabBar(
              controller: _tabs,
              labelColor: T.gold,
              unselectedLabelColor: T.textMuted,
              indicatorColor: T.gold,
              dividerColor: T.dividerFull,
              labelStyle: const TextStyle(
                fontFamily: T.arabic,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              tabs: const <Widget>[
                Tab(text: 'المواقيت'),
                Tab(text: 'التقويم'),
              ],
            ),
            Expanded(
              child: place == null
                  ? const Center(
                      child: Text(
                        'اختر موقعًا من تبويب المزيد',
                        style: TextStyle(fontFamily: T.arabic, color: T.textMuted),
                      ),
                    )
                  : TabBarView(
                      controller: _tabs,
                      children: <Widget>[
                        _timetable(place),
                        _hijriCalendar(),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- month timetable -------------------------------------------------

  Widget _timetable(Place place) {
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final rows = List<PrayerDay>.generate(
      days,
      (i) => PrayerEngine.forPlace(
        place,
        onDate: tz.TZDateTime(
          tz.getLocation(place.tz),
          _month.year,
          _month.month,
          i + 1,
          12,
        ),
      ),
    );
    return Column(
      children: <Widget>[
        _monthBar('${_monthNamesAr[_month.month - 1]} ${_month.year}'),
        const _TableHeader(),
        Expanded(
          child: ListView.builder(
            itemCount: rows.length,
            itemBuilder: (context, i) {
              final day = rows[i];
              final isToday = DateTime.now().year == _month.year &&
                  DateTime.now().month == _month.month &&
                  DateTime.now().day == i + 1;
              return Container(
                color: isToday ? T.tile.withValues(alpha: 0.55) : null,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                child: Row(
                  children: <Widget>[
                    SizedBox(
                      width: 26,
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(
                          fontFamily: T.arabic,
                          fontSize: 12.5,
                          color: isToday ? T.gold : T.textMuted,
                        ),
                      ),
                    ),
                    for (var p = 0; p < day.entries.length; p++)
                      Expanded(
                        child: Text(
                          _hhmm(day.local(p)),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: T.arabic,
                            fontSize: 12.5,
                            color: isToday ? T.gold : T.textPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 6, 16, 10),
          child: Text(
            'التوقيت بنظام ٢٤ ساعة · طريقة الحساب تتبع بلد الموقع',
            style: TextStyle(fontFamily: T.arabic, fontSize: 10.5, color: T.textMuted),
          ),
        ),
      ],
    );
  }

  Widget _monthBar(String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      child: Row(
        children: <Widget>[
          IconButton(
            onPressed: () => setState(
              () => _month = DateTime(_month.year, _month.month - 1),
            ),
            icon: const Icon(Icons.chevron_right, color: T.goldDim, size: 22),
          ),
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: T.arabic,
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: T.textPrimary,
              ),
            ),
          ),
          IconButton(
            onPressed: () => setState(
              () => _month = DateTime(_month.year, _month.month + 1),
            ),
            icon: const Icon(Icons.chevron_left, color: T.goldDim, size: 22),
          ),
        ],
      ),
    );
  }

  /// 24-hour clock, the same one the home tab shows, so the two never
  /// disagree and a column never wraps.
  static String _hhmm(DateTime at) =>
      '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';

  // ---- hijri calendar --------------------------------------------------

  Widget _hijriCalendar() {
    final today = DateTime.now();
    final current = _hijriView ?? HijriDate.fromGregorian(today, shift: _shift);
    final first = HijriDate.startOfMonth(current.year, current.month, shift: _shift);
    final length = HijriDate.lengthOfMonth(current.year, current.month);
    final leading = (first.weekday - DateTime.saturday) % 7;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
      children: <Widget>[
        Row(
          children: <Widget>[
            IconButton(
              onPressed: () => _goHijriMonth(current, -1),
              icon: const Icon(Icons.chevron_right, color: T.goldDim, size: 22),
            ),
            Expanded(
              child: Text(
                '${current.monthName} ${current.year} هـ',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: T.arabic,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: T.gold,
                ),
              ),
            ),
            IconButton(
              onPressed: () => _goHijriMonth(current, 1),
              icon: const Icon(Icons.chevron_left, color: T.goldDim, size: 22),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: <Widget>[
            for (final d in const <String>['س', 'ح', 'ن', 'ث', 'ر', 'خ', 'ج'])
              Expanded(
                child: Center(
                  child: Text(
                    d,
                    style: const TextStyle(
                      fontFamily: T.arabic,
                      fontSize: 11,
                      color: T.textMuted,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: leading + length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
            childAspectRatio: 1.15,
          ),
          itemBuilder: (context, i) {
            if (i < leading) return const SizedBox.shrink();
            final day = i - leading + 1;
            final isToday = day == current.day;
            return Container(
              decoration: BoxDecoration(
                color: isToday ? T.tile : null,
                borderRadius: BorderRadius.circular(7),
                border: isToday ? Border.all(color: T.goldDim, width: 0.7) : null,
              ),
              alignment: Alignment.center,
              child: Text(
                '$day',
                style: TextStyle(
                  fontFamily: T.arabic,
                  fontSize: 13,
                  color: isToday ? T.gold : T.textPrimary,
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        const Hairline(color: T.dividerFull),
        const SizedBox(height: 10),
        Text(
          'اليوم: ${current.label}',
          style: const TextStyle(fontFamily: T.arabic, fontSize: 13, color: T.textPrimary),
        ),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            const Expanded(
              child: Text(
                'ضبط الفارق (± يوم)',
                style: TextStyle(fontFamily: T.arabic, fontSize: 12, color: T.textMuted),
              ),
            ),
            IconButton(
              onPressed: _shift > -2 ? () => _setShift(_shift - 1) : null,
              icon: const Icon(Icons.remove_circle_outline, color: T.goldDim, size: 20),
            ),
            Text(
              _shift == 0 ? '٠' : (_shift > 0 ? '+$_shift' : '$_shift'),
              style: const TextStyle(fontFamily: T.arabic, fontSize: 13, color: T.textPrimary),
            ),
            IconButton(
              onPressed: _shift < 2 ? () => _setShift(_shift + 1) : null,
              icon: const Icon(Icons.add_circle_outline, color: T.goldDim, size: 20),
            ),
          ],
        ),
        const Text(
          'التقويم: أم القرى. الفارق يغيّر التاريخ المعروض بمقدار يوم في الاتجاهين، '
          'لأن بداية الشهر تختلف بين الدول بحسب الرؤية.',
          style: TextStyle(fontFamily: T.arabic, fontSize: 10.5, color: T.textMuted, height: 1.6),
        ),
      ],
    );
  }

  void _goHijriMonth(HijriDate current, int direction) {
    var year = current.year;
    var month = current.month + direction;
    if (month == 0) {
      month = 12;
      year -= 1;
    } else if (month == 13) {
      month = 1;
      year += 1;
    }
    final first = HijriDate.startOfMonth(year, month, shift: _shift);
    setState(() => _hijriView = HijriDate.fromGregorian(first));
  }

  HijriDate? _hijriView;
}

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  static const List<String> _names = <String>[
    'الفجر', 'الشروق', 'الظهر', 'العصر', 'المغرب', 'العشاء',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: T.dividerFull, width: 0.7)),
      ),
      child: Row(
        children: <Widget>[
          const SizedBox(width: 26),
          for (final n in _names)
            Expanded(
              child: Text(
                n,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: T.arabic,
                  fontSize: 11,
                  color: T.textMuted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
