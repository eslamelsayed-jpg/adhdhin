import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/tokens.dart';
import '../../data/adhan_player.dart';
import '../../data/muezzins.dart';
import '../../data/prayer_alarms.dart';
import '../../widgets/primitives.dart';
import '../muezzin/muezzin_screen.dart';
import 'adhan_playing_screen.dart';

/// Everything about the call to one prayer, on one screen: hear it, change the
/// voice, or turn the call off for this prayer alone.
///
/// The choice is stored per prayer, so Fajr can be called by one muezzin and
/// Isha by another, which is how people actually want it.
class PrayerAdhanScreen extends StatefulWidget {
  const PrayerAdhanScreen({super.key, required this.prayerNameAr});

  final String prayerNameAr;

  @override
  State<PrayerAdhanScreen> createState() => _PrayerAdhanScreenState();
}

class _PrayerAdhanScreenState extends State<PrayerAdhanScreen> {
  Muezzin? _voice;
  bool _on = true;
  double _volume = 0.92;
  Reminder _pre = Reminder.off;
  Reminder _iqa = Reminder.off;
  bool _loaded = false;
  String? _note;

  String get _key => 'adhan.${widget.prayerNameAr}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final voices = await MuezzinIndex.load();
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(_key) ?? prefs.getString('muezzin') ?? (voices.isEmpty ? '' : voices.first.id);
    if (!mounted) return;
    setState(() {
      _voice = MuezzinIndex.byId(id) ?? (voices.isEmpty ? null : voices.first);
      _on = prefs.getBool('$_key.on') ?? true;
      _volume = prefs.getDouble('$_key.vol') ?? 0.92;
      _pre = Reminder(
        on: prefs.getBool('pre.${widget.prayerNameAr}') ?? false,
        minutes: prefs.getInt('pre.${widget.prayerNameAr}.min') ?? 10,
      );
      _iqa = Reminder(
        on: prefs.getBool('iqa.${widget.prayerNameAr}') ?? false,
        minutes: prefs.getInt('iqa.${widget.prayerNameAr}.min') ?? 15,
      );
      _loaded = true;
    });
  }

  Future<void> _preview() async {
    final m = _voice;
    if (m == null) return;
    final ok = await AdhanPlayer.instance.play(m, volume: _volume);
    if (!mounted) return;
    setState(() => _note = ok ? null : AdhanPlayer.instance.lastError);
    if (ok) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AdhanPlayingScreen(muezzin: m, prayerNameAr: widget.prayerNameAr),
        ),
      );
    }
  }

  Future<void> _setVolume(double v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('$_key.vol', v);
    if (!mounted) return;
    setState(() => _volume = v);
  }

  Future<void> _saveReminder(String kind, Reminder r) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('$kind.${widget.prayerNameAr}', r.on);
    await prefs.setInt('$kind.${widget.prayerNameAr}.min', r.minutes);
    if (!mounted) return;
    setState(() {
      if (kind == 'pre') {
        _pre = r;
      } else {
        _iqa = r;
      }
    });
  }

  Future<void> _setOn(bool v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('$_key.on', v);
    if (!mounted) return;
    setState(() => _on = v);
  }

  Future<void> _changeVoice() async {
    final id = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => MuezzinScreen(
          picker: true,
          fajrOnly: widget.prayerNameAr == 'الفجر',
        ),
      ),
    );
    if (id == null || !mounted) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, id);
    setState(() {
      _voice = MuezzinIndex.byId(id) ?? _voice;
      _note = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: T.bgBottom,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: T.background),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.chevron_right, color: T.goldDim),
                    ),
                    Expanded(
                      child: Text(
                        'أذان ${widget.prayerNameAr}',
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
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: T.pagePadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: T.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: T.dividerFull, width: 0.7),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'المؤذن',
                            style: const TextStyle(
                              fontFamily: T.arabic,
                              fontSize: 11.5,
                              color: T.textMuted,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _loaded ? (_voice?.nameAr ?? '—') : '…',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: T.arabic,
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: T.gold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _preview,
                                  icon: const Icon(Icons.play_arrow, size: 18),
                                  label: const Text(
                                    'اسمع الأذان',
                                    style: TextStyle(fontFamily: T.arabic, fontSize: 13),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: T.gold,
                                    side: const BorderSide(color: T.goldDim, width: 0.7),
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _changeVoice,
                                  icon: const Icon(Icons.record_voice_over_outlined, size: 18),
                                  label: const Text(
                                    'تغيير المؤذن',
                                    style: TextStyle(fontFamily: T.arabic, fontSize: 13),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: T.textPrimary,
                                    side: const BorderSide(color: T.dividerFull, width: 0.7),
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_note != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              _note!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: T.arabic,
                                fontSize: 11.5,
                                color: T.goldDim,
                              ),
                            ),
                          ],
                        ],
                      ),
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
                                const Text(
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
                                  style: const TextStyle(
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
                    const SizedBox(height: 14),
                    Material(
                        color: T.surface,
                        borderRadius: BorderRadius.circular(18),
                        child: SwitchListTile.adaptive(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                        value: _on,
                        onChanged: _setOn,
                        activeThumbColor: T.gold,
                        title: Text(
                          'تشغيل الأذان لصلاة ${widget.prayerNameAr}',
                          style: const TextStyle(
                            fontFamily: T.arabic,
                            fontSize: 14,
                            color: T.textPrimary,
                          ),
                        ),
                        subtitle: const Text(
                          'عند الإيقاف تُعرض الصلاة في وقتها دون صوت.',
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
                    _ReminderCard(
                      title: 'تنبيه قبل الأذان',
                      subtitle: 'تنبيه يساعدك على الاستعداد قبل دخول الوقت.',
                      value: _pre,
                      choices: const [5, 10, 15, 20, 30],
                      onChanged: (r) => _saveReminder('pre', r),
                    ),
                    const SizedBox(height: 10),
                    _ReminderCard(
                      title: 'تنبيه الإقامة',
                      subtitle: 'بعد الأذان بمدة تختارها، على عادة المسجد.',
                      value: _iqa,
                      choices: const [5, 10, 15, 20, 25],
                      onChanged: (r) => _saveReminder('iqa', r),
                    ),
                    const SizedBox(height: 20),
                    const Hairline(color: T.dividerFull),
                    const SizedBox(height: 12),
                    Text(
                      'المؤذن المختار هنا يخص هذه الصلاة وحدها؛ بقية الصلوات تحتفظ باختيارها.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: T.arabic,
                        fontSize: 11.5,
                        height: 1.7,
                        color: T.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One reminder row: a switch and the minutes it fires at, drawn the same way
/// for the pre-adhan and the iqama.
class _ReminderCard extends StatelessWidget {
  const _ReminderCard({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.choices,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final Reminder value;
  final List<int> choices;
  final ValueChanged<Reminder> onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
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
                        title,
                        style: const TextStyle(
                          fontFamily: T.arabic,
                          fontSize: 13.5,
                          color: T.textPrimary,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: const TextStyle(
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
                  value: value.on,
                  activeThumbColor: T.gold,
                  onChanged: (v) =>
                      onChanged(Reminder(on: v, minutes: value.minutes)),
                ),
              ],
            ),
            if (value.on)
              Wrap(
                spacing: 8,
                children: [
                  for (final m in choices)
                    ChoiceChip(
                      label: Text(
                        '$m د',
                        style: TextStyle(
                          fontFamily: T.arabic,
                          fontSize: 11.5,
                          color: m == value.minutes ? T.bgBottom : T.textPrimary,
                        ),
                      ),
                      selected: m == value.minutes,
                      selectedColor: T.gold,
                      backgroundColor: T.tile,
                      onSelected: (_) =>
                          onChanged(Reminder(on: true, minutes: m)),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
