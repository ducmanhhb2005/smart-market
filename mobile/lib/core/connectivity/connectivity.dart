import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Reports whether the device has a network connection.
///
/// "Connected" means a network interface is up, not that the backend is
/// reachable; request failures still surface as `NetworkException`.
abstract interface class ConnectivityMonitor {
  Future<bool> isOnline();

  Stream<bool> get onStatusChange;
}

class ConnectivityPlusMonitor implements ConnectivityMonitor {
  ConnectivityPlusMonitor([Connectivity? connectivity])
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Future<bool> isOnline() async =>
      _isOnline(await _connectivity.checkConnectivity());

  @override
  Stream<bool> get onStatusChange =>
      _connectivity.onConnectivityChanged.map(_isOnline).distinct();

  static bool _isOnline(List<ConnectivityResult> results) =>
      results.any((result) => result != ConnectivityResult.none);
}

final connectivityMonitorProvider = Provider<ConnectivityMonitor>(
  (ref) => ConnectivityPlusMonitor(),
);

/// Whether the device is online. Assumes online until the first check.
final isOnlineProvider = Provider<bool>((ref) {
  return ref.watch(_connectivityStatusProvider).value ?? true;
});

final _connectivityStatusProvider = StreamProvider<bool>((ref) async* {
  final monitor = ref.watch(connectivityMonitorProvider);
  yield await monitor.isOnline();
  yield* monitor.onStatusChange;
});
