import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_market/core/error/error_message.dart';
import 'package:smart_market/core/state/paginated_controller.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/theme/app_colors.dart';
import 'package:smart_market/ui/theme/app_tokens.dart';
import 'package:smart_market/ui/widgets/async_value_view.dart';
import 'package:smart_market/ui/widgets/state_views.dart';

/// A paged list bound to a [PaginatedController] provider (STATE-7, UI-6):
/// pull-to-refresh, infinite scroll, and loading / error / empty states.
///
/// ```dart
/// PaginatedListView(
///   provider: foodPagesProvider(filter),
///   itemBuilder: (context, food) => FoodCard(food: food),
///   empty: EmptyState(message: l10n.fridgeEmpty),
/// )
/// ```
class PaginatedListView<T> extends ConsumerWidget {
  const PaginatedListView({
    super.key,
    required this.provider,
    required this.itemBuilder,
    this.empty,
    this.header,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.page,
      0,
      AppSpacing.page,
      AppSpacing.xl,
    ),
    this.spacing = AppSpacing.sm,
  });

  final AsyncNotifierProvider<PaginatedController<T>, PaginatedState<T>>
  provider;
  final Widget Function(BuildContext context, T item) itemBuilder;

  /// Shown when the first page has no items. Defaults to [EmptyState].
  final Widget? empty;

  /// Scrolls with the list, above the items (filters, summary card).
  final Widget? header;
  final EdgeInsetsGeometry padding;
  final double spacing;

  /// Start loading the next page this far from the end.
  static const _loadMoreThreshold = 400.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // loadMore never throws: failures land in PaginatedState.loadMoreError.
    void loadMore() => unawaited(ref.read(provider.notifier).loadMore());

    return RefreshIndicator(
      onRefresh: () async {
        try {
          ref.invalidate(provider);
          await ref.read(provider.future);
        } on Object {
          // Shown by AsyncValueView; the indicator only needs to stop.
        }
      },
      child: AsyncValueView(
        value: ref.watch(provider),
        onRetry: () => ref.invalidate(provider),
        data: (state) => NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            final metrics = notification.metrics;
            // After a failure, only the retry button loads more, so
            // scrolling offline doesn't fire a request per frame.
            if (metrics.axis == Axis.vertical &&
                metrics.extentAfter < _loadMoreThreshold &&
                ref.read(provider).value?.loadMoreError == null) {
              loadMore();
            }
            return false;
          },
          child: _PagedItems(
            state: state,
            itemBuilder: itemBuilder,
            empty: empty,
            header: header,
            padding: padding,
            spacing: spacing,
            onRetryLoadMore: loadMore,
          ),
        ),
      ),
    );
  }
}

class _PagedItems<T> extends StatelessWidget {
  const _PagedItems({
    required this.state,
    required this.itemBuilder,
    required this.empty,
    required this.header,
    required this.padding,
    required this.spacing,
    required this.onRetryLoadMore,
  });

  final PaginatedState<T> state;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final Widget? empty;
  final Widget? header;
  final EdgeInsetsGeometry padding;
  final double spacing;
  final VoidCallback onRetryLoadMore;

  @override
  Widget build(BuildContext context) {
    final header = this.header;
    final hasFooter = state.isLoadingMore || state.loadMoreError != null;
    final leading = header == null ? 0 : 1;
    final isEmpty = state.items.isEmpty;

    return ListView.separated(
      // Pull-to-refresh must work on short and empty lists too.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: padding,
      itemCount:
          leading + (isEmpty ? 1 : state.items.length) + (hasFooter ? 1 : 0),
      separatorBuilder: (_, _) => SizedBox(height: spacing),
      itemBuilder: (context, index) {
        if (header != null && index == 0) return header;
        final itemIndex = index - leading;
        if (isEmpty && itemIndex == 0) return empty ?? const EmptyState();
        if (!isEmpty && itemIndex < state.items.length) {
          return itemBuilder(context, state.items[itemIndex]);
        }
        return _LoadMoreFooter(
          error: state.loadMoreError,
          onRetry: onRetryLoadMore,
        );
      },
    );
  }
}

/// A spinner while the next page loads, or its error with a retry button.
class _LoadMoreFooter extends StatelessWidget {
  const _LoadMoreFooter({required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final error = this.error;
    if (error == null) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        Text(
          l10n.stateLoadMoreFailed(errorMessageOf(error, l10n)),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: context.colors.dangerStrong),
        ),
        TextButton(onPressed: onRetry, child: Text(l10n.actionRetry)),
      ],
    );
  }
}
