import 'package:flutter/material.dart';
import 'package:smart_market/ui/theme/app_colors.dart';
import 'package:smart_market/ui/theme/app_tokens.dart';
import 'package:smart_market/ui/widgets/status_badge.dart';

/// A tinted note with an icon ("Nhắc trước hạn sử dụng 3 ngày",
/// "Chỉ Trưởng nhóm có quyền quản lý thành viên").
class InfoBanner extends StatelessWidget {
  const InfoBanner({
    super.key,
    required this.message,
    this.tone = StatusTone.success,
    this.icon = Icons.info_outline_rounded,
  });

  final String message;
  final StatusTone tone;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = tone.colorsOf(context.colors);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.cardBorder,
      ),
      child: Row(
        children: [
          Icon(icon, color: foreground, size: 22),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}
