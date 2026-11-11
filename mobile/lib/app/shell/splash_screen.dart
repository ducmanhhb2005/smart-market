import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_market/core/auth/auth.dart';
import 'package:smart_market/core/error/error_message.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/ui.dart';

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
        // Scrolls when the error doesn't fit (landscape, large text).
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppLogo(),
              // A switch, not AsyncValueView: the error wraps the reason in
              // its own message. Data never shows here: the router leaves
              // the splash as soon as the session is known.
              switch (session) {
                // Not while a retry runs: the spinner shows it's working.
                AsyncError(:final error) when !session.isLoading => ErrorView(
                  message: l10n.authRestoreFailed(errorMessageOf(error, l10n)),
                  onRetry: () => ref.invalidate(sessionControllerProvider),
                ),
                AsyncData() ||
                AsyncError() ||
                AsyncLoading() => const LoadingView(),
              },
            ],
          ),
        ),
      ),
    );
  }
}
