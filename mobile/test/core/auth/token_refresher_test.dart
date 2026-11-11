import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/auth/auth_tokens.dart';
import 'package:smart_market/core/auth/token_refresher.dart';
import 'package:smart_market/core/auth/token_storage.dart';
import 'package:smart_market/core/network/api_exception.dart';

void main() {
  const initial = AuthTokens(
    accessToken: 'access-1',
    refreshToken: 'refresh-1',
  );
  const rotated = AuthTokens(
    accessToken: 'access-2',
    refreshToken: 'refresh-2',
  );

  late InMemoryTokenStorage storage;
  late List<String> exchangedWith;
  late int expiredEvents;
  late Future<AuthTokens> Function(String refreshToken) exchange;

  TokenRefresher refresher() => TokenRefresher(
    storage: storage,
    exchange: (refreshToken) {
      exchangedWith.add(refreshToken);
      return exchange(refreshToken);
    },
    onSessionExpired: () => expiredEvents++,
  );

  setUp(() {
    storage = InMemoryTokenStorage(initial);
    exchangedWith = [];
    expiredEvents = 0;
    exchange = (_) async => rotated;
  });

  test('exchanges the refresh token and stores the rotated pair', () async {
    final tokens = await refresher().refresh(staleAccessToken: 'access-1');

    expect(tokens, rotated);
    expect(await storage.read(), rotated);
    expect(exchangedWith, ['refresh-1']);
  });

  test('a logout during the exchange is not undone by its result', () async {
    final gate = Completer<AuthTokens>();
    exchange = (_) => gate.future;

    final pending = refresher().refresh(staleAccessToken: 'access-1');
    await Future<void>.delayed(Duration.zero);
    await storage.clear();
    gate.complete(rotated);

    expect(await pending, isNull);
    expect(await storage.read(), isNull);
    expect(expiredEvents, 0);
  });

  test('concurrent refreshes exchange the token only once', () async {
    final gate = Completer<AuthTokens>();
    exchange = (_) => gate.future;
    final subject = refresher();

    final results = [
      for (var i = 0; i < 3; i++) subject.refresh(staleAccessToken: 'access-1'),
    ];
    gate.complete(rotated);

    expect(await Future.wait(results), [rotated, rotated, rotated]);
    // Reusing refresh-1 would make the backend revoke the session.
    expect(exchangedWith, ['refresh-1']);
  });

  test(
    'a request older than several rotations gets the latest tokens',
    () async {
      const third = AuthTokens(accessToken: 'access-3', refreshToken: 'r-3');
      exchange = (refreshToken) async =>
          refreshToken == 'refresh-1' ? rotated : third;
      final subject = refresher();
      await subject.refresh(staleAccessToken: 'access-1');
      await subject.refresh(staleAccessToken: 'access-2');

      final tokens = await subject.refresh(staleAccessToken: 'access-1');

      expect(tokens, third);
      expect(exchangedWith, ['refresh-1', 'refresh-2']);
    },
  );

  test("another session's tokens are never used for an old request", () async {
    // Signed out, then in again (maybe as someone else): not a rotation.
    const otherSession = AuthTokens(accessToken: 'b-1', refreshToken: 'rb-1');
    await storage.write(otherSession);

    final tokens = await refresher().refresh(staleAccessToken: 'access-1');

    expect(tokens, isNull);
    expect(await storage.read(), otherSession);
    expect(exchangedWith, isEmpty);
    expect(expiredEvents, 0);
  });

  test('a new session started during the exchange keeps its tokens', () async {
    const otherSession = AuthTokens(accessToken: 'b-1', refreshToken: 'rb-1');
    final gate = Completer<AuthTokens>();
    exchange = (_) => gate.future;

    final pending = refresher().refresh(staleAccessToken: 'access-1');
    await Future<void>.delayed(Duration.zero);
    await storage.write(otherSession);
    gate.complete(rotated);

    expect(await pending, isNull);
    expect(await storage.read(), otherSession);
  });

  test('returns null without tokens', () async {
    await storage.clear();

    expect(await refresher().refresh(staleAccessToken: 'access-1'), isNull);
    expect(exchangedWith, isEmpty);
  });

  for (final code in [
    ApiErrorCodes.invalidRefreshToken,
    ApiErrorCodes.tokenReuseDetected,
  ]) {
    test(
      'ends the session when the backend rejects the token ($code)',
      () async {
        exchange = (_) => throw UnauthorizedException(code: code);

        final tokens = await refresher().refresh(staleAccessToken: 'access-1');

        expect(tokens, isNull);
        expect(await storage.read(), isNull);
        expect(expiredEvents, 1);
      },
    );
  }

  test('a rejection that arrives after a logout and a new sign-in leaves the '
      'new session alone', () async {
    const otherSession = AuthTokens(accessToken: 'b-1', refreshToken: 'rb-1');
    final gate = Completer<AuthTokens>();
    exchange = (_) => gate.future;

    final pending = refresher().refresh(staleAccessToken: 'access-1');
    await Future<void>.delayed(Duration.zero);
    await storage.write(otherSession);
    gate.completeError(
      const UnauthorizedException(code: ApiErrorCodes.invalidRefreshToken),
    );

    expect(await pending, isNull);
    expect(await storage.read(), otherSession);
    // Not "your session expired": the user didn't lose the current session.
    expect(expiredEvents, 0);
  });

  test('keeps the session on transient failures', () async {
    exchange = (_) => throw const NetworkException();

    await expectLater(
      refresher().refresh(staleAccessToken: 'access-1'),
      throwsA(isA<NetworkException>()),
    );
    expect(await storage.read(), initial);
    expect(expiredEvents, 0);
  });

  test('a cancelled refresh is rethrown and keeps the session', () async {
    exchange = (_) async => throw const CancelledException();

    await expectLater(
      refresher().refresh(staleAccessToken: 'access-1'),
      throwsA(isA<CancelledException>()),
    );
    expect(await storage.read(), initial);
    expect(expiredEvents, 0);
  });

  test('replays only requests from the last 32 rotations', () async {
    final tokenRefresher = refresher();
    var n = 1;
    exchange = (_) async =>
        AuthTokens(accessToken: 'access-${n + 1}', refreshToken: 'r-${n + 1}');
    // 33 rotations: access-1 → access-2 → ... → access-34.
    for (; n <= 33; n++) {
      await tokenRefresher.refresh(staleAccessToken: 'access-$n');
    }
    expect((await storage.read())!.accessToken, 'access-34');

    // Still remembered: replayed with the current token, no new exchange.
    final recent = await tokenRefresher.refresh(staleAccessToken: 'access-2');
    expect(recent?.accessToken, 'access-34');
    // Forgotten: not replayed, rather than guessing it was this session's.
    expect(await tokenRefresher.refresh(staleAccessToken: 'access-1'), isNull);
    expect(exchangedWith, hasLength(33));
    expect(await storage.read(), isNotNull);
  });

  test('a failed refresh does not block the next one', () async {
    var attempt = 0;
    exchange = (_) async {
      if (attempt++ == 0) throw const NetworkException();
      return rotated;
    };
    final subject = refresher();

    await expectLater(
      subject.refresh(staleAccessToken: 'access-1'),
      throwsA(isA<NetworkException>()),
    );
    expect(await subject.refresh(staleAccessToken: 'access-1'), rotated);
  });
}
