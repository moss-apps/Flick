import '../../data/entities/network_server_entity.dart';

enum NetworkBrowseItemType { library, folder, container, album, track }

/// Describes what a protocol can do for pre-sync browsing and scope selection.
class NetworkBrowseCapabilities {
  const NetworkBrowseCapabilities({
    this.supportsRemoteBrowsing = false,
    this.supportsSelectiveSync = false,
    this.supportsFolderSelection = false,
    this.note,
  });

  final bool supportsRemoteBrowsing;
  final bool supportsSelectiveSync;
  final bool supportsFolderSelection;

  /// Optional limitation copy shown in the browser/scope sheet.
  final String? note;
}

class NetworkBrowseItem {
  const NetworkBrowseItem({
    required this.id,
    required this.name,
    required this.type,
    this.canBrowse = false,
    this.selectableRootId,
    this.artist,
    this.album,
    this.durationMs,
    this.trackCount,
    this.artworkMarker,
  });

  /// Stable protocol-specific node identifier.
  final String id;
  final String name;
  final NetworkBrowseItemType type;
  final bool canBrowse;

  /// Non-null when this item can be selected as a sync root. Equals [id].
  final String? selectableRootId;
  final String? artist;
  final String? album;
  final int? durationMs;
  final int? trackCount;
  final String? artworkMarker;

  bool get isTrack => type == NetworkBrowseItemType.track;
}

class NetworkBrowsePage {
  const NetworkBrowsePage({
    this.items = const [],
    this.nextCursor,
  });

  final List<NetworkBrowseItem> items;
  final String? nextCursor;

  bool get hasMore => nextCursor != null && nextCursor!.isNotEmpty;
}

class NetworkBrowseNotSupportedException implements Exception {
  const NetworkBrowseNotSupportedException([this.message]);
  final String? message;
  @override
  String toString() => message ?? 'Remote browsing is not supported';
}

/// Optional capability implemented by protocol services that can enumerate
/// remote libraries/folders without running a full library sync.
abstract interface class NetworkBrowseService {
  String get protocol;

  Future<NetworkBrowseCapabilities> browseCapabilities(
    NetworkServerEntity server,
  );

  Future<NetworkBrowsePage> browse(
    NetworkServerEntity server, {
    String? parentId,
    String? cursor,
    int limit = 100,
  });
}
