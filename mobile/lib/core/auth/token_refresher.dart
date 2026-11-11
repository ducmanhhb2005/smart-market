import 'package:smart_market/core/auth/auth_tokens.dart';
import 'package:smart_market/core/auth/token_storage.dart';
import 'package:smart_market/core/network/api_exception.dart';

/// Exchanges the refresh token for a new token pair, one exchange at a time.
///
/// The backend rotates refresh tokens and revokes the session when a rotated
/// token is reused, so two concurrent refreshes with the same token would sign
/// the user out. Calls are therefore serialized: when a caller's access token
/// was already replaced by an earlier call, it gets the new tokens without a
/// second exchange (SEC-3).
class TokenRefresher {
  TokenRefresher({
    required this._storage,
    required this._exchange,
    required this._onSessionExpired,
  });

  final TokenStorage _storage;
  final Future<AuthTokens> Function(String refreshToken) _exchange;
  final void Function() _onSessionExpired;

  Future<void> _queue = Future<void>.value();

  /// Returns tokens newer than [staleAccessToken], or null when the session is
  /// over (signed out, or the backend rejected the refresh token).
  ///
  /// Throws the [ApiException] of a transient failure (offline, timeout, 5xx):
  /// the session is kept and the caller's request fails with that error.
  Future<AuthTokens?> refresh({required String staleAccessToken}) {
    final result = _queue.then((_) => _refreshIfStale(staleAccessToken));
    _queue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<AuthTokens?> _refreshIfStale(String staleAccessToken) async {
    final current = await _storage.read();
    if (current == null) return null;
    if (current.accessToken != staleAccessToken) return current;

    try {
      final tokens = await _exchange(current.refreshToken);
      // Signed out (or in again) while the exchange was in flight: keep what
      // is stored now, so a logout isn't undone by a late refresh.
      final latest = await _storage.read();
      if (latest?.refreshToken != current.refreshToken) return latest;
      await _storage.write(tokens);
      return tokens;
    } on ApiException catch (error) {
      if (error.isRetryable || error is CancelledException) rethrow;
      // 401 (invalid or reused refresh token) or any other rejection.
      await _storage.clear();
      _onSessionExpired();
      return null;
    }
  }
}
