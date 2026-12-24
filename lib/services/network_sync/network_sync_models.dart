import '../../data/entities/song_entity.dart';

enum NetworkSyncStatus {
  queued,
  running,
  success,
  partial,
  failed,
  cancelled;

  bool get isTerminal =>
      this == success || this == partial || this == failed || this == cancelled;

  bool get isActive => this == queued || this == running;

  static NetworkSyncStatus parse(String? value) =>
      values.firstWhere((e) => e.name == value, orElse: () => failed);
}

enum NetworkSyncStage {
  connecting,
  authenticating,
  discovering,
  fetchingTracks,
  fetchingPlaylists,
  reconciling,
  finalizing;

  static NetworkSyncStage parse(String? value) =>
      values.firstWhere((e) => e.name == value, orElse: () => connecting);
}

enum NetworkSyncTrigger {
  manual,
  scheduled,
  retry,
  syncAll,
  scopeChange;

  bool get isUserInitiated =>
      this == manual || this == retry || this == syncAll || this == scopeChange;

  static NetworkSyncTrigger parse(String? value) => values.firstWhere(
    (e) => e.name == value,
    orElse: () => NetworkSyncTrigger.manual,
  );
}

enum NetworkSyncMode {
  automatic,
  full,
  incremental,
  playlistsOnly;

  static NetworkSyncMode parse(String? value) =>
      values.firstWhere((e) => e.name == value, orElse: () => automatic);
}

/// How the finalizer is allowed to interpret a completed adapter walk.
///
/// Only [authoritativeInventory] may infer deletions from absence. [delta]
/// applies the returned changes and explicit deletions while retaining every
/// other row. [unchanged] performs no track writes at all.
enum NetworkSyncReconciliation { authoritativeInventory, delta, unchanged }

/// One remote song observed during a walk. [revision] is an optional
/// protocol-provided content marker (WebDAV ETag, SMB size, ...). Metadata and
/// user-state revisions are deliberately separate so favoriting a track or
/// editing remote tags never invalidates cached audio.
class NetworkSongObservation {
  const NetworkSongObservation({
    required this.entity,
    this.revision,
    this.metadataRevision,
    this.userStateRevision,
    this.rootId,
    this.rootIds = const [],
    this.playlistReference = false,
  });
  final SongEntity entity;
  final String? revision;
  final String? metadataRevision;
  final String? userStateRevision;

  /// Stable id of the selected library/folder that yielded this item.
  final String? rootId;

  /// Additional selected roots containing the same item (overlapping scopes).
  final List<String> rootIds;

  /// Allows a playlist to resolve its members without treating them as part
  /// of the scanned library or changing their selected-root membership.
  final bool playlistReference;

  Iterable<String> get allRootIds sync* {
    final first = rootId;
    if (first != null && first.isNotEmpty) yield first;
    for (final id in rootIds) {
      if (id.isNotEmpty) yield id;
    }
  }
}

/// A playlist mirror staged in memory; only published by the atomic finalize
/// transaction after the entire authoritative walk succeeds.
class StagedNetworkPlaylist {
  const StagedNetworkPlaylist({
    required this.serverId,
    required this.remoteId,
    required this.name,
    this.protocol = 'subsonic',
    this.songIds = const [],
    this.remoteEntryIds = const [],
    this.coverPath,
    this.songAddedAtJson,
  });

  final int serverId;
  final String protocol;
  final String remoteId;
  final String name;
  final List<String> songIds;
  final List<String> remoteEntryIds;
  final String? coverPath;
  final String? songAddedAtJson;
}

class NetworkSyncProgressUpdate {
  const NetworkSyncProgressUpdate({
    this.stage,
    this.currentItem,
    this.songsFoundDelta = 0,
    this.songsProcessedDelta = 0,
    this.itemsProcessedDelta = 0,
    this.totalItems,
  });

  final NetworkSyncStage? stage;
  final String? currentItem;
  final int songsFoundDelta;
  final int songsProcessedDelta;
  final int itemsProcessedDelta;
  final int? totalItems;
}

class NetworkSyncJobSnapshot {
  const NetworkSyncJobSnapshot({
    required this.serverId,
    required this.status,
    required this.stage,
    required this.mode,
    this.trigger = NetworkSyncTrigger.manual,
    this.effectiveMode,
    this.reconciliation,
    this.songsAdded = 0,
    this.songsUpdated = 0,
    this.songsRemoved = 0,
    this.retryCount = 0,
    required this.protocol,
    required this.generation,
    required this.queuedAt,
    this.startedAt,
    this.finishedAt,
    this.songsFound = 0,
    this.songsProcessed = 0,
    this.totalItems = 0,
    this.itemsProcessed = 0,
    this.currentItem,
    this.failureCode,
    this.cancelRequested = false,
    this.finalizationStarted = false,
    this.configFingerprint = '',
    this.updatedAt,
  });

  final int serverId;
  final NetworkSyncStatus status;
  final NetworkSyncStage stage;
  final NetworkSyncMode mode;
  final NetworkSyncTrigger trigger;
  final NetworkSyncMode? effectiveMode;
  final NetworkSyncReconciliation? reconciliation;
  final int songsAdded;
  final int songsUpdated;
  final int songsRemoved;
  final int retryCount;
  final String protocol;
  final int generation;
  final DateTime queuedAt;
  final DateTime? startedAt;
  final DateTime? finishedAt;
  final DateTime? updatedAt;
  final int songsFound;
  final int songsProcessed;
  final int totalItems;
  final int itemsProcessed;
  final String? currentItem;
  final String? failureCode;
  final bool cancelRequested;
  final bool finalizationStarted;
  final String configFingerprint;

  bool get isActive => status.isActive;
  bool get canCancel => isActive && !finalizationStarted && !cancelRequested;

  double? get progressFraction => totalItems > 0
      ? (itemsProcessed / totalItems).clamp(0.0, 1.0).toDouble()
      : null;
}
