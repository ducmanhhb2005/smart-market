import 'dart:async';

/// Something happened to the session outside the session controller.
enum AuthEvent {
  /// The refresh token was rejected: the user must sign in again.
  sessionExpired,
}

/// Lets the HTTP layer tell the session controller about [AuthEvent]s without
/// a provider cycle (session → API → HTTP client → session).
class AuthEvents {
  final _controller = StreamController<AuthEvent>.broadcast();

  Stream<AuthEvent> get stream => _controller.stream;

  void emit(AuthEvent event) {
    if (!_controller.isClosed) _controller.add(event);
  }

  Future<void> dispose() => _controller.close();
}
