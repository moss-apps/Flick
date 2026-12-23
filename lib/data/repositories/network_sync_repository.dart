import 'dart:convert';

import 'package:isar_community/isar.dart';

import '../../models/playlist.dart';
import '../../services/network_sync/failure.dart';
import '../../services/network_sync/network_sync_models.dart';
import '../../services/sources/network_credential_store.dart';
import '../database.dart';

/// Typed access to the durable sync job, checkpoint, generation-entry and
/// network-playlist collections. All writes are short Isar transactions.
class NetworkSyncRepository {
  NetworkSyncRepository({Isar? isar}) : _isar = isar ?? Database.instance;

  final Isar _isar;

  Isar get isar => _isar;

  /// Non-secret fingerprint of the server destination and credential handle.
  /// Editing endpoint/account/credential ref changes this value, which guards
  /// a running job from reconciling against a different configuration.
  static String configFingerprint(NetworkServerEntity server) {
    final endpoint = NetworkCredentialStore.normalizeEndpoint(server.baseUrl);
    final username = (server.username ?? '').trim();
    return [
      server.protocol,
      endpoint,
      username,
      server.allowInsecureHttp ? 'insecure' : 'secure',
      server.credentialRef ?? '',
    ].join('|');
  }

  static NetworkSyncJobSnapshot jobToSnapshot(NetworkSyncJobEntity job) {
    return NetworkSyncJobSnapshot(
      serverId: job.serverId,
      status: NetworkSyncStatus.parse(job.status),
      stage: NetworkSyncStage.parse(job.stage),
      mode: NetworkSyncMode.parse(job.mode),
      trigger: NetworkSyncTrigger.parse(job.trigger),
      effectiveMode: job.effectiveMode == null
          ? null
          : NetworkSyncMode.parse(job.effectiveMode),
      reconciliation: job.reconciliation == null
          ? null
          : NetworkSyncReconciliation.values.firstWhere(
              (e) => e.name == job.reconciliation,
              orElse: () => NetworkSyncReconciliation.authoritativeInventory,
            ),
      songsAdded: job.songsAdded ?? 0,
      songsUpdated: job.songsUpdated ?? 0,
      songsRemoved: job.songsRemoved ?? 0,
      retryCount: job.retryCount ?? 0,
      protocol: job.protocol,
      generation: job.generation,
      queuedAt: job.queuedAt,
      startedAt: job.startedAt,
      finishedAt: job.finishedAt,
      updatedAt: job.updatedAt,
      songsFound: job.songsFound,
      songsProcessed: job.songsProcessed,
      totalItems: job.totalItems,
      itemsProcessed: job.itemsProcessed,
      currentItem: job.currentItem,
      failureCode: job.failureCode,
      cancelRequested: job.cancelRequested,
      finalizationStarted: job.finalizationStarted,
      configFingerprint: job.configFingerprint,
    );
  }

  Future<NetworkSyncJobEntity?> getJobEntity(int serverId) =>
      _isar.networkSyncJobEntitys.getByServerId(serverId);

  Future<NetworkSyncJobSnapshot?> getJob(int serverId) async {
    final entity = await getJobEntity(serverId);
    return entity == null ? null : jobToSnapshot(entity);
  }

  Future<List<NetworkSyncJobEntity>> getAllJobEntities() =>
      _isar.networkSyncJobEntitys.where().findAll();

  Future<void> putJob(NetworkSyncJobEntity job) async {
    await _isar.writeTxn(() async {
      await _isar.networkSyncJobEntitys.put(job);
    });
  }

  Future<void> deleteJob(int serverId) async {
    await _isar.writeTxn(() async {
      final existing = await _isar.networkSyncJobEntitys.getByServerId(
        serverId,
      );
      if (existing != null) {
        await _isar.networkSyncJobEntitys.delete(existing.id);
      }
    });
  }

  /// Updates a running job owned by [generation]. Never touches cancel flags
  /// set by another writer transaction.
  Future<NetworkSyncJobEntity?> updateRunningJob(
    int serverId,
    int generation,
    void Function(NetworkSyncJobEntity job) update,
  ) async {
    return _isar.writeTxn<NetworkSyncJobEntity?>(() async {
      final job = await _isar.networkSyncJobEntitys.getByServerId(serverId);
      if (job == null ||
          job.generation != generation ||
          NetworkSyncStatus.parse(job.status) != NetworkSyncStatus.running) {
        return null;
      }
      update(job);
      job.updatedAt = DateTime.now();
      await _isar.networkSyncJobEntitys.put(job);
      return job;
    });
  }

  Future<bool> isCancelRequested(int serverId, int generation) async {
    final job = await _isar.networkSyncJobEntitys.getByServerId(serverId);
    if (job == null || job.generation != generation) return true;
    return job.cancelRequested;
  }

  /// Requests cooperative cancellation. Ignored once atomic finalization has
  /// started (the UI also disables cancel at that point).
  Future<bool> requestCancel(int serverId) async {
    return _isar.writeTxn<bool>(() async {
      final job = await _isar.networkSyncJobEntitys.getByServerId(serverId);
      if (job == null) return false;
      final status = NetworkSyncStatus.parse(job.status);
      if (!status.isActive) return false;
      if (job.finalizationStarted ||
          NetworkSyncStage.parse(job.stage) == NetworkSyncStage.finalizing) {
        return false;
      }
      job
        ..cancelRequested = true
        ..updatedAt = DateTime.now();
      await _isar.networkSyncJobEntitys.put(job);
      return true;
    });
  }

  Future<NetworkSyncJobEntity?> startJob(
    int serverId,
    int generation, {
    required String mode,
    required String configFingerprint,
  }) async {
    return _isar.writeTxn<NetworkSyncJobEntity?>(() async {
      final job = await _isar.networkSyncJobEntitys.getByServerId(serverId);
      if (job == null || job.generation != generation) return null;
      if (NetworkSyncStatus.parse(job.status) != NetworkSyncStatus.queued) {
        return null;
      }
      final now = DateTime.now();
      job
        ..status = NetworkSyncStatus.running.name
        ..mode = mode
        ..requestedMode = job.requestedMode ?? mode
        ..effectiveMode = null
        ..reconciliation = null
        ..songsAdded = 0
        ..songsUpdated = 0
        ..songsRemoved = 0
        ..retryCount = 0
        ..configFingerprint = configFingerprint
        ..stage = NetworkSyncStage.connecting.name
        ..startedAt = now
        ..updatedAt = now
        ..finishedAt = null
        ..cancelRequested = false
        ..finalizationStarted = false;
      await _isar.networkSyncJobEntitys.put(job);
      return job;
    });
  }

  Future<NetworkSyncJobEntity?> finishJob(
    int serverId,
    int generation,
    NetworkSyncStatus status, {
    NetworkSyncStage? stage,
    String? failureCode,
    NetworkSyncMode? effectiveMode,
    NetworkSyncReconciliation? reconciliation,
    int? retryCount,
    int? songsAdded,
    int? songsUpdated,
    int? songsRemoved,
    int? songsFound,
    int? songsProcessed,
  }) async {
    return _isar.writeTxn<NetworkSyncJobEntity?>(() async {
      final job = await _isar.networkSyncJobEntitys.getByServerId(serverId);
      if (job == null || job.generation != generation) return null;
      if (NetworkSyncStatus.parse(job.status).isTerminal) return job;
      final now = DateTime.now();
      job
        ..status = status.name
        ..stage = (stage ?? NetworkSyncStage.parse(job.stage)).name
        ..failureCode = failureCode
        ..currentItem = null
        ..cancelRequested = false
        ..effectiveMode = effectiveMode?.name ?? job.effectiveMode
        ..reconciliation = reconciliation?.name ?? job.reconciliation
        ..retryCount = retryCount ?? job.retryCount
        ..songsAdded = songsAdded ?? job.songsAdded
        ..songsUpdated = songsUpdated ?? job.songsUpdated
        ..songsRemoved = songsRemoved ?? job.songsRemoved
        ..songsFound = songsFound ?? job.songsFound
        ..songsProcessed = songsProcessed ?? job.songsProcessed
        ..updatedAt = now
        ..finishedAt = now;
      await _isar.networkSyncJobEntitys.put(job);
      if (status.isTerminal) {
        await recordHistoryInTxn(_isar, job, now: now);
      }
      return job;
    });
  }

  /// Records a failed/interrupted/cancelled attempt without advancing the
  /// checkpoint cursor or lastSuccessfulSyncAt.
  Future<void> recordAttemptFailure({
    required NetworkServerEntity server,
    required int generation,
    required NetworkSyncFailureCode failureCode,
    String? configFingerprint,
  }) async {
    await _isar.writeTxn(() async {
      final now = DateTime.now();
      final existing = await _isar.networkSyncCheckpointEntitys.getByServerId(
        server.id,
      );
      final checkpoint = existing ?? NetworkSyncCheckpointEntity();
      if (existing == null) {
        checkpoint
          ..serverId = server.id
          ..generation = generation
          ..configFingerprint =
              configFingerprint ??
              NetworkSyncRepository.configFingerprint(server)
          ..complete = false;
      }
      checkpoint
        ..protocol = server.protocol
        ..lastAttemptAt = now
        ..lastFailureCode = failureCode.name
        ..updatedAt = now;
      await _isar.networkSyncCheckpointEntitys.put(checkpoint);
    });
  }

  /// Marks any queued/running job left by a killed process as interrupted so
  /// it can be resumed/retried explicitly. Never purges or stamps anything.
  Future<List<NetworkSyncJobEntity>> recoverInterruptedJobs() async {
    final recovered = <NetworkSyncJobEntity>[];
    await _isar.writeTxn(() async {
      final all = await _isar.networkSyncJobEntitys.where().findAll();
      final now = DateTime.now();
      for (final job in all) {
        final status = NetworkSyncStatus.parse(job.status);
        if (!status.isActive) continue;
        job
          ..status = NetworkSyncStatus.failed.name
          ..failureCode = NetworkSyncFailureCode.interrupted.name
          ..cancelRequested = false
          ..finalizationStarted = false
          ..updatedAt = now
          ..finishedAt = now
          ..currentItem = null;
        await _isar.networkSyncJobEntitys.put(job);
        await recordHistoryInTxn(_isar, job, now: now);
        recovered.add(job);
      }
    });
    return recovered;
  }

  Future<NetworkSyncCheckpointEntity?> getCheckpointEntity(int serverId) =>
      _isar.networkSyncCheckpointEntitys.getByServerId(serverId);

  Future<void> putCheckpoint(NetworkSyncCheckpointEntity checkpoint) async {
    await _isar.writeTxn(() async {
      await _isar.networkSyncCheckpointEntitys.put(checkpoint);
    });
  }

  Future<void> deleteCheckpoint(int serverId) async {
    await _isar.writeTxn(() async {
      final existing = await _isar.networkSyncCheckpointEntitys.getByServerId(
        serverId,
      );
      if (existing != null) {
        await _isar.networkSyncCheckpointEntitys.delete(existing.id);
      }
    });
  }

  Future<NetworkSyncEntryEntity?> getEntry(int serverId, String remoteId) =>
      _isar.networkSyncEntryEntitys.getByServerIdRemoteId(serverId, remoteId);

  Future<void> putEntry(NetworkSyncEntryEntity entry) async {
    await _isar.writeTxn(() async {
      await _isar.networkSyncEntryEntitys.put(entry);
    });
  }

  Future<int> countEntriesForGeneration(int serverId, int generation) async {
    return _isar.networkSyncEntryEntitys
        .filter()
        .serverIdEqualTo(serverId)
        .and()
        .generationEqualTo(generation)
        .count();
  }

  /// Returns true as soon as a previously synced song was not observed in
  /// [generation]. Bounded chunk reads; stops at the first stale row.
  Future<bool> hasUnobservedSongs(int serverId, int generation) async {
    var afterId = 0;
    const chunkSize = 250;
    while (true) {
      final rows = await _isar.songEntitys
          .where()
          .idGreaterThan(afterId)
          .filter()
          .remoteServerIdEqualTo(serverId)
          .limit(chunkSize)
          .findAll();
      if (rows.isEmpty) return false;
      afterId = rows.last.id;
      final remoteIds = <String>[];
      for (final row in rows) {
        final remoteId = row.remoteId;
        if (remoteId == null || remoteId.isEmpty) return true;
        remoteIds.add(remoteId);
      }
      final entries = await _isar.networkSyncEntryEntitys
          .getAllByServerIdRemoteId(
            List<int>.filled(remoteIds.length, serverId),
            remoteIds,
          );
      for (final entry in entries) {
        if (entry == null || entry.generation != generation) return true;
      }
      if (rows.length < chunkSize) return false;
    }
  }

  Future<void> deleteEntriesForServer(int serverId) async {
    await _isar.writeTxn(() async {
      await _isar.networkSyncEntryEntitys
          .filter()
          .serverIdEqualTo(serverId)
          .deleteAll();
    });
  }

  /// Network playlist mirrors from Isar, converted to the shared model.
  Future<List<Playlist>> getNetworkPlaylists() async {
    final entities = await _isar.networkPlaylistEntitys.where().findAll();
    return entities.map(_playlistFromEntity).toList(growable: false);
  }

  Future<List<Playlist>> getNetworkPlaylistsForServer(int serverId) async {
    final entities = await _isar.networkPlaylistEntitys
        .filter()
        .serverIdEqualTo(serverId)
        .findAll();
    return entities.map(_playlistFromEntity).toList(growable: false);
  }

  Future<NetworkPlaylistEntity?> getNetworkPlaylistEntity(
    int serverId,
    String remoteId,
  ) => _isar.networkPlaylistEntitys.getByServerIdRemoteId(serverId, remoteId);

  static Playlist _playlistFromEntity(NetworkPlaylistEntity entity) {
    return Playlist(
      id: entity.playlistId,
      name: entity.name,
      songIds: entity.songIds,
      remoteEntryIds: entity.remoteEntryIds,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
      sourcePath: entity.sourcePath,
      coverPath: entity.coverPath,
      songAddedAt: _decodeSongAddedAt(entity.songAddedAtJson),
    );
  }

  static Map<String, DateTime> _decodeSongAddedAt(String? raw) {
    if (raw == null || raw.isEmpty) return const {};
    // Kept as a decode helper local to avoid importing PlaylistService.
    try {
      return const _SongAddedAtCodec().decode(raw);
    } catch (_) {
      return const {};
    }
  }

  static NetworkPlaylistEntity networkPlaylistEntityFromPlaylist(
    int serverId,
    Playlist playlist, {
    NetworkPlaylistEntity? existing,
  }) {
    final remoteId = playlist.networkRemoteId;
    final entity = existing ?? NetworkPlaylistEntity();
    entity
      ..id = existing?.id ?? Isar.autoIncrement
      ..serverId = serverId
      ..remoteId = remoteId ?? playlist.id
      ..playlistId = playlist.id
      ..name = playlist.name
      ..songIds = List<String>.of(playlist.songIds)
      ..remoteEntryIds = List<String>.of(playlist.remoteEntryIds)
      ..coverPath = playlist.coverPath
      ..sourcePath = playlist.sourcePath
      ..songAddedAtJson = _encodeSongAddedAt(playlist.songAddedAt)
      ..createdAt = existing?.createdAt ?? playlist.createdAt
      ..updatedAt = playlist.updatedAt;
    return entity;
  }

  static String? _encodeSongAddedAt(Map<String, DateTime>? map) {
    if (map == null || map.isEmpty) return null;
    return const _SongAddedAtCodec().encode(map);
  }

  Future<NetworkPlaylistEntity> upsertNetworkPlaylistEntity(
    NetworkPlaylistEntity entity,
  ) async {
    await _isar.writeTxn(() async {
      await _isar.networkPlaylistEntitys.put(entity);
    });
    return entity;
  }

  Future<void> deleteNetworkPlaylistEntity(int id) async {
    await _isar.writeTxn(() async {
      await _isar.networkPlaylistEntitys.delete(id);
    });
  }

  Future<void> deleteNetworkPlaylistsForServer(int serverId) async {
    await _isar.writeTxn(() async {
      await _isar.networkPlaylistEntitys
          .filter()
          .serverIdEqualTo(serverId)
          .deleteAll();
    });
  }

  Future<NetworkSyncScopeEntity?> getScopeEntity(int serverId) =>
      _isar.networkSyncScopeEntitys.getByServerId(serverId);

  static List<String> normalizeRootIds(Iterable<String> rootIds) {
    final unique = <String>{
      for (final id in rootIds)
        if (id.trim().isNotEmpty) id.trim(),
    }.toList()..sort();
    return unique;
  }

  /// Persists a requested sync scope as pending. The active scope and track
  /// visibility stay unchanged until a complete, authoritative scoped scan
  /// commits in the finalizer. Invalidates the checkpoint so the next run is a
  /// full scan of the requested roots.
  Future<NetworkSyncScopeEntity> setPendingScope(
    int serverId, {
    required bool isEntire,
    required Iterable<String> rootIds,
  }) async {
    final normalized = normalizeRootIds(rootIds);
    return _isar.writeTxn<NetworkSyncScopeEntity>(() async {
      final existing = await _isar.networkSyncScopeEntitys.getByServerId(
        serverId,
      );
      final scope = existing ?? (NetworkSyncScopeEntity()..serverId = serverId);
      final now = DateTime.now();
      if (scope.activeIsEntire == isEntire &&
          _sameRoots(scope.activeRootIds, normalized)) {
        scope
          ..hasPendingScope = false
          ..pendingIsEntire = scope.activeIsEntire
          ..pendingRootIds = List<String>.of(scope.activeRootIds)
          ..updatedAt = now;
      } else {
        scope
          ..hasPendingScope = true
          ..pendingIsEntire = isEntire
          ..pendingRootIds = normalized
          ..revision = scope.revision + 1
          ..updatedAt = now;
      }
      await _isar.networkSyncScopeEntitys.put(scope);
      final checkpoint = await _isar.networkSyncCheckpointEntitys.getByServerId(
        serverId,
      );
      if (checkpoint != null) {
        await _isar.networkSyncCheckpointEntitys.delete(checkpoint.id);
      }
      return scope;
    });
  }

  static bool _sameRoots(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Removes every durable trace of a server. Used only after the coordinator
  /// has stopped/cancelled active work for that server.
  Future<void> deleteAllForServer(int serverId) async {
    await _isar.writeTxn(() async {
      final job = await _isar.networkSyncJobEntitys.getByServerId(serverId);
      if (job != null) await _isar.networkSyncJobEntitys.delete(job.id);
      final checkpoint = await _isar.networkSyncCheckpointEntitys.getByServerId(
        serverId,
      );
      if (checkpoint != null) {
        await _isar.networkSyncCheckpointEntitys.delete(checkpoint.id);
      }
      final scope = await _isar.networkSyncScopeEntitys.getByServerId(serverId);
      if (scope != null) await _isar.networkSyncScopeEntitys.delete(scope.id);
      await _isar.networkSyncEntryEntitys
          .filter()
          .serverIdEqualTo(serverId)
          .deleteAll();
      await _isar.networkPlaylistEntitys
          .filter()
          .serverIdEqualTo(serverId)
          .deleteAll();
      if (_hasScheduleCollection(_isar)) {
        final schedule = await _isar.networkSyncScheduleEntitys.getByServerId(
          serverId,
        );
        if (schedule != null) {
          await _isar.networkSyncScheduleEntitys.delete(schedule.id);
        }
      }
      if (_hasHistoryCollection(_isar)) {
        await _isar.networkSyncHistoryEntitys
            .filter()
            .serverIdEqualTo(serverId)
            .deleteAll();
      }
    });
  }

  static bool _hasHistoryCollection(Isar isar) {
    try {
      isar.collection<NetworkSyncHistoryEntity>();
      return true;
    } on IsarError {
      return false;
    }
  }

  static bool _hasScheduleCollection(Isar isar) {
    try {
      isar.collection<NetworkSyncScheduleEntity>();
      return true;
    } on IsarError {
      return false;
    }
  }

  /// Inserts or replaces the history row for a terminal job generation and
  /// enforces the per-server retention bound inside the caller's writeTxn.
  /// Never writes URLs, paths, credentials, server text or currentItem.
  static Future<void> recordHistoryInTxn(
    Isar isar,
    NetworkSyncJobEntity job, {
    DateTime? now,
  }) async {
    if (!_hasHistoryCollection(isar)) return;
    if (!NetworkSyncStatus.parse(job.status).isTerminal) return;
    final finished = now ?? job.finishedAt ?? DateTime.now();
    final started = job.startedAt;
    final durationMs = started == null
        ? 0
        : finished.difference(started).inMilliseconds.clamp(0, 1 << 31);
    final existing = await isar.networkSyncHistoryEntitys
        .getByServerIdGeneration(job.serverId, job.generation);
    final row = existing ?? NetworkSyncHistoryEntity();
    row
      ..serverId = job.serverId
      ..generation = job.generation
      ..trigger = NetworkSyncTrigger.parse(job.trigger).name
      ..protocol = job.protocol
      ..requestedMode = job.requestedMode ?? job.mode
      ..mode = job.effectiveMode
      ..reconciliation = job.reconciliation
      ..status = NetworkSyncStatus.parse(job.status).name
      ..stage = NetworkSyncStage.parse(job.stage).name
      ..startedAt = started
      ..queuedAt = job.queuedAt
      ..finishedAt = finished
      ..durationMs = durationMs
      ..songsFound = job.songsFound
      ..songsProcessed = job.songsProcessed
      ..songsAdded = job.songsAdded ?? 0
      ..songsUpdated = job.songsUpdated ?? 0
      ..songsRemoved = job.songsRemoved ?? 0
      ..retryCount = job.retryCount ?? 0
      ..failureCode = job.failureCode
      ..committed = job.status == NetworkSyncStatus.success.name;
    await isar.networkSyncHistoryEntitys.put(row);
    final overflow = await isar.networkSyncHistoryEntitys
        .filter()
        .serverIdEqualTo(job.serverId)
        .sortByFinishedAtDesc()
        .offset(50)
        .limit(1000)
        .findAll();
    if (overflow.isNotEmpty) {
      await isar.networkSyncHistoryEntitys.deleteAll([
        for (final entry in overflow) entry.id,
      ]);
    }
  }

  Future<List<NetworkSyncHistoryEntity>> getHistory(
    int serverId, {
    int limit = 50,
  }) async {
    if (!_hasHistoryCollection(_isar)) return const [];
    return _isar.networkSyncHistoryEntitys
        .filter()
        .serverIdEqualTo(serverId)
        .sortByFinishedAtDesc()
        .limit(limit.clamp(1, 50))
        .findAll();
  }

  Stream<List<NetworkSyncHistoryEntity>> watchHistory(
    int serverId, {
    int limit = 50,
  }) {
    if (!_hasHistoryCollection(_isar)) {
      return Stream<List<NetworkSyncHistoryEntity>>.value(const []);
    }
    return Database.trackWatcher(
      _isar.networkSyncHistoryEntitys
          .filter()
          .serverIdEqualTo(serverId)
          .watchLazy(fireImmediately: true),
    ).asyncMap((_) => getHistory(serverId, limit: limit));
  }

  Future<void> clearHistory(int serverId) async {
    if (!_hasHistoryCollection(_isar)) return;
    await _isar.writeTxn(() async {
      await _isar.networkSyncHistoryEntitys
          .filter()
          .serverIdEqualTo(serverId)
          .deleteAll();
    });
  }
}

class _SongAddedAtCodec {
  const _SongAddedAtCodec();

  String encode(Map<String, DateTime> map) {
    return jsonEncode({
      for (final entry in map.entries) entry.key: entry.value.toIso8601String(),
    });
  }

  Map<String, DateTime> decode(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return const {};
    final result = <String, DateTime>{};
    for (final entry in decoded.entries) {
      final value = entry.value;
      if (entry.key is String && value is String) {
        final parsed = DateTime.tryParse(value);
        if (parsed != null) result[entry.key as String] = parsed;
      }
    }
    return result;
  }
}
