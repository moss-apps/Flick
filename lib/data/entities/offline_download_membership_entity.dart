import 'package:isar_community/isar.dart';

part 'offline_download_membership_entity.g.dart';

/// Ownership of a permanent download by a track, album snapshot, or playlist
/// snapshot. Removing one selection deletes the file only after its final
/// membership is removed.
@collection
class OfflineDownloadMembershipEntity {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  late String identityKey;

  @Index()
  late String ownerKey;

  @Index()
  late String downloadKey;

  @Index()
  late int serverId;

  late DateTime addedAt;
}
