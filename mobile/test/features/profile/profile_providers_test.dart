import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/auth/auth_dto.dart';
import 'package:smart_market/core/auth/fake_auth_backend.dart';
import 'package:smart_market/core/auth/session_controller.dart';
import 'package:smart_market/core/network/api_exception.dart';
import 'package:smart_market/core/state/mutation.dart';
import 'package:smart_market/features/profile/dto.dart';
import 'package:smart_market/features/profile/profile_api.dart';
import 'package:smart_market/features/profile/profile_providers.dart';

import '../../support/test_app.dart';

class _MissingProfileApi implements ProfileApi {
  @override
  Future<UserProfileResponse> getByUserId(
    String userId, {
    CancelToken? cancelToken,
  }) => throw const NotFoundException(code: ApiErrorCodes.userProfileNotFound);

  @override
  Future<UserProfileResponse> update(
    String userId,
    UpdateUserProfileRequest dto,
  ) => throw UnimplementedError();
}

void main() {
  Future<ProviderContainer> signedIn({ProfileApi? api}) async {
    final container = createContainer(
      overrides: [
        ...baseOverrides(),
        profileApiProvider.overrideWithValue(
          api ?? FakeProfileApi(latency: Duration.zero),
        ),
      ],
    );
    await container.read(sessionControllerProvider.future);
    await container
        .read(sessionControllerProvider.notifier)
        .login(
          const LoginRequest(
            email: FakeAuthBackend.demoEmail,
            password: FakeAuthBackend.demoPassword,
          ),
        );
    return container;
  }

  test('loads the signed-in user profile', () async {
    final container = await signedIn();
    container.listen(myProfileProvider, (_, _) {});

    final profile = await container.read(myProfileProvider.future);

    expect(profile?.userId, 'user-1');
  });

  test('a missing profile is null, not an error', () async {
    final container = await signedIn(api: _MissingProfileApi());
    container.listen(myProfileProvider, (_, _) {});

    expect(await container.read(myProfileProvider.future), isNull);
  });

  test('saving refreshes the profile', () async {
    final container = await signedIn();
    container
      ..listen(myProfileProvider, (_, _) {})
      ..listen(updateMyProfileMutation, (_, _) {});
    await container.read(myProfileProvider.future);

    final result = await container
        .read(updateMyProfileMutation.notifier)
        .run(const UpdateUserProfileRequest(displayName: 'Mẹ'));

    expect(result, isA<MutationSuccess<UserProfileResponse>>());
    final profile = await container.read(myProfileProvider.future);
    expect(profile?.displayName, 'Mẹ');
  });

  test('signing out drops the profile (STATE-14)', () async {
    final container = await signedIn();
    container.listen(myProfileProvider, (_, _) {});
    await container.read(myProfileProvider.future);

    await container.read(sessionControllerProvider.notifier).logout();

    expect(await container.read(myProfileProvider.future), isNull);
  });
}
