import 'package:adhdhin/data/permissions.dart';
import 'package:flutter_test/flutter_test.dart';

/// The app has to say, in one line, when the adhan will not arrive as it
/// should. Two different failures reach that line, and the order between them
/// matters: an arming failure means nothing is set at all.
void main() {
  const granted = <String, bool>{
    'notifications': true,
    'exactAlarm': true,
    'battery': true,
    'fullScreen': true,
  };

  test('nothing wrong, no line', () {
    expect(AlarmStatus.line(failedToArm: false, state: granted), isNull);
  });

  test('an arming failure wins over everything else', () {
    final line = AlarmStatus.line(
      failedToArm: true,
      state: const <String, bool>{'notifications': false},
    );
    expect(line, contains('منبّه الأذان'));
  });

  test('declined notifications are named first, because they mean silence', () {
    final line = AlarmStatus.line(
      failedToArm: false,
      state: <String, bool>{...granted, 'notifications': false},
    );
    expect(line, contains('الإشعارات'));
    expect(line, contains('الصوت'));
  });

  test('a refused screen over the lock still promises the sound', () {
    final line = AlarmStatus.line(
      failedToArm: false,
      state: <String, bool>{...granted, 'fullScreen': false},
    );
    expect(line, contains('فوق القفل'));
    expect(line, contains('الصوت'));
    expect(line, contains('الإشعار'));
  });

  test('an empty state is not treated as a wall of problems', () {
    // Tests and desktop have no native side; an empty map must not raise a
    // warning the owner would read as a fault.
    expect(AlarmStatus.line(failedToArm: false, state: const <String, bool>{}), isNull);
  });

  test('a phone that predates the full-screen permission is not a problem', () {
    final line = AlarmStatus.line(
      failedToArm: false,
      state: const <String, bool>{
        'notifications': true,
        'exactAlarm': true,
        'battery': true,
      },
    );
    expect(line, isNull);
  });
}
