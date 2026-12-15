import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/core/auth/auth.dart';
import 'package:smart_market/features/market/market_api.dart';
import 'package:smart_market/features/market/presentation/fridge_screen.dart';
import 'package:smart_market/features/market/presentation/market_widgets.dart';
import 'package:smart_market/features/market/presentation/meals_screen.dart';
import 'package:smart_market/features/market/presentation/notifications_screen.dart';
import 'package:smart_market/features/market/presentation/recipe_cover.dart';
import 'package:smart_market/features/market/presentation/report_screen.dart';
import 'package:smart_market/features/market/presentation/updates/market_update_screen.dart';
import 'package:smart_market/features/market/presentation/updates/market_update_widgets.dart';
import 'package:smart_market/features/profile/profile.dart';
import 'package:smart_market/features/profile/profile_providers.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/ui.dart';

/// Dinner suggestions, today's shopping progress and expiring pantry items.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final data = ref.watch(marketProvider).value;
    final recipes = data?.rows('recipes') ?? [];
    recipes.sort((a, b) => b.number('match').compareTo(a.number('match')));
    final suggestion = recipes.firstOrNull;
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
            .where(
              (item) =>
                  item.text('expiresOn').isNotEmpty &&
                  daysLeft(item.text('expiresOn')) <= 3,
            )
            .toList() ??
        [];
    expiring.sort((a, b) => a.text('expiresOn').compareTo(b.text('expiresOn')));
    final session = ref.watch(sessionControllerProvider).value;
    final profile = ref.watch(myProfileProvider).value;
    final name = switch (session) {
      Authenticated(:final user) => profileNameOf(user, profile),
      _ => '',
    };

    return MarketPage(
      title: l10n.appTitle,
      subtitle: l10n.homeGreeting(name),
      onRefresh: () => marketRefresh(ref),
      footer: AppButton(
        label: 'Mở danh sách đi chợ',
        icon: Icons.checklist_rounded,
        onPressed: () => context.go(AppRoutes.shopping),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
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
      children: [
        MarketRow(
          title: 'Tìm thực phẩm',
          subtitle: 'Xem lượng đang có và thêm vào danh sách đi chợ',
          icon: Icons.search,
          onTap: () => openUpdate(context, MarketUpdateScreen.s11),
        ),
        RecipeCover(
          recipe: suggestion,
          onTap: () {
            if (suggestion == null) {
              context.go(AppRoutes.meals);
            } else {
              pushMarket(context, RecipeDetailScreen(id: suggestion.id));
            }
          },
        ),
        AppCard(
          color: context.colors.primarySoft,
          onTap: () => context.go(AppRoutes.shopping),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.xs,
            children: [
              const MarketSectionTitle('Đi chợ hôm nay'),
              Text(
                items.isEmpty
                    ? 'Chưa có món cần mua hôm nay'
                    : '$bought/${items.length} món đã mua',
                style: textTheme.titleLarge,
              ),
              if (items.isNotEmpty)
                LinearProgressIndicator(
                  value: bought / items.length,
                  backgroundColor: context.colors.surface,
                ),
            ],
          ),
        ),
        const MarketSectionTitle('Thực phẩm cần ưu tiên'),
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
        const MarketSectionTitle('Thống kê gia đình'),
        MarketRow(
          title: 'Báo cáo chi tiêu',
          icon: Icons.payments_outlined,
          onTap: () => pushMarket(context, const ReportScreen()),
        ),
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
