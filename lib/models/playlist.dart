class Playlist {
  /// Legacy default URI scheme used in [sourcePath] for Subsonic mirrors:
  /// `subsonic://<serverId>/<remotePlaylistId>`.
  static const String networkSourceScheme = 'subsonic';

  /// Protocol schemes that identify server-side playlist mirrors. Existing
  /// Subsonic paths remain unchanged; Jellyfin/Emby use `jellyfin://`.
  static const Set<String> networkSourceSchemes = {
    'subsonic',
    'jellyfin',
    'emby',
  };

  static String networkSourcePath(
    String protocol,
    int serverId,
    String remoteId,
  ) => '$protocol://$serverId/$remoteId';

  static String networkPlaylistId(
    String protocol,
    int serverId,
    String remoteId,
  ) => '$protocol:$serverId:$remoteId';

  final String id;
  final String name;
  final List<String> songIds;

  /// Server occurrence ids aligned with [songIds] when provided by the server.
  /// An empty string marks an occurrence whose id has not been fetched.
  final List<String> remoteEntryIds;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? sourcePath;

  /// Local path to a user-chosen cover image. Null means the playlist uses the
  /// automatic album-art collage.
  final String? coverPath;

  /// Timestamp of when each song was added to this playlist, keyed by song id.
  /// Songs without an entry (legacy playlists, imported lists) fall back to
  /// their position in [songIds] when sorting by "Date Added".
  final Map<String, DateTime> songAddedAt;

  String? get _networkRest {
    final path = sourcePath;
    if (path == null) return null;
    for (final scheme in networkSourceSchemes) {
      final prefix = '$scheme://';
      if (path.startsWith(prefix)) return path.substring(prefix.length);
    }
    return null;
  }

  /// True when this playlist is a mirror of a server-side playlist.
  bool get isNetworkSource => _networkRest != null;

  String? get networkScheme {
    final path = sourcePath ?? '';
    for (final scheme in networkSourceSchemes) {
      if (path.startsWith('$scheme://')) return scheme;
    }
    return null;
  }

  /// [NetworkServerEntity.id] of the owning server, null for local playlists.
  int? get networkServerId {
    final rest = _networkRest;
    if (rest == null) return null;
    final slash = rest.indexOf('/');
    return int.tryParse(slash == -1 ? rest : rest.substring(0, slash));
  }

  /// The server-assigned playlist id, null for local playlists.
  String? get networkRemoteId {
    final rest = _networkRest;
    if (rest == null) return null;
    final slash = rest.indexOf('/');
    if (slash == -1 || slash == rest.length - 1) return null;
    return rest.substring(slash + 1);
  }

  const Playlist({
    required this.id,
    required this.name,
    this.songIds = const [],
    this.remoteEntryIds = const [],
    required this.createdAt,
    this.updatedAt,
    this.sourcePath,
    this.coverPath,
    this.songAddedAt = const {},
  });

  Playlist copyWith({
    String? id,
    String? name,
    List<String>? songIds,
    List<String>? remoteEntryIds,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? sourcePath,
    String? coverPath,
    bool clearCoverPath = false,
    Map<String, DateTime>? songAddedAt,
  }) {
    return Playlist(
      id: id ?? this.id,
      name: name ?? this.name,
      songIds: songIds ?? this.songIds,
      remoteEntryIds: remoteEntryIds ?? this.remoteEntryIds,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      sourcePath: sourcePath ?? this.sourcePath,
      coverPath: clearCoverPath ? null : coverPath ?? this.coverPath,
      songAddedAt: songAddedAt ?? this.songAddedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'songIds': songIds,
      if (remoteEntryIds.isNotEmpty) 'remoteEntryIds': remoteEntryIds,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'sourcePath': sourcePath,
      'coverPath': coverPath,
      'songAddedAt': {
        for (final entry in songAddedAt.entries)
          entry.key: entry.value.toIso8601String(),
      },
    };
  }

  factory Playlist.fromJson(Map<String, dynamic> json) {
    final rawAddedAt = json['songAddedAt'] as Map<String, dynamic>? ?? {};
    return Playlist(
      id: json['id'] as String,
      name: json['name'] as String,
      songIds: (json['songIds'] as List<dynamic>?)?.cast<String>() ?? [],
      remoteEntryIds:
          (json['remoteEntryIds'] as List<dynamic>?)?.cast<String>() ?? [],
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : null,
      sourcePath: json['sourcePath'] as String?,
      coverPath: json['coverPath'] as String?,
      songAddedAt: {
        for (final entry in rawAddedAt.entries)
          entry.key: DateTime.parse(entry.value as String),
      },
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Playlist && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'Playlist(id: $id, name: $name, songCount: ${songIds.length})';
  }
}
