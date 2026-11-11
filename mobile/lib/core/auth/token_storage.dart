import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:smart_market/core/auth/auth_tokens.dart';
import 'package:smart_market/core/logging/app_logger.dart';

/// Where the session's tokens live. The only place tokens are persisted (SEC-1).
abstract interface class TokenStorage {
  /// The stored tokens, or null when signed out.
  Future<AuthTokens?> read();

  Future<void> write(AuthTokens tokens);

  Future<void> clear();
}

/// [TokenStorage] backed by the platform keystore/keychain.
///
/// Keeps a copy in memory so the auth interceptor doesn't hit the keystore on
/// every request.
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage([this._storage = const FlutterSecureStorage()]);

  static const _accessTokenKey = 'auth.access_token';
  static const _refreshTokenKey = 'auth.refresh_token';

  final FlutterSecureStorage _storage;

  // `null` = not loaded yet; `(null,)` = loaded, signed out.
  (AuthTokens?,)? _cache;

  @override
  Future<AuthTokens?> read() async {
    if (_cache case (final tokens,)) return tokens;

    AuthTokens? tokens;
    try {
      final accessToken = await _storage.read(key: _accessTokenKey);
      final refreshToken = await _storage.read(key: _refreshTokenKey);
      if (accessToken != null && refreshToken != null) {
        tokens = AuthTokens(
          accessToken: accessToken,
          refreshToken: refreshToken,
        );
      }
    } on PlatformException catch (error, stackTrace) {
      // A keystore that can't be decrypted (restored backup, changed lock
      // screen) means signing in again, not crashing.
      AppLogger.error(
        'Could not read tokens; signing out.',
        error: error.code,
        stackTrace: stackTrace,
      );
      await clear();
    }
    _cache = (tokens,);
    return tokens;
  }

  @override
  Future<void> write(AuthTokens tokens) async {
    _cache = (tokens,);
    await _storage.write(key: _accessTokenKey, value: tokens.accessToken);
    await _storage.write(key: _refreshTokenKey, value: tokens.refreshToken);
  }

  @override
  Future<void> clear() async {
    _cache = (null,);
    try {
      await _storage.delete(key: _accessTokenKey);
      await _storage.delete(key: _refreshTokenKey);
    } on PlatformException catch (error, stackTrace) {
      AppLogger.error(
        'Could not delete tokens.',
        error: error.code,
        stackTrace: stackTrace,
      );
    }
  }
}

/// [TokenStorage] kept in memory only. For tests and the fake API mode.
class InMemoryTokenStorage implements TokenStorage {
  InMemoryTokenStorage([this._tokens]);

  AuthTokens? _tokens;

  @override
  Future<AuthTokens?> read() async => _tokens;

  @override
  Future<void> write(AuthTokens tokens) async => _tokens = tokens;

  @override
  Future<void> clear() async => _tokens = null;
}
