import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/core/auth/auth.dart';
import 'package:smart_market/core/config/app_config.dart';
import 'package:smart_market/features/auth/presentation/account_security_screen.dart';
import 'package:smart_market/features/market/presentation/market_widgets.dart';
import 'package:smart_market/features/market/presentation/notifications_screen.dart';
import 'package:smart_market/features/profile/profile.dart';
import 'package:smart_market/features/profile/profile_providers.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/ui.dart';

/// Figma "5 · Tài khoản của tôi".
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.profileLogoutConfirm,
      confirmLabel: l10n.profileLogout,
    );
    if (!confirmed || !context.mounted) return;
    // The router moves to the login screen once the session is cleared.
    await ref.read(logoutMutation.notifier).run(null);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(
      sessionControllerProvider.select(
        (session) => switch (session.value) {
          Authenticated(:final user) => user,
          _ => null,
        },
      ),
    );
    if (user == null) return const SizedBox.shrink();

    final profile = ref.watch(myProfileProvider);
    final loggingOut = ref.watch(logoutMutation).isPending;
    final useFake = ref.watch(appConfigProvider).useFakeApi;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            try {
              ref.invalidate(myProfileProvider);
              await ref.read(myProfileProvider.future);
            } on Object {
              // Shown by AsyncValueView; the indicator only needs to stop.
            }
          },
          child: ListView(
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            children: [
              PageHeader(title: l10n.profileTitle, showBack: true),
              Padding(
                padding: AppSpacing.pagePadding,
                child: AsyncValueView(
                  value: profile,
                  onRetry: () => ref.invalidate(myProfileProvider),
                  data: (profile) => _ProfileCard(
                    name: profileNameOf(user, profile),
                    email: user.email,
                    roleLabel: l10n.profileMember,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Padding(
                padding: AppSpacing.pagePadding,
                child: AppListTile(
                  icon: Icons.edit_outlined,
                  title: l10n.profileEdit,
                  subtitle: profile.hasValue && profile.value == null
                      ? l10n.profileNotCreated
                      : l10n.profileEditSubtitle,
                  onTap: profile.value == null
                      ? null
                      : () => context.push(AppRoutes.accountEdit),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Padding(
                padding: AppSpacing.pagePadding,
                child: Column(
                  spacing: AppSpacing.sm,
                  children: [
                    if (!useFake)
                      MarketRow(
                        title: 'Đổi mật khẩu',
                        subtitle: 'Bảo mật tài khoản của bạn',
                        icon: Icons.lock_outline,
                        onTap: () =>
                            pushMarket(context, const ChangePasswordScreen()),
                      ),
                    MarketRow(
                      title: 'Nhóm gia đình',
                      subtitle: 'Quyền và thành viên của bạn',
                      icon: Icons.people_outline,
                      onTap: () => context.go(AppRoutes.family),
                    ),
                    MarketRow(
                      title: 'Thông báo',
                      subtitle: 'Cảnh báo và phân công nhiệm vụ',
                      icon: Icons.notifications_none,
                      onTap: () =>
                          pushMarket(context, const NotificationsScreen()),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              Padding(
                padding: AppSpacing.pagePadding,
                child: AppButton(
                  label: l10n.profileLogout,
                  variant: AppButtonVariant.secondary,
                  // Spinner, and no second tap, while the backend revokes.
                  isLoading: loggingOut,
                  // Never throws: logout always signs out locally.
                  onPressed: () => unawaited(_logout(context, ref)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.name,
    required this.email,
    required this.roleLabel,
  });

  final String name;
  final String email;
  final String roleLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      color: context.colors.primarySoft,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          InitialsAvatar(initials: initialsOf(name)),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: textTheme.titleLarge),
                const SizedBox(height: AppSpacing.xxs),
                Text(email, style: textTheme.bodySmall),
                const SizedBox(height: AppSpacing.xs),
                StatusBadge(
                  label: roleLabel,
                  tone: StatusTone.success,
                  icon: Icons.home_outlined,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
