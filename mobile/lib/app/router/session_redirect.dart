import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_market/app/router/routes.dart';
import 'package:smart_market/core/auth/session.dart';

/// Where the router should send the user for [session], or null to stay on
/// [location]. Pure, so the rules are unit tested.
///
/// - Restoring the session (or failed to): the splash screen.
/// - Signed out: only the public routes (login, register).
/// - Signed in: anywhere but the splash and public routes.
String? sessionRedirect(AsyncValue<Session> session, String location) {
  final isPublic = AppRoutes.publicRoutes.contains(location);
  final isSplash = location == AppRoutes.splash;

  return switch (session.value) {
    null => isSplash ? null : AppRoutes.splash,
    Unauthenticated() => isPublic ? null : AppRoutes.login,
    Authenticated() => (isPublic || isSplash) ? AppRoutes.home : null,
  };
}
