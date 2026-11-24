import 'package:flutter/material.dart';
import 'package:smart_market/ui/theme/app_colors.dart';
import 'package:smart_market/ui/theme/app_tokens.dart';

enum AppButtonVariant {
  /// Solid green: the main action of a screen ("Đăng nhập", "+ Thêm mặt hàng").
  primary,

  /// Soft green: secondary actions ("Đăng xuất").
  secondary,

  /// Soft red: destructive actions.
  danger,
}

/// The app button (Figma "Primary Button" / "Secondary Button"): full width,
/// 54 high. While [isLoading] it shows a spinner and ignores taps, which
/// prevents double submits.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.expand = true,
  });

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool isLoading;

  /// Fill the available width.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (background, foreground) = switch (variant) {
      AppButtonVariant.primary => (colors.primary, colors.onPrimary),
      AppButtonVariant.secondary => (colors.primarySoft, colors.primaryStrong),
      AppButtonVariant.danger => (colors.dangerSoft, colors.dangerStrong),
    };
    final enabled = onPressed != null && !isLoading;

    final button = FilledButton(
      onPressed: enabled ? onPressed : null,
      style: FilledButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        disabledBackgroundColor: background.withValues(
          alpha: isLoading ? 1 : 0.5,
        ),
        disabledForegroundColor: foreground.withValues(alpha: 0.7),
        minimumSize: const Size(AppSizes.minTapTarget, AppSizes.controlHeight),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.controlBorder,
        ),
        textStyle: Theme.of(context).textTheme.labelLarge,
        elevation: 0,
      ),
      child: isLoading
          ? SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: foreground,
                semanticsLabel: label,
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20),
                  const SizedBox(width: AppSpacing.xs),
                ],
                Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
              ],
            ),
    );

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
