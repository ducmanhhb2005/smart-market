import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/config/app_config.dart';

void main() {
  test('accepts http in debug builds', () {
    const config = AppConfig(apiBaseUrl: 'http://10.0.2.2:3000/api/v1');

    expect(() => config.validate(isRelease: false), returnsNormally);
  });

  test('requires https in release builds (SEC-4)', () {
    const config = AppConfig(apiBaseUrl: 'http://api.example.com/api/v1');

    expect(() => config.validate(isRelease: true), throwsStateError);
  });

  test('forbids fake APIs in release builds', () {
    const config = AppConfig(
      apiBaseUrl: 'https://api.example.com/api/v1',
      useFakeApi: true,
    );

    expect(() => config.validate(isRelease: true), throwsStateError);
  });

  test('rejects a missing or invalid base URL', () {
    for (final url in ['', 'not a url', '/api/v1']) {
      expect(
        () => AppConfig(apiBaseUrl: url).validate(isRelease: false),
        throwsStateError,
        reason: url,
      );
    }
  });
}
