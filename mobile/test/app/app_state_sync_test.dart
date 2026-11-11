import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/app/app_state_sync.dart';
import 'package:smart_market/core/state/state.dart';

import '../support/test_app.dart';

/// Records what [AppStateSync] forwards.
class _SpySignal extends RefreshSignal {
  final calls = <String>[];

  @override
  void onAppHidden(DateTime now) => calls.add('hidden');

  @override
  void onAppShown(DateTime now) => calls.add('shown');

  @override
  void onConnectionRestored() => calls.add('restored');
}

void main() {
  late _SpySignal signal;
  late FakeConnectivityMonitor connectivity;

  Future<void> pumpSync(WidgetTester tester) async {
    signal = _SpySignal();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...baseOverrides(connectivity: connectivity),
          refreshSignalProvider.overrideWith(() => signal),
        ],
        child: const AppStateSync(child: SizedBox()),
      ),
    );
    await tester.pump();
  }

  setUp(() => connectivity = FakeConnectivityMonitor());

  // The status goes through a stream and two providers: a few turns.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump();
    }
  }

  testWidgets('forwards the app going to the background and back', (
    tester,
  ) async {
    await pumpSync(tester);

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }

    expect(signal.calls, ['hidden', 'shown']);
  });

  testWidgets('only a regained connection refetches', (tester) async {
    await pumpSync(tester);

    connectivity.emit(online: false);
    await settle(tester);
    expect(signal.calls, isEmpty);

    connectivity.emit(online: true);
    await settle(tester);
    expect(signal.calls, ['restored']);

    // Still online: nothing new.
    connectivity.emit(online: true);
    await settle(tester);
    expect(signal.calls, ['restored']);
  });

  testWidgets('starting offline, then connecting, refetches once', (
    tester,
  ) async {
    connectivity = FakeConnectivityMonitor(online: false);
    await pumpSync(tester);
    expect(signal.calls, isEmpty);

    connectivity.emit(online: true);
    await settle(tester);

    expect(signal.calls, ['restored']);
  });
}
