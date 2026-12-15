/// Every route path, in one place (UI-9). Navigate with
/// `context.go(AppRoutes.fridge)` / `context.push(AppRoutes.accountEdit)`.
abstract final class AppRoutes {
  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';
  static const verify = '/verify-email';
  static const forgot = '/forgot-password';

  // Bottom navigation tabs.
  static const home = '/';
  static const shopping = '/shopping';
  static const fridge = '/fridge';
  static const meals = '/meals';
  static const family = '/family';
  static const marketUpdates = '/cap-nhat';

  static String marketUpdate(String code) => '$marketUpdates/$code';

  static const account = '/$accountSegment';
  static const accountEdit = '$account/$accountEditSegment';

  // Segments of the nested routes above, used by the router so the paths
  // can't drift apart.
  static const accountSegment = 'account';
  static const accountEditSegment = 'edit';

  /// Routes reachable while signed out.
  static const publicRoutes = {login, register, verify, forgot};
}
