import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import 'network_cache_service.dart';

/// Transfer-phase information shared by playback, prefetch, and downloads.
class NetworkTransferProgress {
  const NetworkTransferProgress({
    required this.receivedBytes,
    required this.totalBytes,
    this.phase = NetworkTransferPhase.downloading,
  });

  final int receivedBytes;
  final int totalBytes;
  final NetworkTransferPhase phase;

  double? get fraction =>
      totalBytes > 0 ? (receivedBytes / totalBytes).clamp(0.0, 1.0) : null;
}

enum NetworkTransferPhase { waiting, downloading, validating }

/// Cooperative cancellation checked between chunks and before publication.
class NetworkTransferCancelToken {
  bool _cancelled = false;
  final List<void Function()> _listeners = [];

  bool get isCancelled => _cancelled;

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    for (final listener in List.of(_listeners)) {
      try {
        listener();
      } catch (_) {
        // A cancellation listener must never prevent other consumers from
        // observing cancellation.
      }
    }
    _listeners.clear();
  }

  void throwIfCancelled() {
    if (_cancelled) throw const NetworkTransferCancelled();
  }

  void onCancel(void Function() listener) {
    if (_cancelled) {
      listener();
      return;
    }
    _listeners.add(listener);
  }

  void removeCancelListener(void Function() listener) {
    _listeners.remove(listener);
  }
}

class NetworkTransferCancelled implements Exception {
  const NetworkTransferCancelled();

  @override
  String toString() => 'NetworkTransferCancelled';
}

class NetworkTransferException implements Exception {
  const NetworkTransferException(this.code);

  final String code;

  @override
  String toString() => 'NetworkTransferException($code)';
}

typedef NetworkTransferProgressCallback =
    void Function(NetworkTransferProgress progress);

class _TransferJob {
  _TransferJob(this.key);

  final String key;
  final Set<NetworkTransferProgressCallback> listeners = {};
  NetworkTransferProgress? progress;
  NetworkTransferCancelToken? token;
  Future<String>? future;
  int priority = 0;
  int durableConsumers = 0;
  int transientConsumers = 0;
}

/// Coordinates one physical transfer per `(server, remoteId)` while letting
/// playback, prefetch, gapless preparation, and permanent downloads share it.
class NetworkTransferCoordinator {
  NetworkTransferCoordinator();

  static final NetworkTransferCoordinator instance =
      NetworkTransferCoordinator();

  final Map<String, _TransferJob> _jobs = {};

  String _key(int serverId, String remoteId) => '$serverId\u0000$remoteId';

  /// Run or join a transfer. [start] is only invoked for the first consumer.
  /// [priority] is recorded for observability and future queue ordering.
  Future<String> download({
    required int serverId,
    required String remoteId,
    required Future<String> Function(
      NetworkTransferCancelToken token,
      void Function(NetworkTransferProgress progress) report,
    )
    start,
    required bool durable,
    NetworkTransferProgressCallback? onProgress,
    NetworkTransferCancelToken? cancelToken,
    int priority = 0,
  }) {
    final key = _key(serverId, remoteId);
    final job = _jobs.putIfAbsent(key, () => _TransferJob(key));
    job.priority = max(job.priority, priority);
    if (durable) {
      job.durableConsumers++;
    } else {
      job.transientConsumers++;
    }
    if (onProgress != null) {
      job.listeners.add(onProgress);
      final current = job.progress;
      if (current != null) _safeNotify(onProgress, current);
    }

    void removeConsumer() {
      if (durable) {
        job.durableConsumers = max(0, job.durableConsumers - 1);
      } else {
        job.transientConsumers = max(0, job.transientConsumers - 1);
      }
      if (onProgress != null) job.listeners.remove(onProgress);
      if (job.durableConsumers == 0 && job.transientConsumers == 0) {
        job.token?.cancel();
      }
    }

    cancelToken?.onCancel(() {
      removeConsumer();
      if (job.durableConsumers == 0 && job.transientConsumers == 0) {
        job.token?.cancel();
      }
    });

    job.future ??= () async {
      final token = NetworkTransferCancelToken();
      job.token = token;
      if (cancelToken?.isCancelled ?? false) token.cancel();
      void report(NetworkTransferProgress progress) {
        job.progress = progress;
        for (final listener in List.of(job.listeners)) {
          _safeNotify(listener, progress);
        }
      }

      try {
        final path = await start(token, report);
        if (job.progress?.fraction != 1.0) {
          report(
            const NetworkTransferProgress(
              receivedBytes: 1,
              totalBytes: 1,
              phase: NetworkTransferPhase.validating,
            ),
          );
        }
        return path;
      } finally {
        if (identical(_jobs[key], job)) _jobs.remove(key);
      }
    }();

    final future = job.future!;
    if (cancelToken == null) {
      // The caller still owns one transient/durable consumer and releases it
      // when its future settles.
      return future.whenComplete(removeConsumer);
    }
    // Cancellation listeners own release for explicit cancellation. Release
    // transient consumers on normal completion when the token was not fired.
    return future.whenComplete(() {
      if (!cancelToken.isCancelled) removeConsumer();
    });
  }

  void _safeNotify(
    NetworkTransferProgressCallback listener,
    NetworkTransferProgress progress,
  ) {
    try {
      listener(progress);
    } catch (_) {
      // UI listeners must never abort a shared transfer.
    }
  }

  /// Cancel every active transfer for a server (server removal/config change).
  void cancelServer(int serverId) {
    for (final job in _jobs.values) {
      if (job.key.startsWith('$serverId\u0000')) job.token?.cancel();
    }
  }

  void cancelTrack(int serverId, String remoteId) {
    _jobs[_key(serverId, remoteId)]?.token?.cancel();
  }

  NetworkTransferProgress? progressFor(int serverId, String remoteId) =>
      _jobs[_key(serverId, remoteId)]?.progress;
}

/// Stream an HTTP audio response directly to an atomic cache file.
///
/// No full-file buffer is ever created in Dart memory. The response body is
/// consumed with backpressure via an [IOSink], validated against the declared
/// length, and only then renamed into its playable final name.
Future<String> streamAudioResponseToCache({
  required http.StreamedResponse response,
  required NetworkCacheService cache,
  required int serverId,
  required String remoteId,
  String? extension,
  NetworkTransferProgressCallback? onProgress,
  NetworkTransferCancelToken? cancelToken,
}) async {
  if (response.statusCode != 200) {
    await response.stream.listen(null).cancel();
    throw NetworkTransferException(
      response.statusCode == 206
          ? 'unexpected_partial_content'
          : 'http_${response.statusCode}',
    );
  }

  final declaredLength = response.contentLength;
  final destination = await cache.pathFor(
    serverId,
    remoteId,
    extension: extension,
  );
  final directory = File(destination).parent;
  await directory.create(recursive: true);
  final staging = File(
    p.join(
      directory.path,
      '.${p.basename(destination)}.${DateTime.now().microsecondsSinceEpoch}.'
      '${Random().nextInt(1 << 32)}.part',
    ),
  );
  final sink = staging.openWrite();
  var received = 0;
  var completed = false;
  try {
    cancelToken?.throwIfCancelled();
    await for (final chunk in response.stream) {
      cancelToken?.throwIfCancelled();
      if (chunk.isEmpty) continue;
      received += chunk.length;
      if (declaredLength != null && received > declaredLength) {
        throw const NetworkTransferException('oversized_body');
      }
      sink.add(chunk);
      await sink.flush();
      final progress = NetworkTransferProgress(
        receivedBytes: received,
        totalBytes: declaredLength ?? 0,
      );
      onProgress?.call(progress);
      await Future<void>.delayed(Duration.zero);
    }
    await sink.flush();
    await sink.close();
    if (declaredLength != null && received != declaredLength) {
      throw const NetworkTransferException('incomplete_body');
    }
    if (received == 0) {
      throw const NetworkTransferException('empty_body');
    }
    cancelToken?.throwIfCancelled();
    try {
      await staging.rename(destination);
    } on FileSystemException {
      if (await File(destination).exists()) {
        await File(destination).delete();
      }
      await staging.rename(destination);
    }
    completed = true;
    try {
      await cache.completeDownload(destination);
    } catch (_) {
      // Cache accounting is best effort; the published file is playable.
    }
    return destination;
  } finally {
    if (!completed) {
      try {
        await sink.close();
      } catch (_) {}
      try {
        if (await staging.exists()) await staging.delete();
      } catch (_) {}
    }
  }
}
