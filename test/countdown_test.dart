import 'package:adhdhin/core/countdown.dart';
import 'package:flutter_test/flutter_test.dart';

/// The screen writes the same countdown the notification draws, so it has to
/// follow the same rules: Arabic-Indic digits, hours only when there is an hour
/// to show, and never a negative number counting backwards.
void main() {
  final now = DateTime(2026, 12, 10, 14, 39);

  test('the shape matches the card: h:mm:ss over an hour, mm:ss under it', () {
    expect(Countdown.remaining(now.add(const Duration(minutes: 47)), now: now),
        '٤٧:٠٠');
    expect(
        Countdown.remaining(
            now.add(const Duration(hours: 1, minutes: 22, seconds: 13)),
            now: now),
        '١:٢٢:١٣');
  });

  test('the digits are Arabic-Indic, never Latin', () {
    final s = Countdown.remaining(now.add(const Duration(seconds: 3661)), now: now);
    expect(s, '١:٠١:٠١');
    expect(s.contains(RegExp(r'[0-9]')), isFalse);
  });

  test('a time that has passed reads as zero, not as a count upwards', () {
    expect(Countdown.remaining(now.subtract(const Duration(minutes: 5)), now: now),
        '٠٠:٠٠');
  });

  test('a clock reading is Arabic-Indic with the Arabic meridiem', () {
    expect(Countdown.clock(DateTime(2026, 12, 10, 14, 50)), '٢:٥٠ م');
    expect(Countdown.clock(DateTime(2026, 12, 10, 5, 5)), '٥:٠٥ ص');
  });
}
