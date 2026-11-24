import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_market/core/auth/auth.dart';
import 'package:smart_market/core/network/network.dart';
import 'package:smart_market/core/state/state.dart';
import 'package:smart_market/features/profile/dto.dart';
import 'package:smart_market/features/profile/profile_api.dart';

/// The signed-in user's profile; null when they have none yet.
///
/// Watches [currentUserIdProvider], so it never shows the previous user's
/// profile after switching accounts (STATE-14).
final myProfileProvider = FutureProvider.autoDispose<UserProfileResponse?>((
  ref,
) async {
  ref.refetchOnResume();
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return null;

  final api = ref.watch(profileApiProvider);
  try {
    return await api.getByUserId(userId, cancelToken: ref.cancelToken());
  } on NotFoundException catch (error) {
    if (error.code == ApiErrorCodes.userProfileNotFound) return null;
    rethrow;
  }
}, name: 'myProfileProvider');

/// Saves the signed-in user's profile and refreshes [myProfileProvider].
final updateMyProfileMutation =
    mutationProvider<UpdateUserProfileRequest, UserProfileResponse>(
      (ref, dto) {
        final userId = ref.read(currentUserIdProvider);
        if (userId == null) {
          throw const UnauthorizedException(code: ApiErrorCodes.unauthorized);
        }
        return ref.read(profileApiProvider).update(userId, dto);
      },
      invalidates: () => [myProfileProvider],
      name: 'updateMyProfileMutation',
    );

/// Signs out from the account screen. A mutation so the button shows the
/// pending state while the backend revokes the session (up to
/// `SessionController.revokeTimeout`) and can't be tapped twice. Never
/// fails: logout always signs out locally.
final logoutMutation = mutationProvider<void, void>(
  (ref, _) => ref.read(sessionControllerProvider.notifier).logout(),
  name: 'logoutMutation',
);
