import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

/// In-memory [ProfileApi] (HTTP-11). Every user starts with an empty profile
/// (the real backend currently returns an error until a profile row exists).
class FakeProfileApi implements ProfileApi {
  FakeProfileApi({this._latency = const Duration(milliseconds: 300)});

  final Duration _latency;
  final Map<String, UserProfileResponse> _profiles = {};

  @override
  Future<UserProfileResponse> getByUserId(
    String userId, {
    CancelToken? cancelToken,
  }) async {
    await Future<void>.delayed(_latency);
    return _profiles[userId] ??= _empty(userId);
  }

  @override
  Future<UserProfileResponse> update(
    String userId,
    UpdateUserProfileRequest dto,
  ) async {
    await Future<void>.delayed(_latency);
    final current = _profiles[userId] ?? _empty(userId);
    return _profiles[userId] = current.copyWith(
      firstName: dto.firstName,
      lastName: dto.lastName,
      displayName: dto.displayName,
      phone: dto.phone,
      dateOfBirth: dto.dateOfBirth,
      updatedAt: DateTime.now().toUtc(),
    );
  }

  UserProfileResponse _empty(String userId) {
    final now = DateTime.now().toUtc();
    return UserProfileResponse(userId: userId, createdAt: now, updatedAt: now);
  }
}

final profileApiProvider = Provider<ProfileApi>((ref) {
  if (ref.watch(appConfigProvider).useFakeApi) return FakeProfileApi();
  return HttpProfileApi(ref.watch(httpClientProvider));
});
