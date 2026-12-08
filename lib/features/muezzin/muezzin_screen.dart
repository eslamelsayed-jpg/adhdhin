import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/tokens.dart';
import '../../widgets/primitives.dart';

/// One muezzin. The five that ship inside the app are built in; the rest are
/// downloaded one voice at a time.
class Muezzin {
  const Muezzin(this.id, this.nameAr, this.asset, this.sizeMb);

  final String id;
  final String nameAr;
  final String asset;
  final String sizeMb;
}

const List<Muezzin> builtInMuezzins = <Muezzin>[
  Muezzin('mulla', 'علي بن أحمد ملا', 'assets/audio/adhan-mulla.m4a', '2.36'),
  Muezzin('abdulbasit', 'عبد الباسط عبد الصمد', 'assets/audio/adhan-abdulbasit.m4a', '2.18'),
  Muezzin('qattami', 'ناصر القطامي', 'assets/audio/adhan-qattami.m4a', '1.55'),
  Muezzin('afasy', 'مشاري راشد العفاسي', 'assets/audio/adhan-afasy.m4a', '1.71'),
  Muezzin('dughriri', 'حمد الدغريري', 'assets/audio/adhan-dughriri.m4a', '2.20'),
];

/// The third tab: the voice, and the after-adhan dua, which is off until the
/// user turns it on.
class MuezzinScreen extends StatefulWidget {
  const MuezzinScreen({super.key});

  @override
  State<MuezzinScreen> createState() => _MuezzinScreenState();
}

class _MuezzinScreenState extends State<MuezzinScreen> {
  String _selected = 'mulla';
  bool _dua = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _selected = prefs.getString('muezzin') ?? 'mulla';
      _dua = prefs.getBool('dua_after_adhan') ?? false;
      _loaded = true;
    });
  }

  Future<void> _pick(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('muezzin', id);
    if (!mounted) return;
    setState(() => _selected = id);
  }

  Future<void> _toggleDua(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dua_after_adhan', value);
    if (!mounted) return;
    setState(() => _dua = value);
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: T.background),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(T.pagePadding, 14, T.pagePadding, 24),
          children: <Widget>[
            const Text(
              'المؤذن',
              style: TextStyle(
                fontFamily: T.arabic,
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: T.textPrimary,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'خمسة أصوات داخل التطبيق، والباقي يُحمَّل صوتًا صوتًا عند اختياره.',
              style: TextStyle(
                fontFamily: T.arabic,
                fontSize: 11.5,
                color: T.textMuted,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 16),
            if (!_loaded)
              const Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 1.5, color: T.goldDim),
                ),
              )
            else ...<Widget>[
              for (final m in builtInMuezzins) ...<Widget>[
                _row(m),
                const Hairline(color: T.dividerFull),
              ],
              const SizedBox(height: 18),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _dua,
                onChanged: _toggleDua,
                activeThumbColor: T.gold,
                title: const Text(
                  'دعاء بعد الأذان',
                  style: TextStyle(fontFamily: T.arabic, fontSize: 15, color: T.textPrimary),
                ),
                subtitle: const Text(
                  'مغلق افتراضيًا. عند تشغيله يُقرأ دعاء واحد بعد الأذان، بصوت الشيخ الشعراوي.',
                  style: TextStyle(
                    fontFamily: T.arabic,
                    fontSize: 11,
                    color: T.textMuted,
                    height: 1.6,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'قائمة الأصوات الكاملة ١٢٦ مؤذنًا، وتُضاف إلى التطبيق عند الطلب بدون أي مقابل.',
                style: TextStyle(
                  fontFamily: T.arabic,
                  fontSize: 10.5,
                  color: T.textMuted,
                  height: 1.7,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(Muezzin m) {
    final selected = m.id == _selected;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _pick(m.id),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: <Widget>[
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              size: 20,
              color: selected ? T.gold : T.chevronMuted,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                m.nameAr,
                style: TextStyle(
                  fontFamily: T.arabic,
                  fontSize: 15,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? T.gold : T.textPrimary,
                ),
              ),
            ),
            Text(
              '${m.sizeMb} م.ب',
              style: const TextStyle(
                fontFamily: T.arabic,
                fontSize: 10.5,
                color: T.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
