import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flick/core/utils/dev_log.dart';
import 'package:flick/models/song.dart';

/// Result of actually opening a source, rather than checking that a path exists.
enum LocalPlaybackSourceStatus {
  readable,
  permissionDenied,
  notFound,
  unavailable,

  /// The platform cannot report access (for example, a content URI in a
  /// non-Android test). Keep the existing URI rather than rejecting it.
  unknown,
}

enum LocalPlaybackSourceOrigin {
  filePath,
  mediaStoreUri,
  mediaStoreLookup,
  safLookup,
}

class LocalPlaybackSourceAttempt {
  const LocalPlaybackSourceAttempt({
    required this.origin,
    required this.source,
    required this.status,
  });

  final LocalPlaybackSourceOrigin origin;
  final String source;
  final LocalPlaybackSourceStatus status;
}

class LocalPlaybackSourceResolution {
  const LocalPlaybackSourceResolution({
    required this.source,
    required this.origin,
    required this.attempts,
  });

  final String? source;
  final LocalPlaybackSourceOrigin? origin;
  final List<LocalPlaybackSourceAttempt> attempts;

  bool get isResolved => source != null;

  LocalPlaybackSourceStatus get failureReason {
    if (attempts.any(
      (a) => a.status == LocalPlaybackSourceStatus.permissionDenied,
    )) {
      return LocalPlaybackSourceStatus.permissionDenied;
    }
    if (attempts.any((a) => a.status == LocalPlaybackSourceStatus.notFound)) {
      return LocalPlaybackSourceStatus.notFound;
    }
    return LocalPlaybackSourceStatus.unavailable;
  }

  String get diagnostic => attempts.isEmpty
      ? 'no candidate sources'
      : attempts.map((a) => '${a.origin.name}:${a.status.name}').join(', ');
}

class PlaybackSourceAccessException implements Exception {
  const PlaybackSourceAccessException({
    required this.songId,
    required this.title,
    required this.status,
    required this.diagnostic,
  });

  final String songId;
  final String title;
  final LocalPlaybackSourceStatus status;
  final String diagnostic;

  @override
  String toString() =>
      'Cannot read "$title" (${status.name}; $diagnostic). '
      'Restore storage access or reselect the music folder.';
}

typedef LocalPlaybackSourceProbe =
    Future<LocalPlaybackSourceStatus> Function(String source);
typedef MediaStoreAudioUriLookup = Future<String?> Function(String rawPath);
typedef SafDocumentUriLookup =
    Future<String?> Function(
      String folderUri,
      String relativeFolderPath,
      String fileName,
    );

/// Resolves a local track to a source the playback engines can actually open.
///
/// The raw filesystem path is tried first so direct USB and the system engine
/// keep their existing zero-copy path when it is readable. On Android, scoped
/// storage can deny that path even though the file is still readable through
/// MediaStore or a persisted SAF folder grant, so those become ordered
/// fallbacks. This only selects a source; it never converts or alters audio.
class LocalPlaybackSourceResolver {
  LocalPlaybackSourceResolver({
    LocalPlaybackSourceProbe? probe,
    MediaStoreAudioUriLookup? lookupMediaStoreUri,
    SafDocumentUriLookup? lookupSafUri,
    bool? isAndroid,
  }) : _probe = probe ?? _defaultProbe,
       _lookupMediaStoreUri =
           lookupMediaStoreUri ?? _defaultLookupMediaStoreUri,
       _lookupSafUri = lookupSafUri ?? _defaultLookupSafUri,
       _isAndroid = isAndroid ?? Platform.isAndroid;

  static final LocalPlaybackSourceResolver instance =
      LocalPlaybackSourceResolver();

  static const _storageChannel = MethodChannel('com.mossapps.flick/storage');

  final LocalPlaybackSourceProbe _probe;
  final MediaStoreAudioUriLookup _lookupMediaStoreUri;
  final SafDocumentUriLookup _lookupSafUri;
  final bool _isAndroid;

  Future<LocalPlaybackSourceResolution> resolve(Song song) async {
    final seen = <String>{};
    final attempts = <LocalPlaybackSourceAttempt>[];

    Future<LocalPlaybackSourceResolution?> tryCandidate(
      LocalPlaybackSourceOrigin origin,
      String? source,
    ) async {
      final trimmed = source?.trim();
      if (trimmed == null || trimmed.isEmpty || !seen.add(trimmed)) return null;
      final status = await _probeSafely(trimmed);
      attempts.add(
        LocalPlaybackSourceAttempt(
          origin: origin,
          source: trimmed,
          status: status,
        ),
      );
      if (status != LocalPlaybackSourceStatus.readable &&
          status != LocalPlaybackSourceStatus.unknown) {
        return null;
      }
      if (origin != LocalPlaybackSourceOrigin.filePath) {
        devLog(
          '[PlaybackSource] Using ${origin.name} fallback for '
          '"${song.title}" (${attempts.length} attempts)',
        );
      }
      return LocalPlaybackSourceResolution(
        source: trimmed,
        origin: origin,
        attempts: List.unmodifiable(attempts),
      );
    }

    final filePath = song.filePath;
    var resolved = await tryCandidate(
      LocalPlaybackSourceOrigin.filePath,
      filePath,
    );
    resolved ??= await tryCandidate(
      LocalPlaybackSourceOrigin.mediaStoreUri,
      song.mediaStoreUri,
    );
    if (resolved != null) return resolved;

    final rawPath = _rawPathFrom(filePath);
    final fileName = rawPath == null ? null : _fileName(rawPath);
    if (_isAndroid && rawPath != null) {
      final mediaStoreUri = await _lookupSafely(
        () => _lookupMediaStoreUri(rawPath),
      );
      if (mediaStoreUri == null || mediaStoreUri.isEmpty) {
        attempts.add(
          const LocalPlaybackSourceAttempt(
            origin: LocalPlaybackSourceOrigin.mediaStoreLookup,
            source: '',
            status: LocalPlaybackSourceStatus.unavailable,
          ),
        );
      } else {
        resolved = await tryCandidate(
          LocalPlaybackSourceOrigin.mediaStoreLookup,
          mediaStoreUri,
        );
        if (resolved != null) return resolved;
      }

      final folderUri = song.folderUri;
      final relativeFolderPath = song.relativeFolderPath;
      if (fileName != null &&
          folderUri != null &&
          folderUri.startsWith('content://') &&
          relativeFolderPath != null) {
        final safUri = await _lookupSafely(
          () => _lookupSafUri(folderUri, relativeFolderPath, fileName),
        );
        if (safUri == null || safUri.isEmpty) {
          attempts.add(
            const LocalPlaybackSourceAttempt(
              origin: LocalPlaybackSourceOrigin.safLookup,
              source: '',
              status: LocalPlaybackSourceStatus.unavailable,
            ),
          );
        } else {
          resolved = await tryCandidate(
            LocalPlaybackSourceOrigin.safLookup,
            safUri,
          );
          if (resolved != null) return resolved;
        }
      }
    }

    return LocalPlaybackSourceResolution(
      source: null,
      origin: null,
      attempts: List.unmodifiable(attempts),
    );
  }

  Future<LocalPlaybackSourceStatus> _probeSafely(String source) async {
    try {
      return await _probe(source);
    } catch (_) {
      return LocalPlaybackSourceStatus.unavailable;
    }
  }

  Future<String?> _lookupSafely(Future<String?> Function() lookup) async {
    try {
      final value = await lookup();
      return value?.trim();
    } catch (_) {
      return null;
    }
  }

  static String? _rawPathFrom(String? source) {
    final value = source?.trim();
    if (value == null || value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri == null) return null;
    if (uri.scheme.isEmpty) return value;
    if (uri.scheme == 'file') {
      return uri.path.isEmpty ? null : uri.toFilePath();
    }
    return null;
  }

  static String? _fileName(String path) {
    final normalized = path.replaceAll('\\', '/');
    final index = normalized.lastIndexOf('/');
    final name = index < 0 ? normalized : normalized.substring(index + 1);
    return name.isEmpty ? null : name;
  }

  static Future<LocalPlaybackSourceStatus> _defaultProbe(String source) async {
    if (source.startsWith('content://')) {
      if (!Platform.isAndroid) return LocalPlaybackSourceStatus.unknown;
      try {
        final status = await _storageChannel.invokeMethod<String>(
          'probePlaybackSource',
          {'uri': source},
        );
        return _parseStatus(status);
      } on MissingPluginException {
        return LocalPlaybackSourceStatus.unknown;
      } on PlatformException {
        return LocalPlaybackSourceStatus.unavailable;
      }
    }

    final path = _rawPathFrom(source);
    if (path == null) return LocalPlaybackSourceStatus.unavailable;
    try {
      final handle = await File(path).open();
      try {
        await handle.read(1);
      } finally {
        await handle.close();
      }
      return LocalPlaybackSourceStatus.readable;
    } on FileSystemException catch (e) {
      final code = e.osError?.errorCode;
      if (code == 1 || code == 13) {
        return LocalPlaybackSourceStatus.permissionDenied;
      }
      if (code == 2) return LocalPlaybackSourceStatus.notFound;
      return LocalPlaybackSourceStatus.unavailable;
    } catch (_) {
      return LocalPlaybackSourceStatus.unavailable;
    }
  }

  static LocalPlaybackSourceStatus _parseStatus(String? status) {
    return switch (status) {
      'readable' => LocalPlaybackSourceStatus.readable,
      'permissionDenied' => LocalPlaybackSourceStatus.permissionDenied,
      'notFound' => LocalPlaybackSourceStatus.notFound,
      'unknown' => LocalPlaybackSourceStatus.unknown,
      _ => LocalPlaybackSourceStatus.unavailable,
    };
  }

  static Future<String?> _defaultLookupMediaStoreUri(String rawPath) async {
    if (!Platform.isAndroid) return null;
    try {
      return await _storageChannel.invokeMethod<String>(
        'resolveMediaStoreAudioUri',
        {'path': rawPath},
      );
    } catch (_) {
      return null;
    }
  }

  static Future<String?> _defaultLookupSafUri(
    String folderUri,
    String relativeFolderPath,
    String fileName,
  ) async {
    if (!Platform.isAndroid) return null;
    try {
      return await _storageChannel
          .invokeMethod<String>('resolveSafDocumentUri', {
            'folderUri': folderUri,
            'relativeFolderPath': relativeFolderPath,
            'fileName': fileName,
          });
    } catch (_) {
      return null;
    }
  }
}
