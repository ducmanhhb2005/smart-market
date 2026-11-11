import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_market/core/auth/session_controller.dart';
import 'package:smart_market/core/storage/key_value_store.dart';

/// Thrown by [activeGroupIdProvider] when no family group is selected.
/// The router keeps users without a group on the group setup screen.
class NoActiveGroupException implements Exception {
  const NoActiveGroupException();

  @override
  String toString() => 'NoActiveGroupException';
}

/// The family group the user is working in, persisted per user. Null until
/// the user creates, joins or picks a group.
///
/// Depends on the signed-in user, so signing out or switching accounts drops
/// it (STATE-14).
class ActiveGroupController extends Notifier<String?> {
  @override
  String? build() {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) return null;
    return ref.watch(keyValueStoreProvider).getString(_key(userId));
  }

  /// Switches to [groupId]. Every provider watching [activeGroupIdProvider]
  /// refetches for the new group (STATE-4).
  Future<void> select(String groupId) async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) {
      throw StateError('Cannot select a group while signed out.');
    }
    state = groupId;
    await ref.read(keyValueStoreProvider).setString(_key(userId), groupId);
  }

  /// Forgets the active group (the user left it or was removed).
  Future<void> clear() async {
    final userId = ref.read(currentUserIdProvider);
    state = null;
    if (userId != null) {
      await ref.read(keyValueStoreProvider).remove(_key(userId));
    }
  }

  static String _key(String userId) => 'active_group.$userId';
}

final activeGroupControllerProvider =
    NotifierProvider<ActiveGroupController, String?>(ActiveGroupController.new);

/// The active group's id, for group-scoped query providers (STATE-4):
/// `final groupId = ref.watch(activeGroupIdProvider);`.
///
/// Throws [NoActiveGroupException] when none is selected, which puts
/// dependent providers in the error state instead of loading another group's
/// data.
final activeGroupIdProvider = Provider<String>((ref) {
  final groupId = ref.watch(activeGroupControllerProvider);
  if (groupId == null) throw const NoActiveGroupException();
  return groupId;
});
