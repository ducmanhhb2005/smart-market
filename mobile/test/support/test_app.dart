import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/app/app.dart';
import 'package:smart_market/app/router/app_router.dart';
import 'package:smart_market/core/auth/auth_providers.dart';
import 'package:smart_market/core/auth/auth_tokens.dart';
import 'package:smart_market/core/auth/fake_auth_backend.dart';
import 'package:smart_market/core/auth/token_storage.dart';
import 'package:smart_market/core/config/app_config.dart';
import 'package:smart_market/core/connectivity/connectivity.dart';
import 'package:smart_market/core/network/api_exception.dart';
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

/// A [ConnectivityMonitor] driven by the test: [online] is the status at
/// startup, [emit] a later change.
class FakeConnectivityMonitor implements ConnectivityMonitor {
  FakeConnectivityMonitor({this.online = true});

  bool online;
  // Single-subscription: buffers changes until the provider subscribes.
  final _changes = StreamController<bool>();

  void emit({required bool online}) {
    this.online = online;
    _changes.add(online);
  }

  @override
  Future<bool> isOnline() async => online;

  @override
  Stream<bool> get onStatusChange => _changes.stream;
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

/// The worst layout case to check overflow fixes against (TEST-4): a small
/// phone (320×568) with the system text size at 200%.
void useSmallScreenWithLargeText(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(320 * 2, 568 * 2)
    ..devicePixelRatio = 2;
  tester.platformDispatcher.textScaleFactorTestValue = 2;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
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

/// The [AsyncValue]s a provider goes through after showing [previous], built
/// through a real provider (their constructors are internal to Riverpod).
///
/// - [refreshingWith]: refetching the same input (invalidate, pull-to-refresh).
/// - [reloadingWith]: refetching because a watched input changed.
/// - [failedRefreshWith]: a refresh that failed.
Future<AsyncValue<T>> refreshingWith<T>(T previous) =>
    _afterFirstValue(previous, (container, provider, _) {
      container.invalidate(provider);
    });

Future<AsyncValue<T>> reloadingWith<T>(T previous) =>
    _afterFirstValue(previous, (container, _, input) {
      container.read(input.notifier).bump();
    });

Future<AsyncValue<T>> failedRefreshWith<T>(T previous) => _afterFirstValue(
  previous,
  (container, provider, _) => container.invalidate(provider),
  next: () => Future.error(const NetworkException()),
);

Future<AsyncValue<T>> _afterFirstValue<T>(
  T previous,
  void Function(
    ProviderContainer container,
    FutureProvider<T> provider,
    NotifierProvider<_Counter, int> input,
  )
  change, {
  Future<T> Function()? next,
}) async {
  final input = NotifierProvider<_Counter, int>(_Counter.new);
  var first = true;
  final provider = FutureProvider<T>((ref) {
    ref.watch(input);
    if (first) return Future.value(previous);
    return next?.call() ?? Completer<T>().future;
  });
  final container = ProviderContainer.test(retry: noRetry);
  container.listen(provider, (_, _) {});
  await container.read(provider.future);
  first = false;
  change(container, provider, input);
  if (next != null) {
    await container.read(provider.future).then((_) {}, onError: (Object _) {});
  }
  return container.read(provider);
}

/// A retry (invalidate) still running after the provider failed. With
/// [previous], the provider showed that data before failing a refresh.
Future<AsyncValue<T>> retryingAfterError<T extends Object>({
  T? previous,
}) async {
  var calls = 0;
  final failures = previous == null ? 1 : 2;
  final provider = FutureProvider<T>((ref) {
    calls++;
    if (calls == 1 && previous != null) return Future.value(previous);
    if (calls <= failures) return Future.error(const NetworkException());
    return Completer<T>().future;
  });
  final container = ProviderContainer.test(retry: noRetry);
  container.listen(provider, (_, _) {});
  Future<void> settle() =>
      container.read(provider.future).then((_) {}, onError: (Object _) {});

  await settle();
  if (previous != null) {
    container.invalidate(provider);
    await settle();
  }
  container.invalidate(provider);
  return container.read(provider);
}

/// A refresh of [previous] that failed and is waiting for the retry policy
/// to try again (the state the app's `appRetryPolicy` produces).
Future<AsyncValue<T>> retryingRefreshWith<T extends Object>(T previous) async {
  var calls = 0;
  final provider = FutureProvider<T>((ref) {
    calls++;
    if (calls == 1) return Future.value(previous);
    return Future.error(const NetworkException());
  });
  final container = ProviderContainer.test(
    retry: (count, _) => count == 0 ? const Duration(days: 1) : null,
  );
  container.listen(provider, (_, _) {});
  await container.read(provider.future);

  container.invalidate(provider);
  container.read(provider);
  while (!container.read(provider).retrying) {
    await Future<void>.delayed(Duration.zero);
  }
  return container.read(provider);
}

class _Counter extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

/// Pumps the whole app (router, shell, real screens) with [baseOverrides]
/// on a phone-sized screen, for flows across screens.
///
/// With [signedIn], the demo account's session is stored first, so the app
/// starts signed in. [location] is opened after startup. Providers fail at
/// once unless [retry] is given (e.g. the app's `appRetryPolicy`).
Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  FakeAuthBackend? authBackend,
  List<Override> overrides = const [],
  bool signedIn = false,
  String? location,
  Duration? Function(int retryCount, Object error) retry = noRetry,
}) async {
  usePhoneScreen(tester);
  final backend = authBackend ?? FakeAuthBackend.seeded(latency: Duration.zero);
  final storage = InMemoryTokenStorage();
  if (signedIn) {
    final tokens = await tester.runAsync(
      () => backend.login(
        FakeAuthBackend.demoEmail,
        FakeAuthBackend.demoPassword,
      ),
    );
    await storage.write(
      AuthTokens(
        accessToken: tokens!.accessToken,
        refreshToken: tokens.refreshToken,
      ),
    );
  }

  final container = ProviderContainer(
    overrides: [
      ...baseOverrides(authBackend: backend, tokenStorage: storage),
      ...overrides,
    ],
    retry: retry,
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const App()),
  );
  await tester.pumpAndSettle();

  if (location != null) {
    container.read(routerProvider).go(location);
    await tester.pumpAndSettle();
  }
  return container;
}

/// The text field under the label [label] (`AppTextField`).
Finder fieldLabelled(String label) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first,
  matching: find.byType(TextFormField),
);
