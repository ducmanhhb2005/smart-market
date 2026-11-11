import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/auth/fake_auth_backend.dart';
import 'package:smart_market/core/network/api_exception.dart';

/// The fake mirrors the backend contract (HTTP-11): these pin it down.
void main() {
  late FakeAuthBackend backend;

  setUp(() => backend = FakeAuthBackend.seeded(latency: Duration.zero));

  Matcher unauthorized(String code) =>
      throwsA(isA<UnauthorizedException>().having((e) => e.code, 'code', code));

  const conflict = TypeMatcher<ConflictException>();

  group('login', () {
    test('the demo account signs in', () async {
      final tokens = await backend.login(
        FakeAuthBackend.demoEmail.toUpperCase(),
        FakeAuthBackend.demoPassword,
      );

      expect(
        (await backend.me(tokens.accessToken)).email,
        FakeAuthBackend.demoEmail,
      );
    });

    test('a wrong password or unknown email is INVALID_CREDENTIALS', () async {
      await expectLater(
        backend.login(FakeAuthBackend.demoEmail, 'wrong-password'),
        unauthorized(ApiErrorCodes.invalidCredentials),
      );
      await expectLater(
        backend.login('nobody@family.vn', 'password123'),
        unauthorized(ApiErrorCodes.invalidCredentials),
      );
    });

    test('a pending account cannot sign in', () async {
      final pending = FakeAuthBackend(
        latency: Duration.zero,
        registerAsPending: true,
      );
      final account = await pending.register('new@family.vn', 'pw123456', null);

      expect(account.status, 'pending');
      await expectLater(
        pending.login('new@family.vn', 'pw123456'),
        unauthorized(ApiErrorCodes.invalidCredentials),
      );
    });
  });

  group('register', () {
    test('creates an active account by default', () async {
      final account = await backend.register('New@Family.vn', 'pw123456', 'bo');

      expect(account.email, 'new@family.vn');
      expect(account.status, 'active');
      await backend.login('new@family.vn', 'pw123456');
    });

    test('a registered email or a taken username is CONFLICT', () async {
      await expectLater(
        backend.register(FakeAuthBackend.demoEmail, 'pw123456', null),
        throwsA(conflict),
      );
      await expectLater(
        backend.register('other@family.vn', 'pw123456', ' minhanh '),
        throwsA(conflict),
      );
    });
  });

  group('refresh', () {
    test('rotates both tokens', () async {
      final first = await backend.login(
        FakeAuthBackend.demoEmail,
        FakeAuthBackend.demoPassword,
      );

      final second = await backend.refresh(first.refreshToken);

      expect(second.refreshToken, isNot(first.refreshToken));
      expect((await backend.me(second.accessToken)).id, 'user-1');
    });

    test('reusing a rotated token revokes the session', () async {
      final first = await backend.login(
        FakeAuthBackend.demoEmail,
        FakeAuthBackend.demoPassword,
      );
      final second = await backend.refresh(first.refreshToken);

      await expectLater(
        backend.refresh(first.refreshToken),
        unauthorized(ApiErrorCodes.tokenReuseDetected),
      );
      await expectLater(
        backend.me(second.accessToken),
        unauthorized(ApiErrorCodes.unauthorized),
      );
      await expectLater(
        backend.refresh(second.refreshToken),
        unauthorized(ApiErrorCodes.invalidRefreshToken),
      );
    });

    test('an unknown token is INVALID_REFRESH_TOKEN', () async {
      await expectLater(
        backend.refresh('made-up'),
        unauthorized(ApiErrorCodes.invalidRefreshToken),
      );
    });
  });

  test('expired access tokens are rejected; refresh still works', () async {
    final tokens = await backend.login(
      FakeAuthBackend.demoEmail,
      FakeAuthBackend.demoPassword,
    );

    backend.expireAccessTokens();

    await expectLater(
      backend.me(tokens.accessToken),
      unauthorized(ApiErrorCodes.unauthorized),
    );
    final renewed = await backend.refresh(tokens.refreshToken);
    expect((await backend.me(renewed.accessToken)).id, 'user-1');
  });

  test('logout ends the session', () async {
    final tokens = await backend.login(
      FakeAuthBackend.demoEmail,
      FakeAuthBackend.demoPassword,
    );

    backend.logout(tokens.accessToken);

    await expectLater(
      backend.me(tokens.accessToken),
      unauthorized(ApiErrorCodes.unauthorized),
    );
    await expectLater(
      backend.refresh(tokens.refreshToken),
      unauthorized(ApiErrorCodes.invalidRefreshToken),
    );
  });
}
