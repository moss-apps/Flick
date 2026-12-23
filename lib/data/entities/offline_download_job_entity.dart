import 'package:isar_community/isar.dart';

part 'offline_download_job_entity.g.dart';

/// Durable queue entry for one offline-download target.
@collection
class OfflineDownloadJobEntity {
  Id id = Isar.autoIncrement;

  /// md5(serverId:remoteId) plus track identity; matches the download row.
  @Index(unique: true)
  late String identityKey;

  @Index()
  late int serverId;

  late String protocol;
  late String remoteId;
  late String songId;
  late String extension;
  late String ownerKey;

  /// queued | running | paused | waiting_wifi | waiting_storage | failed
  late String status;

  int priority = 0;
  int receivedBytes = 0;
  int totalBytes = 0;
  int attempts = 0;
  String? failureCode;

  /// Metadata snapshot taken when the job was queued.
  late String metadataJson;

  late DateTime createdAt;
  late DateTime updatedAt;
}
