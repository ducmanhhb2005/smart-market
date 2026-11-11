import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/settings/app_settings.dart';
import 'package:smart_market/core/storage/key_value_store.dart';

void main() {
  ProviderContainer withStore(KeyValueStore store) {
    return ProviderContainer.test(
      overrides: [keyValueStoreProvider.overrideWithValue(store)],
    );
  }

  test('defaults: light theme, Vietnamese', () {
    final container = withStore(InMemoryKeyValueStore());

    expect(container.read(themeModeControllerProvider), ThemeMode.light);
    expect(container.read(localeControllerProvider), const Locale('vi'));
  });

  test('corrupt stored values fall back to defaults', () {
    final container = withStore(
      InMemoryKeyValueStore({
        'settings.theme_mode': 'purple',
        'settings.locale': 'xx',
      }),
    );

    expect(container.read(themeModeControllerProvider), ThemeMode.light);
    expect(container.read(localeControllerProvider), const Locale('vi'));
  });

  test('changes are persisted', () async {
    final store = InMemoryKeyValueStore();
    final container = withStore(store);

    await container
        .read(themeModeControllerProvider.notifier)
        .setThemeMode(ThemeMode.dark);
    await container
        .read(localeControllerProvider.notifier)
        .setLocale(const Locale('en'));

    expect(store.getString('settings.theme_mode'), 'dark');
    expect(store.getString('settings.locale'), 'en');
    expect(container.read(themeModeControllerProvider), ThemeMode.dark);
    expect(withStore(store).read(localeControllerProvider), const Locale('en'));
  });

  test('rejects unsupported locales', () {
    final container = withStore(InMemoryKeyValueStore());

    expect(
      () => container
          .read(localeControllerProvider.notifier)
          .setLocale(const Locale('fr')),
      throwsArgumentError,
    );
  });
}
