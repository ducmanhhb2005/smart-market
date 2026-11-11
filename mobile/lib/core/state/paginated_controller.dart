import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:smart_market/core/network/network.dart';

part 'paginated_controller.freezed.dart';

/// Pages loaded so far for a paged list (STATE-7).
@freezed
abstract class PaginatedState<T> with _$PaginatedState<T> {
  const factory PaginatedState({
    required List<T> items,

    /// Last loaded page (1-based).
    required int page,
    required int totalPages,
    required int total,
    @Default(false) bool isLoadingMore,

    /// Error of the last `loadMore`. The loaded items stay visible.
    Object? loadMoreError,
  }) = _PaginatedState<T>;

  const PaginatedState._();

  bool get hasMore => page < totalPages;
}

/// Fetches one page. Built in [PaginatedController.fetcher].
typedef PageFetcher<T> = Future<Paginated<T>> Function(
  PageRequest request,
  CancelToken cancelToken,
);

/// A paged list: loads the first page in `build`, more with [loadMore].
///
/// Most lists don't subclass it: declare them with [paginatedProvider].
/// Refresh with [refresh] (pull-to-refresh: completes when page 1 has
/// landed) or `ref.invalidate(provider)`; both restart from page 1.
abstract class PaginatedController<T> extends AsyncNotifier<PaginatedState<T>> {
  /// Items per page (the backend allows up to [PageRequest.maxLimit]).
  int get pageSize => 20;

  /// Watches this list's dependencies (API, active group, filter...) and
  /// returns how to fetch a page. Called on every (re)build.
  PageFetcher<T> fetcher();

  late PageFetcher<T> _fetch;
  final Set<CancelToken> _inFlight = {};
  int _generation = 0;

  /// True while `build` fetches page 1. `state.isLoading` can't tell: an
  /// optimistic update during a refresh replaces the loading state with
  /// data, while the refresh still runs and will replace the list.
  bool _loadingFirstPage = false;

  /// Bumped each time a page-1 fetch lands and replaces the list, so undos
  /// made while that fetch was running don't apply to the new list.
  int _listVersion = 0;

  /// The page-1 fetch of the latest build, for [refresh]. Never fails.
  Future<void>? _firstPageLoad;

  @override
  Future<PaginatedState<T>> build() {
    // Results of a loadMore started before this rebuild are dropped.
    final generation = ++_generation;
    ref.onDispose(_cancelInFlight);
    _fetch = fetcher();

    final load = _loadFirstPage(generation);
    _firstPageLoad = load.then<void>((_) {}, onError: (Object _) {});
    return load;
  }

  Future<PaginatedState<T>> _loadFirstPage(int generation) async {
    _loadingFirstPage = true;
    try {
      final first = await _fetchPage(1);
      if (generation == _generation) _listVersion++;
      return PaginatedState(
        items: first.items,
        page: first.page,
        totalPages: first.totalPages,
        total: first.total,
      );
    } finally {
      if (generation == _generation) _loadingFirstPage = false;
    }
  }

  /// Restarts from page 1, for pull-to-refresh. Completes once page 1 has
  /// replaced the list, or failed (shown by the list's error view); never
  /// throws. Unlike awaiting `provider.future`, an optimistic update made
  /// meanwhile doesn't complete it early.
  Future<void> refresh() async {
    ref.invalidateSelf();
    // Reading the state runs the rebuild now, which starts the fetch.
    state;
    await _firstPageLoad;
    // Riverpod sets the state from the same future a few microtasks later;
    // a zero timer runs after them, so callers see the new list.
    await Future<void>.delayed(Duration.zero);
  }

  /// Loads the next page. Ignored while loading, refreshing, or at the end.
  /// Never throws: a failure is kept in [PaginatedState.loadMoreError].
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null ||
        state.isLoading ||
        _loadingFirstPage ||
        current.isLoadingMore ||
        !current.hasMore) {
      return;
    }

    final generation = _generation;
    state = AsyncData(
      current.copyWith(isLoadingMore: true, loadMoreError: null),
    );
    try {
      final next = await _fetchPage(current.page + 1);
      // Build on the latest state: optimistic updates may have changed the
      // items while the page was loading.
      final latest = _stateIfStill(generation);
      // Only append right after the page it continues.
      if (latest == null || latest.page != current.page) return;
      state = AsyncData(
        latest.copyWith(
          items: [...latest.items, ...next.items],
          page: next.page,
          totalPages: next.totalPages,
          total: next.total,
          isLoadingMore: false,
          loadMoreError: null,
        ),
      );
    } on Object catch (error) {
      final latest = _stateIfStill(generation);
      if (latest == null) return;
      state = AsyncData(
        latest.copyWith(isLoadingMore: false, loadMoreError: error),
      );
    }
  }

  /// Optimistically replaces each loaded item matching [where] with
  /// [update]. Returns the undo callback to hand back from an
  /// `OptimisticUpdate` (STATE-6).
  ///
  /// The undo only puts back the items this call replaced, and only while
  /// they are still on the list, so it never reverts another update running
  /// at the same time. After a refetch it does nothing: the server data wins.
  /// [update] must return a new object (`copyWith`), not a shared constant.
  VoidCallback updateWhere(
    bool Function(T item) where,
    T Function(T item) update,
  ) {
    final current = state.value;
    if (current == null) return _noUndo;

    // Updated item → the item it replaced. By identity, so equal items
    // written by another update aren't reverted.
    final originals = Map<T, T>.identity();
    final items = <T>[];
    for (final item in current.items) {
      if (where(item)) {
        final updated = update(item);
        originals[updated] = item;
        items.add(updated);
      } else {
        items.add(item);
      }
    }
    if (originals.isEmpty) return _noUndo;
    state = AsyncData(current.copyWith(items: items));

    return _undo((latest) {
      // Another update replaced one of these items meanwhile (by identity,
      // it's no longer on the list): its version builds on this rejected
      // change, so reverting here can't remove it. Resync instead.
      final onList = Set<T>.identity()..addAll(latest.items);
      if (!originals.keys.every(onList.contains)) return null;
      return latest.copyWith(
        items: [for (final item in latest.items) originals[item] ?? item],
      );
    });
  }

  /// Optimistically removes the loaded items matching [where]. Returns the
  /// undo callback, which puts them back at their positions (STATE-6). Like
  /// [updateWhere], it does nothing after a refetch.
  VoidCallback removeWhere(bool Function(T item) where) {
    final current = state.value;
    if (current == null) return _noUndo;

    final removed = <(int, T)>[];
    final kept = <T>[];
    for (final (index, item) in current.items.indexed) {
      if (where(item)) {
        removed.add((index, item));
      } else {
        kept.add(item);
      }
    }
    if (removed.isEmpty) return _noUndo;
    state = AsyncData(
      current.copyWith(items: kept, total: current.total - removed.length),
    );

    return _undo((latest) {
      final items = [...latest.items];
      for (final (index, item) in removed) {
        items.insert(index.clamp(0, items.length), item);
      }
      return latest.copyWith(
        items: items,
        total: latest.total + removed.length,
      );
    });
  }

  static void _noUndo() {}

  /// An undo that applies [revert] to the latest state, unless the list was
  /// refetched (or disposed) since. That includes a refresh already running
  /// when the change was made: its page 1 replaces the list when it lands,
  /// so the change is gone and reverting it would duplicate items.
  ///
  /// [revert] returns null when it can't restore the list cleanly (another
  /// optimistic update replaced the same item since); the list then
  /// refetches, so a rejected change never stays on screen as if saved.
  VoidCallback _undo(
    PaginatedState<T>? Function(PaginatedState<T> latest) revert,
  ) {
    final generation = _generation;
    final listVersion = _listVersion;
    return () {
      final latest = _stateIfStill(generation);
      if (latest == null || listVersion != _listVersion) return;
      if (revert(latest) case final reverted?) {
        state = AsyncData(reverted);
      } else {
        ref.invalidateSelf();
      }
    };
  }

  /// The current state, or null when the list was disposed or rebuilt since
  /// [generation]. Reads `state` before comparing: reading it runs a pending
  /// rebuild (after an invalidate), which bumps the generation.
  PaginatedState<T>? _stateIfStill(int generation) {
    if (!ref.mounted) return null;
    final value = state.value;
    return generation == _generation ? value : null;
  }

  Future<Paginated<T>> _fetchPage(int page) async {
    final token = CancelToken();
    _inFlight.add(token);
    try {
      return await _fetch(PageRequest(page: page, limit: pageSize), token);
    } finally {
      _inFlight.remove(token);
    }
  }

  void _cancelInFlight() {
    for (final token in _inFlight) {
      token.cancel();
    }
    _inFlight.clear();
  }
}

/// The provider type returned by [paginatedProvider].
typedef PaginatedProvider<T, FilterT> =
    AsyncNotifierProviderFamily<
      PaginatedController<T>,
      PaginatedState<T>,
      FilterT
    >;

/// Declares a paged list per filter value:
///
/// ```dart
/// final foodPagesProvider = paginatedProvider<FoodResponse, FoodFilter>((ref, filter) {
///   final api = ref.watch(foodApiProvider);
///   final groupId = ref.watch(activeGroupIdProvider);
///   return (request, cancelToken) =>
///       api.list(groupId, filter, request, cancelToken: cancelToken);
/// });
/// ```
///
/// [FilterT] must have value equality (a `freezed` class, a record or a
/// primitive). Use `void`-like `()` for unfiltered lists.
PaginatedProvider<T, FilterT> paginatedProvider<T, FilterT>(
  PageFetcher<T> Function(Ref ref, FilterT filter) fetcher, {
  int pageSize = 20,
  String? name,
}) {
  return AsyncNotifierProvider.autoDispose
      .family<PaginatedController<T>, PaginatedState<T>, FilterT>(
        (filter) => _FunctionalPaginatedController(fetcher, filter, pageSize),
        name: name,
      );
}

class _FunctionalPaginatedController<T, FilterT>
    extends PaginatedController<T> {
  _FunctionalPaginatedController(this._fetcher, this._filter, this._pageSize);

  final PageFetcher<T> Function(Ref ref, FilterT filter) _fetcher;
  final FilterT _filter;
  final int _pageSize;

  @override
  int get pageSize => _pageSize;

  @override
  PageFetcher<T> fetcher() => _fetcher(ref, _filter);
}
