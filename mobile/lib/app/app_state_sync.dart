import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_market/core/connectivity/connectivity.dart';
import 'package:smart_market/core/state/refresh_signal.dart';

/// Forwards app lifecycle and connectivity changes to [RefreshSignal], so
/// query providers using `ref.refetchOnResume()` refetch stale data.
class AppStateSync extends ConsumerStatefulWidget {
  const AppStateSync({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppStateSync> createState() => _AppStateSyncState();
}

class _AppStateSyncState extends ConsumerState<AppStateSync> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => _signal.onAppHidden(DateTime.now()),
      onShow: () => _signal.onAppShown(DateTime.now()),
    );
  }

  RefreshSignal get _signal => ref.read(refreshSignalProvider.notifier);

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(isOnlineProvider, (wasOnline, isOnline) {
      if (wasOnline == false && isOnline) _signal.onConnectionRestored();
    });
    return widget.child;
  }
}
