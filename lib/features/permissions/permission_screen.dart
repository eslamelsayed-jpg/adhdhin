import 'package:material_ui/material_ui.dart';

import '../../core/tokens.dart';
import '../../data/permissions.dart';
import '../../widgets/brand_mark.dart';

/// The one screen that asks for what the adhan needs, on first launch.
///
/// Android grants none of the three silently, so the most an app can do is put
/// them in front of the owner once, in plain Arabic, in the order that matters,
/// and then say afterwards what is still missing.
class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  Map<String, bool> _state = const <String, bool>{};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final s = await Permissions.state();
    if (mounted) setState(() => _state = s);
  }

  Future<void> _ask() async {
    setState(() => _busy = true);
    if (!(_state['notifications'] ?? false)) {
      await Permissions.requestNotifications();
    }
    if (!(_state['exactAlarm'] ?? false)) {
      await Permissions.requestExactAlarms();
    }
    if (!(_state['battery'] ?? false)) {
      await Permissions.requestBattery();
    }
    if (!(_state['fullScreen'] ?? true)) {
      await Permissions.requestFullScreen();
    }
    // The system screens answer on their own time; what is granted is read back
    // rather than assumed.
    await Future<void>.delayed(const Duration(milliseconds: 400));
    await _refresh();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final problem = Permissions.problemFrom(_state);
    return Scaffold(
      backgroundColor: T.bgBottom,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: BrandMark(size: 84)),
              const SizedBox(height: 20),
              Text(
                'حتى يُرفع الأذان في وقته',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: T.arabic,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: T.gold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'يحتاج التطبيق إلى ثلاثة أشياء من الهاتف. سيطلبها منك مرة واحدة '
                'الآن، ولن يسألك مرة أخرى.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: T.arabic,
                  fontSize: 15,
                  height: 1.6,
                  color: T.textMuted,
                ),
              ),
              const SizedBox(height: 24),
              _Row(
                title: 'الإشعارات',
                body: 'بها يظهر الأذان على الشاشة.',
                ok: _state['notifications'] ?? false,
              ),
              _Row(
                title: 'التنبيهات الدقيقة',
                body: 'بها يقع الأذان في دقيقته لا بعدها.',
                ok: _state['exactAlarm'] ?? false,
              ),
              _Row(
                title: 'الاستثناء من توفير الطاقة',
                body: 'به لا يؤجّل الهاتف الأذان وهو نائم.',
                ok: _state['battery'] ?? false,
              ),
              _Row(
                title: 'شاشة الأذان فوق القفل',
                body: 'بها تظهر شاشة الأذان والهاتف مقفل. لو رفضتها، يصل الصوت '
                    'والإشعار كما هما.',
                ok: _state['fullScreen'] ?? true,
              ),
              const Spacer(),
              if (problem != null) ...[
                Text(
                  problem,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: T.arabic,
                    fontSize: 13,
                    height: 1.5,
                    color: T.textMuted,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              FilledButton(
                onPressed: _busy ? null : _ask,
                style: FilledButton.styleFrom(
                  backgroundColor: T.gold,
                  foregroundColor: T.bgBottom,
                  minimumSize: const Size.fromHeight(52),
                ),
                child: Text(
                  _busy ? 'جارٍ الطلب…' : 'السماح',
                  style: TextStyle(
                    fontFamily: T.arabic,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: widget.onDone,
                child: Text(
                  'متابعة',
                  style: TextStyle(fontFamily: T.arabic, color: T.textMuted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.title, required this.body, required this.ok});

  final String title;
  final String body;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            ok ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 20,
            color: ok ? T.gold : T.textMuted,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: T.arabic,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: T.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: TextStyle(
                    fontFamily: T.arabic,
                    fontSize: 13,
                    height: 1.5,
                    color: T.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
