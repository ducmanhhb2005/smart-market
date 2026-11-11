import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/app/router/session_redirect.dart';
import 'package:smart_market/app/shell/coming_soon_screen.dart';
import 'package:smart_market/app/shell/home_shell.dart';
import 'package:smart_market/app/shell/splash_screen.dart';
import 'package:smart_market/core/auth/session.dart';
import 'package:smart_market/core/auth/session_controller.dart';
import 'package:smart_market/features/auth/presentation/login_screen.dart';
import 'package:smart_market/features/auth/presentation/register_screen.dart';
import 'package:smart_market/features/home/presentation/home_screen.dart';
import 'package:smart_market/features/profile/presentation/account_screen.dart';
import 'package:smart_market/features/profile/presentation/edit_profile_screen.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';

/// The app router. Created once; it re-runs [sessionRedirect] whenever the
/// session changes (sign in, sign out, expiry).
final routerProvider = Provider<GoRouter>((ref) {
  final session = ValueNotifier<AsyncValue<Session>>(
    ref.read(sessionControllerProvider),
  );
  ref
    ..listen(sessionControllerProvider, (_, next) => session.value = next)
    ..onDispose(session.dispose);

  final router = GoRouter(
    initialLocation: AppRoutes.home,
    refreshListenable: session,
    redirect: (context, state) =>
        sessionRedirect(session.value, state.matchedLocation),
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
                routes: [
                  GoRoute(
                    path: 'account',
                    builder: (context, state) => const AccountScreen(),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        builder: (context, state) => const EditProfileScreen(),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          _comingSoonBranch(AppRoutes.shopping, (l10n) => l10n.navShopping),
          _comingSoonBranch(AppRoutes.fridge, (l10n) => l10n.navFridge),
          _comingSoonBranch(AppRoutes.meals, (l10n) => l10n.navMeals),
          _comingSoonBranch(AppRoutes.family, (l10n) => l10n.navFamily),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

/// A tab whose feature isn't built yet. Replace with the feature's routes.
StatefulShellBranch _comingSoonBranch(
  String path,
  String Function(AppLocalizations l10n) title,
) {
  return StatefulShellBranch(
    routes: [
      GoRoute(
        path: path,
        builder: (context, state) =>
            ComingSoonScreen(title: title(AppLocalizations.of(context))),
      ),
    ],
  );
}
