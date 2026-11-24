import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_market/core/auth/account_api.dart';
import 'package:smart_market/core/auth/auth_dto.dart';
import 'package:smart_market/core/auth/auth_events.dart';
import 'package:smart_market/core/auth/auth_providers.dart';
import 'package:smart_market/core/auth/auth_tokens.dart';
import 'package:smart_market/core/auth/http_client_provider.dart';
import 'package:smart_market/core/auth/session.dart';
import 'package:smart_market/core/auth/user_display.dart';
import 'package:smart_market/core/config/app_config.dart';
import 'package:smart_market/core/logging/app_logger.dart';
import 'package:smart_market/core/network/network.dart';

final accountApiProvider = Provider<AccountApi>((ref) {
  if (ref.watch(appConfigProvider).useFakeApi) {
    return FakeAccountApi(
      ref.watch(fakeAuthBackendProvider),
      ref.watch(tokenStorageProvider),
    );
  }
  return HttpAccountApi(ref.watch(httpClientProvider));
});

/// The current [Session]. Loading while the stored session is being restored
/// at startup; the router shows the splash screen meanwhile.
final sessionControllerProvider =
    AsyncNotifierProvider<SessionController, Session>(SessionController.new);

/// The signed-in user's id, or null. User-scoped providers watch this so they
/// rebuild, and drop the previous user's data, when the user changes (STATE-14).
final currentUserIdProvider = Provider<String?>((ref) {
  return ref.watch(
    sessionControllerProvider.select(
      (session) => switch (session.value) {
        Authenticated(:final user) => user.id,
        _ => null,
      },
    ),
  );
});

/// Signs in, out and restores the session. The only writer of tokens besides
/// the token refresher.
class SessionController extends AsyncNotifier<Session> {
  @override
  Future<Session> build() async {
    final storage = ref.watch(tokenStorageProvider);
    final accountApi = ref.watch(accountApiProvider);
    final subscription = ref
        .watch(authEventsProvider)
        .stream
        .listen(_onAuthEvent);
    ref.onDispose(subscription.cancel);

    if (await storage.read() == null) return const Session.unauthenticated();

    try {
      return Session.authenticated(await accountApi.getCurrentUser());
    } on UnauthorizedException {
      await storage.clear();
      return const Session.unauthenticated(expired: true);
    }
  }

  /// Signs in. Throws the [ApiException] on failure (wrong password is
  /// `UnauthorizedException` with code `INVALID_CREDENTIALS`).
  Future<void> login(LoginRequest dto) async {
    final storage = ref.read(tokenStorageProvider);
    final response = await ref.read(authApiProvider).login(dto);
    await storage.write(
      AuthTokens(
        accessToken: response.accessToken,
        refreshToken: response.refreshToken,
      ),
    );

    final UserResponse user;
    try {
      user = await ref.read(accountApiProvider).getCurrentUser();
    } on Object {
      await storage.clear();
      rethrow;
    }
    if (ref.mounted) state = AsyncData(Session.authenticated(user));
  }

  /// Creates the account and signs in when the backend allows it.
  ///
  /// The backend creates accounts as `pending` and refuses to sign them in
  /// until the email is verified, so a pending account stays signed out;
  /// check [RegisterResponse.status] (see [canSignIn]).
  ///
  /// Throws only when the account wasn't created. Once it exists, a failed
  /// sign-in (offline, timeout) is not a failed sign-up: the account is
  /// returned and the session stays signed out, so the user signs in
  /// instead of registering again into "already in use".
  Future<RegisterResponse> register(RegisterRequest dto) async {
    final account = await ref.read(authApiProvider).register(dto);
    if (canSignIn(account.status)) {
      try {
        await login(LoginRequest(email: dto.email, password: dto.password));
      } on Object catch (error) {
        AppLogger.debug('Sign-in after sign-up failed: ${error.runtimeType}');
      }
    }
    return account;
  }

  /// How long logout waits for the backend to revoke the session before
  /// signing out locally anyway (SEC-9).
  static const revokeTimeout = Duration(seconds: 5);

  /// Signs out. Never throws: local tokens are cleared whatever happens to
  /// the backend call, after at most [revokeTimeout], so the user is never
  /// stuck signed in on a slow network.
  Future<void> logout() async {
    final storage = ref.read(tokenStorageProvider);
    try {
      await ref.read(accountApiProvider).logout().timeout(revokeTimeout);
    } on Object catch (error) {
      AppLogger.debug('Logout request failed: ${error.runtimeType}');
    }
    await storage.clear();
    if (ref.mounted) state = const AsyncData(Session.unauthenticated());
  }

  void _onAuthEvent(AuthEvent event) {
    switch (event) {
      case AuthEvent.sessionExpired:
        state = const AsyncData(Session.unauthenticated(expired: true));
    }
  }
}
