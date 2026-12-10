import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// One adhan that is being called right now, as its notification describes it.
///
/// The notification carries this in its payload so that the activity a
/// full-screen intent opens knows three things: that it was opened for an
/// adhan, which prayer, and which notification to cancel when the owner stops
/// it. Without the payload the activity opens on the ordinary home screen,
/// which is exactly what "the adhan screen did not appear" looked like.
class AdhanCall {
  const AdhanCall({required this.notificationId, required this.prayerAr});

  final int notificationId;
  final String prayerAr;

  static const String _prefix = 'adhan';

  static String encode({required int notificationId, required String prayerAr}) =>
      '$_prefix|$notificationId|$prayerAr';

  static AdhanCall? decode(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    final parts = payload.split('|');
    if (parts.length < 3 || parts.first != _prefix) return null;
    final id = int.tryParse(parts[1]);
    if (id == null) return null;
    return AdhanCall(
      notificationId: id,
      prayerAr: parts.sublist(2).join('|'),
    );
  }
}

/// The adhan waiting to be shown, handed from the notification to the app.
///
/// Two ways in, and both matter: the app can be open when the adhan arrives, or
/// the full-screen intent can start it from cold. The first goes through the
/// notification callback, the second through the launch details; both land in
/// the same place so the screen comes up either way.
class AdhanArrival {
  AdhanArrival._();

  static final ValueNotifier<AdhanCall?> pending = ValueNotifier<AdhanCall?>(null);

  static const MethodChannel _native =
      MethodChannel('app.islam.adhdhin/arrival');

  /// Reads the adhan that opened the activity, and listens for one that brings
  /// an already-running app forward.
  ///
  /// Both paths exist because they are different code in Android: a cold start
  /// arrives in onCreate, and a full-screen intent over a running app arrives
  /// in onNewIntent. Only the first is visible to the notification plugin's
  /// launch details.
  static Future<void> attach() async {
    _native.setMethodCallHandler((MethodCall call) async {
      if (call.method == 'adhanArrival') {
        raise(AdhanCall.decode(call.arguments as String?));
      }
      return null;
    });
    try {
      final payload = await _native.invokeMethod<String>('take');
      raise(AdhanCall.decode(payload));
    } catch (_) {
      // No native side (tests, desktop): nothing opened the app.
    }
  }

  static void raise(AdhanCall? call) {
    if (call != null) pending.value = call;
  }

  static void clear() {
    if (pending.value != null) pending.value = null;
  }
}

/// Taps that arrive while the app is not running. The activity is already being
/// started by Android at that point, so there is nothing to do in this isolate;
/// the payload is read from the launch details instead.
@pragma('vm:entry-point')
void adhanTappedInBackground(NotificationResponse response) {}
