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

  /// Access token → the access token it was rotated to, most recent last.
  /// Requests still in flight may hold any of the recent ones.
  final Map<String, String> _rotations = {};
  static const _maxRotations = 32;

  void _remember({required String from, required String to}) {
    _rotations[from] = to;
    if (_rotations.length > _maxRotations) {
      _rotations.remove(_rotations.keys.first);
    }
  }

  /// Whether [latest] was reached from [sent] through rotations made here.
  bool _rotatedFrom(String sent, String latest) {
    var token = sent;
    for (var hops = 0; hops < _rotations.length; hops++) {
      final next = _rotations[token];
      if (next == null) return false;
      if (next == latest) return true;
      token = next;
    }
    return false;
  }

  /// Returns the tokens [staleAccessToken] was rotated to, or null when its
  /// session is over: signed out, replaced by another sign-in, or the backend
  /// rejected the refresh token.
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
    if (current.accessToken != staleAccessToken) {
      // Replay only with tokens this session rotated to from the one the
      // request sent. Tokens of another session (signed out, then in again,
      // maybe as someone else) must never carry the old session's request.
      return _rotatedFrom(staleAccessToken, current.accessToken)
          ? current
          : null;
    }

    try {
      final tokens = await _exchange(current.refreshToken);
      // Signed out (or in again) while the exchange was in flight: drop the
      // result, so a late refresh neither undoes a logout nor replays the
      // request with another session's tokens.
      final latest = await _storage.read();
      if (latest?.refreshToken != current.refreshToken) return null;
      await _storage.write(tokens);
      _remember(from: current.accessToken, to: tokens.accessToken);
      return tokens;
    } on ApiException catch (error) {
      if (error.isRetryable || error is CancelledException) rethrow;
      // 401 (invalid or reused refresh token) or any other rejection. Only
      // the session that was refreshed is over: after a logout (which
      // revokes it) or a new sign-in, leave storage and the session alone.
      final latest = await _storage.read();
      if (latest?.refreshToken != current.refreshToken) return null;
      await _storage.clear();
      _onSessionExpired();
      return null;
    }
  }
}
