import 'package:isar_community/isar.dart';

part 'network_sync_entry_entity.g.dart';

/// Generation-based observation marker for one remote item. Keeps sync memory
/// bounded (Isar holds the observed set instead of a Dart Set of every id).
@collection
class NetworkSyncEntryEntity {
  Id id = Isar.autoIncrement;

  @Index(composite: [CompositeIndex('remoteId')], unique: true)
  late int serverId;

  late String remoteId;

  /// Last generation that observed this remote item.
  int generation = 0;

  /// Protocol revision (ETag, listing size, update token) when available.
  String? contentRevision;

  /// Tags/server metadata revision; separate from audio content.
  String? metadataRevision;

  /// Membership/listing revision observed for this item.
  String? inventoryRevision;

  /// Favorites/play counts/playback position revision.
  String? userStateRevision;

  DateTime? observedAt;

  /// Sync roots/libraries that contained this item during the last scan.
  /// Empty for full-server observations or legacy rows.
  List<String> rootIds = [];
}
