import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_market/core/network/api_exception.dart';
import 'package:smart_market/core/state/retry_policy.dart';

void main() {
  test('retries transient API errors with backoff, up to the limit', () {
    expect(
      appRetryPolicy(0, const NetworkException()),
      const Duration(milliseconds: 500),
    );
    expect(
      appRetryPolicy(1, const ServerException()),
      const Duration(seconds: 1),
    );
    expect(
      appRetryPolicy(2, const RequestTimeoutException()),
      const Duration(seconds: 2),
    );
    expect(appRetryPolicy(maxRetries, const NetworkException()), isNull);
  });

  test('never retries client errors, auth errors or bugs', () {
    expect(appRetryPolicy(0, const BadRequestException()), isNull);
    expect(appRetryPolicy(0, const UnauthorizedException()), isNull);
    expect(appRetryPolicy(0, const NotFoundException()), isNull);
    expect(appRetryPolicy(0, StateError('bug')), isNull);
    expect(appRetryPolicy(0, const FormatException()), isNull);
  });

  test('a provider failing because a dependency failed is not retried: the '
      'dependency retries itself', () {
    final dependency = Provider<int>((ref) => throw const NetworkException());
    final dependent = Provider<int>((ref) => ref.watch(dependency) + 1);
    // What Riverpod hands the retry policy, per provider.
    final seen = <Object>[];
    final container = ProviderContainer.test(
      retry: (_, error) {
        seen.add(error);
        return null;
      },
    );

    expect(() => container.read(dependent), throwsA(anything));

    expect(
      appRetryPolicy(0, seen.whereType<ProviderException>().single),
      isNull,
    );
    // The dependency's own error is retried.
    expect(
      appRetryPolicy(0, seen.whereType<NetworkException>().single),
      isNotNull,
    );
  });
}
