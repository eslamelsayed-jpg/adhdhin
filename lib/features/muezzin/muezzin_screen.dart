import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/tokens.dart';
import '../../data/adhan_player.dart';
import '../../data/muezzins.dart';
import '../adhan/adhan_playing_screen.dart';

/// The voice index: every muezzin the app knows, whether its recording is
/// already on the phone or still has to be fetched, and the after-adhan dua.
class MuezzinScreen extends StatefulWidget {
  const MuezzinScreen({super.key, this.picker = false, this.fajrOnly = false});

  /// True when the screen was opened to choose a voice for one prayer: a tap
  /// then hands the id back to the caller as well as previewing it.
  final bool picker;

  /// Only Fajr recordings. The Fajr settings screen opens the list this way,
  /// because a general adhan is not what Fajr is called with.
  final bool fajrOnly;

  @override
  State<MuezzinScreen> createState() => _MuezzinScreenState();
}

class _MuezzinScreenState extends State<MuezzinScreen> {
  final TextEditingController _search = TextEditingController();
  List<Muezzin> _voices = const [];
  final Set<String> _downloaded = {};
  String _selected = '';
  bool _dua = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
    final voices = await MuezzinIndex.load();
    final prefs = await SharedPreferences.getInstance();
    final done = <String>{};
    for (final v in voices) {
      if (v.bundled || await AdhanPlayer.instance.isDownloaded(v.id)) done.add(v.id);
    }
    if (!mounted) return;
    setState(() {
      _voices = voices;
      _downloaded
        ..clear()
        ..addAll(done);
      _selected = prefs.getString('muezzin') ?? (voices.isEmpty ? '' : voices.first.id);
      _dua = prefs.getBool('dua_after_adhan') ?? false;
    });
    } catch (e) {
      // The list still works without the saved choice; it starts at the first
      // voice instead.
      debugPrint('muezzin list could not restore its saved state: $e');
    }
  }

  Future<void> _tap(Muezzin m) async {
    // In picker mode the caller owns the choice: it belongs to the prayer that
    // opened the list, and writing the old global key here is exactly what made
    // one prayer's choice change the others.
    final prefs = await SharedPreferences.getInstance();
    if (!widget.picker) await prefs.setString('muezzin', m.id);
    if (!mounted) return;
    setState(() => _selected = m.id);
    final ok = await AdhanPlayer.instance.play(m);
    if (!mounted) return;
    setState(() {
      if (ok) _downloaded.add(m.id);
    });
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AdhanPlayer.instance.lastError ?? 'تعذّر التشغيل.',
            style: const TextStyle(fontFamily: T.arabic),
          ),
          backgroundColor: T.surface,
        ),
      );
      return;
    }
    if (widget.picker) Navigator.of(context).pop(m.id);
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => AdhanPlayingScreen(muezzin: m)),
    );
  }

  Future<void> _setDua(bool v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dua_after_adhan', v);
    if (!mounted) return;
    setState(() => _dua = v);
  }

  @override
  Widget build(BuildContext context) {
    final shown = MuezzinIndex.search(_query)
        .where((m) => !widget.fajrOnly || m.fajr)
        .toList(growable: false);
    return Scaffold(
      backgroundColor: T.bgBottom,
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: T.background),
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: T.pagePadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'المؤذنون',
                      style: TextStyle(
                        fontFamily: T.arabic,
                        fontSize: 26,
                        fontWeight: FontWeight.w600,
                        color: T.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_voices.length} صوتًا · ${_downloaded.length} على الجهاز',
                      style: TextStyle(
                        fontFamily: T.arabic,
                        fontSize: 12,
                        color: T.textMuted,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      decoration: BoxDecoration(
                        color: T.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: T.dividerFull, width: 0.7),
                      ),
                      child: TextField(
                        controller: _search,
                        onChanged: (v) => setState(() => _query = v),
                        style: TextStyle(
                          fontFamily: T.arabic,
                          fontSize: 14,
                          color: T.textPrimary,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          hintText: 'ابحث عن مؤذن',
                          hintStyle: TextStyle(
                            fontFamily: T.arabic,
                            fontSize: 13,
                            color: T.textMuted,
                          ),
                          prefixIcon: Icon(Icons.search, size: 18, color: T.textMuted),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(T.pagePadding, 10, T.pagePadding, 0),
                child: Text(
                  'الإنترنت يُستخدم لتنزيل صوت المؤذن الذي تختاره فقط، ثم يعمل الصوت دون اتصال.',
                  style: TextStyle(
                    fontFamily: T.arabic,
                    fontSize: 10.5,
                    height: 1.6,
                    color: T.textMuted.withValues(alpha: 0.9),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(T.pagePadding, 8, T.pagePadding, 8),
                  itemCount: shown.length,
                  itemBuilder: (_, i) => _row(shown[i]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(T.pagePadding, 0, T.pagePadding, 12),
                child: Material(
                  color: T.surface,
                  borderRadius: BorderRadius.circular(16),
                  child: SwitchListTile.adaptive(
                    value: _dua,
                    onChanged: _setDua,
                    activeThumbColor: T.gold,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                    title: Text(
                      'دعاء بعد الأذان',
                      style: TextStyle(fontFamily: T.arabic, fontSize: 13.5, color: T.textPrimary),
                    ),
                    subtitle: Text(
                      'الدعاء الوارد بعد الأذان — مطفأ افتراضيًا.',
                      style: TextStyle(fontFamily: T.arabic, fontSize: 11, color: T.textMuted),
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

  Widget _row(Muezzin m) {
    final isSel = m.id == _selected;
    final has = _downloaded.contains(m.id);
    final busy = AdhanPlayer.instance.downloading &&
        AdhanPlayer.instance.current?.id == m.id;
    final state = busy
        ? 'جارٍ التحميل…'
        : has
            ? 'على الجهاز'
            : 'غير محمّل · ${m.sizeLabel}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _tap(m),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isSel ? T.tile : T.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSel ? T.goldDim : T.dividerFull,
              width: isSel ? 0.9 : 0.7,
            ),
          ),
          child: Row(
            children: [
              Icon(
                has ? Icons.volume_up_outlined : Icons.cloud_download_outlined,
                size: 18,
                color: has ? T.gold : T.textMuted,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.nameAr,
                      style: TextStyle(
                        fontFamily: T.arabic,
                        fontSize: 14.5,
                        fontWeight: isSel ? FontWeight.w600 : FontWeight.w400,
                        color: isSel ? T.gold : T.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      state,
                      style: TextStyle(
                        fontFamily: T.arabic,
                        fontSize: 11,
                        color: T.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (busy)
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.6,
                    value: AdhanPlayer.instance.downloadProgress == 0
                        ? null
                        : AdhanPlayer.instance.downloadProgress,
                    color: T.goldDim,
                  ),
                )
              else if (isSel)
                Icon(Icons.check_circle, size: 18, color: T.gold),
            ],
          ),
        ),
      ),
    );
  }
}
