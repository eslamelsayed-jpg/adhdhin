import 'dart:io';

import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/tokens.dart';
import '../../data/qiyam_reminder.dart';
import '../../widgets/primitives.dart';

/// قيام الليل: the ayah that urges it, recited, and a reminder at a time the
/// user chooses. The reminder is a notification; the recitation is played here
/// when the app is open, because a scheduled notification cannot start audio.
class QiyamScreen extends StatefulWidget {
  const QiyamScreen({super.key});

  @override
  State<QiyamScreen> createState() => _QiyamScreenState();
}

class _QiyamScreenState extends State<QiyamScreen> {
  final AudioPlayer _player = AudioPlayer();
  bool _playing = false;
  String? _note;
  bool _on = false;
  TimeOfDay _time = const TimeOfDay(hour: 3, minute: 0);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _on = prefs.getBool(QiyamReminder.keyOn) ?? false;
      _time = TimeOfDay(
        hour: prefs.getInt(QiyamReminder.keyHour) ?? 3,
        minute: prefs.getInt(QiyamReminder.keyMinute) ?? 0,
      );
    });
  }

  Future<void> _play() async {
    setState(() => _note = null);
    try {
      final file = File(QiyamReminder.assetPath);
      if (await file.exists()) {
        await _player.setFilePath(file.path);
      } else {
        await _player.setAsset(QiyamReminder.assetPath);
      }
      setState(() => _playing = true);
      await _player.play();
      if (mounted) setState(() => _playing = false);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _playing = false;
        _note = 'تعذّر تشغيل التلاوة على هذا الجهاز.';
      });
    }
  }

  Future<void> _toggle(bool v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(QiyamReminder.keyOn, v);
    setState(() => _on = v);
    await QiyamReminder.instance.schedule(hour: _time.hour, minute: _time.minute, on: v);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked == null || !mounted) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(QiyamReminder.keyHour, picked.hour);
    await prefs.setInt(QiyamReminder.keyMinute, picked.minute);
    setState(() => _time = picked);
    await QiyamReminder.instance
        .schedule(hour: picked.hour, minute: picked.minute, on: _on);
  }

  @override
  Widget build(BuildContext context) {
    final clock =
        '${_time.hour % 12 == 0 ? 12 : _time.hour % 12}:${_time.minute.toString().padLeft(2, '0')} ${_time.hour < 12 ? 'ص' : 'م'}';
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
                    const Expanded(
                      child: Text(
                        'قيام الليل',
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
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(T.pagePadding, 10, T.pagePadding, 20),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: T.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: T.dividerFull, width: 0.7),
                      ),
                      child: const Column(
                        children: [
                          Text(
                            'تَتَجَافَىٰ جُنُوبُهُمْ عَنِ الْمَضَاجِعِ يَدْعُونَ رَبَّهُمْ خَوْفًا وَطَمَعًا وَمِمَّا رَزَقْنَاهُمْ يُنفِقُونَ',
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                              fontFamily: T.uthmani,
                              fontSize: 18,
                              height: 2.0,
                              color: T.textPrimary,
                            ),
                          ),
                          SizedBox(height: 10),
                          Text(
                            'فَلَا تَعْلَمُ نَفْسٌ مَّا أُخْفِيَ لَهُم مِّن قُرَّةِ أَعْيُنٍ جَزَاءً بِمَا كَانُوا يَعْمَلُونَ',
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                              fontFamily: T.uthmani,
                              fontSize: 18,
                              height: 2.0,
                              color: T.textPrimary,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'سورة السجدة · الآيتان ١٦ و ١٧ · تلاوة المنشاوي',
                            style: TextStyle(
                              fontFamily: T.arabic,
                              fontSize: 11,
                              color: T.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _playing ? null : _play,
                      icon: Icon(_playing ? Icons.graphic_eq : Icons.play_arrow, size: 20),
                      label: Text(
                        _playing ? 'جارٍ التشغيل…' : 'اسمع التلاوة',
                        style: const TextStyle(fontFamily: T.arabic, fontSize: 14),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: T.gold,
                        side: const BorderSide(color: T.goldDim, width: 0.8),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                    if (_note != null) ...[
                      const SizedBox(height: 8),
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
                    const SizedBox(height: 14),
                    Material(
                      color: T.surface,
                      borderRadius: BorderRadius.circular(18),
                      child: Column(
                        children: [
                          SwitchListTile.adaptive(
                            value: _on,
                            onChanged: _toggle,
                            activeThumbColor: T.gold,
                            title: const Text(
                              'تذكير قيام الليل',
                              style: TextStyle(
                                fontFamily: T.arabic,
                                fontSize: 13.5,
                                color: T.textPrimary,
                              ),
                            ),
                            subtitle: const Text(
                              'تنبيه في الوقت الذي تختاره كل ليلة.',
                              style: TextStyle(
                                fontFamily: T.arabic,
                                fontSize: 11,
                                color: T.textMuted,
                              ),
                            ),
                          ),
                          if (_on) ...[
                            const Hairline(color: T.dividerFull),
                            ListTile(
                              onTap: _pickTime,
                              title: const Text(
                                'وقت التذكير',
                                style: TextStyle(
                                  fontFamily: T.arabic,
                                  fontSize: 13.5,
                                  color: T.textPrimary,
                                ),
                              ),
                              trailing: Text(
                                clock,
                                style: const TextStyle(
                                  fontFamily: T.arabic,
                                  fontSize: 15,
                                  color: T.gold,
                                ),
                              ),
                            ),
                          ],
                        ],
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
