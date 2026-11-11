import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_market/core/auth/auth.dart';
import 'package:smart_market/core/config/app_config.dart';
import 'package:smart_market/core/network/network.dart';
import 'package:smart_market/features/profile/dto.dart';

/// `/users/:id/profile` (HTTP-2).
abstract interface class ProfileApi {
  Future<UserProfileResponse> getByUserId(
    String userId, {
    CancelToken? cancelToken,
  });

  Future<UserProfileResponse> update(
    String userId,
    UpdateUserProfileRequest dto,
  );
}

class HttpProfileApi implements ProfileApi {
  HttpProfileApi(this._http);

  final HttpClient _http;

  @override
  Future<UserProfileResponse> getByUserId(
    String userId, {
    CancelToken? cancelToken,
  }) {
    return _http.get(
      '/users/$userId/profile',
      cancelToken: cancelToken,
      decode: jsonObject(UserProfileResponse.fromJson),
    );
  }

  @override
  Future<UserProfileResponse> update(
    String userId,
    UpdateUserProfileRequest dto,
  ) {
    return _http.patch(
      '/users/$userId/profile',
      body: dto.toJson(),
      decode: jsonObject(UserProfileResponse.fromJson),
    );
  }
}

/// In-memory [ProfileApi] (HTTP-11), following the agreed contract: a user
/// without a profile row gets `404 USER_PROFILE_NOT_FOUND` on read and on
/// update (there is no endpoint to create one yet).
///
/// The live backend doesn't match it yet: it answers a missing profile with
/// `500 INTERNAL_SERVER_ERROR` and never creates profile rows, so against it
/// the profile screens show an error (see README, "Backend gaps").
class FakeProfileApi implements ProfileApi {
  FakeProfileApi({
    this._latency = const Duration(milliseconds: 300),
    Map<String, UserProfileResponse>? profiles,
  }) : _profiles = {...?profiles};

  /// With a profile for the demo account of `FakeAuthBackend.seeded`.
  factory FakeProfileApi.seeded({
    Duration latency = const Duration(milliseconds: 300),
  }) {
    final now = DateTime.now().toUtc();
    return FakeProfileApi(
      latency: latency,
      profiles: {
        _demoUserId: UserProfileResponse(
          userId: _demoUserId,
          firstName: 'Minh Anh',
          lastName: 'Nguyễn',
          dateOfBirth: '1995-03-08',
          createdAt: now,
          updatedAt: now,
        ),
      },
    );
  }

  static const _demoUserId = 'user-1';

  final Duration _latency;
  final Map<String, UserProfileResponse> _profiles;

  @override
  Future<UserProfileResponse> getByUserId(
    String userId, {
    CancelToken? cancelToken,
  }) async {
    await Future<void>.delayed(_latency);
    return _profiles[userId] ?? (throw _notFound);
  }

  @override
  Future<UserProfileResponse> update(
    String userId,
    UpdateUserProfileRequest dto,
  ) async {
    await Future<void>.delayed(_latency);
    final current = _profiles[userId] ?? (throw _notFound);
    return _profiles[userId] = current.copyWith(
      firstName: dto.firstName,
      lastName: dto.lastName,
      displayName: dto.displayName,
      phone: dto.phone,
      dateOfBirth: dto.dateOfBirth,
      updatedAt: DateTime.now().toUtc(),
    );
  }

  static const _notFound = NotFoundException(
    code: ApiErrorCodes.userProfileNotFound,
    message: 'User profile not found',
  );
}

final profileApiProvider = Provider<ProfileApi>((ref) {
  if (ref.watch(appConfigProvider).useFakeApi) return FakeProfileApi.seeded();
  return HttpProfileApi(ref.watch(httpClientProvider));
});
