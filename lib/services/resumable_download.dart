import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import 'network_cache_service.dart';
import 'network_transfer_service.dart';

typedef ResumableOpenRequest =
    Future<http.StreamedResponse> Function(
      Uri resource, {
      int? rangeStart,
      String? ifRange,
    });

class _ResumeMeta {
  const _ResumeMeta(this.resourceKey, this.etag, this.totalBytes);
  final String resourceKey;
  final String etag;
  final int totalBytes;

  Map<String, dynamic> toJson() => {
    'resource': resourceKey,
    'etag': etag,
    'totalBytes': totalBytes,
  };

  static _ResumeMeta? tryParse(String text) {
    try {
      final json = jsonDecode(text);
      if (json is! Map) return null;
      final resource = json['resource'];
      final etag = json['etag'];
      final total = json['totalBytes'];
      if (resource is! String ||
          etag is! String ||
          total is! int ||
          total <= 0) {
        return null;
      }
      return _ResumeMeta(resource, etag, total);
    } catch (_) {
      return null;
    }
  }
}

class _ContentRange {
  const _ContentRange(this.start, this.end, this.total);
  final int start;
  final int end;
  final int total;
}

_ContentRange? _parseContentRange(String? value) {
  if (value == null) return null;
  final match = RegExp(
    r'^\s*bytes\s+(\d+)-(\d+)/(\d+)\s*$',
    caseSensitive: false,
  ).firstMatch(value);
  if (match == null) return null;
  final start = int.tryParse(match.group(1)!);
  final end = int.tryParse(match.group(2)!);
  final total = int.tryParse(match.group(3)!);
  if (start == null || end == null || total == null) return null;
  if (start > end || end >= total) return null;
  return _ContentRange(start, end, total);
}

/// Download an HTTP audio representation into the network cache with safe,
/// validator-bound resume.
///
/// Only the resource that supplied the partial receives a resume request.
/// A `206` must agree with the saved validator, offset and total length.
/// A `200`, a changed validator, or an invalid range restarts cleanly. Partial
/// files are preserved across interruption only when bound to a strong ETag;
/// explicit cancellation deletes them.
class ResumableAudioDownload {
  const ResumableAudioDownload._();

  static String _stagingPath(String destination) =>
      p.join(p.dirname(destination), '.${p.basename(destination)}.resume.part');

  static String _metaPath(String destination) =>
      p.join(p.dirname(destination), '.${p.basename(destination)}.resume.json');

  static bool _isStrongEtag(String? etag) =>
      etag != null && etag.isNotEmpty && !etag.trimLeft().startsWith('W/');

  static Future<String> download({
    required NetworkCacheService cache,
    required int serverId,
    required String remoteId,
    required List<Uri> resources,
    String? extension,
    required ResumableOpenRequest open,
    NetworkTransferProgressCallback? onProgress,
    NetworkTransferCancelToken? cancelToken,
  }) async {
    if (resources.isEmpty) {
      throw const NetworkTransferException('no_resource');
    }
    // Scope validators to the request URI without persisting URL credentials
    // or signed query parameters in the sidecar.
    final resourceKeys = {
      for (final uri in resources)
        uri: sha256.convert(utf8.encode(uri.toString())).toString(),
    };
    final destination = await cache.pathFor(
      serverId,
      remoteId,
      extension: extension,
    );
    final staging = File(_stagingPath(destination));
    final metaFile = File(_metaPath(destination));
    await staging.parent.create(recursive: true);

    Future<void> deleteResumeFiles() async {
      for (final file in [staging, metaFile]) {
        try {
          if (await file.exists()) await file.delete();
        } catch (_) {}
      }
    }

    Future<_ResumeMeta?> readMeta() async {
      if (!await staging.exists() || !await metaFile.exists()) return null;
      final meta = _ResumeMeta.tryParse(await metaFile.readAsString());
      if (meta == null ||
          !_isStrongEtag(meta.etag) ||
          !resourceKeys.containsValue(meta.resourceKey)) {
        await deleteResumeFiles();
        return null;
      }
      return meta;
    }

    var meta = await readMeta();
    var attempts = 0;

    while (true) {
      if (cancelToken?.isCancelled == true) {
        await deleteResumeFiles();
        throw const NetworkTransferCancelled();
      }
      final saved = meta;
      final resumeOffset = saved == null ? 0 : await staging.length();
      var requestOffset = 0;
      var resourceKey = '';
      http.StreamedResponse? response;
      Object? lastError;
      try {
        for (final resource in resourceKeys.entries) {
          cancelToken?.throwIfCancelled();
          final canResume =
              saved != null &&
              saved.resourceKey == resource.value &&
              resumeOffset > 0 &&
              resumeOffset < saved.totalBytes;
          try {
            final candidate = await open(
              resource.key,
              rangeStart: canResume ? resumeOffset : null,
              ifRange: canResume ? saved.etag : null,
            );
            final status = candidate.statusCode;
            if (status == 200 ||
                status == 206 ||
                (status == 416 && canResume)) {
              response = candidate;
              requestOffset = canResume ? resumeOffset : 0;
              resourceKey = resource.value;
              break;
            }
            await candidate.stream.listen(null).cancel();
            lastError = NetworkTransferException('http_$status');
          } on NetworkTransferCancelled {
            rethrow;
          } catch (e) {
            lastError = e;
          }
        }
        if (response == null) {
          throw lastError ?? const NetworkTransferException('no_resource');
        }
        if (cancelToken?.isCancelled == true) {
          await response.stream.listen(null).cancel();
          throw const NetworkTransferCancelled();
        }
      } catch (_) {
        // Preserve a validator-bound partial on transient transport failures.
        if (saved == null || cancelToken?.isCancelled == true) {
          await deleteResumeFiles();
        }
        rethrow;
      }

      _ContentRange? range;
      var restart = false;
      if (response.statusCode == 416) {
        await response.stream.listen(null).cancel();
        restart = true;
      } else if (response.statusCode == 206) {
        range = _parseContentRange(response.headers['content-range']);
        final responseEtag = response.headers['etag'];
        final validatorMatches =
            _isStrongEtag(responseEtag) && responseEtag == saved?.etag;
        final valid =
            requestOffset > 0 &&
            range != null &&
            range.start == requestOffset &&
            range.total == saved?.totalBytes &&
            (response.contentLength == null ||
                response.contentLength == range.end - range.start + 1) &&
            validatorMatches;
        if (!valid) {
          await response.stream.listen(null).cancel();
          restart = true;
        }
      } else {
        // Discard the old bytes and validator before saving a new validator.
        await deleteResumeFiles();
      }

      if (restart) {
        await deleteResumeFiles();
        meta = null;
        attempts++;
        if (attempts > 2) {
          throw const NetworkTransferException('invalid_range');
        }
        continue;
      }

      final startingAt = response.statusCode == 206 ? requestOffset : 0;
      final responseEtag = response.headers['etag'];
      final totalBytes = response.statusCode == 206
          ? range!.total
          : response.contentLength;
      final responseEnd = range == null ? totalBytes : range.end + 1;
      final nextMeta = _isStrongEtag(responseEtag) && totalBytes != null
          ? _ResumeMeta(resourceKey, responseEtag!, totalBytes)
          : null;

      final sink = staging.openWrite(
        mode: startingAt > 0 ? FileMode.append : FileMode.write,
      );
      var received = startingAt;
      var completed = false;
      var explicitCancel = false;
      try {
        cancelToken?.throwIfCancelled();
        if (nextMeta != null) {
          await metaFile.writeAsString(
            jsonEncode(nextMeta.toJson()),
            flush: true,
          );
        } else {
          try {
            if (await metaFile.exists()) await metaFile.delete();
          } catch (_) {}
        }
        await for (final chunk in response.stream) {
          if (cancelToken?.isCancelled ?? false) {
            explicitCancel = true;
            throw const NetworkTransferCancelled();
          }
          if (chunk.isEmpty) continue;
          received += chunk.length;
          if (responseEnd != null && received > responseEnd) {
            throw const NetworkTransferException('oversized_body');
          }
          sink.add(chunk);
          await sink.flush();
          onProgress?.call(
            NetworkTransferProgress(
              receivedBytes: received,
              totalBytes: totalBytes ?? 0,
            ),
          );
          await Future<void>.delayed(Duration.zero);
        }
        await sink.flush();
        await sink.close();
        if (responseEnd != null && received != responseEnd) {
          throw const NetworkTransferException('incomplete_body');
        }
        if (range != null && received < range.total) {
          // A valid capped response supplied a complete segment; request the
          // remainder from the same representation.
          meta = nextMeta;
          continue;
        }
        if (received == 0) {
          throw const NetworkTransferException('empty_body');
        }
        cancelToken?.throwIfCancelled();
        await staging.rename(destination);
        try {
          if (await metaFile.exists()) await metaFile.delete();
        } catch (_) {}
        completed = true;
        try {
          await cache.completeDownload(destination);
        } catch (_) {}
        return destination;
      } on NetworkTransferCancelled {
        explicitCancel = true;
        rethrow;
      } finally {
        try {
          await sink.close();
        } catch (_) {}
        if (!completed) {
          if (explicitCancel ||
              cancelToken?.isCancelled == true ||
              nextMeta == null) {
            await deleteResumeFiles();
          }
          // Otherwise keep the partial + strong-validator metadata for the next
          // attempt. It is hidden and never returned by cache lookup.
        }
      }
    }
  }
}
