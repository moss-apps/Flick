import 'dart:async';
import 'dart:math';

import 'failure.dart';

/// Cooperative retry policy for sync operations.
///
/// Only transient failures retry: timeouts, unreachable connections, HTTP 429
/// and 5xx. Auth rejections, permission failures, invalid responses, user
/// cancellation and incomplete traversals are never retried automatically.
class NetworkSyncRetryPolicy {
  NetworkSyncRetryPolicy({
    this.maxRetries = 2,
    this.baseDelay = const Duration(milliseconds: 400),
    this.maxDelay = const Duration(seconds: 8),
    this.maxRetryAfter = const Duration(seconds: 30),
    Random? random,
  }) : _random = random ?? Random();

  final int maxRetries;
  final Duration baseDelay;
  final Duration maxDelay;
  final Duration maxRetryAfter;
  final Random _random;

  bool isRetryable(NetworkSyncFailure failure) {
    if (failure.code == NetworkSyncFailureCode.rateLimited) return true;
    if (failure.code == NetworkSyncFailureCode.timeout ||
        failure.code == NetworkSyncFailureCode.unreachable) {
      return true;
    }
    if (failure.code == NetworkSyncFailureCode.serverError) {
      final status = failure.statusCode ?? 500;
      return status >= 500 && status < 600;
    }
    return false;
  }

  Duration delayFor(NetworkSyncFailure failure, int attempt) {
    final serverHint = failure.retryAfter;
    if (serverHint != null) {
      if (serverHint.isNegative) return Duration.zero;
      return serverHint > maxRetryAfter ? maxRetryAfter : serverHint;
    }
    final exponentialMs =
        baseDelay.inMilliseconds * (1 << attempt.clamp(0, 10));
    final capped = min(exponentialMs, maxDelay.inMilliseconds);
    final jitter = _random.nextInt(max(1, (capped * 0.25).round() + 1));
    return Duration(milliseconds: capped + jitter);
  }

  /// Runs [operation], retrying only retryable [NetworkSyncFailure]s. The
  /// caller supplies [isCancelled] and [sleep] so cancellation interrupts
  /// backoff waits promptly and tests can run without wall-clock delays.
  Future<T> run<T>(
    Future<T> Function() operation, {
    Future<bool> Function()? isCancelled,
    Future<void> Function(Duration)? sleep,
    void Function(NetworkSyncFailure failure, int attempt)? onRetry,
    String? protocol,
  }) async {
    var attempt = 0;
    while (true) {
      if (await isCancelled?.call() ?? false) {
        throw const NetworkSyncCancelledException();
      }
      try {
        return await operation();
      } catch (e) {
        if (e is NetworkSyncCancelledException) rethrow;
        final failure = classifyNetworkSyncFailure(e, protocol: protocol);
        if (!isRetryable(failure) || attempt >= maxRetries) {
          throw failure;
        }
        final delay = delayFor(failure, attempt);
        onRetry?.call(failure, attempt + 1);
        if (sleep != null) {
          await sleep(delay);
        } else {
          await _cancellableDelay(delay, isCancelled);
        }
        if (await isCancelled?.call() ?? false) {
          throw const NetworkSyncCancelledException();
        }
        attempt++;
      }
    }
  }

  Future<void> _cancellableDelay(
    Duration delay,
    Future<bool> Function()? isCancelled,
  ) async {
    if (delay <= Duration.zero) return;
    if (isCancelled == null) {
      await Future<void>.delayed(delay);
      return;
    }
    const slice = Duration(milliseconds: 100);
    var remaining = delay;
    while (remaining > Duration.zero) {
      if (await isCancelled()) {
        throw const NetworkSyncCancelledException();
      }
      final step = remaining < slice ? remaining : slice;
      await Future<void>.delayed(step);
      remaining -= step;
    }
  }
}
