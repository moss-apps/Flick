import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar_community/isar.dart';

import '../data/database.dart';
import '../data/repositories/network_sync_repository.dart';
import '../services/favorites_service.dart';
import '../services/network_cache_service.dart';
import '../services/network_metadata_enrichment_service.dart';
import '../services/network_sync/network_sync_models.dart';
import '../services/network_sync/retry_policy.dart';
import '../services/network_sync/runner.dart';
import '../services/network_sync/writer.dart';
import '../services/playlist_service.dart';
import 'connectivity_provider.dart';
import 'favorites_provider.dart';
import 'playlist_provider.dart';
import 'songs_provider.dart' show libraryChangeRevisionProvider, songsProvider;

class NetworkSyncState {
  const NetworkSyncState({
    this.jobs = const {},
    this.queue = const [],
    this.activeServerId,
    this.initialized = false,
  });

  final Map<int, NetworkSyncJobSnapshot> jobs;
  final List<int> queue;
  final int? activeServerId;
  final bool initialized;

  NetworkSyncJobSnapshot? jobFor(int serverId) => jobs[serverId];

  NetworkSyncJobSnapshot? get activeJob =>
      activeServerId == null ? null : jobs[activeServerId];

  bool get hasActiveJob => activeServerId != null || queue.isNotEmpty;

  NetworkSyncState copyWith({
    Map<int, NetworkSyncJobSnapshot>? jobs,
    List<int>? queue,
    int? activeServerId,
    bool clearActiveServerId = false,
    bool? initialized,
  }) {
    return NetworkSyncState(
      jobs: jobs ?? this.jobs,
      queue: queue ?? this.queue,
      activeServerId: clearActiveServerId
          ? null
          : (activeServerId ?? this.activeServerId),
      initialized: initialized ?? this.initialized,
    );
  }
}

/// App-scoped coordinator for network source synchronization.
///
/// Guarantees:
/// - at most one server sync runs at a time, with a global FIFO queue
/// - duplicate requests for the same server coalesce, and a queued full sync
///   satisfies a queued playlist-only request
/// - jobs survive navigation, app resume and process death (persisted in Isar)
/// - cancelled or incomplete runs never purge tracks/playlists
class NetworkSyncCoordinator extends Notifier<NetworkSyncState> {
  NetworkSyncCoordinator({
    Isar? isar,
    NetworkSyncRepository? repository,
    NetworkSyncRunner? runner,
    NetworkSyncWriter? writer,
    NetworkSyncRetryPolicy? retryPolicy,
    this.onSyncCommitted,
  }) : _injectedIsar = isar,
       _injectedRepository = repository,
       _injectedRunner = runner,
       _injectedWriter = writer,
       _retryPolicy = retryPolicy;

  final Isar? _injectedIsar;
  final NetworkSyncRepository? _injectedRepository;
  final NetworkSyncRunner? _injectedRunner;
  final NetworkSyncWriter? _injectedWriter;
  final NetworkSyncRetryPolicy? _retryPolicy;

  /// Test seam invoked after a successful atomic finalization.
  final FutureOr<void> Function(int serverId)? onSyncCommitted;

  Isar? _isar;
  NetworkSyncRepository? _repository;
  NetworkSyncRunner? _runner;
  NetworkSyncWriter? _writer;

  final List<int> _queue = [];
  final Map<int, NetworkSyncJobSnapshot> _jobs = {};
  final Map<int, NetworkSyncMode> _deferredRequests = {};
  int? _activeServerId;
  bool _processing = false;
  bool _disposed = false;
  Future<void>? _bootstrapFuture;
  Future<void>? _activeRun;
  Timer? _uiTimer;
  DateTime _lastUiEmit = DateTime.fromMillisecondsSinceEpoch(0);
  static const Duration _uiInterval = Duration(milliseconds: 200);

  @override
  NetworkSyncState build() {
    ref.listen<ConnectivityStatus>(connectivityProvider, (previous, next) {
      if (next == ConnectivityStatus.online &&
          previous != ConnectivityStatus.online) {
        unawaited(_recoverFavorites());
      }
    });
    ref.onDispose(() {
      _disposed = true;
      _uiTimer?.cancel();
    });
    _bootstrapFuture = Future<void>.microtask(_bootstrap);
    return const NetworkSyncState();
  }

  NetworkSyncRepository? get repository => _repository;

  Future<void> _ensureInitialized() async {
    if (_repository != null) return;
    final isar = _injectedIsar ?? (Database.isOpen ? Database.instance : null);
    if (isar == null) return;
    _isar = isar;
    _repository = _injectedRepository ?? NetworkSyncRepository(isar: isar);
    _writer =
        _injectedWriter ??
        NetworkSyncWriter(
          isar: isar,
          repository: _repository!,
          cache: NetworkCacheService(),
        );
    _runner =
        _injectedRunner ??
        NetworkSyncRunner(
          repository: _repository!,
          writer: _writer!,
          retryPolicy: _retryPolicy,
        );
  }

  Future<void> _recoverFavorites() async {
    try {
      await FavoritesService().synchronizeEnabledServers();
    } catch (_) {
      // Favorite recovery is best effort; network sync state is independent.
    }
    if (!_disposed && ref.mounted) {
      ref.invalidate(favoritesProvider);
    }
  }

  Future<void> _bootstrap() async {
    await _ensureInitialized();
    final repo = _repository;
    if (repo == null) return;
    try {
      await repo.recoverInterruptedJobs();
      final entities = await repo.getAllJobEntities();
      if (_disposed || !ref.mounted) return;
      _jobs
        ..clear()
        ..addEntries(
          entities.map(
            (e) => MapEntry(e.serverId, NetworkSyncRepository.jobToSnapshot(e)),
          ),
        );
      state = state.copyWith(
        jobs: Map.unmodifiable(_jobs),
        queue: List.unmodifiable(_queue),
        activeServerId: _activeServerId,
        initialized: true,
      );
    } catch (_) {
      // Recovery is best-effort; a broken row must not prevent app startup.
      if (_disposed || !ref.mounted) return;
      state = state.copyWith(initialized: true);
    }
  }

  void _setState({bool immediate = true}) {
    void apply() {
      _uiTimer?.cancel();
      _uiTimer = null;
      _lastUiEmit = DateTime.now();
      if (_disposed || !ref.mounted) return;
      state = NetworkSyncState(
        jobs: Map.unmodifiable(_jobs),
        queue: List.unmodifiable(_queue),
        activeServerId: _activeServerId,
        initialized: state.initialized,
      );
    }

    if (immediate || DateTime.now().difference(_lastUiEmit) >= _uiInterval) {
      apply();
      return;
    }
    _uiTimer ??= Timer(_uiInterval, apply);
  }

  void _onRunnerUpdate(NetworkSyncJobSnapshot snapshot) {
    _jobs[snapshot.serverId] = snapshot;
    _setState(immediate: snapshot.status.isTerminal);
  }

  /// Enqueue a sync job for one server. Duplicate requests are coalesced.
  Future<NetworkSyncJobSnapshot?> enqueue(
    int serverId, {
    NetworkSyncMode mode = NetworkSyncMode.automatic,
  }) async {
    await _bootstrapFuture;
    await _ensureInitialized();
    final repo = _repository;
    final isar = _isar;
    if (repo == null || isar == null) return null;
    final server = await isar.networkServerEntitys.get(serverId);
    if (server == null) return null;

    final existing = await repo.getJobEntity(serverId);
    if (existing != null) {
      final status = NetworkSyncStatus.parse(existing.status);
      if (status == NetworkSyncStatus.queued) {
        // Coalesce: a queued full sync satisfies a playlist-only request; a
        // queued playlist-only request upgrades to full when requested.
        final existingMode = NetworkSyncMode.parse(existing.mode);
        if ((mode == NetworkSyncMode.full ||
                mode == NetworkSyncMode.automatic) &&
            existingMode == NetworkSyncMode.playlistsOnly) {
          existing.mode = mode.name;
          await isar.writeTxn(() => isar.networkSyncJobEntitys.put(existing));
          _jobs[serverId] = NetworkSyncRepository.jobToSnapshot(existing);
          _setState();
        }
        return _jobs[serverId];
      }
      if (status == NetworkSyncStatus.running) {
        // A full/incremental request arriving while only playlists are being
        // synced schedules one follow-up full sync after this run completes.
        final existingMode = NetworkSyncMode.parse(existing.mode);
        if (existingMode == NetworkSyncMode.playlistsOnly &&
            (mode == NetworkSyncMode.full ||
                mode == NetworkSyncMode.automatic)) {
          _deferredRequests[serverId] = mode;
        }
        return _jobs[serverId];
      }
    }

    final generation = (existing?.generation ?? 0) + 1;
    final now = DateTime.now();
    final job =
        existing ??
        (NetworkSyncJobEntity()
          ..serverId = serverId
          ..generation = 0);
    job
      ..generation = generation
      ..protocol = server.protocol
      ..mode = mode.name
      ..status = NetworkSyncStatus.queued.name
      ..stage = NetworkSyncStage.connecting.name
      ..configFingerprint = NetworkSyncRepository.configFingerprint(server)
      ..queuedAt = now
      ..updatedAt = now
      ..startedAt = null
      ..finishedAt = null
      ..songsFound = 0
      ..songsProcessed = 0
      ..totalItems = 0
      ..itemsProcessed = 0
      ..currentItem = null
      ..failureCode = null
      ..cancelRequested = false
      ..finalizationStarted = false;
    await isar.writeTxn(() => isar.networkSyncJobEntitys.put(job));
    _jobs[serverId] = NetworkSyncRepository.jobToSnapshot(job);
    final snapshot = _jobs[serverId]!;
    if (!_queue.contains(serverId) && _activeServerId != serverId) {
      _queue.add(serverId);
    }
    _setState();
    unawaited(_drain());
    return snapshot;
  }

  Future<void> enqueueOrRetry(
    int serverId, {
    NetworkSyncMode mode = NetworkSyncMode.automatic,
  }) => enqueue(serverId, mode: mode);

  /// Manual Resume/Retry. The runner validates the persisted checkpoint and
  /// falls back to a safe full scan when it is not trustworthy.
  Future<NetworkSyncJobSnapshot?> retry(int serverId) {
    return enqueue(serverId, mode: NetworkSyncMode.automatic);
  }

  Future<NetworkSyncJobSnapshot?> syncPlaylists(int serverId) {
    return enqueue(serverId, mode: NetworkSyncMode.playlistsOnly);
  }

  Future<int> syncAll({
    NetworkSyncMode mode = NetworkSyncMode.automatic,
  }) async {
    await _bootstrapFuture;
    await _ensureInitialized();
    final isar = _isar;
    if (isar == null) return 0;
    final servers = await isar.networkServerEntitys.where().findAll();
    var count = 0;
    for (final server in servers) {
      final job = _jobs[server.id];
      if (job != null && job.status.isActive) continue;
      await enqueue(server.id, mode: mode);
      count++;
    }
    return count;
  }

  Future<int> syncAllPlaylists() async {
    await _bootstrapFuture;
    await _ensureInitialized();
    final isar = _isar;
    if (isar == null) return 0;
    final servers = await isar.networkServerEntitys.where().findAll();
    var count = 0;
    for (final server in servers) {
      if (server.protocol != 'subsonic' &&
          server.protocol != 'jellyfin' &&
          server.protocol != 'emby') {
        continue;
      }
      final job = _jobs[server.id];
      if (job != null && job.status.isActive) continue;
      await enqueue(server.id, mode: NetworkSyncMode.playlistsOnly);
      count++;
    }
    return count;
  }

  Future<bool> cancel(int serverId) async {
    await _bootstrapFuture;
    await _ensureInitialized();
    final repo = _repository;
    if (repo == null) return false;
    final job = await repo.getJobEntity(serverId);
    if (job == null) return false;
    final status = NetworkSyncStatus.parse(job.status);
    if (status == NetworkSyncStatus.queued) {
      _queue.remove(serverId);
      final finished = await repo.finishJob(
        serverId,
        job.generation,
        NetworkSyncStatus.cancelled,
      );
      if (finished != null) {
        _jobs[serverId] = NetworkSyncRepository.jobToSnapshot(finished);
      }
      _setState();
      return true;
    }
    if (status != NetworkSyncStatus.running) return false;
    final ok = await repo.requestCancel(serverId);
    if (ok) {
      final updated = await repo.getJobEntity(serverId);
      if (updated != null) {
        _jobs[serverId] = NetworkSyncRepository.jobToSnapshot(updated);
        _setState();
      }
    }
    return ok;
  }

  /// Invalidate a server's checkpoint and queued work after credentials or
  /// endpoint changes. Any active run is cancelled cooperatively; the writer
  /// additionally verifies the stored configuration fingerprint atomically.
  Future<void> onServerConfigurationChanged(int serverId) async {
    await _bootstrapFuture;
    await _ensureInitialized();
    final repo = _repository;
    if (repo == null) return;
    await cancel(serverId);
    await repo.deleteCheckpoint(serverId);
  }

  Future<NetworkSyncScopeEntity?> getScope(int serverId) async {
    await _bootstrapFuture;
    await _ensureInitialized();
    final repo = _repository;
    if (repo == null) return null;
    return repo.getScopeEntity(serverId);
  }

  /// Persist a requested sync scope and run a full authoritative sync. The
  /// current library visibility remains untouched until that sync commits.
  Future<void> setSyncScope(
    int serverId, {
    required bool isEntire,
    required List<String> rootIds,
  }) async {
    await _bootstrapFuture;
    await _ensureInitialized();
    final repo = _repository;
    if (repo == null) return;
    await waitForServerIdle(serverId);
    await repo.setPendingScope(serverId, isEntire: isEntire, rootIds: rootIds);
    await enqueue(serverId, mode: NetworkSyncMode.full);
  }

  /// Wait for an active run on [serverId] to finish (used before deleting a
  /// server so a late writer cannot recreate rows).
  Future<void> waitForServerIdle(int serverId) async {
    await _bootstrapFuture;
    await _ensureInitialized();
    final repo = _repository;
    if (repo == null) return;
    if (_activeServerId != serverId) return;
    await cancel(serverId);
    final run = _activeRun;
    if (run != null) {
      try {
        await run;
      } catch (_) {}
    }
  }

  /// Coordinates server deletion: cancels/waits for any active job and removes
  /// all persisted coordinator state. Track/playlist deletion remains in the
  /// caller's transaction/order.
  Future<void> prepareServerRemoval(int serverId) async {
    await waitForServerIdle(serverId);
    final repo = _repository;
    if (repo == null) return;
    _queue.remove(serverId);
    _deferredRequests.remove(serverId);
    _jobs.remove(serverId);
    await repo.deleteAllForServer(serverId);
    await PlaylistService.instance.removeNetworkPlaylistsForServer(
      serverId.toString(),
    );
    _setState();
  }

  Future<void> _drain() async {
    if (_processing) return;
    await _ensureInitialized();
    final repo = _repository;
    final runner = _runner;
    final isar = _isar;
    if (repo == null || runner == null || isar == null) return;
    _processing = true;
    try {
      while (_queue.isNotEmpty) {
        final serverId = _queue.removeAt(0);
        final server = await isar.networkServerEntitys.get(serverId);
        final jobEntity = await repo.getJobEntity(serverId);
        if (server == null) {
          await repo.deleteJob(serverId);
          _jobs.remove(serverId);
          continue;
        }
        if (jobEntity == null ||
            NetworkSyncStatus.parse(jobEntity.status) !=
                NetworkSyncStatus.queued) {
          continue;
        }
        _activeServerId = serverId;
        _setState();
        final run = runner.run(
          server: server,
          queuedJob: jobEntity,
          onUpdate: _onRunnerUpdate,
        );
        _activeRun = run;
        NetworkSyncJobSnapshot result;
        try {
          result = await run;
        } catch (_) {
          final current = await repo.getJob(serverId);
          result =
              current ??
              _jobs[serverId] ??
              NetworkSyncRepository.jobToSnapshot(jobEntity);
        } finally {
          _activeRun = null;
        }
        _jobs[serverId] = result;
        _activeServerId = null;
        _setState();
        if (result.status == NetworkSyncStatus.success) {
          await PlaylistService.instance.reloadFromDatabase();
          final callback = onSyncCommitted;
          if (callback != null) await callback(serverId);
          try {
            await FavoritesService().synchronizeFavorites(server);
          } catch (_) {
            // A favorite failure must not roll back a committed library sync.
          }
          if (!_disposed && ref.mounted) {
            ref.invalidate(playlistsProvider);
            ref.invalidate(networkServersProvider);
            ref.invalidate(songsProvider);
            ref.invalidate(libraryChangeRevisionProvider);
            ref.invalidate(favoritesProvider);
          }
          if (server.protocol == 'smb' || server.protocol == 'webdav') {
            unawaited(() async {
              try {
                await NetworkMetadataEnrichmentService.instance.enrichServer(
                  server,
                );
                if (!_disposed && ref.mounted) {
                  ref.invalidate(songsProvider);
                  ref.invalidate(libraryChangeRevisionProvider);
                }
              } catch (_) {
                // Enrichment is a background improvement; listing success is
                // already committed and must remain visible.
              }
            }());
          }
        }
        final deferred = _deferredRequests.remove(serverId);
        if (deferred != null) {
          await enqueue(serverId, mode: deferred);
        }
      }
    } finally {
      _processing = false;
      _activeServerId = null;
      _setState();
    }
  }
}

final networkSyncProvider =
    NotifierProvider<NetworkSyncCoordinator, NetworkSyncState>(
      NetworkSyncCoordinator.new,
    );
