import 'package:flutter/material.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/theme/app_colors.dart';
import 'package:smart_market/ui/theme/app_tokens.dart';

/// Shows a short message at the bottom of the screen ("Đã lưu hồ sơ").
/// For errors pass `isError: true` and a message from `errorMessageOf`.
void showAppToast(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  final colors = context.colors;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline,
              color: isError ? colors.dangerSoft : colors.primarySoft,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? colors.dangerStrong : null,
      ),
    );
}

/// Asks before a destructive action (UI-4). Resolves to true when confirmed.
/// For deletes pass `message: l10n.confirmDeleteMessage`.
///
/// ```dart
/// if (await showConfirmDialog(context, title: l10n.confirmDeleteTitle(food.name))) { ... }
/// ```
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  String? confirmLabel,
  bool destructive = true,
}) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) {
      final colors = context.colors;
      return AlertDialog(
        title: Text(title),
        content: message == null ? null : Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.actionCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: destructive
                  ? colors.dangerStrong
                  : colors.primaryStrong,
            ),
            child: Text(
              confirmLabel ??
                  (destructive ? l10n.actionDelete : l10n.actionConfirm),
            ),
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}
