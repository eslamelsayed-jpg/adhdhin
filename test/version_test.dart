import 'dart:io';

import 'package:adhdhin/core/version.dart';
import 'package:flutter_test/flutter_test.dart';

/// The About screen states a version, and it is a string in the code rather
/// than something read back from the package. That drifts: v1.0.15 shipped
/// saying 1.0.13. This test is the guard, so the two cannot disagree again.
void main() {
  test('the version the app states is the version it was built as', () {
    final pubspec = File('pubspec.yaml').readAsLinesSync();
    final line = pubspec.firstWhere((l) => l.startsWith('version:'));
    final declared = line.split(':')[1].trim().split('+').first;
    expect(kVersion, declared);
  });
}
