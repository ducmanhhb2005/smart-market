import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/core/auth/auth.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/ui.dart';

/// Figma "Trang chủ": greeting and shortcuts to the main features. The
/// shopping summary and "expiring soon" sections come with those features.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final name = ref.watch(
      sessionControllerProvider.select(
        (session) => switch (session.value) {
          Authenticated(:final user) => shortNameOf(user),
          _ => '',
        },
      ),
    );

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.homeGreeting(name),
                style: textTheme.displaySmall,
              ),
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
