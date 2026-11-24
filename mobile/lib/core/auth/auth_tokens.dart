import 'package:flutter/foundation.dart';

/// The token pair of a session.
///
/// Not a `freezed` class on purpose: [toString] must never print the tokens
/// (SEC-2), whoever logs this object.
@immutable
class AuthTokens {
  const AuthTokens({required this.accessToken, required this.refreshToken});

  final String accessToken;

  /// Rotated by the backend on every refresh; always store the latest one.
  final String refreshToken;

  @override
  bool operator ==(Object other) =>
      other is AuthTokens &&
      other.accessToken == accessToken &&
      other.refreshToken == refreshToken;

  @override
  int get hashCode => Object.hash(accessToken, refreshToken);

  @override
  String toString() => 'AuthTokens(<redacted>)';
}
