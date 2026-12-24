import 'package:isar_community/isar.dart';

part 'network_sync_job_entity.g.dart';

/// Durable state for the latest network sync job per configured server.
///
/// Only allowlisted enum names and counters are persisted here. Raw exception
/// text, URLs, credentials and tokens must never be written to this row.
@collection
class NetworkSyncJobEntity {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  late int serverId;

  /// queued | running | success | partial | failed | cancelled
  late String status;

  /// connecting | authenticating | discovering | fetchingTracks |
  /// fetchingPlaylists | reconciling | finalizing
  late String stage;

  /// automatic | full | incremental | playlistsOnly
  late String mode;

  late String protocol;

  late int generation;

  late DateTime queuedAt;
  DateTime? startedAt;
  DateTime? updatedAt;
  DateTime? finishedAt;

  late String configFingerprint;

  int songsFound = 0;
  int songsProcessed = 0;
  int totalItems = 0;
  int itemsProcessed = 0;
  String? currentItem;

  /// Stable failure code from [NetworkSyncFailureCode], never raw error text.
  String? failureCode;

  bool cancelRequested = false;
  bool finalizationStarted = false;

  /// Nullable Phase 6 fields so existing databases upgrade without backfill.
  /// Null trigger means `manual`; null requestedMode falls back to [mode].
  ///
  /// `@Name('z...')` keeps these properties after every Phase 5 property in
  /// Isar's alphabetical schema order, preserving existing property ids.
  @Name('zTrigger')
  String? trigger;
  @Name('zRequestedMode')
  String? requestedMode;
  @Name('zEffectiveMode')
  String? effectiveMode;
  @Name('zReconciliation')
  String? reconciliation;
  @Name('zSongsAdded')
  int? songsAdded;
  @Name('zSongsUpdated')
  int? songsUpdated;
  @Name('zSongsRemoved')
  int? songsRemoved;
  @Name('zRetryCount')
  int? retryCount;

  int get progressProcessed => itemsProcessed;
  int get progressTotal => totalItems;
  double? get progressFraction =>
      totalItems > 0 ? (itemsProcessed / totalItems).clamp(0.0, 1.0) : null;
}
