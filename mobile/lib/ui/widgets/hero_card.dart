import 'package:flutter/material.dart';
import 'package:smart_market/ui/theme/app_colors.dart';
import 'package:smart_market/ui/theme/app_tokens.dart';

/// The green summary card at the top of a tab ("8 món cần mua").
class HeroCard extends StatelessWidget {
  const HeroCard({
    super.key,
    required this.title,
    this.value,
    this.caption,
    this.progress,
    this.onTap,
  });

  final String title;
  final String? value;
  final String? caption;
  final double? progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final onPrimary = colors.onPrimary;
    return Material(
      color: colors.primary,
      borderRadius: AppRadius.heroBorder,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: textTheme.titleMedium?.copyWith(color: onPrimary),
              ),
              if (value case final value?) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  value,
                  style: textTheme.displaySmall?.copyWith(color: onPrimary),
                ),
              ],
              if (caption case final caption?) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  caption,
                  style: textTheme.bodySmall?.copyWith(color: onPrimary),
                ),
              ],
              if (progress case final progress?) ...[
                const SizedBox(height: AppSpacing.md),
                LinearProgressIndicator(
                  value: progress,
                  color: onPrimary,
                  backgroundColor: onPrimary.withValues(alpha: 0.24),
                  borderRadius: AppRadius.pillBorder,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
