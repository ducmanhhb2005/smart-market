import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_market/core/network/network.dart';
import 'package:smart_market/core/state/refresh_signal.dart';

/// Helpers for query providers (STATE-2..STATE-11).
extension QueryRef on Ref {
  /// A [CancelToken] cancelled when this provider is disposed or rebuilt, so
  /// leaving a screen cancels its requests (STATE-11).
  CancelToken cancelToken() {
    final token = CancelToken();
    onDispose(token.cancel);
    return token;
  }

  /// Keeps an `autoDispose` provider's value for [duration] after the last
  /// listener leaves. For reference data that rarely changes (STATE-10).
  void cacheFor(Duration duration) {
    final link = keepAlive();
    Timer? timer;
    onCancel(() => timer = Timer(duration, link.close));
    onResume(() => timer?.cancel());
    onDispose(() => timer?.cancel());
  }

  /// Refetches this provider when the app comes back to the foreground after
  /// a while or the network comes back, so data edited by other family
  /// members shows up (NFR: sync between members).
  ///
  /// Invalidates instead of watching, so the refetch counts as a refresh:
  /// the shown data stays on screen meanwhile (see `AsyncValueView`).
  void refetchOnResume() =>
      listen(refreshSignalProvider, (_, _) => invalidateSelf());
}
