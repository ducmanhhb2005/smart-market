import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/auth/auth_providers.dart';
import 'package:smart_market/core/auth/fake_auth_backend.dart';
import 'package:smart_market/core/auth/token_storage.dart';
import 'package:smart_market/core/config/app_config.dart';
import 'package:smart_market/core/connectivity/connectivity.dart';
import 'package:smart_market/core/storage/key_value_store.dart';
import 'package:smart_market/l10n/gen/app_localizations.dart';
import 'package:smart_market/ui/theme/app_theme.dart';

/// Config for tests: fake APIs, no logging, unreachable base URL.
const testConfig = AppConfig(
  apiBaseUrl: 'https://api.test/api/v1',
  useFakeApi: true,
);

/// Overrides every provider that would touch the platform or the network
/// (TEST-7). Add test-specific overrides after these.
List<Override> baseOverrides({
  AppConfig config = testConfig,
  FakeAuthBackend? authBackend,
  TokenStorage? tokenStorage,
  KeyValueStore? keyValueStore,
  ConnectivityMonitor? connectivity,
}) {
  return [
    appConfigProvider.overrideWithValue(config),
    fakeAuthBackendProvider.overrideWithValue(
      authBackend ?? FakeAuthBackend.seeded(latency: Duration.zero),
    ),
    tokenStorageProvider.overrideWithValue(
      tokenStorage ?? InMemoryTokenStorage(),
    ),
    keyValueStoreProvider.overrideWithValue(
      keyValueStore ?? InMemoryKeyValueStore(),
    ),
    connectivityMonitorProvider.overrideWithValue(
      connectivity ?? FakeConnectivityMonitor(),
    ),
  ];
}

/// A [ConnectivityMonitor] driven by the test.
class FakeConnectivityMonitor implements ConnectivityMonitor {
  FakeConnectivityMonitor({this.online = true});

  bool online;

  @override
  Future<bool> isOnline() async => online;

  @override
  Stream<bool> get onStatusChange => const Stream.empty();
}

/// A test container with [baseOverrides] and retries disabled, so a failing
/// provider fails at once instead of retrying with backoff.
ProviderContainer createContainer({List<Override>? overrides}) {
  return ProviderContainer.test(
    overrides: overrides ?? baseOverrides(),
    retry: noRetry,
  );
}

/// Retry policy for tests.
Duration? noRetry(int retryCount, Object error) => null;

/// Renders at the size of the Figma frames (430×932) instead of the default
/// 800×600 test surface, so full screens fit.
void usePhoneScreen(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(430 * 3, 932 * 3)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Wraps [child] with the app theme and Vietnamese localization.
Widget testApp(Widget child) {
  return MaterialApp(
    theme: AppTheme.light(),
    locale: const Locale('vi'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: child,
  );
}

/// Vietnamese strings, for assertions.
Future<AppLocalizations> loadL10n() =>
    AppLocalizations.delegate.load(const Locale('vi'));

/// An [AsyncValue] that is reloading with [previous] still available, built
/// through a real provider (the constructor for it is internal to Riverpod).
Future<AsyncValue<T>> reloadingWith<T>(T previous) async {
  var first = true;
  final provider = FutureProvider<T>(
    (ref) => first ? Future.value(previous) : Completer<T>().future,
  );
  final container = ProviderContainer.test();
  container.listen(provider, (_, _) {});
  await container.read(provider.future);
  first = false;
  container.invalidate(provider);
  return container.read(provider);
}
