import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:smart_market/core/network/paginated.dart';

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
/// Refresh with `ref.refresh(provider.future)` (pull-to-refresh) or
/// `ref.invalidate(provider)`; both restart from page 1.
abstract class PaginatedController<T> extends AsyncNotifier<PaginatedState<T>> {
  /// Items per page (the backend allows up to [PageRequest.maxLimit]).
  int get pageSize => 20;

  /// Watches this list's dependencies (API, active group, filter...) and
  /// returns how to fetch a page. Called on every (re)build.
  PageFetcher<T> fetcher();

  late PageFetcher<T> _fetch;
  final Set<CancelToken> _inFlight = {};
  int _generation = 0;

  @override
  Future<PaginatedState<T>> build() async {
    // Results of a loadMore started before this rebuild are dropped.
    _generation++;
    ref.onDispose(_cancelInFlight);
    _fetch = fetcher();

    final first = await _fetchPage(1);
    return PaginatedState(
      items: first.items,
      page: first.page,
      totalPages: first.totalPages,
      total: first.total,
    );
  }

  /// Loads the next page. Ignored while loading, refreshing, or at the end.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null ||
        state.isLoading ||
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
      if (!ref.mounted || generation != _generation) return;
      state = AsyncData(
        current.copyWith(
          items: [...current.items, ...next.items],
          page: next.page,
          totalPages: next.totalPages,
          total: next.total,
          isLoadingMore: false,
          loadMoreError: null,
        ),
      );
    } on Object catch (error) {
      if (!ref.mounted || generation != _generation) return;
      state = AsyncData(
        current.copyWith(isLoadingMore: false, loadMoreError: error),
      );
    }
  }

  /// Replaces the loaded items, for optimistic updates. Returns the undo
  /// callback to hand back from an `OptimisticUpdate` (STATE-6).
  VoidCallback updateItems(List<T> Function(List<T> items) update) {
    final previous = state.value;
    if (previous == null) return () {};
    state = AsyncData(previous.copyWith(items: update(previous.items)));
    return () {
      if (ref.mounted) state = AsyncData(previous);
    };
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
