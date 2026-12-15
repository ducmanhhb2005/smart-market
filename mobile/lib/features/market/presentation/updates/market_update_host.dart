import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/core/network/network.dart';
import 'package:smart_market/features/market/market_api.dart';
import 'package:smart_market/features/market/presentation/updates/cooking_updates.dart';
import 'package:smart_market/features/market/presentation/updates/fridge_updates.dart';
import 'package:smart_market/features/market/presentation/updates/market_update_screen.dart';
import 'package:smart_market/features/market/presentation/updates/other_market_updates.dart';
import 'package:smart_market/features/market/presentation/updates/shopping_updates.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/ui.dart';

class MarketUpdateHost extends ConsumerWidget {
  const MarketUpdateHost({super.key, this.code, this.data});

  final String? code;
  final Object? data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final screen = MarketUpdateScreen.fromCode(code) ?? MarketUpdateScreen.s67;
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(child: _render(context, ref, screen)),
          ],
        ),
      ),
      bottomNavigationBar: AppNavigationBar(
        currentIndex: screen.area.tab,
        onSelected: (index) => context.go(
          [
            AppRoutes.home,
            AppRoutes.shopping,
            AppRoutes.fridge,
            AppRoutes.meals,
            AppRoutes.family,
          ][index],
        ),
        items: [
          AppNavigationItem(
            icon: Icons.home_outlined,
            activeIcon: Icons.home_rounded,
            label: l10n.navHome,
          ),
          AppNavigationItem(
            icon: Icons.checklist_outlined,
            activeIcon: Icons.checklist_rounded,
            label: l10n.navShopping,
          ),
          AppNavigationItem(
            icon: Icons.kitchen_outlined,
            activeIcon: Icons.kitchen_rounded,
            label: l10n.navFridge,
          ),
          AppNavigationItem(
            icon: Icons.menu_book_outlined,
            activeIcon: Icons.menu_book_rounded,
            label: l10n.navMeals,
          ),
          AppNavigationItem(
            icon: Icons.people_outline_rounded,
            activeIcon: Icons.people_rounded,
            label: l10n.navFamily,
          ),
        ],
      ),
    );
  }

  Widget _render(
    BuildContext context,
    WidgetRef ref,
    MarketUpdateScreen screen,
  ) {
    if (screen == MarketUpdateScreen.s66 || screen == MarketUpdateScreen.s67) {
      return OtherMarketUpdates(
        screen: screen,
        snapshot: const MarketRecord({}),
        data: data,
      );
    }
    final market = ref.watch(marketProvider);
    final error = !market.hasValue && !market.isLoading ? market.error : null;
    if (error != null) {
      final status = switch (error) {
        ForbiddenException() => MarketUpdateScreen.s67,
        NetworkException() => MarketUpdateScreen.s66,
        _ => null,
      };
      if (status != null) {
        return OtherMarketUpdates(
          screen: status,
          snapshot: const MarketRecord({}),
          data: data,
        );
      }
    }
    return AsyncValueView(
      value: market,
      onRetry: () => ref.invalidate(marketProvider),
      data: (snapshot) {
        final visible = snapshot.child('family') == null
            ? MarketRecord({
                'userId': snapshot.text('userId'),
                'catalog': snapshot.json['catalog'],
                'foods': snapshot.json['foods'],
                'personalFoods': snapshot.json['personalFoods'],
              })
            : snapshot;
        return switch (screen.area) {
          MarketUpdateArea.shopping => ShoppingUpdates(
            screen: screen,
            snapshot: visible,
            data: data,
          ),
          MarketUpdateArea.fridge => FridgeUpdates(
            screen: screen,
            snapshot: visible,
            data: data,
          ),
          MarketUpdateArea.cooking => CookingUpdates(
            screen: screen,
            snapshot: visible,
            data: data,
          ),
          MarketUpdateArea.family || MarketUpdateArea.home =>
            OtherMarketUpdates(screen: screen, snapshot: visible, data: data),
        };
      },
    );
  }
}
