import 'package:flutter/material.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/theme/app_colors.dart';
import 'package:smart_market/ui/theme/app_tokens.dart';
import 'package:smart_market/ui/widgets/app_button.dart';

/// Centered spinner for a loading screen or section.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: CircularProgressIndicator(),
      ),
    );
  }
}

/// Nothing to show yet, with an optional action ("+ Thêm thực phẩm").
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    this.message,
    this.icon = Icons.inbox_outlined,
    this.action,
  });

  /// Defaults to the generic "no data" text.
  final String? message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return _CenteredMessage(
      icon: Icon(icon, size: 48, color: colors.textMuted),
      message: message ?? AppLocalizations.of(context).stateEmpty,
      action: action,
    );
  }
}

/// A failed load: the error message and a retry button (UI-6).
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});

  /// From `errorMessageOf(...)`, never `error.toString()` (STATE-8).
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return _CenteredMessage(
      icon: Icon(Icons.cloud_off_rounded, size: 48, color: colors.danger),
      message: message,
      action: onRetry == null
          ? null
          : AppButton(
              label: AppLocalizations.of(context).actionRetry,
              onPressed: onRetry,
              variant: AppButtonVariant.secondary,
              icon: Icons.refresh_rounded,
              expand: false,
            ),
    );
  }
}

class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage({
    required this.icon,
    required this.message,
    this.action,
  });

  final Widget icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            const SizedBox(height: AppSpacing.md),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: context.colors.textSecondary),
            ),
            if (action case final action?) ...[
              const SizedBox(height: AppSpacing.lg),
              action,
            ],
          ],
        ),
      ),
    );
  }
}
