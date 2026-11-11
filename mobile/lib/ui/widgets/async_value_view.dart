import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_market/core/error/error_message.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/widgets/state_views.dart';

/// Renders an [AsyncValue]: spinner, error with retry, or [data] (STATE-8).
///
/// While a provider refetches (pull-to-refresh, `refetchOnResume`, active
/// group switch) the previous data stays on screen instead of the spinner.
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
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;

  /// Usually `() => ref.invalidate(provider)`. No retry button when null.
  final VoidCallback? onRetry;

  /// Replaces the default spinner, e.g. with a skeleton.
  final WidgetBuilder? loading;

  /// Screen-specific messages for backend error codes.
  final Map<String, String> errorMessageByCode;

  @override
  Widget build(BuildContext context) {
    return value.when(
      skipLoadingOnReload: true,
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
