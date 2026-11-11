import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/widgets/app_navigation_bar.dart';
import 'package:smart_market/ui/widgets/offline_banner.dart';

/// The signed-in layout: the current tab, the offline banner and the bottom
/// navigation. Each tab keeps its own navigation stack.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(child: shell),
          ],
        ),
      ),
      bottomNavigationBar: AppNavigationBar(
        currentIndex: shell.currentIndex,
        // Tapping the current tab again goes back to its root.
        onSelected: (index) =>
            shell.goBranch(index, initialLocation: index == shell.currentIndex),
        items: [
          AppNavigationItem(
            icon: Icons.home_outlined,
            activeIcon: Icons.home_rounded,
            label: l10n.navHome,
          ),
          AppNavigationItem(
            icon: Icons.shopping_basket_outlined,
            activeIcon: Icons.shopping_basket_rounded,
            label: l10n.navShopping,
          ),
          AppNavigationItem(
            icon: Icons.kitchen_outlined,
            activeIcon: Icons.kitchen_rounded,
            label: l10n.navFridge,
          ),
          AppNavigationItem(
            icon: Icons.calendar_month_outlined,
            activeIcon: Icons.calendar_month_rounded,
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
}
