import 'package:isar_community/isar.dart';

import '../../data/entities/network_playlist_entity.dart';
import '../../data/entities/network_server_entity.dart';
import '../../data/entities/network_sync_checkpoint_entity.dart';
import '../../data/entities/network_sync_entry_entity.dart';
import '../../data/entities/network_sync_job_entity.dart';
import '../../data/entities/network_sync_scope_entity.dart';
import '../../data/entities/offline_download_entity.dart';
import '../../data/entities/song_entity.dart';
import '../../data/repositories/network_sync_repository.dart';
import '../../data/repositories/song_repository.dart';
import '../offline_download_repository.dart';
import '../network_cache_service.dart';
import 'context.dart';
import 'failure.dart';
import 'network_sync_models.dart';

enum NetworkSyncFinalizeOutcome {
  success,
  emptyLibraryRefused,
  configurationChanged,
  cancelled,
  notOwner,
  serverMissing,
  incomplete,
}

class NetworkSyncFinalizeResult {
  const NetworkSyncFinalizeResult(this.outcome, {this.failure});
  final NetworkSyncFinalizeOutcome outcome;
  final NetworkSyncFailure? failure;

  bool get succeeded => outcome == NetworkSyncFinalizeOutcome.success;
}

class NetworkSyncWriteResult {
  const NetworkSyncWriteResult({
    required this.written,
    required this.changedContentIds,
    this.addedCount = 0,
    this.updatedCount = 0,
  });
  final int written;
  final List<String> changedContentIds;
  final int addedCount;
  final int updatedCount;
}

class _ScheduledLibraryWipeException implements Exception {
  const _ScheduledLibraryWipeException();
}

/// Applies streamed observations in bounded Isar transactions and performs the
/// single atomic reconciliation/finalization transaction.
class NetworkSyncWriter {
  NetworkSyncWriter({
    required Isar isar,
    required NetworkSyncRepository repository,
    NetworkCacheService? cache,
    SongRepository? songRepository,
  }) : _isar = isar,
       _cache = cache,
       _songRepository = songRepository ?? SongRepository(isar: isar);

  final Isar _isar;
  final NetworkCacheService? _cache;
  final SongRepository _songRepository;

  static const int _lookupChunk = 250;

  Future<NetworkSyncWriteResult> writeObservations({
    required NetworkServerEntity server,
    required int generation,
    required List<NetworkSongObservation> observations,
  }) async {
    if (observations.isEmpty) {
      return const NetworkSyncWriteResult(written: 0, changedContentIds: []);
    }

    final deduped = <String, NetworkSongObservation>{};
    for (final observation in observations) {
      final remoteId = observation.entity.remoteId;
      if (remoteId == null || remoteId.isEmpty) continue;
      final previous = deduped[remoteId];
      if (previous == null || previous.playlistReference) {
        deduped[remoteId] = observation;
        continue;
      }
      if (observation.playlistReference) continue;
      final roots = <String>{
        ...previous.allRootIds,
        ...observation.allRootIds,
      }.toList()..sort();
      deduped[remoteId] = NetworkSongObservation(
        entity: observation.entity,
        revision: observation.revision,
        metadataRevision:
            observation.metadataRevision ?? previous.metadataRevision,
        userStateRevision:
            observation.userStateRevision ?? previous.userStateRevision,
        rootIds: roots,
      );
    }
    final batch = deduped.values.toList();
    if (batch.isEmpty) {
      return const NetworkSyncWriteResult(written: 0, changedContentIds: []);
    }

    final now = DateTime.now();
    final changedContentIds = <String>[];
    var written = 0;
    var addedCount = 0;
    var updatedCount = 0;

    await _isar.writeTxn(() async {
      for (var start = 0; start < batch.length; start += _lookupChunk) {
        final end = (start + _lookupChunk).clamp(0, batch.length);
        final chunk = batch.sublist(start, end);
        final paths = chunk.map((o) => o.entity.filePath).toList();
        final offsets = chunk
            .map((o) => o.entity.startOffsetMs)
            .toList(growable: false);
        final existingRows = await _isar.songEntitys
            .getAllByFilePathStartOffsetMs(paths, offsets);
        final remoteIds = chunk
            .map((o) => o.entity.remoteId!)
            .toList(growable: false);
        final previousEntries = await _isar.networkSyncEntryEntitys
            .getAllByServerIdRemoteId(
              List<int>.filled(remoteIds.length, server.id),
              remoteIds,
            );
        final previousByRemote = <String, NetworkSyncEntryEntity?>{};
        for (var i = 0; i < remoteIds.length; i++) {
          previousByRemote[remoteIds[i]] = previousEntries[i];
        }

        final toPut = <SongEntity>[];
        final entriesToPut = <NetworkSyncEntryEntity>[];
        for (var i = 0; i < chunk.length; i++) {
          final observation = chunk[i];
          final listing = observation.entity;
          final remoteId = listing.remoteId!;
          final existing = existingRows[i];
          final previousEntry = previousByRemote[remoteId];

          if (observation.playlistReference) {
            if (existing == null) {
              listing.hiddenBySourceScope = true;
              toPut.add(listing);
              addedCount++;
              written++;
            }
            continue;
          }

          var previousRevision = previousEntry?.contentRevision;
          var observedRevision = observation.revision;
          var smbLegacyRevision = false;
          if (server.protocol == 'smb') {
            previousRevision = _normalizeSmbRevision(previousRevision);
            observedRevision = _normalizeSmbRevision(observedRevision);
            smbLegacyRevision = _legacySmbRevisionEquivalent(
              previousRevision,
              observedRevision,
            );
            if (_legacySmbRevisionEquivalent(
              observedRevision,
              previousRevision,
            )) {
              // A missing mtime must not discard a known baseline.
              observedRevision = previousRevision;
            }
          }
          final revisionChanged =
              previousRevision != null &&
              observedRevision != null &&
              previousRevision != observedRevision &&
              !smbLegacyRevision;
          final sizeChanged =
              existing != null &&
              existing.fileSize != null &&
              listing.fileSize != null &&
              existing.fileSize != listing.fileSize;
          final contentChanged = revisionChanged || sizeChanged;
          final preserveRemoteTags =
              !contentChanged &&
              existing?.remoteMetadataRevision != null &&
              observedRevision != null &&
              existing!.remoteMetadataRevision == observedRevision;

          final needsSongPut =
              existing == null ||
              contentChanged ||
              _networkListingDiffers(
                existing,
                listing,
                preserveRemoteTags: preserveRemoteTags,
              );
          // mergeNetworkListing mutates and returns [existing], so the
          // unchanged-write decision must be made before calling it.
          final merged = SongRepository.mergeNetworkListing(
            listing,
            existing,
            contentChanged: contentChanged,
            preserveRemoteTags: preserveRemoteTags,
          );
          if (existing != null && merged.id != existing.id) {
            merged.id = existing.id;
          }
          if (contentChanged && existing != null) {
            changedContentIds.add(remoteId);
          }
          if (needsSongPut) {
            toPut.add(merged);
            if (existing == null) {
              addedCount++;
            } else {
              updatedCount++;
            }
          }

          final entry = previousEntry ?? NetworkSyncEntryEntity()
            ..serverId = server.id;
          final roots = <String>{
            if (previousEntry != null &&
                (previousEntry.generation == generation ||
                    observation.allRootIds.isEmpty))
              ...previousEntry.rootIds,
            ...observation.allRootIds,
          }.toList()..sort();
          entry
            ..remoteId = remoteId
            ..generation = generation
            ..contentRevision = observedRevision
            ..observedAt = now
            ..rootIds = roots;
          if (observation.metadataRevision != null) {
            entry.metadataRevision = observation.metadataRevision;
          }
          if (observation.userStateRevision != null) {
            entry.userStateRevision = observation.userStateRevision;
          }
          entriesToPut.add(entry);
          written++;
        }
        if (toPut.isNotEmpty) await _isar.songEntitys.putAll(toPut);
        await _isar.networkSyncEntryEntitys.putAll(entriesToPut);
      }
    });

    final cache = _cache;
    if (cache != null) {
      for (final remoteId in changedContentIds) {
        final key = server.protocol == 'smb' ? 'smb-v2:$remoteId' : remoteId;
        try {
          await cache.remove(server.id, key);
        } catch (_) {
          // Best effort; stale cache can never be reused after learned audio
          // metadata was cleared because playback re-inspects the stream.
        }
      }
    }

    return NetworkSyncWriteResult(
      written: written,
      changedContentIds: changedContentIds,
      addedCount: addedCount,
      updatedCount: updatedCount,
    );
  }

  Future<int> _visibleSongCount(int serverId) async {
    // Legacy rows upgraded from earlier schemas may not have the backfilled
    // bool, so avoid a persisted bool filter and count visible rows in Dart.
    final rows = await _isar.songEntitys
        .filter()
        .remoteServerIdEqualTo(serverId)
        .findAll();
    return rows.where((song) => !song.hiddenBySourceScope).length;
  }

  /// Atomically verifies ownership/config/cancellation and commits stale-track
  /// removal, staged playlist publication, checkpoint advance and lastSyncedAt.
  Future<NetworkSyncFinalizeResult> finalize({
    required NetworkServerEntity server,
    required int generation,
    required NetworkSyncMode mode,
    required NetworkSyncContext context,
  }) async {
    final expectedFingerprint = NetworkSyncRepository.configFingerprint(server);
    final now = DateTime.now();

    try {
      return await _isar.writeTxn<NetworkSyncFinalizeResult>(() async {
        final job = await _isar.networkSyncJobEntitys.getByServerId(server.id);
        if (job == null ||
            job.generation != generation ||
            NetworkSyncStatus.parse(job.status) != NetworkSyncStatus.running) {
          return const NetworkSyncFinalizeResult(
            NetworkSyncFinalizeOutcome.notOwner,
            failure: NetworkSyncFailure(NetworkSyncFailureCode.interrupted),
          );
        }
        if (job.cancelRequested) {
          return const NetworkSyncFinalizeResult(
            NetworkSyncFinalizeOutcome.cancelled,
            failure: NetworkSyncFailure(NetworkSyncFailureCode.interrupted),
          );
        }
        final storedServer = await _isar.networkServerEntitys.get(server.id);
        if (storedServer == null) {
          return const NetworkSyncFinalizeResult(
            NetworkSyncFinalizeOutcome.serverMissing,
            failure: NetworkSyncFailure(
              NetworkSyncFailureCode.configurationChanged,
            ),
          );
        }
        if (NetworkSyncRepository.configFingerprint(storedServer) !=
                job.configFingerprint ||
            job.configFingerprint != expectedFingerprint) {
          return const NetworkSyncFinalizeResult(
            NetworkSyncFinalizeOutcome.configurationChanged,
            failure: NetworkSyncFailure(
              NetworkSyncFailureCode.configurationChanged,
            ),
          );
        }
        if (!context.wasAuthoritative || context.incomplete) {
          return NetworkSyncFinalizeResult(
            NetworkSyncFinalizeOutcome.incomplete,
            failure:
                context.incompleteFailure ??
                const NetworkSyncFailure(
                  NetworkSyncFailureCode.incompleteTraversal,
                ),
          );
        }

        final isScheduled =
            NetworkSyncTrigger.parse(job.trigger) ==
            NetworkSyncTrigger.scheduled;
        job
          ..effectiveMode = mode.name
          ..reconciliation = context.reconciliation.name
          ..songsRemoved ??= 0;

        if (mode == NetworkSyncMode.playlistsOnly) {
          if (context.playlistsAuthoritative) {
            await _publishStagedPlaylists(
              serverId: server.id,
              staged: context.stagedPlaylists,
              now: now,
            );
          }
          final checkpoint = await _updateCheckpoint(
            server: storedServer,
            generation: generation,
            context: context,
            now: now,
            advanceTrackCheckpoint: false,
          );
          await _isar.networkSyncCheckpointEntitys.put(checkpoint);
          job
            ..status = NetworkSyncStatus.success.name
            ..stage = NetworkSyncStage.finalizing.name
            ..failureCode = null
            ..currentItem = null
            ..updatedAt = now
            ..finishedAt = now;
          job.songsRemoved = 0;
          await _isar.networkSyncJobEntitys.put(job);
          await NetworkSyncRepository.recordHistoryInTxn(_isar, job, now: now);
          storedServer.lastSyncedAt = now;
          await _isar.networkServerEntitys.put(storedServer);
          return const NetworkSyncFinalizeResult(
            NetworkSyncFinalizeOutcome.success,
          );
        }

        final visibleBefore = isScheduled
            ? await _visibleSongCount(server.id)
            : 0;

        if (context.scopeTracking) {
          final storedScope = await _isar.networkSyncScopeEntitys.getByServerId(
            server.id,
          );
          if ((storedScope?.revision ?? 0) != context.scopeRevision ||
              (isScheduled && (storedScope?.hasPendingScope ?? false))) {
            return const NetworkSyncFinalizeResult(
              NetworkSyncFinalizeOutcome.configurationChanged,
              failure: NetworkSyncFailure(
                NetworkSyncFailureCode.configurationChanged,
              ),
            );
          }
        }

        if (context.reconciliation == NetworkSyncReconciliation.delta) {
          if (!context.hasCompletedCheckpoint ||
              context.mode == NetworkSyncMode.full) {
            return const NetworkSyncFinalizeResult(
              NetworkSyncFinalizeOutcome.incomplete,
              failure: NetworkSyncFailure(
                NetworkSyncFailureCode.incompleteTraversal,
              ),
            );
          }
          final removed = await _removeDeltaRows(
            server.id,
            context.deltaDeletedRemoteIds,
            context.deltaDeletedPrefixes,
          );
          job.songsRemoved = removed;
          await _reconcileOfflineDownloads(server);
          await _publishScopeVisibility(
            serverId: server.id,
            scopeIsEntire: context.scopeIsEntire,
            scopeRootIds: context.scopeRootIds,
            now: now,
          );
          if (context.playlistsAuthoritative) {
            await _publishStagedPlaylists(
              serverId: server.id,
              staged: context.stagedPlaylists,
              now: now,
            );
          }
          if (isScheduled && visibleBefore > 0) {
            if (await _visibleSongCount(server.id) == 0) {
              throw const _ScheduledLibraryWipeException();
            }
          }
          final checkpoint = await _updateCheckpoint(
            server: storedServer,
            generation: generation,
            context: context,
            now: now,
            advanceTrackCheckpoint: true,
          );
          await _isar.networkSyncCheckpointEntitys.put(checkpoint);
          job
            ..status = NetworkSyncStatus.success.name
            ..stage = NetworkSyncStage.finalizing.name
            ..failureCode = null
            ..currentItem = null
            ..updatedAt = now
            ..finishedAt = now;
          await _isar.networkSyncJobEntitys.put(job);
          await NetworkSyncRepository.recordHistoryInTxn(_isar, job, now: now);
          storedServer.lastSyncedAt = now;
          await _isar.networkServerEntitys.put(storedServer);
          return const NetworkSyncFinalizeResult(
            NetworkSyncFinalizeOutcome.success,
          );
        }

        if (!context.unchanged) {
          final observedCount = await _isar.networkSyncEntryEntitys
              .filter()
              .serverIdEqualTo(server.id)
              .and()
              .generationEqualTo(generation)
              .count();
          final existingCount = await _isar.songEntitys
              .where()
              .remoteServerIdEqualTo(server.id)
              .count();
          final existingCheckpoint = await _isar.networkSyncCheckpointEntitys
              .getByServerId(server.id);

          if (observedCount == 0 && existingCount > 0) {
            if (isScheduled) {
              throw const _ScheduledLibraryWipeException();
            }
            if (existingCheckpoint?.zeroGuardPending != true) {
              final guard = existingCheckpoint ?? NetworkSyncCheckpointEntity()
                ..serverId = server.id
                ..protocol = server.protocol
                ..generation = generation;
              guard
                ..protocol = server.protocol
                ..configFingerprint = job.configFingerprint
                ..zeroGuardPending = true
                ..lastAttemptAt = now
                ..lastFailureCode = NetworkSyncFailureCode.emptyLibrary.name
                ..updatedAt = now;
              await _isar.networkSyncCheckpointEntitys.put(guard);
              job
                ..status = NetworkSyncStatus.failed.name
                ..failureCode = NetworkSyncFailureCode.emptyLibrary.name
                ..currentItem = null
                ..updatedAt = now
                ..finishedAt = now;
              job
                ..effectiveMode = mode.name
                ..reconciliation = context.reconciliation.name
                ..songsRemoved = 0;
              await _isar.networkSyncJobEntitys.put(job);
              await NetworkSyncRepository.recordHistoryInTxn(
                _isar,
                job,
                now: now,
              );
              return const NetworkSyncFinalizeResult(
                NetworkSyncFinalizeOutcome.emptyLibraryRefused,
                failure: NetworkSyncFailure(
                  NetworkSyncFailureCode.emptyLibrary,
                ),
              );
            }
          }

          final selectedRootSet = context.scopeRootIds.toSet();
          job.songsRemoved = await _deleteStaleSongs(
            server.id,
            generation,
            scopeIsEntire: context.scopeIsEntire,
            selectedRootIds: selectedRootSet,
            playlistSongIds: {
              for (final playlist in context.stagedPlaylists)
                ...playlist.songIds,
            },
          );
          await _deleteStaleEntries(
            server.id,
            generation,
            scopeIsEntire: context.scopeIsEntire,
            selectedRootIds: selectedRootSet,
          );
          await _reconcileOfflineDownloads(server);
          if (context.playlistsAuthoritative) {
            await _publishStagedPlaylists(
              serverId: server.id,
              staged: context.stagedPlaylists,
              now: now,
            );
          }
        } else if (context.playlistsAuthoritative) {
          await _publishStagedPlaylists(
            serverId: server.id,
            staged: context.stagedPlaylists,
            now: now,
          );
        }

        if (context.scopeTracking && !context.unchanged) {
          await _publishScopeVisibility(
            serverId: server.id,
            scopeIsEntire: context.scopeIsEntire,
            scopeRootIds: context.scopeRootIds,
            now: now,
          );
        }
        if (isScheduled && visibleBefore > 0) {
          if (await _visibleSongCount(server.id) == 0) {
            throw const _ScheduledLibraryWipeException();
          }
        }

        final checkpoint = await _updateCheckpoint(
          server: storedServer,
          generation: generation,
          context: context,
          now: now,
          advanceTrackCheckpoint: true,
        );
        await _isar.networkSyncCheckpointEntitys.put(checkpoint);
        job
          ..status = NetworkSyncStatus.success.name
          ..stage = NetworkSyncStage.finalizing.name
          ..failureCode = null
          ..currentItem = null
          ..updatedAt = now
          ..finishedAt = now;
        await _isar.networkSyncJobEntitys.put(job);
        await NetworkSyncRepository.recordHistoryInTxn(_isar, job, now: now);
        storedServer.lastSyncedAt = now;
        await _isar.networkServerEntitys.put(storedServer);
        return const NetworkSyncFinalizeResult(
          NetworkSyncFinalizeOutcome.success,
        );
      });
    } on _ScheduledLibraryWipeException {
      // The outer transaction rolled back every song/playlist/scope mutation.
      // Persist only the sanitized refusal and history, without touching
      // checkpoint.zeroGuardPending.
      return _isar.writeTxn<NetworkSyncFinalizeResult>(() async {
        final current = await _isar.networkSyncJobEntitys.getByServerId(
          server.id,
        );
        if (current != null &&
            current.generation == generation &&
            NetworkSyncStatus.parse(current.status) ==
                NetworkSyncStatus.running) {
          current
            ..status = NetworkSyncStatus.failed.name
            ..stage = NetworkSyncStage.finalizing.name
            ..failureCode = NetworkSyncFailureCode.emptyLibrary.name
            ..currentItem = null
            ..effectiveMode = mode.name
            ..reconciliation = context.reconciliation.name
            ..songsRemoved = 0
            ..cancelRequested = false
            ..updatedAt = now
            ..finishedAt = DateTime.now();
          await _isar.networkSyncJobEntitys.put(current);
          await NetworkSyncRepository.recordHistoryInTxn(
            _isar,
            current,
            now: current.finishedAt,
          );
        }
        return const NetworkSyncFinalizeResult(
          NetworkSyncFinalizeOutcome.emptyLibraryRefused,
          failure: NetworkSyncFailure(NetworkSyncFailureCode.emptyLibrary),
        );
      });
    }
  }

  Future<NetworkSyncCheckpointEntity> _updateCheckpoint({
    required NetworkServerEntity server,
    required int generation,
    required NetworkSyncContext context,
    required DateTime now,
    required bool advanceTrackCheckpoint,
  }) async {
    final existing = await _isar.networkSyncCheckpointEntitys.getByServerId(
      server.id,
    );
    final checkpoint = existing ?? NetworkSyncCheckpointEntity()
      ..serverId = server.id
      ..protocol = server.protocol
      ..generation = generation;
    checkpoint
      ..protocol = server.protocol
      ..configFingerprint = NetworkSyncRepository.configFingerprint(server)
      ..lastAttemptAt = now
      ..lastFailureCode = null
      ..updatedAt = now;
    if (advanceTrackCheckpoint) {
      checkpoint
        ..generation = generation
        ..complete = true
        ..lastSuccessfulSyncAt = now
        ..zeroGuardPending = false;
      if (context.cursorSet) checkpoint.cursor = context.cursor;
      if (context.revisionSet) checkpoint.revision = context.revision;
    }
    return checkpoint;
  }

  Future<int> _deleteStaleSongs(
    int serverId,
    int generation, {
    required bool scopeIsEntire,
    required Set<String> selectedRootIds,
    required Set<String> playlistSongIds,
  }) async {
    var afterId = 0;
    final staleIds = <Id>[];
    final staleRemoteById = <Id, String>{};
    while (true) {
      final rows = await _isar.songEntitys
          .where()
          .idGreaterThan(afterId)
          .filter()
          .remoteServerIdEqualTo(serverId)
          .limit(_lookupChunk)
          .findAll();
      if (rows.isEmpty) break;
      afterId = rows.last.id;
      final remoteIds = <String>[];
      final rowIds = <Id>[];
      for (final row in rows) {
        final remoteId = row.remoteId;
        if (remoteId == null || remoteId.isEmpty) {
          if (scopeIsEntire) staleIds.add(row.id);
          continue;
        }
        remoteIds.add(remoteId);
        rowIds.add(row.id);
        staleRemoteById[row.id] = remoteId;
      }
      if (remoteIds.isNotEmpty) {
        final entries = await _isar.networkSyncEntryEntitys
            .getAllByServerIdRemoteId(
              List<int>.filled(remoteIds.length, serverId),
              remoteIds,
            );
        for (var i = 0; i < entries.length; i++) {
          final entry = entries[i];
          if (entry == null) {
            if (scopeIsEntire) staleIds.add(rowIds[i]);
            continue;
          }
          if (entry.generation == generation) continue;
          if (scopeIsEntire) {
            staleIds.add(rowIds[i]);
          } else if (entry.rootIds.any(selectedRootIds.contains)) {
            // The item lives in a root covered by this authoritative scan but
            // was not observed, so it is genuinely stale. Rows outside the
            // selected roots are retained (and hidden by the finalizer).
            staleIds.add(rowIds[i]);
          }
        }
      }
      if (rows.length < _lookupChunk) break;
    }
    if (staleIds.isEmpty) return 0;
    final deleteIds = <Id>[];
    for (final id in staleIds) {
      final remoteId = staleRemoteById[id];
      var hasDownload = false;
      if (remoteId != null) {
        try {
          final download = await _isar.offlineDownloadEntitys.getByIdentityKey(
            OfflineDownloadRepository.familyKey(serverId, remoteId),
          );
          hasDownload = download != null && !download.pendingDeletion;
        } catch (_) {
          // Older test schemas may not include the Phase 4 collections.
        }
      }
      if (hasDownload || playlistSongIds.contains('$id')) {
        final row = await _isar.songEntitys.get(id);
        if (row != null) {
          row.hiddenBySourceScope = true;
          await _isar.songEntitys.put(row);
        }
      } else {
        deleteIds.add(id);
      }
    }
    if (deleteIds.isNotEmpty) {
      await _isar.songEntitys.deleteAll(deleteIds);
    }
    return staleIds.length;
  }

  static String? _normalizeSmbRevision(String? revision) {
    const emptyMtime = ':mtime:';
    if (revision != null && revision.endsWith(emptyMtime)) {
      return revision.substring(0, revision.length - emptyMtime.length);
    }
    return revision;
  }

  static bool _legacySmbRevisionEquivalent(String? previous, String? observed) {
    if (previous == null || observed == null) return false;
    final parts = previous.split(':');
    if (parts.length != 2 || parts[0] != 'size') return false;
    final prefix = '$previous:mtime:';
    return observed.startsWith(prefix) && observed.length > prefix.length;
  }

  Future<void> _reconcileOfflineDownloads(NetworkServerEntity server) async {
    final serverId = server.id;
    List<OfflineDownloadEntity> rows;
    try {
      rows = await _isar.offlineDownloadEntitys
          .where()
          .serverIdEqualTo(serverId)
          .findAll();
    } catch (_) {
      // Test schemas and pre-Phase-4 databases without offline collections.
      return;
    }
    if (rows.isEmpty) return;
    for (final row in rows) {
      final entry = await _isar.networkSyncEntryEntitys.getByServerIdRemoteId(
        serverId,
        row.remoteId,
      );
      if (entry == null) {
        // Authoritative successful sync no longer lists this track. Keep the
        // saved original playable and flag that the server copy is gone.
        row
          ..sourceMissing = true
          ..updateAvailable = false;
      } else {
        row.sourceMissing = false;
        var downloaded = row.downloadedRevision;
        final observed = entry.contentRevision;
        if (server.protocol == 'smb') {
          downloaded = _normalizeSmbRevision(downloaded);
          final previous = _normalizeSmbRevision(row.remoteRevision);
          // Bind a legacy saved copy to the first known mtime. If this database
          // already recorded one for the copy, keep that as the baseline.
          if (_legacySmbRevisionEquivalent(downloaded, previous)) {
            downloaded = row.downloadedRevision = previous;
          } else if (_legacySmbRevisionEquivalent(downloaded, observed)) {
            downloaded = row.downloadedRevision = observed;
          }
        }
        if (downloaded != null && observed != null) {
          row.updateAvailable = downloaded != observed;
        }
        row.remoteRevision = observed;
      }
      await _isar.offlineDownloadEntitys.put(row);
    }
  }

  Future<void> _deleteStaleEntries(
    int serverId,
    int generation, {
    required bool scopeIsEntire,
    required Set<String> selectedRootIds,
  }) async {
    await _isar.networkSyncEntryEntitys
        .filter()
        .serverIdEqualTo(serverId)
        .and()
        .generationGreaterThan(generation)
        .deleteAll();
    if (scopeIsEntire) {
      await _isar.networkSyncEntryEntitys
          .filter()
          .serverIdEqualTo(serverId)
          .and()
          .generationLessThan(generation)
          .deleteAll();
      return;
    }
    // Retain entries for excluded roots: their root membership is needed to
    // restore visibility if the user selects those roots again.
    var afterId = 0;
    while (true) {
      final rows = await _isar.networkSyncEntryEntitys
          .where()
          .idGreaterThan(afterId)
          .filter()
          .serverIdEqualTo(serverId)
          .and()
          .generationLessThan(generation)
          .limit(_lookupChunk)
          .findAll();
      if (rows.isEmpty) break;
      afterId = rows.last.id;
      final deleteIds = <Id>[
        for (final row in rows)
          if (row.rootIds.any(selectedRootIds.contains)) row.id,
      ];
      if (deleteIds.isNotEmpty) {
        await _isar.networkSyncEntryEntitys.deleteAll(deleteIds);
      }
      if (rows.length < _lookupChunk) break;
    }
  }

  Future<void> _publishScopeVisibility({
    required int serverId,
    required bool scopeIsEntire,
    required List<String> scopeRootIds,
    required DateTime now,
  }) async {
    final normalizedRoots = NetworkSyncRepository.normalizeRootIds(
      scopeRootIds,
    );
    final rootSet = normalizedRoots.toSet();
    var afterId = 0;
    while (true) {
      final rows = await _isar.songEntitys
          .where()
          .idGreaterThan(afterId)
          .filter()
          .remoteServerIdEqualTo(serverId)
          .limit(_lookupChunk)
          .findAll();
      if (rows.isEmpty) break;
      afterId = rows.last.id;
      final remoteIds = <String>[];
      final targets = <SongEntity>[];
      for (final row in rows) {
        final remoteId = row.remoteId;
        if (remoteId == null || remoteId.isEmpty) continue;
        remoteIds.add(remoteId);
        targets.add(row);
      }
      if (remoteIds.isEmpty) continue;
      final entries = await _isar.networkSyncEntryEntitys
          .getAllByServerIdRemoteId(
            List<int>.filled(remoteIds.length, serverId),
            remoteIds,
          );
      final rootsByRemote = <String, List<String>>{};
      for (var i = 0; i < remoteIds.length; i++) {
        final entry = entries[i];
        if (entry != null) rootsByRemote[remoteIds[i]] = entry.rootIds;
      }
      final toPut = <SongEntity>[];
      for (final row in targets) {
        final roots = rootsByRemote[row.remoteId];
        final visible =
            roots != null && (scopeIsEntire || roots.any(rootSet.contains));
        final hidden = !visible;
        if (row.hiddenBySourceScope != hidden) {
          row.hiddenBySourceScope = hidden;
          toPut.add(row);
        }
      }
      if (toPut.isNotEmpty) {
        await _isar.songEntitys.putAll(toPut);
      }
      if (rows.length < _lookupChunk) break;
    }
    final existing = await _isar.networkSyncScopeEntitys.getByServerId(
      serverId,
    );
    final scope =
        existing ??
        (NetworkSyncScopeEntity()
          ..serverId = serverId
          ..revision = 0);
    scope
      ..activeIsEntire = scopeIsEntire
      ..activeRootIds = normalizedRoots
      ..hasPendingScope = false
      ..pendingIsEntire = scopeIsEntire
      ..pendingRootIds = normalizedRoots
      ..revision = scope.revision + 1
      ..updatedAt = now;
    await _isar.networkSyncScopeEntitys.put(scope);
  }

  Future<int> _removeDeltaRows(
    int serverId,
    List<String> remoteIds,
    List<String> deletedPrefixes,
  ) async {
    if (remoteIds.isEmpty && deletedPrefixes.isEmpty) return 0;
    final targets = <String>{...remoteIds};
    if (deletedPrefixes.isNotEmpty) {
      final prefixes = deletedPrefixes
          .map(
            (p) => p.endsWith('/') && p.length > 1
                ? p.substring(0, p.length - 1)
                : p,
          )
          .where((p) => p.isNotEmpty)
          .toList();
      bool matches(String remoteId) {
        String decoded;
        try {
          decoded = Uri.decodeComponent(remoteId);
        } catch (_) {
          decoded = remoteId;
        }
        for (final prefix in prefixes) {
          if (decoded == prefix || decoded.startsWith('$prefix/')) return true;
        }
        return false;
      }

      final rows = await _isar.songEntitys
          .filter()
          .remoteServerIdEqualTo(serverId)
          .findAll();
      for (final row in rows) {
        final id = row.remoteId;
        if (id != null && matches(id)) targets.add(id);
      }
      final entries = await _isar.networkSyncEntryEntitys
          .filter()
          .serverIdEqualTo(serverId)
          .findAll();
      for (final entry in entries) {
        if (matches(entry.remoteId)) targets.add(entry.remoteId);
      }
    }
    var removedRows = 0;
    for (final remoteId in targets) {
      final row = await _isar.songEntitys
          .filter()
          .remoteServerIdEqualTo(serverId)
          .and()
          .remoteIdEqualTo(remoteId)
          .findFirst();
      var hasDownload = false;
      try {
        final download = await _isar.offlineDownloadEntitys.getByIdentityKey(
          OfflineDownloadRepository.familyKey(serverId, remoteId),
        );
        hasDownload = download != null && !download.pendingDeletion;
      } catch (_) {
        // Older test schemas may not include the Phase 4 collections.
      }
      if (row != null) {
        removedRows++;
        if (hasDownload) {
          row.hiddenBySourceScope = true;
          await _isar.songEntitys.put(row);
        } else {
          await _isar.songEntitys.delete(row.id);
        }
      }
      final entry = await _isar.networkSyncEntryEntitys.getByServerIdRemoteId(
        serverId,
        remoteId,
      );
      if (entry != null) {
        await _isar.networkSyncEntryEntitys.delete(entry.id);
      }
    }
    return removedRows;
  }

  static bool _networkListingDiffers(
    SongEntity existing,
    SongEntity listing, {
    bool preserveRemoteTags = false,
  }) {
    bool changed(Object? before, Object? after) =>
        after != null && before != after;
    bool urlsChanged() {
      if (listing.networkResourceUrl == null &&
          listing.networkResourceUrls.isEmpty) {
        return false;
      }
      if (existing.networkResourceUrl != listing.networkResourceUrl ||
          existing.networkResourceUrls.length !=
              listing.networkResourceUrls.length) {
        return true;
      }
      for (var i = 0; i < existing.networkResourceUrls.length; i++) {
        if (existing.networkResourceUrls[i] != listing.networkResourceUrls[i]) {
          return true;
        }
      }
      return false;
    }

    if (!existing.hasLocalEdits &&
        !preserveRemoteTags &&
        (existing.title != listing.title ||
            existing.artist != listing.artist ||
            existing.album != listing.album ||
            existing.albumArtist != listing.albumArtist ||
            existing.genre != listing.genre ||
            existing.year != listing.year ||
            existing.trackNumber != listing.trackNumber ||
            existing.trackTotal != listing.trackTotal ||
            existing.discNumber != listing.discNumber ||
            existing.discTotal != listing.discTotal ||
            existing.nativeArtists != listing.nativeArtists)) {
      return true;
    }
    return changed(existing.durationMs, listing.durationMs) ||
        changed(existing.sampleRate, listing.sampleRate) ||
        changed(existing.bitDepth, listing.bitDepth) ||
        changed(existing.bitrate, listing.bitrate) ||
        changed(existing.channels, listing.channels) ||
        existing.fileSize != listing.fileSize ||
        existing.fileType != listing.fileType ||
        (listing.albumArtPath != null &&
            existing.albumArtPath != listing.albumArtPath) ||
        urlsChanged() ||
        existing.folderUri != listing.folderUri ||
        (!existing.metadataComplete && listing.metadataComplete) ||
        existing.sourceType != listing.sourceType ||
        existing.remoteId != listing.remoteId ||
        existing.remoteServerId != listing.remoteServerId;
  }

  Future<void> _publishStagedPlaylists({
    required int serverId,
    required List<StagedNetworkPlaylist> staged,
    required DateTime now,
  }) async {
    final existing = await _isar.networkPlaylistEntitys
        .filter()
        .serverIdEqualTo(serverId)
        .findAll();
    final existingByRemote = {
      for (final entity in existing) entity.remoteId: entity,
    };
    final keep = staged.map((p) => p.remoteId).toSet();
    final removeIds = <Id>[];
    for (final entity in existing) {
      if (!keep.contains(entity.remoteId)) removeIds.add(entity.id);
    }
    if (removeIds.isNotEmpty) {
      await _isar.networkPlaylistEntitys.deleteAll(removeIds);
    }
    final toPut = <NetworkPlaylistEntity>[];
    for (final playlist in staged) {
      final previous = existingByRemote[playlist.remoteId];
      final entity = previous ?? NetworkPlaylistEntity()
        ..serverId = serverId
        ..remoteId = playlist.remoteId
        ..createdAt = now;
      entity
        ..playlistId = '${playlist.protocol}:$serverId:${playlist.remoteId}'
        ..name = playlist.name
        ..songIds = List<String>.of(playlist.songIds)
        ..remoteEntryIds = List<String>.of(playlist.remoteEntryIds)
        ..coverPath = playlist.coverPath ?? previous?.coverPath
        ..sourcePath = '${playlist.protocol}://$serverId/${playlist.remoteId}'
        ..songAddedAtJson =
            playlist.songAddedAtJson ?? previous?.songAddedAtJson
        ..updatedAt = now;
      toPut.add(entity);
    }
    if (toPut.isNotEmpty) {
      await _isar.networkPlaylistEntitys.putAll(toPut);
    }
  }

  /// Applies the legacy direct-call tail through the shared merge for any
  /// network protocol (used when adapters are invoked without a coordinator).
  Future<void> mergeDirectEntities(List<SongEntity> entities) async {
    await _songRepository.upsertSongs(entities);
  }
}
