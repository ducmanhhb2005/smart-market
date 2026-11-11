import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/network/api_exception.dart';
import 'package:smart_market/core/network/http_client.dart';
import 'package:smart_market/core/network/json.dart';
import 'package:smart_market/core/network/paginated.dart';

import '../../support/fake_http.dart';

void main() {
  late FakeHttpAdapter adapter;
  late HttpClient client;

  setUp(() {
    adapter = FakeHttpAdapter((_) => jsonResponse({}));
    client = HttpClient(fakeDio(adapter));
  });

  Future<Object?> getAny() => client.get('/things', decode: (json) => json);

  group('success', () {
    test('decodes the body with the decoder', () async {
      adapter.handler = (_) => jsonResponse({'id': 'a1', 'name': 'Rau cải'});

      final result = await client.get(
        '/things/a1',
        decode: jsonObject((json) => json['name']),
      );

      expect(result, 'Rau cải');
    });

    test('sends params without nulls and dates as ISO 8601', () async {
      await client.get(
        '/things',
        params: {'page': 2, 'q': null, 'since': DateTime.utc(2026, 10, 26, 7)},
        decode: ignoreBody,
      );

      expect(adapter.requests.single.queryParameters, {
        'page': 2,
        'since': '2026-10-26T07:00:00.000Z',
      });
    });

    test('sends the method and body', () async {
      await client.patch('/things/a1', body: {'name': 'x'}, decode: ignoreBody);

      final request = adapter.requests.single;
      expect(request.method, 'PATCH');
      expect(request.data, {'name': 'x'});
      expect(request.path, '/things/a1');
    });

    test('decodes a paginated response', () async {
      adapter.handler = (_) => jsonResponse({
        'items': [
          {'id': 'a'},
          {'id': 'b'},
        ],
        'page': 1,
        'limit': 2,
        'total': 5,
        'totalPages': 3,
      });

      final page = await client.get(
        '/things',
        decode: Paginated.decoder((json) => json['id']),
      );

      expect(page.items, ['a', 'b']);
      expect(page.hasMore, isTrue);
    });
  });

  group('error mapping', () {
    final cases = <int, Matcher>{
      400: isA<BadRequestException>(),
      422: isA<BadRequestException>(),
      401: isA<UnauthorizedException>(),
      403: isA<ForbiddenException>(),
      404: isA<NotFoundException>(),
      409: isA<ConflictException>(),
      500: isA<ServerException>(),
      503: isA<ServerException>(),
      429: isA<UnexpectedStatusException>(),
    };
    for (final MapEntry(key: status, value: matcher) in cases.entries) {
      test('maps $status', () async {
        adapter.handler = (_) => errorResponse(status, code: 'SOME_CODE');

        await expectLater(
          getAny(),
          throwsA(
            allOf(
              matcher,
              isA<ApiException>()
                  .having((e) => e.statusCode, 'statusCode', status)
                  .having((e) => e.code, 'code', 'SOME_CODE'),
            ),
          ),
        );
      });
    }

    test('keeps the backend code and message', () async {
      adapter.handler = (_) => errorResponse(
        401,
        code: ApiErrorCodes.invalidCredentials,
        message: 'Invalid email or password',
      );

      await expectLater(
        getAny(),
        throwsA(
          isA<UnauthorizedException>()
              .having((e) => e.code, 'code', ApiErrorCodes.invalidCredentials)
              .having((e) => e.message, 'message', 'Invalid email or password'),
        ),
      );
    });

    test('joins NestJS validation message lists', () async {
      adapter.handler = (_) =>
          errorResponse(400, message: ['email must be an email', 'too short']);

      await expectLater(
        getAny(),
        throwsA(
          isA<BadRequestException>().having(
            (e) => e.message,
            'message',
            'email must be an email\ntoo short',
          ),
        ),
      );
    });

    test('survives a non-JSON error body', () async {
      adapter.handler = (_) async =>
          ResponseBody.fromString('<html>Bad gateway</html>', 502);

      await expectLater(
        getAny(),
        throwsA(isA<ServerException>().having((e) => e.code, 'code', isNull)),
      );
    });

    test('maps connection failures to NetworkException', () async {
      adapter.handler = (options) => throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );

      await expectLater(getAny(), throwsA(isA<NetworkException>()));
    });

    test('maps timeouts to RequestTimeoutException', () async {
      adapter.handler = (options) => throw DioException.receiveTimeout(
        timeout: const Duration(seconds: 1),
        requestOptions: options,
      );

      await expectLater(getAny(), throwsA(isA<RequestTimeoutException>()));
    });

    test('maps cancellation to CancelledException', () async {
      final token = CancelToken()..cancel();

      await expectLater(
        client.get('/things', cancelToken: token, decode: ignoreBody),
        throwsA(isA<CancelledException>()),
      );
    });

    test('turns a decoder failure into InvalidResponseException', () async {
      adapter.handler = (_) => jsonResponse([1, 2, 3]);

      await expectLater(
        client.get('/things', decode: jsonObject((json) => json['id'])),
        throwsA(
          isA<InvalidResponseException>().having(
            (e) => e.statusCode,
            'statusCode',
            200,
          ),
        ),
      );
    });
  });

  test('transient errors are retryable, client errors are not', () {
    expect(const NetworkException().isRetryable, isTrue);
    expect(const RequestTimeoutException().isRetryable, isTrue);
    expect(const ServerException().isRetryable, isTrue);
    expect(const BadRequestException().isRetryable, isFalse);
    expect(const UnauthorizedException().isRetryable, isFalse);
    expect(const NotFoundException().isRetryable, isFalse);
  });
}
