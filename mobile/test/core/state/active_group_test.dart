import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/auth/auth_dto.dart';
import 'package:smart_market/core/auth/fake_auth_backend.dart';
import 'package:smart_market/core/auth/session_controller.dart';
import 'package:smart_market/core/error/error_message.dart';
import 'package:smart_market/core/state/active_group.dart';
import 'package:smart_market/core/storage/key_value_store.dart';

import '../../support/test_app.dart';

/// A group-scoped query, as features write them (STATE-4).
final _groupItemsProvider = FutureProvider.autoDispose<String>((ref) async {
  final groupId = ref.watch(activeGroupIdProvider);
  return 'items of $groupId';
});

void main() {
  late FakeAuthBackend backend;
  late InMemoryKeyValueStore store;
  late ProviderContainer container;

  setUp(() async {
    backend = FakeAuthBackend.seeded(latency: Duration.zero);
    await backend.register('other@family.vn', 'password123', null);
    store = InMemoryKeyValueStore();
    container = createContainer(
      overrides: baseOverrides(authBackend: backend, keyValueStore: store),
    );
    await container.read(sessionControllerProvider.future);
  });

  Future<void> loginAs(String email) => container
      .read(sessionControllerProvider.notifier)
      .login(
        LoginRequest(
          email: email,
          password: email == FakeAuthBackend.demoEmail
              ? FakeAuthBackend.demoPassword
              : 'password123',
        ),
      );

  test(
    'no active group: group-scoped providers fail with NoActiveGroup',
    () async {
      await loginAs(FakeAuthBackend.demoEmail);
      container.listen(_groupItemsProvider, (_, _) {});

      await expectLater(
        container.read(_groupItemsProvider.future),
        throwsA(
          predicate<Object>(
            (error) => rootCause(error) is NoActiveGroupException,
          ),
        ),
      );
      expect(
        () => container.read(activeGroupIdProvider),
        throwsA(
          predicate((Object e) => rootCause(e) is NoActiveGroupException),
        ),
      );
    },
  );

  test('selecting a group persists it per user and refetches', () async {
    await loginAs(FakeAuthBackend.demoEmail);
    container.listen(_groupItemsProvider, (_, _) {});

    await container.read(activeGroupControllerProvider.notifier).select('g1');
    expect(await container.read(_groupItemsProvider.future), 'items of g1');

    await container.read(activeGroupControllerProvider.notifier).select('g2');
    expect(await container.read(_groupItemsProvider.future), 'items of g2');
    expect(store.getString('active_group.user-1'), 'g2');
  });

  test('switching users never exposes the previous user group', () async {
    await loginAs(FakeAuthBackend.demoEmail);
    await container.read(activeGroupControllerProvider.notifier).select('g1');

    await container.read(sessionControllerProvider.notifier).logout();
    expect(container.read(activeGroupControllerProvider), isNull);

    await loginAs('other@family.vn');
    expect(container.read(activeGroupControllerProvider), isNull);

    await container.read(sessionControllerProvider.notifier).logout();
    await loginAs(FakeAuthBackend.demoEmail);
    expect(container.read(activeGroupControllerProvider), 'g1');
  });

  test('clear forgets the group', () async {
    await loginAs(FakeAuthBackend.demoEmail);
    await container.read(activeGroupControllerProvider.notifier).select('g1');

    await container.read(activeGroupControllerProvider.notifier).clear();

    expect(container.read(activeGroupControllerProvider), isNull);
    expect(store.getString('active_group.user-1'), isNull);
  });
}
