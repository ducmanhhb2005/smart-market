/// The account seeded in fake API mode (`USE_FAKE_API=true`), shown as a
/// hint on the login screen. Not a real credential: release builds reject
/// fake mode (`AppConfig.validate`).
abstract final class DemoAccount {
  static const email = 'demo@smartmarket.vn';
  static const password = 'password123';
}
