import 'package:adhdhin/data/adhan_arrival.dart';
import 'package:flutter_test/flutter_test.dart';

/// The payload is the only link between the notification that sounds and the
/// screen that comes up over the lock. If it fails to round-trip, the activity
/// opens on the home screen - which is exactly what the owner saw.
void main() {
  test('the payload carries the id and the prayer', () {
    final call = AdhanCall.decode(
      AdhanCall.encode(notificationId: 4421, prayerAr: 'العصر'),
    );
    expect(call, isNotNull);
    expect(call!.notificationId, 4421);
    expect(call.prayerAr, 'العصر');
  });

  test('an unrelated payload is not an adhan', () {
    expect(AdhanCall.decode(null), isNull);
    expect(AdhanCall.decode(''), isNull);
    expect(AdhanCall.decode('adhan'), isNull);
    expect(AdhanCall.decode('adhan|notanumber|العصر'), isNull);
    expect(AdhanCall.decode('dua|12|العصر'), isNull);
  });

  test('a prayer name with a separator in it survives', () {
    final call = AdhanCall.decode(
      AdhanCall.encode(notificationId: 7, prayerAr: 'الجمعة|خطبة'),
    );
    expect(call?.prayerAr, 'الجمعة|خطبة');
  });

  test('raising hands the call over, and clearing empties it', () {
    AdhanArrival.clear();
    expect(AdhanArrival.pending.value, isNull);
    AdhanArrival.raise(const AdhanCall(notificationId: 3, prayerAr: 'الفجر'));
    expect(AdhanArrival.pending.value?.prayerAr, 'الفجر');
    AdhanArrival.clear();
    expect(AdhanArrival.pending.value, isNull);
  });
}
