import 'dart:io';

/// Reads a file from the working directory. Same signature as the Flutter
/// variant so the gazetteer code is identical in the app and in the checker.
Future<String> loadString(String key) => File(key).readAsString();
