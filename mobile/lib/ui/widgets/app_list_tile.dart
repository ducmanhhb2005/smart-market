import 'package:flutter/material.dart';
import 'package:smart_market/ui/theme/app_colors.dart';
import 'package:smart_market/ui/theme/app_tokens.dart';
import 'package:smart_market/ui/widgets/app_card.dart';

/// A list row card: icon tile, title, subtitle and chevron
/// ("Sửa hồ sơ", members list).
class AppListTile extends StatelessWidget {
  const AppListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.leading,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String? subtitle;

  /// Shown in a soft green tile. Ignored when [leading] is set.
  final IconData? icon;
  final Widget? leading;

  /// Defaults to a chevron when [onTap] is set.
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final icon = this.icon;
    final leadingWidget =
        leading ?? (icon == null ? null : IconTile(icon: icon));
    final trailingWidget =
        trailing ??
        (onTap == null
            ? null
            : Icon(Icons.chevron_right_rounded, color: colors.textSecondary));

    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          if (leadingWidget != null) ...[
            leadingWidget,
            const SizedBox(width: AppSpacing.md),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleSmall),
                if (subtitle case final subtitle?) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(subtitle, style: textTheme.bodySmall),
                ],
              ],
            ),
          ),
          if (trailingWidget != null) ...[
            const SizedBox(width: AppSpacing.xs),
            trailingWidget,
          ],
        ],
      ),
    );
  }
}

/// A soft green rounded square holding an icon.
class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.icon,
    this.size = AppSizes.iconTile,
  });

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.primarySoft,
        borderRadius: AppRadius.controlBorder,
      ),
      child: Icon(icon, color: colors.primaryStrong),
    );
  }
}
