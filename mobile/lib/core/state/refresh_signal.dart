import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A counter bumped when shown data is likely stale: the app returns to the
/// foreground after [staleAfter], or the network comes back. Query providers
/// listen to it through `ref.refetchOnResume()`.
///
/// `app/` forwards lifecycle and connectivity changes here; this class has no
/// Flutter binding dependency so it can be unit tested.
class RefreshSignal extends Notifier<int> {
  /// Shorter absences (switching apps for a second) don't refetch.
  static const staleAfter = Duration(seconds: 30);

  DateTime? _hiddenAt;

  @override
  int build() => 0;

  void onAppHidden(DateTime now) => _hiddenAt = now;

  void onAppShown(DateTime now) {
    final hiddenAt = _hiddenAt;
    _hiddenAt = null;
    if (hiddenAt != null && now.difference(hiddenAt) >= staleAfter) state++;
  }

  void onConnectionRestored() => state++;
}

final refreshSignalProvider = NotifierProvider<RefreshSignal, int>(
  RefreshSignal.new,
);
