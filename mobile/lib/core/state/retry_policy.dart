import 'package:flutter_riverpod/misc.dart';
import 'package:smart_market/core/network/api_exception.dart';

/// Retry policy for every provider, set once on the `ProviderScope` (STATE-13).
///
/// Retries only transient API failures (offline, timeout, 5xx), up to
/// [maxRetries] times with exponential backoff. A 4xx, an auth error or a bug
/// fails at once: retrying can't fix it.
Duration? appRetryPolicy(int retryCount, Object error) {
  // A dependency failed; that provider retries itself.
  if (error is ProviderException) return null;
  if (error is! ApiException || !error.isRetryable) return null;
  if (retryCount >= maxRetries) return null;
  return _baseDelay * (1 << retryCount);
}

/// How many times a transient failure is retried.
const maxRetries = 3;

const _baseDelay = Duration(milliseconds: 500);
