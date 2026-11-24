import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/core/auth/auth.dart';
import 'package:smart_market/features/market/market_api.dart';
import 'package:smart_market/features/market/presentation/fridge_screen.dart';
import 'package:smart_market/features/market/presentation/market_widgets.dart';
import 'package:smart_market/features/market/presentation/notifications_screen.dart';
import 'package:smart_market/features/market/presentation/report_screen.dart';
import 'package:smart_market/features/profile/profile.dart';
import 'package:smart_market/features/profile/profile_providers.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/ui.dart';

/// Greeting, shopping progress and the shortcuts from the mobile design.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final data = ref.watch(marketProvider).value;
    final today = marketDate(DateTime.now());
    final items =
        data
            ?.rows('lists')
            .where((list) => list.text('date') == today)
            .expand((list) => list.rows('items'))
            .toList() ??
        [];
    final bought = items
        .where((item) => item.text('purchasedAt').isNotEmpty)
        .length;
    final expiring =
        data
            ?.rows('fridge')
            .where((item) => daysLeft(item.text('expiresOn')) <= 3)
            .toList() ??
        [];
    final session = ref.watch(sessionControllerProvider).value;
    final profile = ref.watch(myProfileProvider).value;
    final name = switch (session) {
      Authenticated(:final user) => profileNameOf(user, profile),
      _ => '',
    };

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.homeGreeting(name),
                style: textTheme.displaySmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              tooltip: 'Thông báo',
              onPressed: () => pushMarket(context, const NotificationsScreen()),
              icon: const Icon(Icons.notifications_none),
            ),
            IconButton(
              tooltip: l10n.profileTitle,
              onPressed: () => context.go(AppRoutes.account),
              icon: InitialsAvatar(
                initials: initialsOf(name),
                size: AppSizes.avatarSmall,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(l10n.homeSubtitle, style: textTheme.bodySmall),
        const SizedBox(height: AppSpacing.xl),
        HeroCard(
          title: 'Kế hoạch đi chợ hôm nay',
          value: '${items.length} món cần mua',
          caption: 'Đã hoàn thành $bought / ${items.length} món',
          progress: items.isEmpty ? 0 : bought / items.length,
          onTap: () => context.go(AppRoutes.shopping),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text('Tính năng chính', style: textTheme.titleLarge),
        const SizedBox(height: AppSpacing.sm),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: AppSpacing.md,
          crossAxisSpacing: AppSpacing.md,
          childAspectRatio: AppSizes.shortcutCardAspectRatio,
          children: [
            _FeatureCard(
              icon: Icons.checklist_rounded,
              label: l10n.navShopping,
              route: AppRoutes.shopping,
            ),
            _FeatureCard(
              icon: Icons.kitchen_outlined,
              label: l10n.navFridge,
              route: AppRoutes.fridge,
            ),
            _FeatureCard(
              icon: Icons.restaurant_menu_rounded,
              label: l10n.navMeals,
              route: AppRoutes.meals,
            ),
            _FeatureCard(
              icon: Icons.people_outline_rounded,
              label: l10n.navFamily,
              route: AppRoutes.family,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        Text('Sắp hết hạn', style: textTheme.titleLarge),
        const SizedBox(height: AppSpacing.sm),
        if (expiring.isEmpty)
          const MarketEmpty(
            title: 'Chưa có món cần ưu tiên',
            detail: 'Thực phẩm sắp hết hạn sẽ hiện ở đây.',
            icon: Icons.eco_outlined,
          )
        else
          for (final item in expiring.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: MarketRow(
                title: item.name,
                icon: Icons.eco_outlined,
                subtitle: daysLeft(item.text('expiresOn')) < 0
                    ? 'Đã quá hạn'
                    : "Còn ${daysLeft(item.text('expiresOn'))} ngày · Ưu tiên sử dụng",
                onTap: () => context.go(AppRoutes.fridge),
              ),
            ),
        const SizedBox(height: AppSpacing.lg),
        MarketRow(
          title: 'Báo cáo chi tiêu',
          icon: Icons.payments_outlined,
          onTap: () => pushMarket(context, const ReportScreen()),
        ),
        const SizedBox(height: AppSpacing.xs),
        MarketRow(
          title: 'Thống kê tiêu thụ & lãng phí',
          icon: Icons.bar_chart_outlined,
          onTap: () =>
              pushMarket(context, const ReportScreen(consumption: true)),
        ),
      ],
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.label,
    required this.route,
  });

  final IconData icon;
  final String label;
  final String route;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => context.go(route),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: context.colors.primary, size: AppSizes.cardIcon),
          // Large text sizes: ellipsize instead of overflowing the fixed-ratio card.
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
        ],
      ),
    );
  }
}
