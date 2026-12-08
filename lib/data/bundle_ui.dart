import 'package:flutter/services.dart' show rootBundle;

/// Reads a bundled asset. Used by the app; the plain-Dart variant below is
/// used by tool/verify.dart so the engine can be checked without a device.
Future<String> loadString(String key) => rootBundle.loadString(key);
