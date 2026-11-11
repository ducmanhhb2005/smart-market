import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:smart_market/core/storage/key_value_store.dart';

void main() {
  void usePlatformData(Map<String, Object> data) {
    // In-memory stand-in for the platform plugin (TEST-7).
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(data);
  }

  test('reads stored strings', () async {
    usePlatformData({'settings.locale': 'en'});

    final store = await SharedPreferencesStore.load();

    expect(store.getString('settings.locale'), 'en');
    expect(store.getString('missing'), isNull);
  });

  test('a value stored with another type reads as missing', () async {
    usePlatformData({'settings.theme_mode': 3, 'flag': true});

    final store = await SharedPreferencesStore.load();

    expect(store.getString('settings.theme_mode'), isNull);
    expect(store.getString('flag'), isNull);
  });

  test('writes and removals are persisted', () async {
    usePlatformData({'old': 'value'});
    final store = await SharedPreferencesStore.load();

    await store.setString('active_group.u1', 'g1');
    await store.remove('old');
    final reloaded = await SharedPreferencesStore.load();

    expect(reloaded.getString('active_group.u1'), 'g1');
    expect(reloaded.getString('old'), isNull);
  });

  test('InMemoryKeyValueStore copies its initial values', () async {
    final initial = {'a': '1'};
    final store = InMemoryKeyValueStore(initial);

    await store.setString('a', '2');

    expect(initial['a'], '1');
    expect(store.getString('a'), '2');
  });
}
