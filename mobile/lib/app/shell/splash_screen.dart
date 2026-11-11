import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_market/core/auth/session_controller.dart';
import 'package:smart_market/core/error/error_message.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/widgets/app_logo.dart';
import 'package:smart_market/ui/widgets/state_views.dart';

/// Shown while the stored session is restored. If restoring fails (offline
/// at startup), offers a retry instead of signing the user out.
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider);
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppLogo(),
            if (session.error case final error?)
              ErrorView(
                message:
                    '${l10n.authRestoreFailed} ${errorMessageOf(error, l10n)}',
                onRetry: () => ref.invalidate(sessionControllerProvider),
              )
            else
              const LoadingView(),
          ],
        ),
      ),
    );
  }
}
