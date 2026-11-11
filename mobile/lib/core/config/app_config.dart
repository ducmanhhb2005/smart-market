import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Build-time configuration, read from `--dart-define-from-file=env/<env>.json`.
///
/// This is the only place that reads `String.fromEnvironment` (GEN-8).
/// Every key is documented in `env/README.md`.
@immutable
class AppConfig {
  const AppConfig({
    required this.apiBaseUrl,
    this.useFakeApi = false,
    this.logHttp = false,
  });

  /// Reads the compile-time defines and validates them for the current build mode.
  factory AppConfig.fromEnvironment() {
    const apiBaseUrl = String.fromEnvironment('API_BASE_URL');
    const useFakeApi = bool.fromEnvironment('USE_FAKE_API');
    const logHttp = bool.fromEnvironment('LOG_HTTP');

    // Profile builds run on real devices like release builds, so every
    // non-debug build gets the release checks (https, no fake API).
    return const AppConfig(
      apiBaseUrl: apiBaseUrl,
      useFakeApi: useFakeApi,
      // HTTP logs never run in release builds, whatever the env file says (SEC-2).
      logHttp: kDebugMode && logHttp,
    )..validate(isRelease: !kDebugMode);
  }

  /// Backend base URL including the `/api/v1` prefix.
  final String apiBaseUrl;

  /// Replace APIs that have an in-memory fake with the fake (HTTP-11).
  final bool useFakeApi;

  /// Log one line per HTTP request (no headers or bodies). Always false
  /// outside debug builds.
  final bool logHttp;

  /// Throws a [StateError] when the configuration can't be used.
  void validate({required bool isRelease}) {
    final uri = Uri.tryParse(apiBaseUrl);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw StateError(
        'API_BASE_URL is missing or invalid. Run with '
        '--dart-define-from-file=env/<env>.json (see env/README.md).',
      );
    }
    if (isRelease && uri.scheme != 'https') {
      throw StateError('Release builds require an https API_BASE_URL (SEC-4).');
    }
    if (isRelease && useFakeApi) {
      throw StateError('USE_FAKE_API must be false in release builds.');
    }
  }
}

/// The app configuration. Overridden in `bootstrap()` and in tests.
final appConfigProvider = Provider<AppConfig>(
  (ref) => throw UnimplementedError(
    'appConfigProvider must be overridden in bootstrap() or in the test.',
  ),
);
