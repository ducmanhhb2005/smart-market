import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/app/router/session_redirect.dart';
import 'package:smart_market/core/auth/auth_dto.dart';
import 'package:smart_market/core/auth/session.dart';

import '../../support/test_app.dart';

void main() {
  final user = UserResponse(
    id: 'user-1',
    email: 'minhanh@email.com',
    status: 'active',
    emailVerified: true,
    createdAt: DateTime.utc(2026),
    updatedAt: DateTime.utc(2026),
  );
  const loading = AsyncLoading<Session>();
  final failed = AsyncError<Session>(Exception('offline'), StackTrace.empty);
  const signedOut = AsyncData<Session>(Session.unauthenticated());
  final signedIn = AsyncData<Session>(Session.authenticated(user));

  test('restoring: everything goes to the splash', () {
    expect(sessionRedirect(loading, AppRoutes.home), AppRoutes.splash);
    expect(sessionRedirect(loading, AppRoutes.login), AppRoutes.splash);
    expect(sessionRedirect(loading, AppRoutes.splash), isNull);
    expect(sessionRedirect(failed, AppRoutes.fridge), AppRoutes.splash);
  });

  test('signed out: only public routes', () {
    expect(sessionRedirect(signedOut, AppRoutes.login), isNull);
    expect(sessionRedirect(signedOut, AppRoutes.register), isNull);
    expect(sessionRedirect(signedOut, AppRoutes.home), AppRoutes.login);
    expect(sessionRedirect(signedOut, AppRoutes.accountEdit), AppRoutes.login);
    expect(sessionRedirect(signedOut, AppRoutes.splash), AppRoutes.login);
  });

  test('signed in: never the splash or auth screens', () {
    expect(sessionRedirect(signedIn, AppRoutes.login), AppRoutes.home);
    expect(sessionRedirect(signedIn, AppRoutes.register), AppRoutes.home);
    expect(sessionRedirect(signedIn, AppRoutes.splash), AppRoutes.home);
    expect(sessionRedirect(signedIn, AppRoutes.fridge), isNull);
    expect(sessionRedirect(signedIn, AppRoutes.accountEdit), isNull);
  });

  test('refreshing keeps the current session (no splash flash)', () async {
    final refreshing = await refreshingWith<Session>(signedIn.value);
    expect(refreshing.isLoading, isTrue);

    expect(sessionRedirect(refreshing, AppRoutes.fridge), isNull);
  });
}
