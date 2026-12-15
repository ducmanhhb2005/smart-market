import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/app/router/session_redirect.dart';
import 'package:smart_market/app/shell/home_shell.dart';
import 'package:smart_market/app/shell/splash_screen.dart';
import 'package:smart_market/core/auth/auth.dart';
import 'package:smart_market/features/auth/presentation/account_security_screen.dart';
import 'package:smart_market/features/auth/presentation/login_screen.dart';
import 'package:smart_market/features/auth/presentation/register_screen.dart';
import 'package:smart_market/features/home/presentation/home_screen.dart';
import 'package:smart_market/features/market/presentation/family_screen.dart';
import 'package:smart_market/features/market/presentation/fridge_screen.dart';
import 'package:smart_market/features/market/presentation/meals_screen.dart';
import 'package:smart_market/features/market/presentation/shopping_screen.dart';
import 'package:smart_market/features/market/presentation/updates/market_update_host.dart';
import 'package:smart_market/features/profile/presentation/account_screen.dart';
import 'package:smart_market/features/profile/presentation/edit_profile_screen.dart';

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
      GoRoute(
        path: AppRoutes.verify,
        builder: (context, state) => AccountSecurityScreen(
          reset: false,
          email: state.extra as String? ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.forgot,
        builder: (context, state) => AccountSecurityScreen(
          reset: true,
          email: state.extra as String? ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.marketUpdates,
        redirect: (context, state) => AppRoutes.meals,
      ),
      GoRoute(
        path: '${AppRoutes.marketUpdates}/:code',
        builder: (context, state) => MarketUpdateHost(
          code: state.pathParameters['code'],
          data: state.extra,
        ),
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
                    path: AppRoutes.accountSegment,
                    builder: (context, state) => const AccountScreen(),
                    routes: [
                      GoRoute(
                        path: AppRoutes.accountEditSegment,
                        builder: (context, state) => const EditProfileScreen(),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          _marketBranch(AppRoutes.shopping, const ShoppingScreen()),
          _marketBranch(AppRoutes.fridge, const FridgeScreen()),
          _marketBranch(AppRoutes.meals, const MealsScreen()),
          _marketBranch(AppRoutes.family, const FamilyScreen()),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

StatefulShellBranch _marketBranch(String path, Widget screen) {
  return StatefulShellBranch(
    routes: [GoRoute(path: path, builder: (context, state) => screen)],
  );
}
