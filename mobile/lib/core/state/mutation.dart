import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'mutation.freezed.dart';

/// The state of a write (create, update, delete...) started from the UI.
/// Match on the subclasses: `MutationIdle()`, `MutationPending()`,
/// `MutationSuccess(:final data)`, `MutationFailure(:final error)`.
@freezed
sealed class MutationState<T> with _$MutationState<T> {
  /// Not started, or reset.
  const factory MutationState.idle() = MutationIdle<T>;

  /// Running. A second `run` while pending is ignored (no double submit).
  const factory MutationState.pending() = MutationPending<T>;

  const factory MutationState.success(T data) = MutationSuccess<T>;

  /// [error] is usually an `ApiException`; show it with `errorMessageOf`.
  const factory MutationState.failure(Object error, StackTrace stackTrace) =
      MutationFailure<T>;

  const MutationState._();

  bool get isPending => this is MutationPending<T>;
}

/// The write itself. Read dependencies with `ref.read`.
typedef MutationRun<ArgT, ResultT> = Future<ResultT> Function(
  Ref ref,
  ArgT arg,
);

/// Applies an optimistic change before the write and returns how to undo it.
/// The undo runs if the write fails (STATE-6).
typedef OptimisticUpdate<ArgT> = FutureOr<VoidCallback> Function(
  Ref ref,
  ArgT arg,
);

/// Runs a write and exposes its [MutationState] (STATE-5).
///
/// Created by [mutationProvider] / [mutationFamilyProvider]; feature code
/// doesn't subclass it.
class MutationController<ArgT, ResultT>
    extends Notifier<MutationState<ResultT>> {
  MutationController({
    required this._run,
    required this._invalidates,
    this._optimistic,
  });

  final MutationRun<ArgT, ResultT> _run;
  final List<ProviderOrFamily> Function() _invalidates;
  final OptimisticUpdate<ArgT>? _optimistic;

  @override
  MutationState<ResultT> build() => const MutationIdle();

  /// Runs the write. Never throws: the outcome is returned and stored in
  /// [state]. React at the call site:
  ///
  /// ```dart
  /// final result = await ref.read(createFoodMutation.notifier).run(dto);
  /// if (result is MutationSuccess && context.mounted) context.pop();
  /// ```
  Future<MutationState<ResultT>> run(ArgT arg) async {
    if (state.isPending) return state;

    // Keep the result and the invalidation even if the screen is left
    // while the request is in flight.
    final keepAliveLink = ref.keepAlive();
    state = const MutationPending();
    VoidCallback? rollback;
    try {
      rollback = await _optimistic?.call(ref, arg);
      final result = await _run(ref, arg);
      for (final provider in _invalidates()) {
        ref.invalidate(provider);
      }
      return _settle(MutationSuccess(result));
    } on Object catch (error, stackTrace) {
      rollback?.call();
      return _settle(MutationFailure(error, stackTrace));
    } finally {
      keepAliveLink.close();
    }
  }

  /// Back to [MutationIdle], e.g. when a form is edited after an error.
  void reset() => state = const MutationIdle();

  MutationState<ResultT> _settle(MutationState<ResultT> next) {
    if (ref.mounted) state = next;
    return next;
  }
}

/// The provider type returned by [mutationProvider].
typedef MutationProvider<ArgT, ResultT> =
    NotifierProvider<MutationController<ArgT, ResultT>, MutationState<ResultT>>;

/// The provider type returned by [mutationFamilyProvider].
typedef MutationFamily<KeyT, ArgT, ResultT> =
    NotifierProviderFamily<
      MutationController<ArgT, ResultT>,
      MutationState<ResultT>,
      KeyT
    >;

/// Declares a write next to the resource's query providers (STATE-5):
///
/// ```dart
/// final createFoodMutation = mutationProvider<CreateFoodRequest, FoodResponse>(
///   (ref, dto) => ref.read(foodApiProvider).create(ref.read(activeGroupIdProvider), dto),
///   invalidates: () => [foodPagesProvider],
/// );
/// ```
///
/// [invalidates] lists the providers (or families) refetched after success.
MutationProvider<ArgT, ResultT> mutationProvider<ArgT, ResultT>(
  MutationRun<ArgT, ResultT> run, {
  List<ProviderOrFamily> Function()? invalidates,
  OptimisticUpdate<ArgT>? optimistic,
  String? name,
}) {
  return NotifierProvider<
    MutationController<ArgT, ResultT>,
    MutationState<ResultT>
  >(
    () => MutationController(
      run: run,
      invalidates: invalidates ?? _none,
      optimistic: optimistic,
    ),
    isAutoDispose: true,
    name: name,
  );
}

/// Like [mutationProvider], with one independent state per [KeyT] (usually
/// an item id), so writes on different items run in parallel:
///
/// ```dart
/// final togglePurchasedMutation = mutationFamilyProvider<String, bool, ShoppingItemResponse>(
///   (ref, itemId, purchased) => ref.read(shoppingApiProvider).setPurchased(itemId, purchased),
///   invalidates: (itemId) => [shoppingListProvider],
/// );
/// ref.read(togglePurchasedMutation(item.id).notifier).run(true);
/// ```
MutationFamily<KeyT, ArgT, ResultT> mutationFamilyProvider<KeyT, ArgT, ResultT>(
  Future<ResultT> Function(Ref ref, KeyT key, ArgT arg) run, {
  List<ProviderOrFamily> Function(KeyT key)? invalidates,
  FutureOr<VoidCallback> Function(Ref ref, KeyT key, ArgT arg)? optimistic,
  String? name,
}) {
  return NotifierProvider.autoDispose
      .family<MutationController<ArgT, ResultT>, MutationState<ResultT>, KeyT>(
        (key) => MutationController(
          run: (ref, arg) => run(ref, key, arg),
          invalidates: () => invalidates?.call(key) ?? const [],
          optimistic: optimistic == null
              ? null
              : (ref, arg) => optimistic(ref, key, arg),
        ),
        name: name,
      );
}

List<ProviderOrFamily> _none() => const [];
