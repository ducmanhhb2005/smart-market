import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/network/http_log_interceptor.dart';

import '../../support/fake_http.dart';

void main() {
  late FakeHttpAdapter adapter;
  late Dio dio;
  late List<String> lines;

  setUp(() {
    lines = [];
    adapter = FakeHttpAdapter((_) => jsonResponse({'accessToken': 'tok'}));
    dio = fakeDio(adapter)
      ..interceptors.add(HttpLogInterceptor(log: lines.add));
  });

  test('logs method, path, status and duration only (SEC-2)', () async {
    await dio.post<Object?>(
      '/auth/login',
      queryParameters: {'otp': '123456'},
      data: {'email': 'a@b.vn', 'password': 'secret-password'},
      options: Options(headers: {'Authorization': 'Bearer secret-token'}),
    );

    expect(lines, hasLength(1));
    expect(lines.single, matches(r'^POST /api/v1/auth/login → 200 in \d+ms$'));
    for (final secret in [
      'secret-password',
      'secret-token',
      '123456',
      'tok',
      'a@b.vn',
    ]) {
      expect(lines.single, isNot(contains(secret)));
    }
  });

  test('logs the status of an error response', () async {
    adapter.handler = (_) => errorResponse(401, code: 'UNAUTHORIZED');

    await expectLater(
      dio.get<Object?>('/users/me'),
      throwsA(isA<DioException>()),
    );

    expect(lines.single, startsWith('GET /api/v1/users/me → 401 (error)'));
  });

  test('logs the failure type when there is no response', () async {
    adapter.handler = (options) => throw DioException.connectionError(
      requestOptions: options,
      reason: 'offline',
    );

    await expectLater(
      dio.get<Object?>('/users/me'),
      throwsA(isA<DioException>()),
    );

    expect(lines.single, startsWith('GET /api/v1/users/me → connectionError'));
  });
}
