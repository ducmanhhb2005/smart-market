import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/auth/auth_dto.dart';
import 'package:smart_market/core/auth/fake_auth_backend.dart';
import 'package:smart_market/core/auth/session_controller.dart';
import 'package:smart_market/core/network/network.dart';
import 'package:smart_market/core/state/mutation.dart';
import 'package:smart_market/features/profile/dto.dart';
import 'package:smart_market/features/profile/profile_api.dart';
import 'package:smart_market/features/profile/profile_providers.dart';

import '../../support/test_app.dart';

void main() {
  Future<ProviderContainer> signedIn({ProfileApi? api}) async {
    final container = createContainer(
      overrides: [
        ...baseOverrides(),
        profileApiProvider.overrideWithValue(
          api ?? FakeProfileApi.seeded(latency: Duration.zero),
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
    final container = await signedIn(
      api: FakeProfileApi(latency: Duration.zero),
    );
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

  test('saving without a profile row fails like the backend', () async {
    final container = await signedIn(
      api: FakeProfileApi(latency: Duration.zero),
    );
    container.listen(updateMyProfileMutation, (_, _) {});

    final result = await container
        .read(updateMyProfileMutation.notifier)
        .run(const UpdateUserProfileRequest(displayName: 'Mẹ'));

    expect(
      result,
      isA<MutationFailure<UserProfileResponse>>().having(
        (f) => f.error,
        'error',
        isA<NotFoundException>(),
      ),
    );
  });

  test('signing out drops the profile (STATE-14)', () async {
    final container = await signedIn();
    container.listen(myProfileProvider, (_, _) {});
    await container.read(myProfileProvider.future);

    await container.read(sessionControllerProvider.notifier).logout();

    expect(await container.read(myProfileProvider.future), isNull);
  });

  test(
    'another 404 (not "no profile") is an error, not a missing profile',
    () async {
      final container = await signedIn(api: _NotFoundApi('USER_NOT_FOUND'));
      container.listen(myProfileProvider, (_, _) {});

      await expectLater(
        container.read(myProfileProvider.future),
        throwsA(isA<NotFoundException>()),
      );
    },
  );

  test('saving while signed out fails without calling the API', () async {
    final api = FakeProfileApi.seeded(latency: Duration.zero);
    final container = createContainer(
      overrides: [
        ...baseOverrides(),
        profileApiProvider.overrideWithValue(api),
      ],
    );
    await container.read(sessionControllerProvider.future);
    container.listen(updateMyProfileMutation, (_, _) {});

    final result = await container
        .read(updateMyProfileMutation.notifier)
        .run(const UpdateUserProfileRequest(firstName: 'Anh'));

    expect(
      result,
      isA<MutationFailure<UserProfileResponse>>().having(
        (f) => f.error,
        'error',
        isA<UnauthorizedException>(),
      ),
    );
    expect((await api.getByUserId('user-1')).firstName, 'Minh Anh');
  });
}

/// Answers every read with a 404 carrying [code].
class _NotFoundApi implements ProfileApi {
  _NotFoundApi(this.code);

  final String code;

  @override
  Future<UserProfileResponse> getByUserId(
    String userId, {
    CancelToken? cancelToken,
  }) async => throw NotFoundException(code: code);

  @override
  Future<UserProfileResponse> update(
    String userId,
    UpdateUserProfileRequest dto,
  ) async => throw NotFoundException(code: code);
}
