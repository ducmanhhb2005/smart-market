import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_market/core/auth/auth_tokens.dart';
import 'package:smart_market/core/auth/token_storage.dart';
import 'package:smart_market/core/storage/key_value_store.dart';

class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

const _key = 'auth.tokens';
const _stored = '{"accessToken":"a1","refreshToken":"r1"}';

void main() {
  late _MockSecureStorage platform;
  late Map<String, String> keystore;

  setUp(() {
    platform = _MockSecureStorage();
    keystore = {};
    when(() => platform.read(key: any(named: 'key'))).thenAnswer(
      (call) async => keystore[call.namedArguments[#key]! as String],
    );
    when(
      () => platform.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((call) async {
      keystore[call.namedArguments[#key]! as String] =
          call.namedArguments[#value]! as String;
    });
    when(() => platform.delete(key: any(named: 'key'))).thenAnswer(
      (call) async => keystore.remove(call.namedArguments[#key]! as String),
    );
  });

  const tokens = AuthTokens(accessToken: 'a1', refreshToken: 'r1');

  test('on iOS, tokens never leave the device through a backup', () {
    expect(
      SecureTokenStorage.keychain.iOptions.accessibility,
      KeychainAccessibility.first_unlock_this_device,
    );
  });

  test('reads null when nothing is stored', () async {
    expect(await SecureTokenStorage(platform).read(), isNull);
  });

  test('write stores the pair in one value; a new instance reads it', () async {
    await SecureTokenStorage(platform).write(tokens);

    expect(keystore, {_key: _stored});
    verify(
      () => platform.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).called(1);
    expect(await SecureTokenStorage(platform).read(), tokens);
  });

  for (final corrupt in ['not json', '{"accessToken":"a1"}', '[1, 2]']) {
    test('an unreadable value ($corrupt) reads as signed out', () async {
      keystore[_key] = corrupt;

      expect(await SecureTokenStorage(platform).read(), isNull);
      expect(keystore, isEmpty);
    });
  }

  test('reads the keystore once, then serves the cached copy', () async {
    keystore[_key] = _stored;
    final storage = SecureTokenStorage(platform);

    await storage.read();
    await storage.read();

    verify(() => platform.read(key: _key)).called(1);
  });

  group('a sign-out while the keystore is busy wins', () {
    // The plugins run keystore calls in order, so a delete queued after a
    // write or read leaves the keystore empty; memory must agree.

    test('clear during a write: stays signed out', () async {
      final writing = Completer<void>();
      when(
        () => platform.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
        ),
      ).thenAnswer((call) async {
        keystore[call.namedArguments[#key]! as String] =
            call.namedArguments[#value]! as String;
        await writing.future;
      });
      final storage = SecureTokenStorage(platform);

      final write = storage.write(tokens);
      await storage.clear();
      writing.complete();
      await write;

      expect(await storage.read(), isNull);
    });

    test('clear during the first read: stays signed out', () async {
      keystore[_key] = _stored;
      final reading = Completer<void>();
      when(() => platform.read(key: any(named: 'key')))
          .thenAnswer((call) async {
            final value = keystore[call.namedArguments[#key]! as String];
            await reading.future;
            return value;
          });
      final storage = SecureTokenStorage(platform);

      final read = storage.read();
      await storage.clear();
      reading.complete();

      expect(await read, isNull);
      expect(await storage.read(), isNull);
    });

    test('a sign-in after the clear is kept', () async {
      final storage = SecureTokenStorage(platform);
      await storage.write(tokens);
      await storage.clear();

      const next = AuthTokens(accessToken: 'a2', refreshToken: 'r2');
      await storage.write(next);

      expect(await storage.read(), next);
    });
  });

  test('clear deletes both tokens and the cached copy', () async {
    final storage = SecureTokenStorage(platform);
    await storage.write(tokens);

    await storage.clear();

    expect(keystore, isEmpty);
    expect(await storage.read(), isNull);
  });

  test('an unreadable keystore signs out instead of crashing', () async {
    keystore[_key] = _stored;
    when(() => platform.read(key: any(named: 'key')))
        .thenThrow(PlatformException(code: 'BadPaddingException'));
    final storage = SecureTokenStorage(platform);

    expect(await storage.read(), isNull);
    expect(keystore, isEmpty);
  });

  test('clear survives a keystore that fails to delete', () async {
    when(() => platform.delete(key: any(named: 'key')))
        .thenThrow(PlatformException(code: 'KeystoreError'));
    final storage = SecureTokenStorage(platform);
    await storage.write(tokens);

    await storage.clear();

    expect(await storage.read(), isNull);
  });

  test('tokens a failed delete left behind are not restored next launch, '
      'and are deleted then', () async {
    final markers = InMemoryKeyValueStore();
    var deleteFails = true;
    when(() => platform.delete(key: any(named: 'key')))
        .thenAnswer((call) async {
          if (deleteFails) throw PlatformException(code: 'KeystoreError');
          keystore.remove(call.namedArguments[#key]! as String);
        });
    final firstLaunch = SecureTokenStorage(platform, markers);
    await firstLaunch.write(tokens);
    await firstLaunch.clear();
    expect(keystore, isNotEmpty);

    deleteFails = false;
    final nextLaunch = SecureTokenStorage(platform, markers);

    expect(await nextLaunch.read(), isNull);
    expect(keystore, isEmpty);
    // A new sign-in works normally afterwards.
    await nextLaunch.write(tokens);
    expect(await SecureTokenStorage(platform, markers).read(), tokens);
  });

  test('a failed write keeps memory and keystore in sync', () async {
    when(
      () => platform.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenThrow(PlatformException(code: 'KeystoreError'));
    final storage = SecureTokenStorage(platform);

    await expectLater(storage.write(tokens), throwsA(isA<PlatformException>()));

    expect(await storage.read(), isNull);
  });

  test('AuthTokens never prints the tokens', () {
    expect(tokens.toString(), isNot(contains('a1')));
    expect(tokens.toString(), isNot(contains('r1')));
  });
}
