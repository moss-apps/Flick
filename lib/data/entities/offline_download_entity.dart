import 'package:isar_community/isar.dart';

part 'offline_download_entity.g.dart';

/// A permanently saved original-quality network track.
///
/// This row is independent of the synced [SongEntity] so deleting or excluding
/// a track on the server never removes the local copy or its metadata.
@collection
class OfflineDownloadEntity {
  Id id = Isar.autoIncrement;

  /// Stable md5(serverId:remoteId) bucket key.
  @Index(unique: true)
  late String identityKey;

  @Index()
  late int serverId;

  late String protocol;
  late String remoteId;
  late String songId;

  /// App-specific local file path (absolute).
  late String localPath;

  /// Stable storage volume id used to detect SD-card removal.
  late String volumeId;

  /// Path relative to the volume's network_downloads root.
  late String relativePath;

  late int sizeBytes;
  late String extension;
  late String fileType;

  String? contentRevision;
  String? downloadedRevision;
  int? downloadedRemoteSize;

  /// Latest successful-sync observation of the remote file.
  String? remoteRevision;
  int? remoteSize;
  bool sourceMissing = false;
  bool updateAvailable = false;
  bool available = true;

  /// Server/track was removed while its volume was absent. The row is hidden
  /// from libraries and retried for file cleanup when the volume returns.
  bool pendingDeletion = false;

  late DateTime savedAt;
  DateTime? verifiedAt;

  /// Self-contained metadata snapshot (no credentials/URLs).
  late String metadataJson;
}
