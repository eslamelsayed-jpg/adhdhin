// The arithmetic behind the du'a and the iqama: when they start, and that the
// du'a can never begin while the adhan is still playing.
import 'package:adhdhin/data/after_adhan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime(2026, 12, 10, 17, 2);

  test('the du\'a starts after the adhan ends, plus the gap he set', () {
    final at = AfterAdhan.duaAt(
      adhanStart: start,
      adhanLength: const Duration(minutes: 3, seconds: 10),
      gapSeconds: 20,
    );
    expect(at, start.add(const Duration(minutes: 3, seconds: 30)));
    expect(at.isAfter(start.add(const Duration(minutes: 3, seconds: 10))), isTrue);
  });

  test('a shorter adhan, stopped early, moves the du\'a earlier with it', () {
    final stoppedEarly = AfterAdhan.duaAt(
      adhanStart: start,
      adhanLength: const Duration(seconds: 40),
      gapSeconds: 20,
    );
    expect(stoppedEarly, start.add(const Duration(seconds: 60)));
  });

  test('the iqama sits its own minutes after the adhan, per prayer', () {
    expect(AfterAdhan.iqamaAt(adhanStart: start, minutes: 25),
        start.add(const Duration(minutes: 25)));
    expect(AfterAdhan.iqamaAt(adhanStart: start, minutes: 5),
        start.add(const Duration(minutes: 5)));
  });

  test('the default gaps follow the Egyptian practice he described', () {
    const m = AfterAdhan.defaultIqamaMinutes;
    expect(m['الفجر'], greaterThan(m['الظهر']!));
    expect(m['المغرب'], lessThan(m['العشاء']!));
    expect(m['العشاء'], lessThan(m['الفجر']!));
    expect(m.keys, containsAll(<String>['الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء']));
  });
}
