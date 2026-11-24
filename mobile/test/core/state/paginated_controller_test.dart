import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/network/api_exception.dart';
import 'package:smart_market/core/network/network.dart' show CancelToken;
import 'package:smart_market/core/network/paginated.dart';
import 'package:smart_market/core/state/paginated_controller.dart';

/// 45 items, served 20 per page.
final _all = [for (var i = 1; i <= 45; i++) 'item-$i'];
final _requests = <(String, int)>[];
final _tokens = <CancelToken>[];
Object? _failPage;
Completer<void>? _gate;

final _itemsProvider = paginatedProvider<String, String>((ref, filter) {
  return (request, cancelToken) async {
    _requests.add((filter, request.page));
    _tokens.add(cancelToken);
    await _gate?.future;
    if (_failPage == request.page) throw const NetworkException();
    final start = (request.page - 1) * request.limit;
    return Paginated(
      items: _all.skip(start).take(request.limit).toList(),
      page: request.page,
      limit: request.limit,
      total: _all.length,
      totalPages: (_all.length / request.limit).ceil(),
    );
  };
});

void main() {
  late ProviderContainer container;

  setUp(() {
    _requests.clear();
    _tokens.clear();
    _failPage = null;
    _gate = null;
    container = ProviderContainer.test();
  });

  Future<PaginatedState<String>> firstPage([String filter = 'all']) {
    container.listen(_itemsProvider(filter), (_, _) {});
    return container.read(_itemsProvider(filter).future);
  }

  PaginatedController<String> notifier([String filter = 'all']) =>
      container.read(_itemsProvider(filter).notifier);

  PaginatedState<String> current([String filter = 'all']) =>
      container.read(_itemsProvider(filter)).requireValue;

  test('loads the first page', () async {
    final state = await firstPage();

    expect(state.items, _all.take(20));
    expect(state.page, 1);
    expect(state.total, 45);
    expect(state.hasMore, isTrue);
  });

  test('loadMore appends until the last page', () async {
    await firstPage();

    await notifier().loadMore();
    await notifier().loadMore();
    await notifier().loadMore(); // past the end: ignored

    expect(current().items, _all);
    expect(current().hasMore, isFalse);
    expect(_requests.map((r) => r.$2), [1, 2, 3]);
  });

  test('concurrent loadMore calls fetch the next page once', () async {
    await firstPage();
    _gate = Completer<void>();

    final first = notifier().loadMore();
    final second = notifier().loadMore();
    expect(current().isLoadingMore, isTrue);
    _gate!.complete();
    await Future.wait([first, second]);

    expect(_requests.map((r) => r.$2), [1, 2]);
    expect(current().items, hasLength(40));
  });

  test('a failed loadMore keeps loaded items and can be retried', () async {
    await firstPage();
    _failPage = 2;

    await notifier().loadMore();

    expect(current().items, hasLength(20));
    expect(current().loadMoreError, isA<NetworkException>());
    expect(current().isLoadingMore, isFalse);

    _failPage = null;
    await notifier().loadMore();
    expect(current().items, hasLength(40));
    expect(current().loadMoreError, isNull);
  });

  test('refresh restarts from page 1', () async {
    await firstPage();
    await notifier().loadMore();

    final refreshed = await container.refresh(_itemsProvider('all').future);

    expect(refreshed.items, hasLength(20));
    expect(refreshed.page, 1);
  });

  test('a loadMore started before a refresh is dropped', () async {
    await firstPage();
    _gate = Completer<void>();
    final pending = notifier().loadMore();

    container.invalidate(_itemsProvider('all'));
    _gate!.complete();
    await pending;
    final state = await container.read(_itemsProvider('all').future);

    expect(state.items, hasLength(20));
    expect(state.page, 1);
  });

  test('each filter has its own list', () async {
    await firstPage('all');
    await firstPage('fridge');

    expect(_requests, [('all', 1), ('fridge', 1)]);
  });

  test('refresh completes when page 1 lands, not when an item changes '
      'meanwhile', () async {
    await firstPage();
    _gate = Completer<void>();
    _requests.clear();

    var done = false;
    final refreshing = notifier().refresh().then((_) => done = true);
    notifier().updateWhere((i) => i == 'item-1', (i) => '$i done');
    await Future<void>.delayed(Duration.zero);
    expect(done, isFalse);

    _gate!.complete();
    await refreshing;
    expect(_requests, [('all', 1)]);
    expect(current().items, _all.take(20));
  });

  test('refresh never throws; the error is in the state', () async {
    await firstPage();
    _failPage = 1;

    await notifier().refresh();

    expect(
      container.read(_itemsProvider('all')).error,
      isA<NetworkException>(),
    );
  });

  test('disposing the list cancels its page requests (STATE-11)', () async {
    await firstPage();
    _gate = Completer<void>();
    unawaited(notifier().loadMore());
    await Future<void>.delayed(Duration.zero);
    expect(_tokens.last.isCancelled, isFalse);

    container.dispose();

    expect(_tokens.last.isCancelled, isTrue);
    _gate!.complete();
  });

  group('optimistic updates', () {
    String done(String item) => '$item done';

    test('updateWhere replaces matching items; undo restores them', () async {
      await firstPage();

      final undo = notifier().updateWhere((i) => i == 'item-2', done);
      expect(current().items.take(3), ['item-1', 'item-2 done', 'item-3']);

      undo();
      expect(current().items.take(3), ['item-1', 'item-2', 'item-3']);
    });

    test('undo reverts only its own change, in any order', () async {
      await firstPage();

      final undoA = notifier().updateWhere((i) => i == 'item-1', done);
      final undoB = notifier().updateWhere((i) => i == 'item-2', done);
      undoA();
      expect(current().items.take(2), ['item-1', 'item-2 done']);

      undoB();
      expect(current().items.take(2), ['item-1', 'item-2']);
    });

    group('two updates stacked on the same item', () {
      String starred(String item) => '$item *';

      test('the later undo first: each reverts its own change', () async {
        await firstPage();
        final undoA = notifier().updateWhere((i) => i == 'item-1', done);
        final undoB = notifier().updateWhere(
          (i) => i.startsWith('item-1 '),
          starred,
        );
        expect(current().items.first, 'item-1 done *');

        undoB();
        expect(current().items.first, 'item-1 done');
        undoA();
        expect(current().items.first, 'item-1');
      });

      test('the earlier undo first: the list resyncs instead of keeping '
          'the rejected change', () async {
        await firstPage();
        final undoA = notifier().updateWhere((i) => i == 'item-1', done);
        notifier().updateWhere((i) => i.startsWith('item-1 '), starred);
        _requests.clear();

        // A was rejected, but 'item-1 done *' carries A's change.
        undoA();
        await container.read(_itemsProvider('all').future);

        expect(_requests, [('all', 1)]);
        expect(current().items.first, 'item-1');
      });
    });

    test('undo after a refetch keeps the server data', () async {
      await firstPage();
      final undo = notifier().updateWhere((i) => i == 'item-1', done);

      _all[0] = 'item-1 from server';
      addTearDown(() => _all[0] = 'item-1');
      await container.refresh(_itemsProvider('all').future);
      undo();

      expect(current().items.first, 'item-1 from server');
    });

    test('removeWhere removes; undo puts items back in place', () async {
      await firstPage();

      final undo = notifier().removeWhere((i) => i == 'item-2');
      expect(current().items.take(2), ['item-1', 'item-3']);
      expect(current().total, 44);

      undo();
      expect(current().items.take(3), ['item-1', 'item-2', 'item-3']);
      expect(current().total, 45);
    });

    test('a removeWhere undo after a refetch keeps the server list', () async {
      await firstPage();
      final undo = notifier().removeWhere((i) => i == 'item-2');

      await container.refresh(_itemsProvider('all').future);
      undo();

      expect(current().items, _all.take(20));
      expect(current().total, 45);
    });

    test('a removal made during a refresh is not undone onto the refreshed '
        'list', () async {
      await firstPage();
      _gate = Completer<void>();

      final refreshing = container.refresh(_itemsProvider('all').future);
      final undo = notifier().removeWhere((i) => i == 'item-2');
      _gate!.complete();
      await refreshing;
      await Future<void>.delayed(Duration.zero);
      undo();

      // The server still has item-2 (the delete failed): once, not twice.
      expect(current().items, _all.take(20));
      expect(current().total, 45);
    });

    test(
      'a superseded refresh landing late does not make undos stale',
      () async {
        await firstPage();
        final first = _gate = Completer<void>();
        container.invalidate(_itemsProvider('all'));
        container.read(_itemsProvider('all'));
        final second = _gate = Completer<void>();
        container.invalidate(_itemsProvider('all'));
        container.read(_itemsProvider('all'));

        final undo = notifier().updateWhere((i) => i == 'item-1', done);
        // The first refresh was replaced by the second: its page 1 is dropped.
        first.complete();
        await Future<void>.delayed(Duration.zero);

        undo();
        expect(current().items.first, 'item-1');
        second.complete();
        await container.read(_itemsProvider('all').future);
      },
    );

    test('an undo before the refresh lands still reverts', () async {
      await firstPage();
      _gate = Completer<void>();

      final refreshing = container.refresh(_itemsProvider('all').future);
      notifier().removeWhere((i) => i == 'item-2')();
      expect(current().items.take(2), ['item-1', 'item-2']);

      _gate!.complete();
      await refreshing;
      expect(current().items, _all.take(20));
    });

    test('an update during a refresh does not let loadMore append onto the '
        'refreshed list', () async {
      await firstPage();
      await notifier().loadMore();
      _gate = Completer<void>();
      _requests.clear();

      final refreshing = container.refresh(_itemsProvider('all').future);
      notifier().updateWhere((i) => i == 'item-1', done);
      final more = notifier().loadMore();
      _gate!.complete();
      await more;
      await refreshing;
      await Future<void>.delayed(Duration.zero);

      // No page 3 fetched for the old list; the refresh's page 1 wins.
      expect(_requests.map((r) => r.$2), [1]);
      expect(current().items, _all.take(20));
      expect(current().page, 1);
    });

    test('an update during loadMore survives, and its undo keeps the new '
        'page', () async {
      await firstPage();
      _gate = Completer<void>();

      final loading = notifier().loadMore();
      final undo = notifier().updateWhere((i) => i == 'item-1', done);
      _gate!.complete();
      await loading;
      expect(current().items, hasLength(40));
      expect(current().items.first, 'item-1 done');

      undo();
      expect(current().items, hasLength(40));
      expect(current().items.first, 'item-1');
    });
  });
}
