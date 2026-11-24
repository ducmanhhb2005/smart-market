import 'package:smart_market/core/auth/token_storage.dart';
import 'package:smart_market/core/storage/key_value_store.dart';

const _installedKey = 'app.installed';

/// Signs out after a reinstall (STATE-14).
///
/// iOS keeps Keychain items when the app is uninstalled, so a reinstalled
/// app would silently restore the previous user's session. The key-value
/// store is wiped on uninstall: no marker there means a fresh install, and
/// any tokens found belong to the previous installation. Call once at
/// startup, before the session is restored.
Future<void> clearTokensOnFreshInstall(
  KeyValueStore store,
  TokenStorage tokens,
) async {
  if (store.getString(_installedKey) != null) return;
  await tokens.clear();
  await store.setString(_installedKey, 'true');
}
