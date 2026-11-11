import 'package:flutter/material.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/widgets/page_header.dart';
import 'package:smart_market/ui/widgets/state_views.dart';

/// Placeholder for a tab whose feature isn't built yet.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(title: title),
        Expanded(
          child: EmptyState(
            icon: Icons.construction_rounded,
            message: AppLocalizations.of(context).comingSoon,
          ),
        ),
      ],
    );
  }
}
