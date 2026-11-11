import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_market/core/storage/key_value_store.dart';

/// Light, dark or system theme, persisted on the device.
class ThemeModeController extends Notifier<ThemeMode> {
  static const _key = 'settings.theme_mode';

  @override
  ThemeMode build() {
    final stored = ref.watch(keyValueStoreProvider).getString(_key);
    // Unknown or corrupt values fall back to the default (STATE-12).
    return ThemeMode.values.asNameMap()[stored] ?? ThemeMode.light;
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    await ref.read(keyValueStoreProvider).setString(_key, mode.name);
  }
}

final themeModeControllerProvider =
    NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);

/// The app language, persisted on the device. Vietnamese by default.
class LocaleController extends Notifier<Locale> {
  static const _key = 'settings.locale';

  /// Languages with translations in `lib/l10n`.
  static const supportedLocales = [Locale('vi'), Locale('en')];

  static const fallback = Locale('vi');

  @override
  Locale build() {
    final stored = ref.watch(keyValueStoreProvider).getString(_key);
    return supportedLocales
            .where((locale) => locale.languageCode == stored)
            .firstOrNull ??
        fallback;
  }

  Future<void> setLocale(Locale locale) async {
    if (!supportedLocales.contains(locale)) {
      throw ArgumentError.value(locale, 'locale', 'Unsupported locale');
    }
    state = locale;
    await ref.read(keyValueStoreProvider).setString(_key, locale.languageCode);
  }
}

final localeControllerProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);
