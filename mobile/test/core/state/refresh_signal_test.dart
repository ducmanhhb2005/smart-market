import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/state/refresh_signal.dart';

void main() {
  late ProviderContainer container;
  late RefreshSignal signal;
  final t0 = DateTime(2026, 11, 11, 9);

  setUp(() {
    container = ProviderContainer.test();
    signal = container.read(refreshSignalProvider.notifier);
  });

  int count() => container.read(refreshSignalProvider);

  test('a short trip to another app does not signal', () {
    signal
      ..onAppHidden(t0)
      ..onAppShown(t0.add(const Duration(seconds: 5)));

    expect(count(), 0);
  });

  test('coming back after staleAfter signals once', () {
    signal
      ..onAppHidden(t0)
      ..onAppShown(t0.add(RefreshSignal.staleAfter))
      ..onAppShown(t0.add(const Duration(hours: 1)));

    expect(count(), 1);
  });

  test('being shown without having been hidden does not signal', () {
    signal.onAppShown(t0);

    expect(count(), 0);
  });

  test('the connection coming back signals', () {
    signal.onConnectionRestored();

    expect(count(), 1);
  });
}
