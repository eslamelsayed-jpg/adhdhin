import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/countdown.dart';
import '../../core/tokens.dart';
import '../../data/adhan_player.dart';
import '../../data/after_adhan.dart';
import '../../data/previews.dart';
import '../../data/adhan_settings.dart';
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
  const PrayerAdhanScreen({
    super.key,
    required this.prayerNameAr,
    this.at,
  });

  final String prayerNameAr;

  /// This prayer's instant for today, the same value the shade card counts down
  /// to. The iqama time and its countdown are derived from it, so the screen
  /// and the card cannot disagree.
  final DateTime? at;

  @override
  State<PrayerAdhanScreen> createState() => _PrayerAdhanScreenState();
}

class _PrayerAdhanScreenState extends State<PrayerAdhanScreen> {
  Muezzin? _voice;
  bool _on = true;
  double _volume = 0.92;
  Reminder _pre = Reminder.off;
  bool _duaOn = true;
  int _duaGap = 20;
  bool _iqamaOn = false;
  int _iqamaMinutes = 15;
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
    await AdhanSettings.migrate(prefs, voices);
    final id = AdhanSettings.voiceId(prefs, widget.prayerNameAr, voices);
    if (!mounted) return;
    setState(() {
      _voice = MuezzinIndex.byId(id) ?? (voices.isEmpty ? null : voices.first);
      _on = prefs.getBool('$_key.on') ?? true;
      _volume = prefs.getDouble('$_key.vol') ?? 0.92;
      _pre = Reminder(
        on: prefs.getBool('pre.${widget.prayerNameAr}') ?? false,
        minutes: prefs.getInt('pre.${widget.prayerNameAr}.min') ?? 10,
      );
      _duaOn = AfterAdhan.duaOn(prefs);
      _duaGap = AfterAdhan.duaGapSeconds(prefs);
      _iqamaOn = AfterAdhan.iqamaOn(prefs);
      _iqamaMinutes = AfterAdhan.iqamaMinutes(prefs, widget.prayerNameAr);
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

  /// Each sound on this screen can be heard before it is trusted. One at a
  /// time: starting a preview stops whatever was playing.
  Future<void> _previewSound(Future<bool> Function() play, String failure) async {
    await Previews.stop();
    final ok = await play();
    if (!mounted) return;
    setState(() => _note = ok ? null : failure);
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
    setState(() => _pre = r);
  }

  Future<void> _setDuaOn(bool v) async {
    final prefs = await SharedPreferences.getInstance();
    await AfterAdhan.setDuaOn(prefs, v);
    if (!mounted) return;
    setState(() => _duaOn = v);
  }

  Future<void> _setDuaGap(int seconds) async {
    final prefs = await SharedPreferences.getInstance();
    await AfterAdhan.setDuaGap(prefs, seconds);
    if (!mounted) return;
    setState(() => _duaGap = seconds);
  }

  Future<void> _setIqamaOn(bool v) async {
    final prefs = await SharedPreferences.getInstance();
    await AfterAdhan.setIqamaOn(prefs, v);
    if (!mounted) return;
    setState(() => _iqamaOn = v);
  }

  Future<void> _setIqamaMinutes(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await AfterAdhan.setIqamaMinutes(prefs, widget.prayerNameAr, minutes);
    if (!mounted) return;
    setState(() => _iqamaMinutes = minutes);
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
    await AdhanSettings.setVoice(prefs, widget.prayerNameAr, id);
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
        decoration: BoxDecoration(gradient: T.background),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // The header stays put; everything below it scrolls, because the
              // cards now run past the bottom of a phone screen.

              Padding(
                padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.chevron_right, color: T.goldDim),
                    ),
                    Expanded(
                      child: Text(
                        'أذان ${widget.prayerNameAr}',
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
              const SizedBox(height: 10),
              Expanded(
                child: SingleChildScrollView(
                  child: Padding(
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
                            style: TextStyle(
                              fontFamily: T.arabic,
                              fontSize: 11.5,
                              color: T.textMuted,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _loaded ? (_voice?.nameAr ?? '—') : '…',
                            textAlign: TextAlign.center,
                            style: TextStyle(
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
                                    side: BorderSide(color: T.goldDim, width: 0.7),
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
                                    side: BorderSide(color: T.dividerFull, width: 0.7),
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
                              style: TextStyle(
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
                          style: TextStyle(
                            fontFamily: T.arabic,
                            fontSize: 14,
                            color: T.textPrimary,
                          ),
                        ),
                        subtitle: Text(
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
                      onPreview: () => _previewSound(
                        Previews.alert,
                        'تعذّر تشغيل نغمة التنبيه.',
                      ),
                    ),
                    const SizedBox(height: 10),
                    _DuaCard(
                      on: _duaOn,
                      gapSeconds: _duaGap,
                      onChanged: _setDuaOn,
                      onGap: _setDuaGap,
                      onPreview: () => _previewSound(
                        Previews.dua,
                        'تعذّر تشغيل صوت الدعاء.',
                      ),
                    ),
                    const SizedBox(height: 10),
                    _IqamaCard(
                      prayerAr: widget.prayerNameAr,
                      prayerAt: widget.at,
                      on: _iqamaOn,
                      minutes: _iqamaMinutes,
                      onChanged: _setIqamaOn,
                      onMinutes: _setIqamaMinutes,
                      onPreview: () => _previewSound(
                        Previews.iqama,
                        'تعذّر تشغيل صوت الإقامة.',
                      ),
                    ),
                    const SizedBox(height: 20),
                    Hairline(color: T.dividerFull),
                    const SizedBox(height: 12),
                    Text(
                      'المؤذن المختار هنا يخص هذه الصلاة وحدها؛ بقية الصلوات تحتفظ باختيارها.',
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
    required this.onPreview,
  });

  final String title;
  final String subtitle;
  final Reminder value;
  final List<int> choices;
  final ValueChanged<Reminder> onChanged;

  /// Hear it before trusting it: the alert's own tone, played on request.
  final VoidCallback onPreview;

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
                        style: TextStyle(
                          fontFamily: T.arabic,
                          fontSize: 13.5,
                          color: T.textPrimary,
                        ),
                      ),
                      Text(
                        subtitle,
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
                  value: value.on,
                  activeThumbColor: T.gold,
                  onChanged: (v) =>
                      onChanged(Reminder(on: v, minutes: value.minutes)),
                ),
              ],
            ),
            _PreviewRow(label: 'اسمع التنبيه', onPressed: onPreview),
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

/// The du'a after the adhan: his switch, and how long after the adhan ends it
/// starts. The gap is counted from the end of the call, so it means what he
/// would expect it to mean.
class _DuaCard extends StatelessWidget {
  const _DuaCard({
    required this.on,
    required this.gapSeconds,
    required this.onChanged,
    required this.onGap,
    required this.onPreview,
  });

  final bool on;
  final int gapSeconds;
  final ValueChanged<bool> onChanged;
  final ValueChanged<int> onGap;

  /// The du'a itself, in the Sheikh's voice, before he waits for one to arrive.
  final VoidCallback onPreview;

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
                        'الدعاء بعد الأذان',
                        style: TextStyle(
                          fontFamily: T.arabic,
                          fontSize: 13.5,
                          color: T.textPrimary,
                        ),
                      ),
                      Text(
                        'بصوت الشيخ الشعراوي، بعد انتهاء الأذان.',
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
                  value: on,
                  activeThumbColor: T.gold,
                  onChanged: onChanged,
                ),
              ],
            ),
            _PreviewRow(label: 'اسمع الدعاء', onPressed: onPreview),
            if (on) ...[
              Text(
                'يبدأ بعد انتهاء الأذان بـ',
                style: TextStyle(
                  fontFamily: T.arabic,
                  fontSize: 11.5,
                  color: T.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  for (final s in const [5, 10, 20, 30, 45])
                    ChoiceChip(
                      label: Text(
                        '$s ث',
                        style: TextStyle(
                          fontFamily: T.arabic,
                          fontSize: 11.5,
                          color: s == gapSeconds ? T.bgBottom : T.textPrimary,
                        ),
                      ),
                      selected: s == gapSeconds,
                      selectedColor: T.gold,
                      backgroundColor: T.tile,
                      onSelected: (_) => onGap(s),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The iqama: one switch for the feature, and this prayer's own gap in
/// minutes, because the gap is what differs between prayers.
class _IqamaCard extends StatefulWidget {
  const _IqamaCard({
    required this.prayerAr,
    required this.prayerAt,
    required this.on,
    required this.minutes,
    required this.onChanged,
    required this.onMinutes,
    required this.onPreview,
  });

  final String prayerAr;
  final DateTime? prayerAt;
  final bool on;
  final int minutes;
  final ValueChanged<bool> onChanged;
  final ValueChanged<int> onMinutes;

  /// The iqama call itself, in the voice the build carries for it.
  final VoidCallback onPreview;

  @override
  State<_IqamaCard> createState() => _IqamaCardState();
}

class _IqamaCardState extends State<_IqamaCard> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // One tick a second while the screen is open: the countdown has to move,
    // or it is a number pretending to be a clock.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  /// The iqama's instant, from this prayer's own instant and the chosen gap.
  DateTime? get _iqamaAt {
    final at = widget.prayerAt;
    if (at == null) return null;
    return at.add(Duration(minutes: widget.minutes));
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.on;
    final minutes = widget.minutes;
    final prayerAr = widget.prayerAr;
    final onChanged = widget.onChanged;
    final onMinutes = widget.onMinutes;
    final choices = prayerAr == 'الفجر'
        ? const [15, 20, 25, 30]
        : const [5, 10, 15, 20];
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
                        'الإقامة',
                        style: TextStyle(
                          fontFamily: T.arabic,
                          fontSize: 13.5,
                          color: T.textPrimary,
                        ),
                      ),
                      Text(
                        'نداء الإقامة بعد الأذان بمدة تختارها.',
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
                  value: on,
                  activeThumbColor: T.gold,
                  onChanged: onChanged,
                ),
              ],
            ),
            // The time and the countdown are shown whether the iqama is on or
            // off: they are what this prayer's iqama would be, and he should not
            // have to switch it on to find out.
            _IqamaResult(
              prayerAr: prayerAr,
              prayerAt: widget.prayerAt,
              iqamaAt: _iqamaAt,
              enabled: on,
            ),
            _PreviewRow(label: 'اسمع الإقامة', onPressed: widget.onPreview),
            if (on) ...[
              Text(
                'إقامة $prayerAr بعد الأذان بـ',
                style: TextStyle(
                  fontFamily: T.arabic,
                  fontSize: 11.5,
                  color: T.textMuted,
                ),
              ),
              const SizedBox(height: 6),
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
                          color: m == minutes ? T.bgBottom : T.textPrimary,
                        ),
                      ),
                      selected: m == minutes,
                      selectedColor: T.gold,
                      backgroundColor: T.tile,
                      onSelected: (_) => onMinutes(m),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// What the rule produces, which is what a person actually wants at the moment
/// they are choosing the gap: the iqama's own time, and how long is left.
///
/// Both come from [iqamaAt], which is this prayer's instant plus the chosen
/// minutes - the same instant the shade card counts down to - so the screen and
/// the card can never show two different iqamas. When there is nothing to count
/// to, it says so instead of showing a zero or yesterday's time.
class _IqamaResult extends StatelessWidget {
  const _IqamaResult({
    required this.prayerAr,
    required this.prayerAt,
    required this.iqamaAt,
    this.enabled = true,
  });

  final String prayerAr;

  /// The prayer's own instant: the window this card counts in runs from it to
  /// the iqama.
  final DateTime? prayerAt;
  final DateTime? iqamaAt;

  /// Off draws the same time and countdown muted: it is information about this
  /// prayer, not a claim that the iqama will sound.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final at = iqamaAt;
    if (at == null) {
      return Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 2),
        child: Text(
          'وقت صلاة $prayerAr غير معروف لهذا اليوم، فلا وقت إقامة يُحسب.',
          style: TextStyle(
            fontFamily: T.arabic,
            fontSize: 11.5,
            height: 1.5,
            color: T.textMuted,
          ),
        ),
      );
    }
    final now = DateTime.now();
    final passed = !at.isAfter(now);
    // The window that matters: the adhan has begun and the iqama has not. The
    // countdown sits directly under the time, in the same digits the
    // notification uses, and it moves every second this screen is open.
    final prayer = prayerAt;
    final inWindow = enabled &&
        prayer != null &&
        !prayer.isAfter(now) &&
        at.isAfter(now);
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'وقت الإقامة',
                style: TextStyle(
                  fontFamily: T.arabic,
                  fontSize: 11.5,
                  color: T.textMuted,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                Countdown.clock(at),
                style: TextStyle(
                  fontFamily: T.arabic,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: enabled ? T.gold : T.textMuted,
                ),
              ),
            ],
          ),
          // Directly under the time: the countdown itself. With the iqama off
          // there is nothing to count to, so the line is absent rather than
          // frozen at a number that no longer means anything.
          if (inWindow)
            Text(
              'بعد ${Countdown.remaining(at)}',
              textAlign: TextAlign.start,
              style: TextStyle(
                fontFamily: T.arabic,
                fontSize: 19,
                height: 1.5,
                fontWeight: FontWeight.w700,
                color: T.gold,
              ),
            )
          else if (enabled && !passed)
            Text(
              'بعد ${Countdown.remaining(at)}',
              textAlign: TextAlign.start,
              style: TextStyle(
                fontFamily: T.arabic,
                fontSize: 13,
                height: 1.5,
                fontWeight: FontWeight.w600,
                color: T.textMuted,
              ),
            )
          else if (enabled && passed)
            Text(
              'انقضت إقامة $prayerAr اليوم',
              textAlign: TextAlign.start,
              style: TextStyle(
                fontFamily: T.arabic,
                fontSize: 12,
                height: 1.5,
                fontWeight: FontWeight.w600,
                color: T.textMuted,
              ),
            ),
        ],
      ),
    );
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: TextButton.icon(
          onPressed: onPressed,
          icon: const Icon(Icons.play_arrow, size: 17),
          label: Text(
            label,
            style: TextStyle(fontFamily: T.arabic, fontSize: 12.5),
          ),
          style: TextButton.styleFrom(
            foregroundColor: T.gold,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            minimumSize: const Size(0, 34),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
      ),
    );
  }
}
