import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_market/core/connectivity/connectivity.dart';

class _MockConnectivity extends Mock implements Connectivity {}

/// Lets stream events and provider updates go through.
Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 10));

class _StreamMonitor implements ConnectivityMonitor {
  // Single-subscription: buffers changes until the provider subscribes.
  final controller = StreamController<bool>();
  final initial = Completer<bool>();

  @override
  Future<bool> isOnline() => initial.future;

  @override
  Stream<bool> get onStatusChange => controller.stream;

  Future<void> close() => controller.close();
}

void main() {
  group('ConnectivityPlusMonitor', () {
    late _MockConnectivity connectivity;

    setUp(() => connectivity = _MockConnectivity());

    test('online when any interface is up', () async {
      when(connectivity.checkConnectivity).thenAnswer(
        (_) async => [ConnectivityResult.none, ConnectivityResult.wifi],
      );

      expect(await ConnectivityPlusMonitor(connectivity).isOnline(), isTrue);
    });

    test('offline when no interface is up', () async {
      when(connectivity.checkConnectivity)
          .thenAnswer((_) async => [ConnectivityResult.none]);

      expect(await ConnectivityPlusMonitor(connectivity).isOnline(), isFalse);
    });

    test('status changes are mapped and deduplicated', () async {
      when(() => connectivity.onConnectivityChanged).thenAnswer(
        (_) => Stream.fromIterable([
          [ConnectivityResult.wifi],
          [ConnectivityResult.mobile],
          [ConnectivityResult.none],
          [ConnectivityResult.wifi],
        ]),
      );

      final statuses = await ConnectivityPlusMonitor(connectivity)
          .onStatusChange
          .toList();

      expect(statuses, [true, false, true]);
    });
  });

  test('isOnlineProvider assumes online, then follows the monitor', () async {
    final monitor = _StreamMonitor();
    addTearDown(monitor.close);
    final container = ProviderContainer.test(
      overrides: [connectivityMonitorProvider.overrideWithValue(monitor)],
    );
    container.listen(isOnlineProvider, (_, _) {});

    expect(container.read(isOnlineProvider), isTrue);

    monitor.initial.complete(false);
    await _settle();
    expect(container.read(isOnlineProvider), isFalse);

    monitor.controller.add(true);
    await _settle();
    expect(container.read(isOnlineProvider), isTrue);
  });
}
