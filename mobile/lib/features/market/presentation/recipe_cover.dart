import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_market/features/market/market_api.dart';
import 'package:smart_market/ui/ui.dart';

class RecipePhoto extends ConsumerWidget {
  const RecipePhoto({super.key, required this.recipe, this.useCover = false});

  final MarketRecord? recipe;
  final bool useCover;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final imageId = recipe?.text('imageId') ?? '';
    final imageUrl = recipe?.text('imageUrl') ?? '';
    final placeholder = useCover
        ? Image.asset(
            'assets/images/cooking-cover.jpg',
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          )
        : ColoredBox(
            color: context.colors.primarySoft,
            child: Center(
              child: Icon(
                Icons.restaurant_menu_outlined,
                color: context.colors.primaryStrong,
              ),
            ),
          );
    if (imageId.isNotEmpty) {
      return ref
          .watch(marketImageProvider(imageId))
          .when(
            data: (bytes) => Image.memory(
              bytes,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => placeholder,
            ),
            error: (_, _) => placeholder,
            loading: () => placeholder,
          );
    }
    if (imageUrl.isEmpty) return placeholder;
    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => placeholder,
    );
  }
}

class RecipeCover extends StatelessWidget {
  const RecipeCover({super.key, this.recipe, required this.onTap});

  final MarketRecord? recipe;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    return AppCard(
      color: AppColors.light.primary,
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          Positioned.fill(child: RecipePhoto(recipe: recipe, useCover: true)),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.light.textPrimary.withValues(alpha: 0.96),
                    AppColors.light.textPrimary.withValues(alpha: 0.7),
                    AppColors.light.textPrimary.withValues(alpha: 0.08),
                  ],
                  stops: const [0, 0.56, 1],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                Text(
                  'GỢI Ý NẤU ĂN',
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.light.onPrimary,
                    letterSpacing: 0.6,
                  ),
                ),
                Text(
                  recipe?.name ?? 'Hôm nay nấu gì?',
                  style: textTheme.headlineSmall?.copyWith(
                    color: AppColors.light.onPrimary,
                  ),
                ),
                if (recipe case final recipe?)
                  Text(
                    "${recipe.number('minutes')} phút · ${recipe.number('match')}% nguyên liệu",
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.light.onPrimary,
                    ),
                  ),
                const SizedBox(height: AppSpacing.xxs),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    backgroundColor: colors.primarySoft,
                    foregroundColor: colors.primaryStrong,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                  ),
                  onPressed: onTap,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                  iconAlignment: IconAlignment.end,
                  label: Text(
                    recipe == null ? 'Khám phá món ăn' : 'Xem công thức',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
