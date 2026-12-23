import 'dart:convert';

import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/database.dart';
import '../data/repositories/song_repository.dart';
import '../src/rust/api/metadata_editor.dart' as rust_metadata;
import 'network_transfer_service.dart';
import 'sources/network_source_service.dart';
import 'sources/smb_service.dart';
import 'sources/webdav_service.dart';

/// Background, bounded metadata pass for file-based NAS libraries.
///
/// Listing metadata is already usable; this pass reads at most a 512 KiB
/// prefix per unchanged file through SMB positioned reads or WebDAV Range,
/// skips files whose content revision was already processed and never
/// overwrites local edits. A file that cannot be parsed within that prefix
/// keeps its path-derived metadata.
class NetworkMetadataEnrichmentService {
  NetworkMetadataEnrichmentService({
    SongRepository? songRepository,
    NetworkTransferCancelToken? cancelToken,
  }) : _repo = songRepository ?? SongRepository(),
       _cancelToken = cancelToken;

  static const _enabledPrefix = 'network_metadata_enrichment_';
  static const _processedPrefix = 'network_metadata_processed_v1_';
  static const initialReadBudgetBytes = 512 * 1024;
  static const hardReadBudgetBytes = 2 * 1024 * 1024;
  static const readConcurrency = 2;

  static final NetworkMetadataEnrichmentService instance =
      NetworkMetadataEnrichmentService();

  final SongRepository _repo;
  final NetworkTransferCancelToken? _cancelToken;
  final Map<int, NetworkTransferCancelToken> _activeTokens = {};
  final Map<
    int,
    ({NetworkServerEntity server, NetworkTransferCancelToken? token})
  >
  _queued = {};

  Future<bool> isServerEnabled(int serverId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('$_enabledPrefix$serverId') ?? false;
  }

  Future<void> setServerEnabled(int serverId, bool enabled) async {
    if (!enabled) {
      _queued.remove(serverId);
      _activeTokens[serverId]?.cancel();
    }
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.setBool('$_enabledPrefix$serverId', enabled);
    if (!enabled) {
      _queued.remove(serverId);
      _activeTokens[serverId]?.cancel();
    }
    await saved;
    if (!enabled) {
      await prefs.remove('$_processedPrefix$serverId');
    }
  }

  Future<Map<String, String>> _loadProcessed(int serverId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_processedPrefix$serverId');
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return {
        for (final entry in decoded.entries)
          if (entry.key is String && entry.value is String)
            entry.key as String: entry.value as String,
      };
    } catch (_) {
      return {};
    }
  }

  Future<void> _saveProcessed(
    int serverId,
    Map<String, String> processed,
    NetworkTransferCancelToken token,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    if (token.isCancelled ||
        prefs.getBool('$_enabledPrefix$serverId') != true) {
      return;
    }
    await prefs.setString('$_processedPrefix$serverId', jsonEncode(processed));
  }

  Future<void> enrichServer(
    NetworkServerEntity server, {
    NetworkTransferCancelToken? cancelToken,
  }) async {
    if (server.protocol != NetworkProtocol.smb &&
        server.protocol != NetworkProtocol.webdav) {
      return;
    }
    if (!Database.isOpen || !await isServerEnabled(server.id)) return;
    final token = cancelToken ?? _cancelToken ?? NetworkTransferCancelToken();
    if (token.isCancelled) return;
    if (_activeTokens.containsKey(server.id)) {
      _queued[server.id] = (server: server, token: cancelToken);
      return;
    }
    _activeTokens[server.id] = token;
    try {
      await _enrichServerLocked(server, token);
    } finally {
      _activeTokens.remove(server.id);
      final next = _queued.remove(server.id);
      if (next != null) {
        await enrichServer(next.server, cancelToken: next.token);
      }
    }
  }

  Future<void> _enrichServerLocked(
    NetworkServerEntity server,
    NetworkTransferCancelToken token,
  ) async {
    final songs = await _repo.getSongsByRemoteServer(server.id);
    if (songs.isEmpty) return;
    final processed = await _loadProcessed(server.id);
    final entries = await _repo.isar.networkSyncEntryEntitys
        .filter()
        .serverIdEqualTo(server.id)
        .findAll();
    final byRemote = {for (final entry in entries) entry.remoteId: entry};
    final pending =
        <
          ({
            SongEntity song,
            NetworkSyncEntryEntity entry,
            String revisionKey,
            String extension,
          })
        >[];
    for (final song in songs) {
      final entry = byRemote[song.remoteId];
      if (entry == null || song.hiddenBySourceScope) continue;
      final ext = song.fileType?.toLowerCase();
      if (ext == null || ext.isEmpty || ext == 'dsf' || ext == 'dff') continue;
      final revision = entry.contentRevision;
      final revisionKey = revision == null
          ? 'generation:${entry.generation}'
          : 'revision:$revision';
      if (processed[entry.remoteId] == revisionKey ||
          (revision != null && song.remoteMetadataRevision == revision)) {
        continue;
      }
      pending.add((
        song: song,
        entry: entry,
        revisionKey: revisionKey,
        extension: ext,
      ));
    }
    if (pending.isEmpty) return;

    var index = 0;
    var batchesSinceSave = 0;
    while (index < pending.length) {
      if (token.isCancelled) return;
      if (!await isServerEnabled(server.id)) return;
      final batch = pending.skip(index).take(readConcurrency);
      index += readConcurrency;
      await Future.wait(
        batch.map((item) async {
          if (token.isCancelled) return;
          final remoteId = item.entry.remoteId;
          List<int> bytes;
          try {
            bytes = await _readPrefix(server, remoteId, token);
          } catch (_) {
            // Transient/unreadable files stay retryable on a future pass.
            return;
          }
          if (token.isCancelled || !await isServerEnabled(server.id)) return;
          rust_metadata.RemoteTagReadResult? tags;
          if (bytes.isNotEmpty) {
            try {
              tags = await rust_metadata.readTagsFromBytes(
                data: bytes,
                extension_: item.extension,
              );
            } catch (_) {
              // Unsupported and tail-based tags keep the path-derived listing.
            }
          }
          if (token.isCancelled || !await isServerEnabled(server.id)) return;
          if (tags != null) {
            final applied = await _repo.applyRemoteMetadataEnrichment(
              serverId: server.id,
              remoteId: remoteId,
              expectedFileSize: item.song.fileSize,
              expectedGeneration: item.entry.generation,
              contentRevision: item.entry.contentRevision,
              isCancelled: () => token.isCancelled,
              title: tags.title,
              artist: tags.artist,
              album: tags.album,
              albumArtist: tags.albumArtist,
              genre: tags.genre,
              year: tags.year,
              trackNumber: tags.trackNumber,
              discNumber: tags.discNumber,
              sampleRate: tags.sampleRate,
              bitDepth: tags.bitDepth,
              durationMs: tags.durationMs?.toInt(),
            );
            if (!applied) return;
          }
          if (!token.isCancelled) processed[remoteId] = item.revisionKey;
        }),
      );
      if (token.isCancelled) return;
      batchesSinceSave++;
      if (batchesSinceSave >= 32) {
        batchesSinceSave = 0;
        await _saveProcessed(server.id, processed, token);
      }
    }
    await _saveProcessed(server.id, processed, token);
  }

  Future<List<int>> _readPrefix(
    NetworkServerEntity server,
    String remoteId,
    NetworkTransferCancelToken token,
  ) async {
    token.throwIfCancelled();
    final service = networkSourceServiceFor(server.protocol);
    if (service is WebdavService) {
      return service.readPrefix(
        server,
        remoteId,
        maxBytes: initialReadBudgetBytes,
        cancelToken: token,
      );
    }
    if (service is SmbService) {
      final bytes = await service.readRange(
        server,
        remoteId,
        length: initialReadBudgetBytes,
      );
      token.throwIfCancelled();
      return bytes;
    }
    return const [];
  }
}
