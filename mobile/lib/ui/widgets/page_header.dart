import 'package:flutter/material.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/theme/app_colors.dart';
import 'package:smart_market/ui/theme/app_tokens.dart';

/// The large title and subtitle of a tab root ("Tủ lạnh của tôi").
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.showBack = false,
    this.onBack,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final bool showBack;

  /// Defaults to `Navigator.maybePop`.
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.md,
        AppSpacing.page,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (showBack) ...[
                AppBackButton(onPressed: onBack),
                const SizedBox(width: AppSpacing.md),
              ],
              Expanded(
                child: Text(
                  title,
                  style: showBack
                      ? textTheme.titleLarge
                      : textTheme.headlineSmall,
                ),
              ),
              ?trailing,
            ],
          ),
          if (subtitle case final subtitle?) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(subtitle, style: textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}

/// The Figma back button: a 44×44 surface square with a chevron.
class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.surface,
      borderRadius: AppRadius.controlBorder,
      child: InkWell(
        borderRadius: AppRadius.controlBorder,
        onTap: onPressed ?? () => Navigator.of(context).maybePop(),
        child: SizedBox.square(
          dimension: AppSizes.minTapTarget,
          child: Icon(
            Icons.chevron_left_rounded,
            color: colors.textPrimary,
            semanticLabel: AppLocalizations.of(context).actionBack,
          ),
        ),
      ),
    );
  }
}
