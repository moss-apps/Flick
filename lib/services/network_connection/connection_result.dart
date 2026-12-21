import '../network_sync/failure.dart';

/// Stages a connection check walks through. The last stage is reported on
/// both success and failure so diagnostics can say "failed while signing in"
/// rather than collapsing everything into "unreachable".
enum NetworkConnectionStage {
  endpoint,
  connecting,
  authenticating,
  library,
  complete,
}

/// Result of checking a network source. It intentionally carries only a typed
/// failure category and optional user-safe detail, never raw server text or
/// URLs.
class NetworkConnectionResult {
  const NetworkConnectionResult({
    required this.checkedAt,
    required this.elapsed,
    this.failureCode,
    this.failedStage = NetworkConnectionStage.complete,
    this.detail,
  });

  final DateTime checkedAt;
  final Duration elapsed;
  final NetworkSyncFailureCode? failureCode;
  final NetworkConnectionStage failedStage;

  /// Safe localized detail (for example SMB's endpoint-specific guidance).
  final String? detail;

  bool get success => failureCode == null;

  bool get reachable =>
      success ||
      (failureCode != NetworkSyncFailureCode.unreachable &&
          failureCode != NetworkSyncFailureCode.timeout);

  bool get authenticated =>
      success ||
      failureCode == NetworkSyncFailureCode.permissionDenied ||
      failedStage == NetworkConnectionStage.library;

  bool get libraryAccessible => success;

  NetworkConnectionResult copyWith({Duration? elapsed}) =>
      NetworkConnectionResult(
        checkedAt: checkedAt,
        elapsed: elapsed ?? this.elapsed,
        failureCode: failureCode,
        failedStage: failedStage,
        detail: detail,
      );
}

/// Build a diagnostic from any exception thrown by a protocol probe.
NetworkConnectionResult connectionFailureFrom(
  Object error, {
  required Stopwatch clock,
  required NetworkConnectionStage stage,
  String? detail,
}) {
  final failure = classifyNetworkSyncFailure(error);
  final resolvedStage = stage == NetworkConnectionStage.endpoint
      ? NetworkConnectionStage.endpoint
      : switch (failure.code) {
          NetworkSyncFailureCode.auth ||
          NetworkSyncFailureCode.permissionDenied => failure.code ==
                  NetworkSyncFailureCode.permissionDenied &&
                  stage == NetworkConnectionStage.library
              ? NetworkConnectionStage.library
              : NetworkConnectionStage.authenticating,
          NetworkSyncFailureCode.unreachable ||
          NetworkSyncFailureCode.timeout => NetworkConnectionStage.connecting,
          _ => stage,
        };
  return NetworkConnectionResult(
    checkedAt: DateTime.now(),
    elapsed: clock.elapsed,
    failureCode: failure.code,
    failedStage: resolvedStage,
    detail: detail ?? failure.message,
  );
}
