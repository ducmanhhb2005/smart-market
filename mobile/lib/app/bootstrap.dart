import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:smart_market/app/app.dart';
// The composition root wires auth internals the core/auth barrel keeps
// private on purpose (storage, providers to override), so it imports them
// directly (FS-4 deviation).
import 'package:smart_market/core/auth/auth_providers.dart';
import 'package:smart_market/core/auth/fresh_install.dart';
import 'package:smart_market/core/auth/token_storage.dart';
import 'package:smart_market/core/config/app_config.dart';
import 'package:smart_market/core/logging/app_logger.dart';
import 'package:smart_market/core/state/state.dart';
import 'package:smart_market/core/storage/key_value_store.dart';

/// Starts the app: global error handlers, configuration, persisted client
/// state, then the one [ProviderScope] (STATE-1).
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    AppLogger.error(
      'Flutter framework error',
      error: details.exception,
      stackTrace: details.stack,
    );
  };
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    AppLogger.error('Uncaught error', error: error, stackTrace: stackTrace);
    return true;
  };

  final config = AppConfig.fromEnvironment();
  final keyValueStore = await SharedPreferencesStore.load();
  // Fake sessions don't survive a restart, so don't persist their tokens.
  final TokenStorage tokenStorage = config.useFakeApi
      ? InMemoryTokenStorage()
      : SecureTokenStorage(const FlutterSecureStorage(), keyValueStore);
  await clearTokensOnFreshInstall(keyValueStore, tokenStorage);
  await initializeDateFormatting();

  runApp(
    ProviderScope(
      retry: appRetryPolicy,
      overrides: [
        appConfigProvider.overrideWithValue(config),
        keyValueStoreProvider.overrideWithValue(keyValueStore),
        tokenStorageProvider.overrideWithValue(tokenStorage),
      ],
      child: const App(),
    ),
  );
}
