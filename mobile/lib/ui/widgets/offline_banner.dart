import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_market/core/connectivity/connectivity.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/theme/app_tokens.dart';
import 'package:smart_market/ui/widgets/info_banner.dart';
import 'package:smart_market/ui/widgets/status_badge.dart';

/// "You're offline" strip, shown while the device has no network
/// (NFR Reliability). Placed once, in the app shell.
class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOnline = ref.watch(isOnlineProvider);
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      child: isOnline
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.xs,
                AppSpacing.page,
                0,
              ),
              child: Semantics(
                liveRegion: true,
                child: InfoBanner(
                  message: AppLocalizations.of(context).offlineBanner,
                  tone: StatusTone.warning,
                  icon: Icons.wifi_off_rounded,
                ),
              ),
            ),
    );
  }
}
