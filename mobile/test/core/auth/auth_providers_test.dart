import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/auth/account_api.dart';
import 'package:smart_market/core/auth/auth.dart';
import 'package:smart_market/core/auth/auth_api.dart';
import 'package:smart_market/core/auth/auth_providers.dart';
import 'package:smart_market/core/auth/auth_tokens.dart';
import 'package:smart_market/core/auth/token_storage.dart';
import 'package:smart_market/core/config/app_config.dart';
import 'package:smart_market/core/network/api_exception.dart';
import 'package:smart_market/core/network/dio_factory.dart';

import '../../support/fake_http.dart';
import '../../support/test_app.dart';

/// The production wiring (`useFakeApi: false`): the HTTP API classes, dio,
/// the auth interceptor and the token refresher, over a fake transport.
void main() {
  const stored = AuthTokens(accessToken: 'access-1', refreshToken: 'refresh-1');
  const user = {
    'id': 'user-1',
    'email': 'minhanh@example.com',
    'username': 'minhanh',
    'status': 'active',
    'emailVerified': true,
    'createdAt': '2026-01-01T00:00:00.000Z',
    'updatedAt': '2026-01-01T00:00:00.000Z',
  };
  Future<ResponseBody> tokens(String access, String refresh) => jsonResponse({
    'accessToken': access,
    'refreshToken': refresh,
    'tokenType': 'Bearer',
    'expiresIn': 900,
  });

  late InMemoryTokenStorage storage;
  late FakeHttpAdapter adapter;

  // The backend: `/users/me` accepts only [validAccessToken];
  // `/auth/refresh` answers with [refreshAnswer].
  late String validAccessToken;
  late Future<ResponseBody> Function() refreshAnswer;

  Future<ResponseBody> backend(RequestOptions options) {
    return switch (options.path) {
      '/auth/refresh' => refreshAnswer(),
      '/auth/login' => tokens('access-1', 'refresh-1'),
      '/users/me'
          when options.headers['Authorization'] == 'Bearer $validAccessToken' =>
        jsonResponse(user),
      _ => errorResponse(401, code: ApiErrorCodes.unauthorized),
    };
  }

  setUp(() {
    storage = InMemoryTokenStorage(stored);
    adapter = FakeHttpAdapter(backend);
    validAccessToken = stored.accessToken;
    refreshAnswer = () => tokens('access-2', 'refresh-2');
  });

  ProviderContainer container({bool useFakeApi = false}) {
    return ProviderContainer.test(
      retry: noRetry,
      overrides: [
        appConfigProvider.overrideWithValue(
          testConfig.copyWith(useFakeApi: useFakeApi),
        ),
        httpAdapterProvider.overrideWithValue(adapter),
        tokenStorageProvider.overrideWithValue(storage),
      ],
    );
  }

  Object? authorizationOf(RequestOptions request) =>
      request.headers['Authorization'];

  test('useFakeApi picks the fake APIs, otherwise the HTTP ones', () {
    final fake = container(useFakeApi: true);
    expect(fake.read(authApiProvider), isA<FakeAuthApi>());
    expect(fake.read(accountApiProvider), isA<FakeAccountApi>());

    final real = container();
    expect(real.read(authApiProvider), isA<HttpAuthApi>());
    expect(real.read(accountApiProvider), isA<HttpAccountApi>());
  });

  test('auth endpoints are sent without the access token', () async {
    await container()
        .read(authApiProvider)
        .login(const LoginRequest(email: 'a@b.vn', password: 'password123'));

    expect(adapter.requests.single.path, '/auth/login');
    expect(authorizationOf(adapter.requests.single), isNull);
  });

  test('other requests carry the stored access token', () async {
    final me = await container().read(accountApiProvider).getCurrentUser();

    expect(me.id, 'user-1');
    expect(authorizationOf(adapter.requests.single), 'Bearer access-1');
  });

  test('a 401 refreshes, stores the rotated pair and replays the '
      'request', () async {
    validAccessToken = 'access-2';

    final me = await container().read(accountApiProvider).getCurrentUser();

    expect(me.id, 'user-1');
    expect(adapter.requests.map((request) => request.path), [
      '/users/me',
      '/auth/refresh',
      '/users/me',
    ]);
    final refresh = adapter.requests[1];
    expect(authorizationOf(refresh), isNull);
    expect(refresh.data, {'refreshToken': 'refresh-1'});
    expect(authorizationOf(adapter.requests.last), 'Bearer access-2');
    final saved = await storage.read();
    expect(saved?.accessToken, 'access-2');
    expect(saved?.refreshToken, 'refresh-2');
  });

  test('a rejected refresh signs out with "session expired"', () async {
    final app = container();
    app.listen(sessionControllerProvider, (_, _) {});
    expect(
      await app.read(sessionControllerProvider.future),
      isA<Authenticated>(),
    );

    // The access token expired and the refresh token was revoked.
    validAccessToken = 'access-2';
    refreshAnswer = () =>
        errorResponse(401, code: ApiErrorCodes.invalidRefreshToken);

    await expectLater(
      app.read(accountApiProvider).getCurrentUser(),
      throwsA(isA<UnauthorizedException>()),
    );
    await Future<void>.delayed(Duration.zero);

    expect(await storage.read(), isNull);
    expect(
      app.read(sessionControllerProvider).value,
      const Session.unauthenticated(expired: true),
    );
  });
}
