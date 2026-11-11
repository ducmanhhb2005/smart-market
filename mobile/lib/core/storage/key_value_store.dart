import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Small non-secret key/value persistence for client state (theme, locale,
/// active group). Never for tokens (SEC-1). Reads are synchronous: values are
/// loaded once at startup.
abstract interface class KeyValueStore {
  String? getString(String key);

  Future<void> setString(String key, String value);

  Future<void> remove(String key);
}

/// [KeyValueStore] backed by `shared_preferences`.
class SharedPreferencesStore implements KeyValueStore {
  SharedPreferencesStore(this._preferences);

  /// Loads the stored values. Call once in `bootstrap()`.
  static Future<SharedPreferencesStore> load() async {
    return SharedPreferencesStore(
      await SharedPreferencesWithCache.create(
        cacheOptions: const SharedPreferencesWithCacheOptions(),
      ),
    );
  }

  final SharedPreferencesWithCache _preferences;

  @override
  String? getString(String key) {
    // A value stored with another type by an older version reads as missing.
    final value = _preferences.get(key);
    return value is String ? value : null;
  }

  @override
  Future<void> setString(String key, String value) =>
      _preferences.setString(key, value);

  @override
  Future<void> remove(String key) => _preferences.remove(key);
}

/// [KeyValueStore] kept in memory. For tests.
class InMemoryKeyValueStore implements KeyValueStore {
  InMemoryKeyValueStore([Map<String, String>? values]) : _values = {...?values};

  final Map<String, String> _values;

  @override
  String? getString(String key) => _values[key];

  @override
  Future<void> setString(String key, String value) async =>
      _values[key] = value;

  @override
  Future<void> remove(String key) async => _values.remove(key);
}

/// The app's [KeyValueStore]. Overridden in `bootstrap()` and in tests.
final keyValueStoreProvider = Provider<KeyValueStore>(
  (ref) => throw UnimplementedError(
    'keyValueStoreProvider must be overridden in bootstrap() or in the test.',
  ),
);
