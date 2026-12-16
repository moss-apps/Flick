import 'package:isar_community/isar.dart';

part 'scan_index_entity.g.dart';

/// Persistent identity and completion state for one watched folder root.
///
/// Directory snapshots are only reusable when the volume, tree/provider,
/// permission grant, filter signature, and completed scan generation still
/// match. The default scanner policy is observe-only, so these rows primarily
/// provide invalidation bookkeeping and telemetry.
@collection
class ScanRootEntity {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  late String rootKey;

  late String sourceType;
  late String location;
  String? volumeId;
  String? treeUri;
  String? permissionGrant;
  String? providerAuthority;
  String? filterSignature;

  /// Provider capability/version marker. Bump when invalidation semantics
  /// change; snapshots are not reused across provider versions.
  int providerVersion = 0;

  /// True only for providers verified on real hardware to invalidate
  /// directory timestamps safely. No provider is marked verified by default.
  bool providerVerified = false;

  bool complete = false;
  int lastCompletedGeneration = 0;
  DateTime? lastCompletedAt;

  String? invalidationReason;
  DateTime? invalidatedAt;
}

/// One directory observed during an authoritative SAF traversal.
@collection
class ScanDirectoryEntity {
  Id id = Isar.autoIncrement;

  @Index(composite: [CompositeIndex('relativePath')], unique: true)
  late String rootKey;

  late String relativePath;
  String? parentPath;
  String? documentId;
  String? location;

  /// Provider-supplied directory modification time, when available.
  int? lastModifiedMs;

  /// Direct child count observed in this generation (files + directories).
  int entryCount = 0;

  int scanGeneration = 0;
  bool complete = false;
  bool providerReportsStableTimestamp = false;
  DateTime? observedAt;
}
