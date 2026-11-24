import 'package:flutter/material.dart';
import 'package:smart_market/ui/theme/app_colors.dart';
import 'package:smart_market/ui/theme/app_tokens.dart';

/// Meaning of a status color.
enum StatusTone { success, warning, danger, neutral }

/// Tone colors, shared by [StatusBadge] and `InfoBanner`.
extension StatusToneColors on StatusTone {
  (Color background, Color foreground) colorsOf(AppColors colors) {
    return switch (this) {
      StatusTone.success => (colors.primarySoft, colors.primaryStrong),
      StatusTone.warning => (colors.warningSoft, colors.warningStrong),
      StatusTone.danger => (colors.dangerSoft, colors.dangerStrong),
      StatusTone.neutral => (colors.neutralSoft, colors.textSecondary),
    };
  }
}

/// A status pill: color, label and icon together, never color alone (UI-5).
/// Expiry ("Còn 2 ngày"), purchased / not purchased, member role...
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
  });

  final String label;
  final StatusTone tone;

  /// Defaults to an icon matching [tone].
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = tone.colorsOf(context.colors);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxsPlus,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.pillBorder,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon ?? _defaultIcon, size: 14, color: foreground),
          const SizedBox(width: AppSpacing.xxs),
          // Long labels and large text sizes ellipsize instead of overflowing.
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }

  IconData get _defaultIcon => switch (tone) {
    StatusTone.success => Icons.check_circle_outline_rounded,
    StatusTone.warning => Icons.schedule_rounded,
    StatusTone.danger => Icons.error_outline_rounded,
    StatusTone.neutral => Icons.circle_outlined,
  };
}
