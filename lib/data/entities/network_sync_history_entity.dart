import 'package:isar_community/isar.dart';

part 'network_sync_history_entity.g.dart';

/// Sanitized record of one terminal sync generation.
///
/// Never store URLs, paths, credentials, raw exception messages or
/// [NetworkSyncJobEntity.currentItem] here. One row per (serverId, generation).
@collection
class NetworkSyncHistoryEntity {
  Id id = Isar.autoIncrement;

  @Index(composite: [CompositeIndex('generation')], unique: true)
  late int serverId;

  late int generation;

  /// NetworkSyncTrigger name (`manual`, `scheduled`, `retry`, ...).
  late String trigger;
  late String protocol;

  /// Requested mode and effective reconciliation/mode chosen for the run.
  late String requestedMode;
  String? mode;
  String? reconciliation;

  late String status;
  late String stage;
  DateTime? startedAt;
  DateTime? queuedAt;
  late DateTime finishedAt;
  late int durationMs;

  int songsFound = 0;
  int songsProcessed = 0;
  int songsAdded = 0;
  int songsUpdated = 0;
  int songsRemoved = 0;
  int retryCount = 0;

  String? failureCode;
  bool committed = false;
}
