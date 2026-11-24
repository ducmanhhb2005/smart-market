import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/auth/auth_tokens.dart';
import 'package:smart_market/core/auth/fresh_install.dart';
import 'package:smart_market/core/auth/token_storage.dart';
import 'package:smart_market/core/storage/key_value_store.dart';

void main() {
  const tokens = AuthTokens(accessToken: 'a', refreshToken: 'r');

  test('a fresh install drops tokens left by a previous install', () async {
    final store = InMemoryKeyValueStore();
    final storage = InMemoryTokenStorage(tokens);

    await clearTokensOnFreshInstall(store, storage);

    expect(await storage.read(), isNull);
  });

  test('later launches keep the session', () async {
    final store = InMemoryKeyValueStore();
    final storage = InMemoryTokenStorage();
    await clearTokensOnFreshInstall(store, storage);
    await storage.write(tokens);

    await clearTokensOnFreshInstall(store, storage);

    expect(await storage.read(), tokens);
  });
}
