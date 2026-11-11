import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_market/core/error/error_message.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/widgets/state_views.dart';

/// Renders an [AsyncValue]: spinner, error with retry, or [data] (STATE-8).
///
/// - Refreshing the same data (pull-to-refresh, `refetchOnResume`) keeps the
///   previous data on screen instead of the spinner.
/// - Retrying from the error view shows the spinner until the retry ends.
/// - While the retry policy retries a failed refetch, the spinner shows
///   (except with [keepDataOnError]), then the error if every retry fails.
/// - Reloading because an input changed (active group switch, another user)
///   shows the spinner: the previous data belongs to the old input and must
///   not stay visible or tappable (STATE-4).
///
/// ```dart
/// AsyncValueView(
///   value: ref.watch(myProfileProvider),
///   onRetry: () => ref.invalidate(myProfileProvider),
///   data: (profile) => ProfileBody(profile: profile),
/// )
/// ```
class AsyncValueView<T> extends StatelessWidget {
  const AsyncValueView({
    super.key,
    required this.value,
    required this.data,
    this.onRetry,
    this.loading,
    this.errorMessageByCode = const {},
    this.keepDataOnError = false,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;

  /// Usually `() => ref.invalidate(provider)`. No retry button when null.
  final VoidCallback? onRetry;

  /// Replaces the default spinner, e.g. with a skeleton.
  final WidgetBuilder? loading;

  /// Screen-specific messages for backend error codes.
  final Map<String, String> errorMessageByCode;

  /// Keeps showing the previous data when a refetch fails, and while the
  /// retry policy retries it, instead of the spinner and the error view.
  /// For forms, so a failed background refetch doesn't throw away what the
  /// user typed. The error view still shows when there is no previous data.
  ///
  /// Only for providers whose inputs can't change while the screen is open:
  /// a failed reload after an input change (another group or user) also
  /// keeps the previous input's data. The edit profile form qualifies: a
  /// user change signs out and leaves the screen.
  final bool keepDataOnError;

  @override
  Widget build(BuildContext context) {
    // A retry from the error view is a refresh too, but there is no data to
    // keep: show the spinner, so the tap visibly does something and the
    // retry button can't be tapped again while it runs.
    final showsError = value.hasError && !(keepDataOnError && value.hasValue);
    // While the retry policy retries a failed fetch, Riverpod reports a
    // reload (AsyncLoading with the previous value) whether the fetch was a
    // refresh or followed an input change, so other views show the spinner
    // rather than risk the previous input's data (STATE-4). A form keeps
    // its data: unmounting it would drop what the user typed.
    final keepsDataWhileRetrying =
        keepDataOnError && value.retrying && value.hasValue;
    return value.when(
      skipLoadingOnRefresh: !showsError,
      skipLoadingOnReload: keepsDataWhileRetrying,
      skipError: keepDataOnError,
      data: data,
      loading: () => loading?.call(context) ?? const LoadingView(),
      error: (error, _) => ErrorView(
        message: errorMessageOf(
          error,
          AppLocalizations.of(context),
          byCode: errorMessageByCode,
        ),
        onRetry: onRetry,
      ),
    );
  }
}
