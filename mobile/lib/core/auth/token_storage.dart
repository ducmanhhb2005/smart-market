import 'dart:convert';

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

  /// Both tokens in one JSON value, written in one keystore call: a pair
  /// split across two keys could end half-rotated if the app is killed in
  /// between, and the next refresh would then trip reuse detection.
  static const _tokensKey = 'auth.tokens';

  final FlutterSecureStorage _storage;

  // `null` = not loaded yet; `(null,)` = loaded, signed out.
  (AuthTokens?,)? _cache;

  @override
  Future<AuthTokens?> read() async {
    if (_cache case (final tokens,)) return tokens;

    AuthTokens? tokens;
    try {
      final stored = await _storage.read(key: _tokensKey);
      if (stored != null) {
        tokens = _decode(stored);
        // Unreadable value: treat as signed out and drop it.
        if (tokens == null) await clear();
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
    await _storage.write(
      key: _tokensKey,
      value: jsonEncode({
        'accessToken': tokens.accessToken,
        'refreshToken': tokens.refreshToken,
      }),
    );
  }

  @override
  Future<void> clear() async {
    _cache = (null,);
    try {
      await _storage.delete(key: _tokensKey);
    } on PlatformException catch (error, stackTrace) {
      AppLogger.error(
        'Could not delete tokens.',
        error: error.code,
        stackTrace: stackTrace,
      );
    }
  }
}

AuthTokens? _decode(String stored) {
  try {
    if (jsonDecode(stored) case {
      'accessToken': final String accessToken,
      'refreshToken': final String refreshToken,
    }) {
      return AuthTokens(accessToken: accessToken, refreshToken: refreshToken);
    }
  } on FormatException {
    // Falls through: not JSON.
  }
  return null;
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
