import 'dart:io';

import 'package:adhdhin/core/version.dart';
import 'package:flutter_test/flutter_test.dart';

/// The About screen states a version, and it is a string in the code rather
/// than something read back from the package, so it drifts: v1.0.15 shipped
/// saying 1.0.13, and v1.0.16 shipped saying 1.0.15 while its tag said 1.0.16.
///
/// So all three have to agree before a build is worth cutting: the version in
/// pubspec, the constant the app prints, and the tag this build is being cut
/// for. A disagreement fails the build, not the reviewer. On a branch build
/// there is no tag, and that half of the check is simply absent.
void main() {
  test('pubspec and the constant agree', () {
    final declared = _pubspecVersion();
    expect(kVersion, declared);
  });

  test('the release tag agrees with them', () {
    final tag = Platform.environment['GITHUB_REF_NAME'] ?? '';
    if (!tag.startsWith('v')) return; // not a release build
    expect(tag.substring(1), _pubspecVersion());
    expect(tag.substring(1), kVersion);
  });
}

String _pubspecVersion() {
  final line = File('pubspec.yaml')
      .readAsLinesSync()
      .firstWhere((l) => l.startsWith('version:'));
  return line.split(':')[1].trim().split('+').first;
}
