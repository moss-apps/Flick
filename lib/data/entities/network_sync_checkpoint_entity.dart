import 'package:isar_community/isar.dart';

part 'network_sync_checkpoint_entity.g.dart';

/// Last completed sync metadata for one server. A checkpoint is only advanced
/// by the atomic finalization transaction after an authoritative walk finished.
@collection
class NetworkSyncCheckpointEntity {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  late int serverId;

  late String protocol;
  late String configFingerprint;

  /// Protocol-specific, non-secret cursor (for example a WebDAV sync token or
  /// UPnP update id). Invalid/expired cursors must fall back to a full walk.
  String? cursor;

  String? revision;

  late int generation;
  bool complete = false;
  DateTime? lastSuccessfulSyncAt;
  DateTime? lastAttemptAt;

  /// A complete zero-item walk was observed while tracks existed. A second
  /// complete zero walk is required before the old library may be purged.
  bool zeroGuardPending = false;

  String? lastFailureCode;

  DateTime? updatedAt;
}
