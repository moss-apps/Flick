import '../../data/entities/network_server_entity.dart';
import '../../data/entities/song_entity.dart';
import '../../data/repositories/song_repository.dart';
import './failure.dart';
import './network_sync_models.dart';
import './retry_policy.dart';

typedef NetworkSyncWriteSongs =
    Future<void> Function(List<NetworkSongObservation> observations);
typedef NetworkSyncCheckCancelled = Future<void> Function();
typedef NetworkSyncOnProgress = void Function(NetworkSyncProgressUpdate update);

/// Per-run sync context shared by every protocol adapter.
///
/// The coordinator owns persistence, reconciliation and atomic finalization.
/// Direct callers (old tests and standalone service use) get a context whose
/// write callback immediately calls [SongRepository.upsertSongs] and whose
/// finish callback runs the legacy purge-and-stamp tail only when the walk was
/// authoritative and complete.
class NetworkSyncContext {
  NetworkSyncContext({
    required this.server,
    required this.generation,
    required this.mode,
    this.isDirect = false,
    this.initialCursor,
    this.initialRevision,
    this.hasCompletedCheckpoint = false,
    this.scopeTracking = false,
    this.scopeIsEntire = true,
    this.scopeRootIds = const [],
    this.scopeRevision = 0,
    NetworkSyncWriteSongs? writeSongsCallback,
    NetworkSyncCheckCancelled? checkCancelledCallback,
    NetworkSyncOnProgress? onProgress,
    Future<void> Function()? finishDirect,
    NetworkSyncRetryPolicy? retryPolicy,
    Future<bool> Function()? hasUnobservedExistingSongsCallback,
  }) : _hasUnobservedExistingSongsCallback = hasUnobservedExistingSongsCallback,
       _writeSongsCallback = writeSongsCallback,
       _checkCancelledCallback = checkCancelledCallback,
       _onProgress = onProgress,
       _finishDirect = finishDirect,
       retryPolicy = retryPolicy ?? NetworkSyncRetryPolicy();

  factory NetworkSyncContext.direct({
    required NetworkServerEntity server,
    required String protocol,
    required SongRepository repo,
    NetworkSyncMode mode = NetworkSyncMode.full,
    NetworkSyncRetryPolicy? retryPolicy,
  }) {
    final context = NetworkSyncContext(
      server: server,
      generation: 1,
      mode: mode,
      isDirect: true,
      retryPolicy: retryPolicy,
    );
    context._directRepo = repo;
    return context;
  }

  final NetworkServerEntity server;
  final int generation;
  final NetworkSyncMode mode;
  final bool isDirect;
  final String? initialCursor;
  final String? initialRevision;
  final bool hasCompletedCheckpoint;

  /// Whether the coordinator owns persisted scope publication for this run.
  final bool scopeTracking;
  final bool scopeIsEntire;
  final List<String> scopeRootIds;
  final int scopeRevision;
  final NetworkSyncWriteSongs? _writeSongsCallback;
  final NetworkSyncCheckCancelled? _checkCancelledCallback;
  final NetworkSyncOnProgress? _onProgress;
  Future<void> Function()? _finishDirect;
  final NetworkSyncRetryPolicy retryPolicy;
  final Future<bool> Function()? _hasUnobservedExistingSongsCallback;

  SongRepository? _directRepo;
  final List<NetworkSongObservation> _pending = [];
  final Set<String> _directObservedIds = {};
  final Map<String, StagedNetworkPlaylist> _stagedPlaylists = {};

  bool incomplete = false;
  bool unchanged = false;
  bool authoritative = true;
  bool _delta = false;
  List<String> _deltaDeletedRemoteIds = const [];
  List<String> _deltaDeletedPrefixes = const [];
  bool finalizationStarted = false;
  int retryCount = 0;
  bool playlistsAuthoritative = false;
  bool cursorSet = false;
  bool revisionSet = false;
  String? cursor;
  String? revision;
  NetworkSyncFailure? incompleteFailure;
  Future<void> Function()? directPurgeAndStamp;

  static const int writeBatchSize = 250;

  int get serverId => server.id;
  String get protocol => server.protocol;
  bool get wasAuthoritative => authoritative;
  NetworkSyncReconciliation get reconciliation => unchanged
      ? NetworkSyncReconciliation.unchanged
      : _delta
      ? NetworkSyncReconciliation.delta
      : NetworkSyncReconciliation.authoritativeInventory;
  List<String> get deltaDeletedRemoteIds =>
      List.unmodifiable(_deltaDeletedRemoteIds);
  List<String> get deltaDeletedPrefixes =>
      List.unmodifiable(_deltaDeletedPrefixes);

  /// Selected root ids for a scoped sync, or null when syncing the entire
  /// server. Adapters use this to limit traversal and tag observations.
  Set<String>? get selectedRootIds =>
      scopeIsEntire ? null : scopeRootIds.toSet();
  bool get isScoped => !scopeIsEntire;
  Set<String> get directObservedIds => Set.unmodifiable(_directObservedIds);
  List<StagedNetworkPlaylist> get stagedPlaylists =>
      _stagedPlaylists.values.toList(growable: false);

  bool get hasStagedPlaylistChanges => _stagedPlaylists.isNotEmpty;

  Future<void> checkCancelled() async {
    if (_checkCancelledCallback != null) {
      await _checkCancelledCallback();
    }
  }

  /// Runs a network operation through the shared retry policy, checking
  /// cooperative cancellation before each attempt and during backoff.
  Future<T> runWithRetry<T>(
    Future<T> Function() operation, {
    void Function(NetworkSyncFailure failure, int attempt)? onRetry,
  }) {
    return retryPolicy.run(
      operation,
      protocol: protocol,
      isCancelled: () async {
        try {
          await checkCancelled();
          return false;
        } on NetworkSyncCancelledException {
          return true;
        }
      },
      onRetry: (failure, attempt) {
        retryCount++;
        onRetry?.call(failure, attempt);
      },
    );
  }

  void reportProgress(NetworkSyncProgressUpdate update) {
    _onProgress?.call(update);
  }

  void markIncomplete([NetworkSyncFailure? failure]) {
    incomplete = true;
    incompleteFailure ??=
        failure ??
        const NetworkSyncFailure(NetworkSyncFailureCode.incompleteTraversal);
  }

  void markUnchanged() {
    unchanged = true;
  }

  /// Opt into differential reconciliation. Only valid after a complete
  /// checkpoint for the same configuration; [deletedRemoteIds] are the only
  /// rows the finalizer may remove. An empty delta never purges the library.
  void markDelta({
    Iterable<String> deletedRemoteIds = const [],
    Iterable<String> deletedPrefixes = const [],
  }) {
    if (!hasCompletedCheckpoint || mode == NetworkSyncMode.full) {
      throw StateError('deltaReconciliationRequiresCompletedCheckpoint');
    }
    _delta = true;
    unchanged = false;
    _deltaDeletedRemoteIds = deletedRemoteIds
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList(growable: false);
    _deltaDeletedPrefixes = deletedPrefixes
        .where((prefix) => prefix.isNotEmpty)
        .toSet()
        .toList(growable: false);
  }

  void setCursor(String? value) {
    cursor = value;
    cursorSet = true;
  }

  void setRevision(String? value) {
    revision = value;
    revisionSet = true;
  }

  /// Marks the playlist inventory as fully fetched (including a valid empty
  /// inventory), allowing stale mirrors to be removed at finalization.
  void markPlaylistsAuthoritative() {
    playlistsAuthoritative = true;
  }

  /// Stage a playlist mirror. Never touches the live PlaylistService until the
  /// coordinator's atomic finalization transaction commits.
  void stagePlaylist(StagedNetworkPlaylist playlist) {
    _stagedPlaylists[playlist.remoteId] = playlist;
  }

  void clearStagedPlaylists() => _stagedPlaylists.clear();

  Future<void> writeSongs(List<NetworkSongObservation> observations) async {
    if (observations.isEmpty) return;
    if (isDirect) {
      final repo = _directRepo!;
      final entities = <SongEntity>[];
      for (final observation in observations) {
        final entity = observation.entity;
        final id = entity.remoteId;
        if (id != null) _directObservedIds.add(id);
        entities.add(entity);
      }
      await repo.upsertSongs(entities);
      return;
    }
    _pending.addAll(observations);
    if (_pending.length >= writeBatchSize) {
      await flushSongs();
    }
  }

  /// Marks an already-persisted remote row as observed in direct mode without
  /// re-upserting it (used for existing songs referenced by playlists).
  void markObservedRemoteId(String remoteId) {
    if (isDirect) _directObservedIds.add(remoteId);
  }

  /// Whether a complete walk would delete at least one previously synced row.
  /// Protocols that only enumerate a subset (e.g. Subsonic albums) use this to
  /// decide whether a non-destructive loose-track coverage check is required.
  Future<bool> hasUnobservedExistingSongs() async {
    if (isDirect) {
      await flushSongs();
      final repo = _directRepo;
      if (repo == null) return false;
      final existing = await repo.getSongsByRemoteServer(server.id);
      for (final row in existing) {
        final remoteId = row.remoteId;
        if (remoteId == null || !_directObservedIds.contains(remoteId)) {
          return true;
        }
      }
      return false;
    }
    await flushSongs();
    final callback = _hasUnobservedExistingSongsCallback;
    if (callback == null) return false;
    return callback();
  }

  Future<void> flushSongs() async {
    if (isDirect || _pending.isEmpty) return;
    final batch = List<NetworkSongObservation>.of(_pending);
    _pending.clear();
    final callback = _writeSongsCallback;
    if (callback == null) {
      throw StateError('missingNetworkSyncWriteCallback');
    }
    await callback(batch);
  }

  /// Direct-mode only: completes the legacy purge-and-stamp tail.
  Future<void> finishDirectSync() async {
    if (!isDirect) return;
    await flushSongs();
    if (!authoritative || incomplete) {
      throw incompleteFailure ??
          const NetworkSyncFailure(NetworkSyncFailureCode.incompleteTraversal);
    }
    if (unchanged) return;
    final purge = directPurgeAndStamp;
    if (purge != null) await purge();
    final finish = _finishDirect;
    if (finish != null) await finish();
  }
}
