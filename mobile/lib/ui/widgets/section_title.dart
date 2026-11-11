import 'package:flutter/material.dart';
import 'package:smart_market/ui/theme/app_tokens.dart';

/// A section title inside a scrolling page ("Ưu tiên sử dụng").
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.subtitle, this.trailing});

  final String text;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: textTheme.titleLarge),
                if (subtitle case final subtitle?) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(subtitle, style: textTheme.bodySmall),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
