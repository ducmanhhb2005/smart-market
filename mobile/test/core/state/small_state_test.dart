import 'package:dio/dio.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/network/api_exception.dart';
import 'package:smart_market/core/settings/app_settings.dart';
import 'package:smart_market/core/state/query_ref.dart';
import 'package:smart_market/core/state/refresh_signal.dart';
import 'package:smart_market/core/state/retry_policy.dart';
import 'package:smart_market/core/storage/key_value_store.dart';

var _builds = 0;
final _resumable = FutureProvider.autoDispose<int>((ref) async {
  ref.refetchOnResume();
  return ++_builds;
});

void main() {
  group('appRetryPolicy', () {
    test('retries transient API errors with backoff, up to the limit', () {
      expect(
        appRetryPolicy(0, const NetworkException()),
        const Duration(milliseconds: 500),
      );
      expect(
        appRetryPolicy(1, const ServerException()),
        const Duration(seconds: 1),
      );
      expect(
        appRetryPolicy(2, const RequestTimeoutException()),
        const Duration(seconds: 2),
      );
      expect(appRetryPolicy(maxRetries, const NetworkException()), isNull);
    });

    test('never retries client errors, auth errors or bugs', () {
      expect(appRetryPolicy(0, const BadRequestException()), isNull);
      expect(appRetryPolicy(0, const UnauthorizedException()), isNull);
      expect(appRetryPolicy(0, const NotFoundException()), isNull);
      expect(appRetryPolicy(0, StateError('bug')), isNull);
      expect(appRetryPolicy(0, const FormatException()), isNull);
    });
  });

  group('RefreshSignal', () {
    late ProviderContainer container;
    final t0 = DateTime(2026, 11, 11, 9);

    setUp(() {
      _builds = 0;
      container = ProviderContainer.test();
    });

    test('refetches after a long absence only', () async {
      container.listen(_resumable, (_, _) {});
      expect(await container.read(_resumable.future), 1);
      final signal = container.read(refreshSignalProvider.notifier);

      signal
        ..onAppHidden(t0)
        ..onAppShown(t0.add(const Duration(seconds: 5)));
      expect(await container.read(_resumable.future), 1);

      signal
        ..onAppHidden(t0)
        ..onAppShown(t0.add(RefreshSignal.staleAfter));
      expect(await container.read(_resumable.future), 2);
    });

    test('refetches when the connection comes back', () async {
      container.listen(_resumable, (_, _) {});
      await container.read(_resumable.future);

      container.read(refreshSignalProvider.notifier).onConnectionRestored();

      expect(await container.read(_resumable.future), 2);
    });
  });

  group('settings', () {
    ProviderContainer withStore(Map<String, String> values) {
      return ProviderContainer.test(
        overrides: [
          keyValueStoreProvider.overrideWithValue(
            InMemoryKeyValueStore(values),
          ),
        ],
      );
    }

    test('defaults: light theme, Vietnamese', () {
      final container = withStore({});

      expect(container.read(themeModeControllerProvider), ThemeMode.light);
      expect(container.read(localeControllerProvider), const Locale('vi'));
    });

    test('corrupt stored values fall back to defaults', () {
      final container = withStore({
        'settings.theme_mode': 'purple',
        'settings.locale': 'xx',
      });

      expect(container.read(themeModeControllerProvider), ThemeMode.light);
      expect(container.read(localeControllerProvider), const Locale('vi'));
    });

    test('changes are persisted', () async {
      final store = InMemoryKeyValueStore();
      final container = ProviderContainer.test(
        overrides: [keyValueStoreProvider.overrideWithValue(store)],
      );

      await container
          .read(themeModeControllerProvider.notifier)
          .setThemeMode(ThemeMode.dark);
      await container
          .read(localeControllerProvider.notifier)
          .setLocale(const Locale('en'));

      expect(store.getString('settings.theme_mode'), 'dark');
      expect(store.getString('settings.locale'), 'en');
      expect(container.read(themeModeControllerProvider), ThemeMode.dark);
    });

    test('rejects unsupported locales', () {
      final container = withStore({});

      expect(
        () => container
            .read(localeControllerProvider.notifier)
            .setLocale(const Locale('fr')),
        throwsArgumentError,
      );
    });
  });

  group('QueryRef', () {
    test('cancelToken is cancelled on dispose', () async {
      late final CancelToken token;
      final provider = Provider.autoDispose<int>((ref) {
        token = ref.cancelToken();
        return 1;
      });
      final container = ProviderContainer.test();
      final subscription = container.listen(provider, (_, _) {});

      subscription.close();
      await container.pump();

      expect(token.isCancelled, isTrue);
    });

    test('cacheFor keeps the value after the last listener leaves', () {
      fakeAsync((async) {
        var builds = 0;
        final provider = Provider.autoDispose<int>((ref) {
          ref.cacheFor(const Duration(minutes: 5));
          return ++builds;
        });
        final container = ProviderContainer.test();

        container.listen(provider, (_, _) {}).close();
        async.elapse(const Duration(minutes: 1));
        expect(container.read(provider), 1);

        container.listen(provider, (_, _) {}).close();
        async.elapse(const Duration(minutes: 6));
        expect(container.read(provider), 2);
      });
    });
  });
}
