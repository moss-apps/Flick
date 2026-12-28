import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

enum CanaryDownloadFailure {
  invalidDigest,
  httpError,
  network,
  checksumMismatch,
  unknown,
}

/// Thrown when a canary update download cannot be completed or verified.
class CanaryDownloadException implements Exception {
  const CanaryDownloadException(this.failure);

  final CanaryDownloadFailure failure;

  bool get verificationFailed =>
      failure == CanaryDownloadFailure.invalidDigest ||
      failure == CanaryDownloadFailure.checksumMismatch;
}

/// Thrown when the user cancels an in-progress download.
class CanaryUpdateCancelled implements Exception {
  const CanaryUpdateCancelled();
}

typedef CanaryHttpClientFactory = http.Client Function();
typedef CanaryTemporaryDirectoryProvider = Future<Directory> Function();

/// Downloads a canary APK to a dedicated cache directory and verifies its
/// SHA-256 digest before exposing the file for installation.
class CanaryUpdateDownloadService {
  CanaryUpdateDownloadService({
    CanaryHttpClientFactory? clientFactory,
    CanaryTemporaryDirectoryProvider? temporaryDirectoryProvider,
  }) : _clientFactory = clientFactory ?? http.Client.new,
       _temporaryDirectoryProvider =
           temporaryDirectoryProvider ?? getTemporaryDirectory;

  final CanaryHttpClientFactory _clientFactory;
  final CanaryTemporaryDirectoryProvider _temporaryDirectoryProvider;

  http.Client? _client;
  StreamSubscription<List<int>>? _subscription;
  Completer<void>? _streamCompleter;
  bool _cancelled = false;

  /// Cancels the active download. Safe to call when nothing is downloading.
  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    final subscription = _subscription;
    if (subscription != null) {
      unawaited(subscription.cancel());
    }
    _client?.close();
    final completer = _streamCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.completeError(const CanaryUpdateCancelled());
    }
  }

  Future<String> download({
    required Uri uri,
    required String expectedSha256,
    required void Function(int received, int? total) onProgress,
  }) async {
    if (_cancelled) throw const CanaryUpdateCancelled();
    if (!RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(expectedSha256)) {
      throw const CanaryDownloadException(CanaryDownloadFailure.invalidDigest);
    }

    final baseDir = await _temporaryDirectoryProvider();
    final updateDir = Directory(p.join(baseDir.path, 'flick_updates'));
    await updateDir.create(recursive: true);
    await _cleanDirectory(updateDir);

    final partFile = File(p.join(updateDir.path, 'flick-nightly.apk.part'));
    final apkFile = File(p.join(updateDir.path, 'flick-nightly.apk'));

    final client = _clientFactory();
    _client = client;
    IOSink? sink;
    ByteConversionSink? hashSink;
    _DigestSink? digestSink;
    var succeeded = false;

    try {
      final request = http.Request('GET', uri)
        ..headers['User-Agent'] = 'FlickPlayer';
      final response = await client.send(request);
      if (_cancelled) throw const CanaryUpdateCancelled();
      if (response.statusCode != 200) {
        throw const CanaryDownloadException(CanaryDownloadFailure.httpError);
      }

      final contentLength = response.contentLength;
      final total = contentLength != null && contentLength > 0
          ? contentLength
          : null;
      digestSink = _DigestSink();
      hashSink = sha256.startChunkedConversion(digestSink);
      sink = partFile.openWrite();

      final completer = Completer<void>();
      _streamCompleter = completer;
      var received = 0;

      final subscription = response.stream.listen(
        (chunk) {
          if (_cancelled) return;
          try {
            sink!.add(chunk);
            hashSink!.add(chunk);
          } catch (error, stackTrace) {
            if (!completer.isCompleted) {
              completer.completeError(error, stackTrace);
            }
            return;
          }
          received += chunk.length;
          onProgress(received, total);
        },
        onError: (Object error, StackTrace stackTrace) {
          if (completer.isCompleted) return;
          if (_cancelled) {
            completer.completeError(const CanaryUpdateCancelled());
          } else {
            completer.completeError(
              const CanaryDownloadException(CanaryDownloadFailure.network),
              stackTrace,
            );
          }
        },
        onDone: () {
          if (!completer.isCompleted) completer.complete();
        },
        cancelOnError: true,
      );
      _subscription = subscription;

      await completer.future;
      if (_cancelled) throw const CanaryUpdateCancelled();

      await sink.flush();
      await sink.close();
      sink = null;
      hashSink.close();
      hashSink = null;

      final digest = digestSink.value.toString().toLowerCase();
      if (digest != expectedSha256.toLowerCase()) {
        throw const CanaryDownloadException(
          CanaryDownloadFailure.checksumMismatch,
        );
      }

      await partFile.rename(apkFile.path);
      succeeded = true;
      return apkFile.path;
    } on CanaryUpdateCancelled {
      rethrow;
    } on CanaryDownloadException {
      if (_cancelled) throw const CanaryUpdateCancelled();
      rethrow;
    } on http.ClientException {
      if (_cancelled) throw const CanaryUpdateCancelled();
      throw const CanaryDownloadException(CanaryDownloadFailure.network);
    } catch (_) {
      if (_cancelled) throw const CanaryUpdateCancelled();
      throw const CanaryDownloadException(CanaryDownloadFailure.unknown);
    } finally {
      _streamCompleter = null;
      final subscription = _subscription;
      _subscription = null;
      if (subscription != null) {
        try {
          await subscription.cancel();
        } catch (_) {}
      }
      if (sink != null) {
        try {
          await sink.close();
        } catch (_) {}
      }
      if (hashSink != null) {
        try {
          hashSink.close();
        } catch (_) {}
      }
      client.close();
      _client = null;
      if (!succeeded) {
        await _deleteIfExists(partFile);
        await _deleteIfExists(apkFile);
      }
    }
  }

  Future<void> _cleanDirectory(Directory directory) async {
    try {
      await for (final entity in directory.list()) {
        try {
          await entity.delete(recursive: true);
        } catch (_) {}
      }
    } catch (_) {}
  }

  Future<void> _deleteIfExists(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }
}

class _DigestSink implements Sink<Digest> {
  Digest? _value;

  Digest get value => _value!;

  @override
  void add(Digest data) {
    _value = data;
  }

  @override
  void close() {}
}
