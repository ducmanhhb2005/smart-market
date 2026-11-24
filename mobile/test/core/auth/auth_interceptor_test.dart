import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/auth/auth_interceptor.dart';
import 'package:smart_market/core/auth/auth_tokens.dart';
import 'package:smart_market/core/auth/token_refresher.dart';
import 'package:smart_market/core/auth/token_storage.dart';
import 'package:smart_market/core/network/api_exception.dart';
import 'package:smart_market/core/network/http_client.dart';
import 'package:smart_market/core/network/json.dart';

import '../../support/fake_http.dart';

void main() {
  const initial = AuthTokens(
    accessToken: 'access-1',
    refreshToken: 'refresh-1',
  );
  const rotated = AuthTokens(
    accessToken: 'access-2',
    refreshToken: 'refresh-2',
  );

  late InMemoryTokenStorage storage;
  late FakeHttpAdapter adapter;
  late HttpClient client;
  late int exchanges;
  late int expiredEvents;
  late Future<AuthTokens> Function() exchange;

  /// The backend: accepts only the current access token.
  Future<ResponseBody> backend(RequestOptions options) async {
    final current = await storage.read();
    final header = options.headers['Authorization'];
    if (current == null || header != 'Bearer ${current.accessToken}') {
      return errorResponse(401, code: ApiErrorCodes.unauthorized);
    }
    return jsonResponse({'path': options.path});
  }

  setUp(() {
    storage = InMemoryTokenStorage(initial);
    exchanges = 0;
    expiredEvents = 0;
    exchange = () async => rotated;
    adapter = FakeHttpAdapter(backend);

    final dio = fakeDio(adapter);
    dio.interceptors.add(
      AuthInterceptor(
        storage: storage,
        dio: dio,
        refresher: TokenRefresher(
          storage: storage,
          exchange: (_) {
            exchanges++;
            return exchange();
          },
          onSessionExpired: () => expiredEvents++,
        ),
      ),
    );
    client = HttpClient(dio);
  });

  Future<Object?> get(String path) => client.get(path, decode: (json) => json);

  test('adds the bearer token', () async {
    await get('/users/me');

    expect(adapter.requests.single.headers['Authorization'], 'Bearer access-1');
  });

  test('does not add the token to unauthenticated requests', () async {
    adapter.handler = (_) => jsonResponse({});

    await client.post('/auth/login', authenticated: false, decode: ignoreBody);

    expect(adapter.requests.single.headers['Authorization'], isNull);
  });

  test('refreshes on 401 and replays the request', () async {
    await storage.write(
      const AuthTokens(accessToken: 'expired', refreshToken: 'refresh-1'),
    );
    // The backend only knows the rotated token.
    adapter.handler = (options) async {
      return options.headers['Authorization'] == 'Bearer access-2'
          ? jsonResponse({'ok': true})
          : errorResponse(401, code: ApiErrorCodes.unauthorized);
    };

    expect(await get('/users/me'), {'ok': true});
    expect(exchanges, 1);
    expect(adapter.requests, hasLength(2));
    expect(await storage.read(), rotated);
  });

  test('replays a multipart upload (FormData can be sent only once)', () async {
    await storage.write(
      const AuthTokens(accessToken: 'expired', refreshToken: 'refresh-1'),
    );
    adapter.handler = (options) async {
      return options.headers['Authorization'] == 'Bearer access-2'
          ? jsonResponse({'ok': true})
          : errorResponse(401, code: ApiErrorCodes.unauthorized);
    };

    final result = await client.post<Object?>(
      '/uploads',
      body: FormData.fromMap({'name': 'sua.jpg'}),
      decode: (json) => json,
    );

    expect(result, {'ok': true});
    expect(adapter.requests, hasLength(2));
    expect(adapter.requests.last.data, isA<FormData>());
  });

  test('three parallel 401s refresh once', () async {
    final gate = Completer<AuthTokens>();
    exchange = () => gate.future;
    await storage.write(
      const AuthTokens(accessToken: 'expired', refreshToken: 'refresh-1'),
    );
    adapter.handler = (options) async {
      return options.headers['Authorization'] == 'Bearer access-2'
          ? jsonResponse({'path': options.path})
          : errorResponse(401, code: ApiErrorCodes.unauthorized);
    };

    final results = Future.wait([get('/a'), get('/b'), get('/c')]);
    // Let all three fail before the refresh completes.
    await Future<void>.delayed(Duration.zero);
    gate.complete(rotated);

    expect(await results, [
      {'path': '/a'},
      {'path': '/b'},
      {'path': '/c'},
    ]);
    expect(exchanges, 1);
  });

  test('a 401 from an unauthenticated endpoint does not refresh', () async {
    adapter.handler = (_) =>
        errorResponse(401, code: ApiErrorCodes.invalidCredentials);

    await expectLater(
      client.post('/auth/login', authenticated: false, decode: ignoreBody),
      throwsA(
        isA<UnauthorizedException>().having(
          (e) => e.code,
          'code',
          ApiErrorCodes.invalidCredentials,
        ),
      ),
    );
    expect(exchanges, 0);
  });

  test(
    'when the refresh is rejected the 401 surfaces and the session ends',
    () async {
      exchange = () => throw const UnauthorizedException(
        code: ApiErrorCodes.tokenReuseDetected,
      );
      adapter.handler = (_) =>
          errorResponse(401, code: ApiErrorCodes.unauthorized);

      await expectLater(
        get('/users/me'),
        throwsA(isA<UnauthorizedException>()),
      );
      expect(expiredEvents, 1);
      expect(await storage.read(), isNull);
    },
  );

  test('replays at most once', () async {
    adapter.handler = (_) =>
        errorResponse(401, code: ApiErrorCodes.unauthorized);

    await expectLater(get('/users/me'), throwsA(isA<UnauthorizedException>()));
    expect(exchanges, 1);
    expect(adapter.requests, hasLength(2));
  });

  test(
    'a network error during refresh fails the request, keeps the session',
    () async {
      exchange = () => throw const NetworkException();
      adapter.handler = (_) =>
          errorResponse(401, code: ApiErrorCodes.unauthorized);

      await expectLater(get('/users/me'), throwsA(isA<NetworkException>()));
      expect(await storage.read(), initial);
      expect(expiredEvents, 0);
    },
  );

  test(
    'an unexpected refresh failure fails the request with its 401',
    () async {
      exchange = () => throw StateError('keystore refused the tokens');
      adapter.handler = (_) =>
          errorResponse(401, code: ApiErrorCodes.unauthorized);

      await expectLater(
        get('/users/me'),
        throwsA(isA<UnauthorizedException>()),
      );
      expect(await storage.read(), initial);
    },
  );

  test('a 401 for a request of a previous session is not replayed', () async {
    // The request was sent with access-1; meanwhile the user signed out and
    // someone signed in (not a rotation of access-1).
    const otherSession = AuthTokens(accessToken: 'b-1', refreshToken: 'rb-1');
    adapter.handler = (options) async {
      await storage.write(otherSession);
      return errorResponse(401, code: ApiErrorCodes.unauthorized);
    };

    await expectLater(get('/users/me'), throwsA(isA<UnauthorizedException>()));
    expect(adapter.requests, hasLength(1));
    expect(exchanges, 0);
    expect(await storage.read(), otherSession);
  });
}
