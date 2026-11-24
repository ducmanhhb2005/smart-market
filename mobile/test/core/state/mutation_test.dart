import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/network/api_exception.dart';
import 'package:smart_market/core/state/mutation.dart';

/// A fake "server" list the query provider reads.
final _serverItems = <String>[];
var _fetchCount = 0;

final _itemsProvider = FutureProvider.autoDispose<List<String>>((ref) async {
  _fetchCount++;
  return [..._serverItems];
});

/// Local optimistic copy, standing in for a list notifier.
final _localItemsProvider = NotifierProvider<_LocalItems, List<String>>(
  _LocalItems.new,
);

class _LocalItems extends Notifier<List<String>> {
  @override
  List<String> build() => [];

  // Set from tests.
  // ignore: use_setters_to_change_properties, a Notifier mutator is clearer here
  void set(List<String> items) => state = items;
}

Completer<void>? _gate;
Object? _failWith;

final _addItem = mutationProvider<String, int>((ref, item) async {
  await _gate?.future;
  if (_failWith case final error?) throw error;
  _serverItems.add(item);
  return _serverItems.length;
}, invalidates: () => [_itemsProvider]);

final _addOptimistic = mutationProvider<String, void>(
  (ref, item) async {
    if (_failWith case final error?) throw error;
    _serverItems.add(item);
  },
  optimistic: (ref, item) {
    final notifier = ref.read(_localItemsProvider.notifier);
    final previous = ref.read(_localItemsProvider);
    notifier.set([...previous, item]);
    return () => notifier.set(previous);
  },
);

final _toggle = mutationFamilyProvider<String, bool, String>((
  ref,
  id,
  value,
) async {
  await _gate?.future;
  return '$id=$value';
});

/// Per-item server data and a family query over it.
final _names = <String, String>{};
final _nameFetches = <String, int>{};
final _nameProvider = FutureProvider.autoDispose.family<String, String>((
  ref,
  id,
) async {
  _nameFetches[id] = (_nameFetches[id] ?? 0) + 1;
  return _names[id]!;
});

/// Optimistic per-item names, standing in for a list notifier.
final _localNames = <String, String>{};

final _rename = mutationFamilyProvider<String, String, void>(
  (ref, id, name) async {
    await _gate?.future;
    if (_failWith case final error?) throw error;
    _names[id] = name;
  },
  invalidates: (id) => [_nameProvider(id)],
  optimistic: (ref, id, name) {
    final previous = _localNames[id];
    _localNames[id] = name;
    return () => _localNames[id] = previous!;
  },
);

void main() {
  late ProviderContainer container;

  setUp(() {
    _serverItems.clear();
    _fetchCount = 0;
    _gate = null;
    _failWith = null;
    _names
      ..clear()
      ..addAll({'a': 'Sữa', 'b': 'Trứng'});
    _nameFetches.clear();
    _localNames
      ..clear()
      ..addAll(_names);
    container = ProviderContainer.test();
  });

  test('success returns the result and invalidates', () async {
    container.listen(_itemsProvider, (_, _) {});
    container.listen(_addItem, (_, _) {});
    await container.read(_itemsProvider.future);
    expect(_fetchCount, 1);

    final result = await container.read(_addItem.notifier).run('Cà chua');

    expect(
      result,
      isA<MutationSuccess<int>>().having((s) => s.data, 'data', 1),
    );
    expect(container.read(_addItem), isA<MutationSuccess<int>>());
    expect(await container.read(_itemsProvider.future), ['Cà chua']);
    expect(_fetchCount, 2);
  });

  test('failure is returned, stored, and does not invalidate', () async {
    container.listen(_itemsProvider, (_, _) {});
    container.listen(_addItem, (_, _) {});
    await container.read(_itemsProvider.future);
    _failWith = const ConflictException();

    final result = await container.read(_addItem.notifier).run('Cà chua');

    expect(
      result,
      isA<MutationFailure<int>>().having(
        (f) => f.error,
        'error',
        isA<ConflictException>(),
      ),
    );
    await container.read(_itemsProvider.future);
    expect(_fetchCount, 1);
  });

  test('is pending while running and ignores a second run', () async {
    container.listen(_addItem, (_, _) {});
    _gate = Completer<void>();

    final first = container.read(_addItem.notifier).run('a');
    expect(container.read(_addItem).isPending, isTrue);
    final second = await container.read(_addItem.notifier).run('b');
    expect(second, isA<MutationPending<int>>());

    _gate!.complete();
    await first;
    expect(_serverItems, ['a']);
  });

  test('optimistic update is rolled back on failure', () async {
    container.listen(_addOptimistic, (_, _) {});
    container.read(_localItemsProvider.notifier).set(['Trứng']);
    _failWith = const NetworkException();

    final result = await container.read(_addOptimistic.notifier).run('Sữa');

    expect(result, isA<MutationFailure<void>>());
    expect(container.read(_localItemsProvider), ['Trứng']);
  });

  test('optimistic update is kept on success', () async {
    container.listen(_addOptimistic, (_, _) {});

    await container.read(_addOptimistic.notifier).run('Sữa');

    expect(container.read(_localItemsProvider), ['Sữa']);
  });

  test('reset returns to idle', () async {
    container.listen(_addItem, (_, _) {});
    await container.read(_addItem.notifier).run('a');

    container.read(_addItem.notifier).reset();

    expect(container.read(_addItem), isA<MutationIdle<int>>());
  });

  test('family keys run independently', () async {
    container
      ..listen(_toggle('a'), (_, _) {})
      ..listen(_toggle('b'), (_, _) {});
    _gate = Completer<void>();

    final a = container.read(_toggle('a').notifier).run(true);
    final b = container.read(_toggle('b').notifier).run(false);
    expect(container.read(_toggle('a')).isPending, isTrue);
    expect(container.read(_toggle('b')).isPending, isTrue);

    _gate!.complete();
    expect(
      await a,
      isA<MutationSuccess<String>>().having((s) => s.data, 'data', 'a=true'),
    );
    expect(
      await b,
      isA<MutationSuccess<String>>().having((s) => s.data, 'data', 'b=false'),
    );
  });

  test('completes and invalidates even if nobody listens anymore', () async {
    final subscription = container.listen(_addItem, (_, _) {});
    container.listen(_itemsProvider, (_, _) {});
    await container.read(_itemsProvider.future);
    _gate = Completer<void>();

    final pending = container.read(_addItem.notifier).run('a');
    subscription.close(); // the screen was left
    _gate!.complete();

    expect(await pending, isA<MutationSuccess<int>>());
    expect(await container.read(_itemsProvider.future), ['a']);
  });

  group('mutationFamilyProvider', () {
    Future<void> listenToNames() async {
      for (final id in ['a', 'b']) {
        container.listen(_nameProvider(id), (_, _) {});
        await container.read(_nameProvider(id).future);
      }
    }

    test('success invalidates the providers of that key only', () async {
      await listenToNames();

      await container.read(_rename('a').notifier).run('Sữa tươi');

      expect(await container.read(_nameProvider('a').future), 'Sữa tươi');
      expect(_nameFetches, {'a': 2, 'b': 1});
    });

    test('optimistic change for that key; rolled back on failure, '
        'without a refetch', () async {
      await listenToNames();
      _gate = Completer<void>();
      _failWith = const ServerException();

      final running = container.read(_rename('a').notifier).run('Sữa tươi');
      await Future<void>.delayed(Duration.zero);
      expect(_localNames, {'a': 'Sữa tươi', 'b': 'Trứng'});

      _gate!.complete();
      expect(await running, isA<MutationFailure<void>>());
      expect(_localNames, {'a': 'Sữa', 'b': 'Trứng'});
      expect(_nameFetches, {'a': 1, 'b': 1});
    });
  });
}
