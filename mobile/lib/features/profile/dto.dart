import 'package:freezed_annotation/freezed_annotation.dart';

part 'dto.freezed.dart';
part 'dto.g.dart';

// DTOs for `api/src/modules/user/presentation/http/dtos/user-profile-*.ts`.

/// Response of `GET /users/:id/profile` and `PATCH /users/:id/profile`.
@freezed
abstract class UserProfileResponse with _$UserProfileResponse {
  const factory UserProfileResponse({
    required String userId,
    String? firstName,
    String? lastName,
    String? displayName,
    String? avatarUrl,
    String? phone,
    String? timezone,
    String? locale,

    /// `YYYY-MM-DD`.
    String? dateOfBirth,
    String? gender,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _UserProfileResponse;

  factory UserProfileResponse.fromJson(Map<String, dynamic> json) =>
      _$UserProfileResponseFromJson(json);
}

/// `PATCH /users/:id/profile` body: the fields the edit form owns.
///
/// Sent with nulls (`includeIfNull: true`): a field the user cleared is
/// cleared on the backend too (HTTP-8 exception).
@freezed
abstract class UpdateUserProfileRequest with _$UpdateUserProfileRequest {
  @JsonSerializable(includeIfNull: true)
  const factory UpdateUserProfileRequest({
    String? firstName,
    String? lastName,
    String? displayName,
    String? phone,

    /// `YYYY-MM-DD`.
    String? dateOfBirth,
    String? gender,
  }) = _UpdateUserProfileRequest;

  factory UpdateUserProfileRequest.fromJson(Map<String, dynamic> json) =>
      _$UpdateUserProfileRequestFromJson(json);
}
