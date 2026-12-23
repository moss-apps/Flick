import 'package:isar_community/isar.dart';

part 'network_playlist_entity.g.dart';

/// Transactional Isar mirror of a server-side playlist. Local/imported
/// playlists remain in SharedPreferences. Network mirrors migrate out of
/// prefs lazily when the database is open.
@collection
class NetworkPlaylistEntity {
  Id id = Isar.autoIncrement;

  @Index(composite: [CompositeIndex('remoteId')], unique: true)
  late int serverId;

  late String remoteId;

  late String playlistId;
  late String name;
  List<String> songIds = const [];

  /// Protocol-specific occurrence ids parallel to [songIds]. Empty for
  /// legacy/Subsonic mirrors; Jellyfin uses PlaylistItemId to remove/reorder a
  /// specific duplicate occurrence safely.
  List<String> remoteEntryIds = const [];
  String? coverPath;
  String? sourcePath;
  String? songAddedAtJson;
  late DateTime createdAt;
  DateTime? updatedAt;
}
