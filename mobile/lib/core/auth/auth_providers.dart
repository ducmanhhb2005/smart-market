import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_market/core/auth/auth_api.dart';
import 'package:smart_market/core/auth/auth_dto.dart';
import 'package:smart_market/core/auth/auth_events.dart';
import 'package:smart_market/core/auth/auth_tokens.dart';
import 'package:smart_market/core/auth/fake_auth_backend.dart';
import 'package:smart_market/core/auth/token_refresher.dart';
import 'package:smart_market/core/auth/token_storage.dart';
import 'package:smart_market/core/config/app_config.dart';
// Not exported by the network barrel: only the auth wiring builds dio
// instances; features get an HttpClient (HTTP-1, FS-4).
import 'package:smart_market/core/network/dio_factory.dart';
import 'package:smart_market/core/network/network.dart';

/// Persisted tokens. Overridden with [InMemoryTokenStorage] in tests.
final tokenStorageProvider = Provider<TokenStorage>(
  (ref) => SecureTokenStorage(),
);

/// Session events raised by the HTTP layer.
final authEventsProvider = Provider<AuthEvents>((ref) {
  final events = AuthEvents();
  ref.onDispose(events.dispose);
  return events;
});

/// [HttpClient] without the auth interceptor, for the unauthenticated auth
/// endpoints. Feature code uses `httpClientProvider` instead.
final publicHttpClientProvider = Provider<HttpClient>((ref) {
  final dio = createDio(
    ref.watch(appConfigProvider),
    adapter: ref.watch(httpAdapterProvider),
  );
  ref.onDispose(dio.close);
  return HttpClient(dio);
});

/// The in-memory backend behind the fake auth APIs.
final fakeAuthBackendProvider = Provider<FakeAuthBackend>(
  (ref) => FakeAuthBackend.seeded(),
);

final authApiProvider = Provider<AuthApi>((ref) {
  if (ref.watch(appConfigProvider).useFakeApi) {
    return FakeAuthApi(ref.watch(fakeAuthBackendProvider));
  }
  return HttpAuthApi(ref.watch(publicHttpClientProvider));
});

/// Serialized token refresh, shared by every authenticated request.
final tokenRefresherProvider = Provider<TokenRefresher>((ref) {
  final authApi = ref.watch(authApiProvider);
  final events = ref.watch(authEventsProvider);
  return TokenRefresher(
    storage: ref.watch(tokenStorageProvider),
    exchange: (refreshToken) async {
      final response = await authApi.refresh(
        RefreshRequest(refreshToken: refreshToken),
      );
      return AuthTokens(
        accessToken: response.accessToken,
        refreshToken: response.refreshToken,
      );
    },
    onSessionExpired: () => events.emit(AuthEvent.sessionExpired),
  );
});
