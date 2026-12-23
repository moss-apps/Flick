import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../core/utils/app_log.dart';
import '../data/database.dart';
import '../data/repositories/song_repository.dart';
import '../models/song.dart';
import '../src/rust/api/audio_api.dart' as rust_audio;
import '../src/rust/api/scanner.dart' as rust_scanner;
import 'network_policy.dart';
import 'network_storage_preferences.dart';
import 'offline_download_repository.dart';
import 'sources/network_source_service.dart';

typedef NetworkMetadataWriter =
    Future<void> Function(
      String filePath, {
      int? sampleRate,
      int? bitDepth,
      int? durationMs,
    });

/// Bridges playback/download for network-sourced songs.
///
/// A cache hit returns the local file path immediately (gapless/crossfade
/// handoff reads a local file); a miss downloads the original-quality stream
/// into [NetworkCacheService] via the protocol service registered for the
/// song's `sourceType`.
class RemoteSourceService {
  RemoteSourceService._({
    Future<rust_scanner.AudioFileMetadata?> Function(String)? metadataReader,
    NetworkMetadataWriter? metadataWriter,
  }) : _metadataReader =
           metadataReader ??
           ((path) => rust_scanner.extractFileMetadata(path: path)),
       _metadataWriter = metadataWriter;

  final Future<rust_scanner.AudioFileMetadata?> Function(String)
  _metadataReader;
  final NetworkMetadataWriter? _metadataWriter;
  final NetworkPolicy _networkPolicy = NetworkPolicy();

  static RemoteSourceService instance = RemoteSourceService._();

  @visibleForTesting
  static RemoteSourceService create({
    Future<rust_scanner.AudioFileMetadata?> Function(String)? metadataReader,
    NetworkMetadataWriter? metadataWriter,
  }) => RemoteSourceService._(
    metadataReader: metadataReader,
    metadataWriter: metadataWriter,
  );

  /// Progress (0..1) of the interactive playback download, null when idle.
  final ValueNotifier<double?> downloadProgressNotifier = ValueNotifier(null);
  int _progressGeneration = 0;

  Future<String?> _permanentDownloadPath(Song song) async {
    final explicit = song.localDownloadPath;
    if (explicit != null) {
      if (!song.downloadAvailable) return null;
      return await File(explicit).exists() ? explicit : null;
    }
    final serverId = song.remoteServerId;
    final remoteId = song.remoteId;
    if (serverId == null || remoteId == null || !Database.isOpen) return null;
    try {
      final row = await OfflineDownloadRepository().getByTrack(
        serverId,
        remoteId,
      );
      if (row == null || !row.available) return null;
      return await File(row.localPath).exists() ? row.localPath : null;
    } catch (_) {
      return null;
    }
  }

  /// Songs whose format probe failed (e.g. AAC-in-M4A Symphonia gap);
  /// skip retrying them every play.
  final Set<String> _probeFailed = {};
  final Set<String> _probed = {};
  final Set<String> _probing = {};

  Future<NetworkServerEntity> _serverFor(Song song) async {
    final serverId = song.remoteServerId;
    if (serverId == null) {
      throw StateError('Network song has no remote server id');
    }
    final server = await Database.networkServers.get(serverId);
    if (server == null) {
      throw StateError('Network server $serverId not found');
    }
    if (server.protocol != song.sourceType) {
      throw StateError('Network song protocol does not match its server');
    }
    return server;
  }

  /// Ensure a playable local copy of [song] exists and return its path.
  /// Downloads (with progress on [downloadProgressNotifier]) when uncached.
  Future<String> ensureLocal(Song song, {bool reportProgress = true}) async {
    if (!song.isNetworkSource) {
      throw StateError('Song is not a network source');
    }
    if (song.hasPermanentDownload && !song.downloadAvailable) {
      throw StateError('offline_volume_unavailable');
    }
    final permanent = await _permanentDownloadPath(song);
    if (permanent != null) return permanent;

    final server = await _serverFor(song);
    final remoteId = song.remoteId;
    if (remoteId == null) {
      throw StateError('Network song has no remote id');
    }
    final service = networkSourceServiceFor(server.protocol);
    final generation = reportProgress ? ++_progressGeneration : 0;
    try {
      final path = await service.stream(
        server,
        remoteId,
        extension: song.fileType,
        onProgress: reportProgress
            ? (p) {
                if (generation == _progressGeneration) {
                  downloadProgressNotifier.value = p;
                }
              }
            : null,
      );
      unawaited(backfillAudioMetadata(song, path));
      return path;
    } finally {
      if (reportProgress &&
          generation == _progressGeneration &&
          !song.hasPermanentDownload) {
        downloadProgressNotifier.value = null;
      }
    }
  }

  /// Backfill missing duration/format from a cached original without blocking
  /// playback. HTTP-direct streams skip this; sync never downloads every song.
  @visibleForTesting
  Future<void> backfillAudioMetadata(Song song, String localPath) async {
    if (song.sampleRate != null &&
        song.bitDepth != null &&
        song.duration > Duration.zero) {
      return;
    }
    if (_probeFailed.contains(song.id) ||
        _probed.contains(song.id) ||
        !_probing.add(song.id)) {
      return;
    }
    try {
      final metadata = await _metadataReader(localPath);
      // Some formats support the lightweight format probe but not tag reads.
      rust_audio.AudioProbeFormat? probed;
      if (metadata?.sampleRate == null) {
        try {
          probed = await rust_audio.audioProbeFormat(path: localPath);
        } catch (_) {
          /* A missing format probe must not discard a valid duration. */
        }
      }
      await (_metadataWriter ?? SongRepository().updateAudioFormat)(
        song.filePath!,
        sampleRate: metadata?.sampleRate ?? probed?.sampleRate,
        bitDepth: metadata?.bitDepth ?? probed?.bitsPerSample,
        durationMs: metadata?.durationMs?.toInt(),
      );
      _probed.add(song.id);
    } catch (e) {
      _probeFailed.add(song.id);
      AppLog.instance.add('Network metadata backfill result=failed');
    } finally {
      _probing.remove(song.id);
    }
  }

  /// Resolve a direct ranged HTTP stream for [song] when the protocol supports
  /// byte-range requests. Returns null when unsupported (UPnP/SMB) or on
  /// resolve failure — callers fall back to cache-then-play via [ensureLocal].
  Future<({String url, Map<String, String> headers})?> resolveHttpPlayback(
    Song song,
  ) async {
    if (!song.isNetworkSource) return null;
    final remoteId = song.remoteId;
    if (remoteId == null) return null;
    // A permanent original always wins over remote streaming so the saved
    // copy works offline, stays bit-identical, and avoids network traffic.
    if (await _permanentDownloadPath(song) != null) return null;
    try {
      final server = await _serverFor(song);
      final service = networkSourceServiceFor(server.protocol);
      return await service.streamDescriptor(
        server,
        remoteId,
        extension: song.fileType,
      );
    } catch (e) {
      AppLog.instance.add('HTTP stream resolve failed (${e.runtimeType})');
      return null;
    }
  }

  /// Background prefetch for the next queue entry. Best effort: never throws,
  /// does not touch [downloadProgressNotifier] (interactive downloads own it).
  Future<void> prefetch(Song song) async {
    try {
      if (NetworkStoragePreferences.wifiOnlyPrefetch &&
          !await _networkPolicy.isUnmetered()) {
        return;
      }
      await ensureLocal(song, reportProgress: false);
    } catch (e) {
      AppLog.instance.add('Network prefetch result=failed');
    }
  }
}
