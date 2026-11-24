import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:smart_market/core/auth/auth_dto.dart';

part 'session.freezed.dart';

/// Who is using the app. While the session is being restored at startup,
/// `sessionControllerProvider` is loading instead.
@freezed
sealed class Session with _$Session {
  const factory Session.authenticated(UserResponse user) = Authenticated;

  /// [expired] is true when the backend ended the session (refresh token
  /// rejected), so the login screen can say why.
  const factory Session.unauthenticated({@Default(false) bool expired}) =
      Unauthenticated;
}
