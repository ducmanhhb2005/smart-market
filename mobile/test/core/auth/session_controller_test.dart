import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_market/core/auth/account_api.dart';
import 'package:smart_market/core/auth/auth_api.dart';
import 'package:smart_market/core/auth/auth_dto.dart';
import 'package:smart_market/core/auth/auth_events.dart';
import 'package:smart_market/core/auth/auth_providers.dart';
import 'package:smart_market/core/auth/auth_tokens.dart';
import 'package:smart_market/core/auth/fake_auth_backend.dart';
import 'package:smart_market/core/auth/session.dart';
import 'package:smart_market/core/auth/session_controller.dart';
import 'package:smart_market/core/auth/token_storage.dart';
import 'package:smart_market/core/network/api_exception.dart';

import '../../support/test_app.dart';

class _MockAccountApi extends Mock implements AccountApi {}

class _MockAuthApi extends Mock implements AuthApi {}

void main() {
  late FakeAuthBackend backend;
  late InMemoryTokenStorage storage;

  setUpAll(() {
    registerFallbackValue(const RegisterRequest(email: '', password: ''));
    registerFallbackValue(const LoginRequest(email: '', password: ''));
  });

  setUp(() {
    backend = FakeAuthBackend.seeded(latency: Duration.zero);
    storage = InMemoryTokenStorage();
  });

  ProviderContainer container({List<Object> extra = const []}) {
    return createContainer(
      overrides: [
        ...baseOverrides(authBackend: backend, tokenStorage: storage),
        for (final override in extra)
          if (override is AccountApi)
            accountApiProvider.overrideWithValue(override)
          else if (override is AuthApi)
            authApiProvider.overrideWithValue(override),
      ],
    );
  }

  const demo = LoginRequest(
    email: FakeAuthBackend.demoEmail,
    password: FakeAuthBackend.demoPassword,
  );

  test('starts signed out without stored tokens', () async {
    final session = await container().read(sessionControllerProvider.future);

    expect(session, const Session.unauthenticated());
  });

  test('login stores tokens and authenticates', () async {
    final c = container();
    await c.read(sessionControllerProvider.future);

    await c.read(sessionControllerProvider.notifier).login(demo);

    final session = c.read(sessionControllerProvider).value;
    expect(session, isA<Authenticated>());
    expect(await storage.read(), isNotNull);
    expect(c.read(currentUserIdProvider), 'user-1');
  });

  test('wrong password throws and stays signed out', () async {
    final c = container();
    await c.read(sessionControllerProvider.future);

    await expectLater(
      c
          .read(sessionControllerProvider.notifier)
          .login(demo.copyWith(password: 'wrong-password')),
      throwsA(
        isA<UnauthorizedException>().having(
          (e) => e.code,
          'code',
          ApiErrorCodes.invalidCredentials,
        ),
      ),
    );
    expect(c.read(sessionControllerProvider).value, isA<Unauthenticated>());
    expect(await storage.read(), isNull);
  });

  test('restores the session from stored tokens', () async {
    final tokens = await backend.login(demo.email, demo.password);
    await storage.write(
      AuthTokens(
        accessToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
      ),
    );

    final session = await container().read(sessionControllerProvider.future);

    expect(session, isA<Authenticated>());
  });

  test('stored tokens the backend rejects end as expired', () async {
    await storage.write(
      const AuthTokens(accessToken: 'stale', refreshToken: 'stale'),
    );

    final session = await container().read(sessionControllerProvider.future);

    expect(session, const Session.unauthenticated(expired: true));
    expect(await storage.read(), isNull);
  });

  test('restore fails (not signs out) when offline', () async {
    await storage.write(const AuthTokens(accessToken: 'a', refreshToken: 'r'));
    final api = _MockAccountApi();
    when(api.getCurrentUser).thenThrow(const NetworkException());
    final c = container(extra: [api]);

    await expectLater(
      c.read(sessionControllerProvider.future),
      throwsA(isA<NetworkException>()),
    );
    expect(await storage.read(), isNotNull);
  });

  test('logout signs out after revokeTimeout when the backend hangs '
      '(SEC-9)', () {
    fakeAsync((async) {
      final api = _MockAccountApi();
      when(api.getCurrentUser).thenAnswer(
        (_) async => backend.me((await storage.read())!.accessToken),
      );
      when(api.logout).thenAnswer((_) => Completer<void>().future);
      final c = container(extra: [api]);
      c.read(sessionControllerProvider.future).ignore();
      async.elapse(Duration.zero);
      c.read(sessionControllerProvider.notifier).login(demo).ignore();
      async.elapse(Duration.zero);
      expect(c.read(sessionControllerProvider).value, isA<Authenticated>());

      var signedOut = false;
      c.read(sessionControllerProvider.notifier).logout().then((_) {
        signedOut = true;
      }).ignore();
      async.elapse(
        SessionController.revokeTimeout - const Duration(milliseconds: 1),
      );
      expect(signedOut, isFalse);

      async.elapse(const Duration(milliseconds: 1));
      expect(signedOut, isTrue);
      expect(
        c.read(sessionControllerProvider).value,
        const Session.unauthenticated(),
      );
    });
  });

  // Any error, not only an ApiException: logout never leaves the user
  // signed in, and never throws.
  for (final failure in <Object>[
    const ServerException(),
    StateError('not an ApiException'),
  ]) {
    test('logout clears tokens even if the backend call fails '
        '(${failure.runtimeType})', () async {
      final api = _MockAccountApi();
      when(api.getCurrentUser).thenAnswer(
        (_) async => backend.me((await storage.read())!.accessToken),
      );
      when(api.logout).thenAnswer((_) async => throw failure);
      final c = container(extra: [api]);
      await c.read(sessionControllerProvider.future);
      await c.read(sessionControllerProvider.notifier).login(demo);

      await c.read(sessionControllerProvider.notifier).logout();

      expect(
        c.read(sessionControllerProvider).value,
        const Session.unauthenticated(),
      );
      expect(await storage.read(), isNull);
      expect(c.read(currentUserIdProvider), isNull);
    });
  }

  test('a session expired event signs out with expired: true', () async {
    final c = container();
    await c.read(sessionControllerProvider.future);
    await c.read(sessionControllerProvider.notifier).login(demo);

    c.read(authEventsProvider).emit(AuthEvent.sessionExpired);
    await Future<void>.delayed(Duration.zero);

    expect(
      c.read(sessionControllerProvider).value,
      const Session.unauthenticated(expired: true),
    );
  });

  test('register creates the account and signs in', () async {
    final c = container();
    await c.read(sessionControllerProvider.future);

    await c
        .read(sessionControllerProvider.notifier)
        .register(
          const RegisterRequest(
            email: 'new@family.vn',
            password: 'password123',
          ),
        );

    final session = c.read(sessionControllerProvider).value;
    expect(
      session,
      isA<Authenticated>().having(
        (s) => s.user.email,
        'email',
        'new@family.vn',
      ),
    );
  });

  test('a pending account (email not verified) stays signed out', () async {
    backend = FakeAuthBackend(latency: Duration.zero, registerAsPending: true);
    final c = container();
    await c.read(sessionControllerProvider.future);

    final account = await c
        .read(sessionControllerProvider.notifier)
        .register(
          const RegisterRequest(
            email: 'pending@family.vn',
            password: 'password123',
          ),
        );

    expect(account.status, 'pending');
    expect(c.read(sessionControllerProvider).value, isA<Unauthenticated>());
    expect(await storage.read(), isNull);
  });

  // The backend signs in only `active` accounts; calling login for any
  // other status would fail with "invalid credentials" after a successful
  // sign-up.
  for (final status in ['pending verification', 'inactive']) {
    test('a new "$status" account stays signed out, without a login '
        'attempt', () async {
      final auth = _MockAuthApi();
      when(() => auth.register(any())).thenAnswer(
        (_) async => RegisterResponse(
          id: 'user-9',
          email: 'new@family.vn',
          status: status,
          emailVerified: false,
          createdAt: DateTime.utc(2026),
        ),
      );
      final c = container(extra: [auth]);
      await c.read(sessionControllerProvider.future);

      final account = await c
          .read(sessionControllerProvider.notifier)
          .register(
            const RegisterRequest(
              email: 'new@family.vn',
              password: 'password123',
            ),
          );

      expect(account.status, status);
      verifyNever(() => auth.login(any()));
      expect(c.read(sessionControllerProvider).value, isA<Unauthenticated>());
    });
  }

  test('login undoes itself when the user can\'t be loaded', () async {
    final api = _MockAccountApi();
    when(api.getCurrentUser)
        .thenAnswer((_) async => throw const ServerException());
    final c = container(extra: [api]);
    await c.read(sessionControllerProvider.future);

    await expectLater(
      c.read(sessionControllerProvider.notifier).login(demo),
      throwsA(isA<ServerException>()),
    );

    // No half-signed-in state: no tokens, still signed out.
    expect(await storage.read(), isNull);
    expect(c.read(sessionControllerProvider).value, isA<Unauthenticated>());
  });

  test(
    'register reports a failed sign-in after creating the account',
    () async {
      final api = _MockAccountApi();
      when(api.getCurrentUser)
          .thenAnswer((_) async => throw const ServerException());
      final c = container(extra: [api]);
      await c.read(sessionControllerProvider.future);

      await expectLater(
        c
            .read(sessionControllerProvider.notifier)
            .register(
              const RegisterRequest(
                email: 'new@family.vn',
                password: 'password123',
              ),
            ),
        throwsA(isA<ServerException>()),
      );

      expect(await storage.read(), isNull);
      expect(c.read(sessionControllerProvider).value, isA<Unauthenticated>());
    },
  );
}
