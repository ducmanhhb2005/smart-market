import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:smart_market/core/auth/auth_tokens.dart';
import 'package:smart_market/core/logging/app_logger.dart';
import 'package:smart_market/core/storage/key_value_store.dart';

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
  /// [markers] records a sign-out whose keystore delete failed, so the
  /// tokens left behind are ignored (and deleted) on the next launch.
  SecureTokenStorage([this._storage = keychain, this._markers]);

  /// The keychain/keystore the tokens are written to. On iOS, items stay on
  /// this device: the default accessibility (`unlocked`) is copied into
  /// iCloud and iTunes backups and restored onto a new phone, and with it
  /// the session. Android backups are off (`allowBackup="false"`).
  ///
  /// Readable after the first unlock, so a refresh can run in the
  /// background. Changing this after release means migrating stored items.
  static const keychain = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  /// Both tokens in one JSON value, written in one keystore call: a pair
  /// split across two keys could end half-rotated if the app is killed in
  /// between, and the next refresh would then trip reuse detection.
  static const _tokensKey = 'auth.tokens';
  static const _signedOutKey = 'auth.signed_out_pending_delete';

  final FlutterSecureStorage _storage;
  final KeyValueStore? _markers;

  // `null` = not loaded yet; `(null,)` = loaded, signed out.
  (AuthTokens?,)? _cache;

  /// Bumped by [clear]. A read or write still in flight when the session is
  /// cleared must not put its tokens back in memory afterwards: the
  /// keystore runs calls in order, so it ends up empty, and memory must
  /// agree (a sign-out never comes undone).
  int _epoch = 0;

  @override
  Future<AuthTokens?> read() async {
    if (_cache case (final tokens,)) return tokens;
    final epoch = _epoch;

    if (_markers?.getString(_signedOutKey) != null) {
      // Signed out last time, but the keystore kept the tokens: never
      // restore them, and retry the delete.
      await clear();
      return null;
    }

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
    // Cleared while reading: signed out, whatever the keystore returned.
    if (epoch != _epoch) return null;
    _cache = (tokens,);
    return tokens;
  }

  /// Persists first and updates the in-memory copy only on success, so
  /// memory never holds tokens the keystore doesn't. Throws the
  /// [PlatformException] when the keystore refuses the write.
  ///
  /// A [clear] while the write runs wins: its delete is queued after the
  /// write, so the keystore ends up empty and memory stays signed out.
  @override
  Future<void> write(AuthTokens tokens) async {
    final epoch = _epoch;
    await _storage.write(
      key: _tokensKey,
      value: jsonEncode({
        'accessToken': tokens.accessToken,
        'refreshToken': tokens.refreshToken,
      }),
    );
    if (epoch != _epoch) return;
    _cache = (tokens,);
    await _markers?.remove(_signedOutKey);
  }

  @override
  Future<void> clear() async {
    _epoch++;
    _cache = (null,);
    try {
      await _storage.delete(key: _tokensKey);
      await _markers?.remove(_signedOutKey);
    } on PlatformException catch (error, stackTrace) {
      AppLogger.error(
        'Could not delete tokens; ignoring them until deleted.',
        error: error.code,
        stackTrace: stackTrace,
      );
      await _markers?.setString(_signedOutKey, 'true');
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
