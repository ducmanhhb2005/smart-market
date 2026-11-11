import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_market/core/auth/auth_tokens.dart';
import 'package:smart_market/core/auth/token_storage.dart';

class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

const _accessKey = 'auth.access_token';
const _refreshKey = 'auth.refresh_token';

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

  test('reads null when nothing is stored', () async {
    expect(await SecureTokenStorage(platform).read(), isNull);
  });

  test('write persists both tokens; a new instance reads them', () async {
    await SecureTokenStorage(platform).write(tokens);

    expect(keystore, {_accessKey: 'a1', _refreshKey: 'r1'});
    expect(await SecureTokenStorage(platform).read(), tokens);
  });

  test('half a token pair reads as signed out', () async {
    keystore[_accessKey] = 'a1';

    expect(await SecureTokenStorage(platform).read(), isNull);
  });

  test('reads the keystore once, then serves the cached copy', () async {
    keystore.addAll({_accessKey: 'a1', _refreshKey: 'r1'});
    final storage = SecureTokenStorage(platform);

    await storage.read();
    await storage.read();

    verify(() => platform.read(key: _accessKey)).called(1);
  });

  test('clear deletes both tokens and the cached copy', () async {
    final storage = SecureTokenStorage(platform);
    await storage.write(tokens);

    await storage.clear();

    expect(keystore, isEmpty);
    expect(await storage.read(), isNull);
  });

  test('an unreadable keystore signs out instead of crashing', () async {
    keystore.addAll({_accessKey: 'a1', _refreshKey: 'r1'});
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

  test('AuthTokens never prints the tokens', () {
    expect(tokens.toString(), isNot(contains('a1')));
    expect(tokens.toString(), isNot(contains('r1')));
  });
}
