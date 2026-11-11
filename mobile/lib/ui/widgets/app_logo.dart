import 'package:flutter/material.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/theme/app_colors.dart';
import 'package:smart_market/ui/theme/app_tokens.dart';

/// The app mark: a cart on a soft green rounded square (login, splash).
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 160});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.primarySoft,
        borderRadius: BorderRadius.circular(size * 0.2),
      ),
      child: Icon(
        Icons.shopping_cart_outlined,
        size: size * 0.45,
        color: colors.primaryStrong,
        semanticLabel: AppLocalizations.of(context).appTitle,
      ),
    );
  }
}

/// [AppLogo] with the app name and tagline under it.
class AppBrandHeader extends StatelessWidget {
  const AppBrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        const AppLogo(size: 140),
        const SizedBox(height: AppSpacing.xl),
        Text(
          l10n.appTitle,
          style: textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.appTagline,
          style: textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
