import 'package:flutter/material.dart';
import 'package:smart_market/ui/theme/app_colors.dart';

/// A circle with the user's initials ("MA").
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({super.key, required this.initials, this.size = 80});

  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: colors.primary, shape: BoxShape.circle),
      child: Text(
        initials,
        style: Theme.of(context).textTheme.headlineSmall
            ?.copyWith(color: colors.onPrimary, fontSize: size * 0.32),
      ),
    );
  }
}
