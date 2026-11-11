import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/state/query_ref.dart';
import 'package:smart_market/core/state/refresh_signal.dart';

void main() {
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

  test('cancelToken is cancelled when the provider rebuilds', () {
    final tokens = <CancelToken>[];
    final provider = Provider.autoDispose<int>((ref) {
      tokens.add(ref.cancelToken());
      return tokens.length;
    });
    final container = ProviderContainer.test();
    container.listen(provider, (_, _) {});

    container.invalidate(provider);
    container.read(provider);

    expect(tokens, hasLength(2));
    expect(tokens.first.isCancelled, isTrue);
    expect(tokens.last.isCancelled, isFalse);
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

  test('cacheFor: an invalidated, unlistened provider is still released', () {
    fakeAsync((async) {
      var disposals = 0;
      final provider = Provider.autoDispose<int>((ref) {
        ref
          ..cacheFor(const Duration(minutes: 5))
          ..onDispose(() => disposals++);
        return 1;
      });
      final container = ProviderContainer.test();

      container.read(provider);
      container.invalidate(provider);
      container.read(provider);
      async.flushMicrotasks();
      container.listen(provider, (_, _) {}).close();
      async.elapse(const Duration(minutes: 6));

      // Once by the invalidate, once when the cache expired.
      expect(disposals, 2);
    });
  });

  group('refetchOnResume', () {
    late int builds;
    late Completer<int>? next;
    late FutureProvider<int> resumable;
    late ProviderContainer container;

    setUp(() {
      builds = 0;
      next = null;
      resumable = FutureProvider.autoDispose<int>((ref) {
        ref.refetchOnResume();
        builds++;
        return next?.future ?? Future.value(builds);
      });
      container = ProviderContainer.test();
      container.listen(resumable, (_, _) {});
    });

    test('refetches when the refresh signal fires', () async {
      expect(await container.read(resumable.future), 1);

      container.read(refreshSignalProvider.notifier).onConnectionRestored();

      expect(await container.read(resumable.future), 2);
    });

    test('the refetch is a refresh: the shown data stays', () async {
      await container.read(resumable.future);
      next = Completer<int>();

      container.read(refreshSignalProvider.notifier).onConnectionRestored();
      final refetching = container.read(resumable);

      expect(refetching.isRefreshing, isTrue);
      expect(refetching.value, 1);
      next!.complete(2);
    });
  });
}
