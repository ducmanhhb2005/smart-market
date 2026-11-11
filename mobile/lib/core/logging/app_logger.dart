import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// The app's only logging entry point (GEN-5).
///
/// Never pass passwords, tokens or auth request bodies to it (SEC-2).
abstract final class AppLogger {
  /// Debug-only diagnostic message.
  static void debug(String message, {String name = 'app'}) {
    if (kDebugMode) developer.log(message, name: name);
  }

  /// An error worth reporting. Logged in every build mode.
  static void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    String name = 'app',
  }) {
    developer.log(
      message,
      name: name,
      error: error,
      stackTrace: stackTrace,
      level: 1000,
    );
  }
}
