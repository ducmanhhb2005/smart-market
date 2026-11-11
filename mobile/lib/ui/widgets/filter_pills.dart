import 'package:flutter/material.dart';
import 'package:smart_market/ui/theme/app_colors.dart';
import 'package:smart_market/ui/theme/app_tokens.dart';

/// One option of [FilterPills].
class FilterOption<T> {
  const FilterOption({required this.value, required this.label});

  final T value;

  /// Include counts in the label when useful: "Chưa mua (5)".
  final String label;
}

/// A horizontal single-choice filter ("Tất cả (8)", "Chưa mua (5)", ...).
class FilterPills<T> extends StatelessWidget {
  const FilterPills({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.padding = AppSpacing.pagePadding,
  });

  final List<FilterOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyle = Theme.of(context).textTheme.labelMedium;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        children: [
          for (final (index, option) in options.indexed) ...[
            if (index > 0) const SizedBox(width: AppSpacing.xs),
            Semantics(
              selected: option.value == selected,
              button: true,
              child: Material(
                color: option.value == selected
                    ? colors.primarySoft
                    : colors.surface,
                borderRadius: AppRadius.pillBorder,
                child: InkWell(
                  borderRadius: AppRadius.pillBorder,
                  onTap: () => onSelected(option.value),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSizes.minTapTarget - 8,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.sm - 2,
                      ),
                      child: Text(
                        option.label,
                        style: textStyle?.copyWith(
                          color: option.value == selected
                              ? colors.primaryStrong
                              : colors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
