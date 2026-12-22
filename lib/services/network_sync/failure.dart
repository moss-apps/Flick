import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../sources/network_credential_store.dart';
import '../sources/smb_failure.dart';

/// Typed failure categories. Only these enum names are persisted; raw server
/// messages, URLs and credentials never enter Isar or logs.
enum NetworkSyncFailureCode {
  auth,
  permissionDenied,
  unreachable,
  timeout,
  rateLimited,
  serverError,
  invalidResponse,
  incompleteTraversal,
  storage,
  configurationChanged,
  interrupted,
  emptyLibrary,
  unknown;

  static NetworkSyncFailureCode parse(String? value) =>
      values.firstWhere((e) => e.name == value, orElse: () => unknown);
}

class NetworkSyncFailure implements Exception {
  const NetworkSyncFailure(
    this.code, {
    this.statusCode,
    this.retryAfter,
    this.message,
  });

  final NetworkSyncFailureCode code;
  final int? statusCode;
  final Duration? retryAfter;

  /// Safe, optional localized message. Never populated from raw exceptions.
  final String? message;

  @override
  String toString() => 'NetworkSyncFailure(${code.name})';
}

class NetworkSyncCancelledException implements Exception {
  const NetworkSyncCancelledException();
  @override
  String toString() => 'NetworkSyncCancelledException';
}

NetworkSyncFailure classifyNetworkSyncFailure(
  Object error, {
  String? stage,
  String? protocol,
}) {
  if (error is NetworkSyncFailure) return error;
  if (error is NetworkSyncCancelledException) {
    return const NetworkSyncFailure(NetworkSyncFailureCode.interrupted);
  }
  if (error is NetworkCredentialException) {
    // Endpoint-policy refusals and missing/rotated credentials are both
    // actionable auth/configuration failures, never network retries.
    final message = error.message;
    if (message.contains('HTTPS') ||
        message.contains('contains credentials') ||
        message.contains('scheme') ||
        message.contains('URL')) {
      return const NetworkSyncFailure(NetworkSyncFailureCode.auth);
    }
    return const NetworkSyncFailure(NetworkSyncFailureCode.auth);
  }
  if (error is TimeoutException) {
    return const NetworkSyncFailure(NetworkSyncFailureCode.timeout);
  }
  if (error is SocketException ||
      error is HandshakeException ||
      error is HttpException ||
      error is http.ClientException) {
    return const NetworkSyncFailure(NetworkSyncFailureCode.unreachable);
  }
  if (error is FileSystemException) {
    return const NetworkSyncFailure(NetworkSyncFailureCode.storage);
  }
  if (error is SmbFailure) {
    return switch (error.code) {
      'auth' || 'signing' => const NetworkSyncFailure(
        NetworkSyncFailureCode.auth,
      ),
      'denied' => const NetworkSyncFailure(
        NetworkSyncFailureCode.permissionDenied,
      ),
      'timeout' => const NetworkSyncFailure(NetworkSyncFailureCode.timeout),
      'connection' => const NetworkSyncFailure(
        NetworkSyncFailureCode.unreachable,
      ),
      'incomplete' || 'cancelled' => const NetworkSyncFailure(
        NetworkSyncFailureCode.incompleteTraversal,
      ),
      'storage' => const NetworkSyncFailure(NetworkSyncFailureCode.storage),
      _ => const NetworkSyncFailure(NetworkSyncFailureCode.serverError),
    };
  }
  if (error is StateError) {
    return const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
  }

  // Protocol exceptions intentionally expose only status/code information.
  final text = error.toString();
  final statusMatch = RegExp(r'HTTP (\d{3})').firstMatch(text);
  final status = statusMatch == null ? null : int.tryParse(statusMatch[1]!);
  if (status == 401) {
    return const NetworkSyncFailure(NetworkSyncFailureCode.auth);
  }
  if (status == 403) {
    return const NetworkSyncFailure(
      NetworkSyncFailureCode.permissionDenied,
    );
  }
  if (status == 429) {
    return const NetworkSyncFailure(
      NetworkSyncFailureCode.rateLimited,
      statusCode: 429,
    );
  }
  if (status == 408) {
    return const NetworkSyncFailure(NetworkSyncFailureCode.timeout);
  }
  if (status != null && status >= 500) {
    return NetworkSyncFailure(
      NetworkSyncFailureCode.serverError,
      statusCode: status,
    );
  }
  if (status != null && status >= 400) {
    return const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
  }

  final lower = text.toLowerCase();
  if (lower.contains('authentication failed') ||
      lower.contains('logon_failure') ||
      lower.contains('session expired') ||
      lower.contains('code=40') ||
      lower.contains('code=41') ||
      lower.contains('code=42') ||
      lower.contains('code=43') ||
      lower.contains('code=44')) {
    return const NetworkSyncFailure(NetworkSyncFailureCode.auth);
  }
  if (lower.contains('access_denied') ||
      lower.contains('access denied') ||
      lower.contains('code=50')) {
    return const NetworkSyncFailure(
      NetworkSyncFailureCode.permissionDenied,
    );
  }
  if (lower.contains('timed out') || lower.contains('timeout')) {
    return const NetworkSyncFailure(NetworkSyncFailureCode.timeout);
  }
  if (lower.contains('invalid') ||
      lower.contains('malformed') ||
      lower.contains('parse') ||
      lower.contains('xml') ||
      lower.contains('json')) {
    return const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
  }
  if (lower.contains('not found') ||
      lower.contains('bad_network_name') ||
      lower.contains('name_not_found')) {
    return const NetworkSyncFailure(NetworkSyncFailureCode.unreachable);
  }
  if (lower.contains('connection') ||
      lower.contains('unreachable') ||
      lower.contains('refused') ||
      lower.contains('resolve') ||
      lower.contains('no route')) {
    return const NetworkSyncFailure(NetworkSyncFailureCode.unreachable);
  }
  if (lower.contains('incomplete') || lower.contains('cancelled')) {
    return const NetworkSyncFailure(
      NetworkSyncFailureCode.incompleteTraversal,
    );
  }
  return const NetworkSyncFailure(NetworkSyncFailureCode.unknown);
}

Duration? retryAfterFromHeaders(Map<String, String> headers) {
  String? raw;
  for (final entry in headers.entries) {
    if (entry.key.toLowerCase() == 'retry-after') {
      raw = entry.value.trim();
      break;
    }
  }
  if (raw == null || raw.isEmpty) return null;
  final seconds = int.tryParse(raw);
  if (seconds != null && seconds >= 0) {
    return Duration(seconds: seconds);
  }
  DateTime? date;
  try {
    date = HttpDate.parse(raw);
  } on FormatException {
    date = DateTime.tryParse(raw);
  }
  if (date == null) return null;
  final diff = date.difference(DateTime.now().toUtc());
  return diff.isNegative ? Duration.zero : diff;
}
