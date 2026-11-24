import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/config/app_config.dart';
import 'package:smart_market/core/network/dio_factory.dart';
import 'package:smart_market/core/network/http_log_interceptor.dart';

import '../../support/fake_http.dart';

void main() {
  const config = AppConfig(apiBaseUrl: 'https://api.test/api/v1');

  test('sets the base URL, JSON and the timeouts', () {
    final options = createDio(config).options;

    expect(options.baseUrl, config.apiBaseUrl);
    expect(options.contentType, Headers.jsonContentType);
    expect(options.responseType, ResponseType.json);
    expect(options.connectTimeout, const Duration(seconds: 10));
    expect(options.sendTimeout, const Duration(seconds: 30));
    expect(options.receiveTimeout, const Duration(seconds: 30));
  });

  test('logs requests only when logHttp is set (SEC-2)', () {
    bool logs(Dio dio) => dio.interceptors.any(
      (interceptor) => interceptor is HttpLogInterceptor,
    );

    expect(logs(createDio(config)), isFalse);
    expect(logs(createDio(config.copyWith(logHttp: true))), isTrue);
  });

  test('sends requests through the given adapter', () async {
    final adapter = FakeHttpAdapter((_) => jsonResponse({'ok': true}));

    final response = await createDio(
      config,
      adapter: adapter,
    ).get<Object?>('/health');

    expect(response.data, {'ok': true});
    expect(
      adapter.requests.single.uri.toString(),
      'https://api.test/api/v1/health',
    );
  });
}
