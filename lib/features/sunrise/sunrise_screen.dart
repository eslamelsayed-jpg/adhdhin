import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/tokens.dart';
import '../../data/adhan_player.dart';
import '../../data/muezzins.dart';
import '../../data/sunrise_sounds.dart';
import '../../widgets/primitives.dart';

/// Sunrise, which is not a prayer.
///
/// It has no adhan and no iqama, so this screen never offers a muezzin. What it
/// offers is a natural sound to mark the moment, the way the prayer apps he
/// pointed at do it: birds rather than a call to prayer.
class SunriseScreen extends StatefulWidget {
  const SunriseScreen({super.key});

  @override
  State<SunriseScreen> createState() => _SunriseScreenState();
}

class _SunriseScreenState extends State<SunriseScreen> {
  bool _on = false;
  String _soundId = kSunriseSounds.first.id;
  double _volume = 0.9;
  bool _reminder = false;
  int _reminderMinutes = 10;
  int _offset = 0;
  String? _note;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _on = prefs.getBool('sunrise.on') ?? false;
      _soundId = sunriseSoundId(prefs.getString('sunrise.sound'));
      _volume = prefs.getDouble('sunrise.vol') ?? 0.9;
      _reminder = prefs.getBool('pre.الشروق') ?? false;
      _reminderMinutes = prefs.getInt('pre.الشروق.min') ?? 10;
      _offset = prefs.getInt('sunrise.offset') ?? 0;
    });
  }

  Future<void> _setSound(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('sunrise.sound', id);
    if (!mounted) return;
    setState(() {
      _soundId = id;
      _note = null;
    });
  }

  Future<void> _setOn(bool v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sunrise.on', v);
    if (!mounted) return;
    setState(() => _on = v);
  }

  Future<void> _setOffset(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('sunrise.offset', minutes);
    if (!mounted) return;
    setState(() => _offset = minutes);
  }

  Future<void> _setVolume(double v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('sunrise.vol', v);
    if (!mounted) return;
    setState(() => _volume = v);
  }

  Future<void> _setReminder(bool on, [int? minutes]) async {
    final prefs = await SharedPreferences.getInstance();
    final m = minutes ?? _reminderMinutes;
    await prefs.setBool('pre.الشروق', on);
    await prefs.setInt('pre.الشروق.min', m);
    if (!mounted) return;
    setState(() {
      _reminder = on;
      _reminderMinutes = m;
    });
  }

  Future<void> _preview() async {
    final sound = sunriseSound(_soundId);
    final ok = await AdhanPlayer.instance.play(sound, volume: _volume);
    if (!mounted) return;
    setState(() => _note = ok ? null : AdhanPlayer.instance.lastError);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: T.bgBottom,
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: T.background),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(T.pagePadding, 6, T.pagePadding, 24),
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.chevron_right, color: T.goldDim),
                  ),
                  Expanded(
                    child: Text(
                      'الشروق',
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
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                decoration: BoxDecoration(
                  color: T.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: T.dividerFull, width: 0.7),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'الشروق ليس صلاة، ولا أذان له ولا إقامة.',
                      style: TextStyle(
                        fontFamily: T.arabic,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: T.gold,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'لذلك لا يوجد مؤذن هنا. اختَر صوتًا طبيعيًا ينبّهك عند '
                      'الشروق: عصافير أو جوقة فجر.',
                      style: TextStyle(
                        fontFamily: T.arabic,
                        fontSize: 11.5,
                        height: 1.7,
                        color: T.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'صوت الشروق',
                style: TextStyle(
                  fontFamily: T.arabic,
                  fontSize: 13,
                  color: T.textMuted,
                ),
              ),
              const SizedBox(height: 8),
              for (final s in kSunriseSounds) _soundRow(s),
              const SizedBox(height: 6),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _preview,
                    icon: const Icon(Icons.play_arrow, size: 18),
                    label: Text(
                      'اسمع الصوت',
                      style: TextStyle(fontFamily: T.arabic, fontSize: 13),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: T.gold,
                      side: BorderSide(color: T.goldDim, width: 0.7),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    ),
                  ),
                  if (_note != null) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _note!,
                        style: TextStyle(
                          fontFamily: T.arabic,
                          fontSize: 11,
                          color: T.goldDim,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              Material(
                color: T.surface,
                borderRadius: BorderRadius.circular(18),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Text(
                            'مستوى الصوت',
                            style: TextStyle(
                              fontFamily: T.arabic,
                              fontSize: 13.5,
                              color: T.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${(_volume * 100).round()}%',
                            style: TextStyle(
                              fontFamily: T.arabic,
                              fontSize: 13,
                              color: T.gold,
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: _volume,
                        onChanged: _setVolume,
                        activeColor: T.gold,
                        inactiveColor: T.dividerFull,
                      ),
                    ],
                  ),
                ),
              ),
              Material(
                color: T.surface,
                borderRadius: BorderRadius.circular(18),
                child: SwitchListTile.adaptive(
                  key: const Key('sunrise-on'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  value: _on,
                  onChanged: _setOn,
                  activeThumbColor: T.gold,
                  title: Text(
                    'تنبيه الشروق',
                    style: TextStyle(
                      fontFamily: T.arabic,
                      fontSize: 14,
                      color: T.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    'يُشغَّل الصوت عند الشروق بدل الأذان.',
                    style: TextStyle(
                      fontFamily: T.arabic,
                      fontSize: 11.5,
                      height: 1.5,
                      color: T.textMuted,
                    ),
                  ),
                ),
              ),
                            const SizedBox(height: 14),
              Material(
                color: T.surface,
                borderRadius: BorderRadius.circular(18),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'وقت الصوت',
                        style: TextStyle(
                          fontFamily: T.arabic,
                          fontSize: 13.5,
                          color: T.textPrimary,
                        ),
                      ),
                      Text(
                        'قبل الشروق أو بعده، بالدقائق.',
                        style: TextStyle(
                          fontFamily: T.arabic,
                          fontSize: 10.5,
                          height: 1.5,
                          color: T.textMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final m in const [-15, -10, -5, 0, 5, 10, 15])
                            ChoiceChip(
                              key: Key('sunrise-offset-$m'),
                              label: Text(
                                m == 0 ? 'عند الشروق' : (m > 0 ? '+$m د' : '$m د'),
                                style: TextStyle(
                                  fontFamily: T.arabic,
                                  fontSize: 11.5,
                                  color: m == _offset ? T.bgBottom : T.textPrimary,
                                ),
                              ),
                              selected: m == _offset,
                              selectedColor: T.gold,
                              backgroundColor: T.tile,
                              onSelected: (_) => _setOffset(m),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
const SizedBox(height: 14),
              Material(
                color: T.surface,
                borderRadius: BorderRadius.circular(18),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'تنبيه قبل الشروق',
                                  style: TextStyle(
                                    fontFamily: T.arabic,
                                    fontSize: 13.5,
                                    color: T.textPrimary,
                                  ),
                                ),
                                Text(
                                  'لأن الشروق يغلق وقت الفجر.',
                                  style: TextStyle(
                                    fontFamily: T.arabic,
                                    fontSize: 10.5,
                                    height: 1.5,
                                    color: T.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch.adaptive(
                            value: _reminder,
                            activeThumbColor: T.gold,
                            onChanged: (v) => _setReminder(v),
                          ),
                        ],
                      ),
                      if (_reminder)
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final m in const [5, 10, 15, 20])
                              ChoiceChip(
                                label: Text(
                                  '$m د',
                                  style: TextStyle(
                                    fontFamily: T.arabic,
                                    fontSize: 11.5,
                                    color: m == _reminderMinutes
                                        ? T.bgBottom
                                        : T.textPrimary,
                                  ),
                                ),
                                selected: m == _reminderMinutes,
                                selectedColor: T.gold,
                                backgroundColor: T.tile,
                                onSelected: (_) => _setReminder(true, m),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Hairline(color: T.dividerFull),
              const SizedBox(height: 12),
              Text(
                'لا يوجد أذان للشروق في هذا التطبيق، ولا مؤذن له.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: T.arabic,
                  fontSize: 11.5,
                  height: 1.7,
                  color: T.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _soundRow(Muezzin s) {
    final selected = s.id == _soundId;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? T.tile : T.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _setSound(s.id),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? T.goldDim : T.dividerFull,
                width: selected ? 1 : 0.7,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  selected ? Icons.check_circle : Icons.circle_outlined,
                  size: 20,
                  color: selected ? T.gold : T.chevronMuted,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    s.nameAr,
                    style: TextStyle(
                      fontFamily: T.arabic,
                      fontSize: 14,
                      color: selected ? T.gold : T.textPrimary,
                    ),
                  ),
                ),
                Text(
                  s.bundled ? 'على الجهاز' : 'تنزيل ${s.sizeLabel}',
                  style: TextStyle(
                    fontFamily: T.arabic,
                    fontSize: 10.5,
                    color: T.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
