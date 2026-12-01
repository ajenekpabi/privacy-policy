import 'package:flutter/foundation.dart';

/// Debug-only logging: silent in release builds.
void log(String message) {
  if (kDebugMode) debugPrint(message);
}
