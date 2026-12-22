import '../../data/entities/song_entity.dart';

enum NetworkSyncStatus {
  queued,
  running,
  success,
  partial,
  failed,
  cancelled;

  bool get isTerminal =>
      this == success ||
      this == partial ||
      this == failed ||
      this == cancelled;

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

enum NetworkSyncMode {
  automatic,
  full,
  incremental,
  playlistsOnly;

  static NetworkSyncMode parse(String? value) =>
      values.firstWhere((e) => e.name == value, orElse: () => automatic);
}

/// One remote song observed during a walk. [revision] is an optional
/// protocol-provided content marker (WebDAV ETag, SMB size, ...).
class NetworkSongObservation {
  const NetworkSongObservation({
    required this.entity,
    this.revision,
    this.rootId,
    this.rootIds = const [],
  });
  final SongEntity entity;
  final String? revision;

  /// Stable id of the selected library/folder that yielded this item.
  final String? rootId;

  /// Additional selected roots containing the same item (overlapping scopes).
  final List<String> rootIds;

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
    this.songIds = const [],
    this.coverPath,
    this.songAddedAtJson,
  });

  final int serverId;
  final String remoteId;
  final String name;
  final List<String> songIds;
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
