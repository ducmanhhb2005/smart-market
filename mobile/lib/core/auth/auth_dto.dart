import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth_dto.freezed.dart';
part 'auth_dto.g.dart';

// DTOs for `api/src/modules/auth/presentation/dto` and
// `api/src/modules/user/presentation/http/dtos/user-response.dto.ts`.
// Classes holding secrets disable the generated toString (SEC-2).

/// `POST /auth/login` body.
@Freezed(toStringOverride: false)
abstract class LoginRequest with _$LoginRequest {
  const factory LoginRequest({
    required String email,
    required String password,
  }) = _LoginRequest;

  factory LoginRequest.fromJson(Map<String, dynamic> json) =>
      _$LoginRequestFromJson(json);
}

/// `POST /auth/register` body. The backend accepts only these fields (HTTP-8).
@Freezed(toStringOverride: false)
abstract class RegisterRequest with _$RegisterRequest {
  const factory RegisterRequest({
    required String email,
    required String password,
    String? username,
    String? displayName,
  }) = _RegisterRequest;

  factory RegisterRequest.fromJson(Map<String, dynamic> json) =>
      _$RegisterRequestFromJson(json);
}

/// `POST /auth/refresh` body.
@Freezed(toStringOverride: false)
abstract class RefreshRequest with _$RefreshRequest {
  const factory RefreshRequest({required String refreshToken}) =
      _RefreshRequest;

  factory RefreshRequest.fromJson(Map<String, dynamic> json) =>
      _$RefreshRequestFromJson(json);
}

/// Response of `POST /auth/login` and `POST /auth/refresh`.
@Freezed(toStringOverride: false)
abstract class AuthTokenResponse with _$AuthTokenResponse {
  const factory AuthTokenResponse({
    required String accessToken,
    required String refreshToken,
    required String tokenType,

    /// Access token lifetime in seconds.
    required int expiresIn,
  }) = _AuthTokenResponse;

  factory AuthTokenResponse.fromJson(Map<String, dynamic> json) =>
      _$AuthTokenResponseFromJson(json);
}

/// Response of `POST /auth/register`.
@freezed
abstract class RegisterResponse with _$RegisterResponse {
  const factory RegisterResponse({
    required String id,
    required String email,
    String? username,
    required String status,
    required bool emailVerified,
    required DateTime createdAt,
  }) = _RegisterResponse;

  factory RegisterResponse.fromJson(Map<String, dynamic> json) =>
      _$RegisterResponseFromJson(json);
}

/// Response of `GET /users/me`.
@freezed
abstract class UserResponse with _$UserResponse {
  const factory UserResponse({
    required String id,
    required String email,
    String? username,

    /// `active`, `inactive`, `suspended` or `pending`.
    required String status,
    required bool emailVerified,
    DateTime? emailVerifiedAt,
    DateTime? lastLoginAt,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _UserResponse;

  factory UserResponse.fromJson(Map<String, dynamic> json) =>
      _$UserResponseFromJson(json);
}
