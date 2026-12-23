import '../../data/database.dart';
import '../../data/repositories/song_repository.dart';
import '../library_scanner_service.dart' show ScanProgress;
import '../network_connection/connection_result.dart';
import 'network_server_capabilities.dart';
import '../network_sync/context.dart';
import '../network_transfer_service.dart';
import '../network_sync/failure.dart';
import 'jellyfin_service.dart';
import 'smb_service.dart';
import 'subsonic_service.dart';
import 'upnp_service.dart';
import 'webdav_service.dart';

/// Common surface every network music source implements.
///
/// Each protocol plugs into the same four flows: connectivity test
/// ([ping]), library sync ([syncLibrary]), audio download ([stream]) and
/// cover-art fetch ([getCoverArt]). The [resolveToken] hook turns a typed
/// password into the opaque secret stored in the secure credential bundle —
/// a local transform for Subsonic/WebDAV, a server round-trip for Jellyfin.
///
/// Song rows produced during sync use a scheme-prefixed [SongEntity.filePath]
/// (`<protocol>://<serverId>/<remoteId>`) so [AlbumArtService] and
/// [RemoteSourceService] can dispatch by `Uri.scheme`.
abstract class NetworkSourceService {
  /// Protocol id stored on the entity and used as the `filePath` URI scheme.
  String get protocol;

  /// Marker scheme prefix stored in [SongEntity.albumArtPath], e.g.
  /// `subsonic-cover://`. The bytes after this prefix are the opaque [marker]
  /// passed back to [getCoverArt].
  String get coverScheme;

  /// Resolve the value to persist in the secure credential bundle for a typed
  /// [password]. Returns null when the protocol stores no secret (anonymous
  /// UPnP). May perform a network round-trip (Jellyfin authenticateByName).
  Future<String?> resolveToken(NetworkServerEntity server, String password);

  /// Validate connectivity + stored credentials. Returns false (not throws)
  /// on expected auth/network failures so the edit screen can show a banner.
  Future<bool> ping(NetworkServerEntity server);

  /// Structured connection check covering transport, credentials and library
  /// access. Protocols override this to report the failing stage and typed
  /// category; the default wraps [ping] for compatibility with test doubles.
  Future<NetworkConnectionResult> diagnoseConnection(
    NetworkServerEntity server,
  ) async {
    final clock = Stopwatch()..start();
    final ok = await ping(server);
    if (ok) {
      return NetworkConnectionResult(
        checkedAt: DateTime.now(),
        elapsed: clock.elapsed,
      );
    }
    return NetworkConnectionResult(
      checkedAt: DateTime.now(),
      elapsed: clock.elapsed,
      failureCode: NetworkSyncFailureCode.unreachable,
      failedStage: NetworkConnectionStage.connecting,
      detail: lastPingError,
    );
  }

  /// Human-readable detail for the last false return from [ping], when the
  /// implementation can provide one (SMB does; others do not). The edit screen
  /// shows it in the failure banner; null keeps the generic fallback copy.
  String? get lastPingError => null;

  /// Raw cover-art bytes for [marker] (the opaque id/path/url stored after
  /// [coverScheme] in [SongEntity.albumArtPath]).
  Future<List<int>> getCoverArt(NetworkServerEntity server, String marker);

  /// Download (or cache-hit) the audio for [remoteId] into the network cache
  /// and return the local file path. [onProgress] reports 0..1 during a miss.
  Future<String> stream(
    NetworkServerEntity server,
    String remoteId, {
    String? extension,
    void Function(double progress)? onProgress,
    NetworkTransferCancelToken? cancelToken,
    bool durable = false,
  });

  /// Direct ranged HTTP stream URL + auth headers for [remoteId], when the
  /// protocol supports byte-range requests. Returning non-null enables
  /// HTTP-first playback (no cache download before play). Default: unsupported
  /// (cache-then-play via [stream]).
  Future<({String url, Map<String, String> headers})?> streamDescriptor(
    NetworkServerEntity server,
    String remoteId, {
    String? extension,
  }) async => null;

  /// Pull the full server library into the local DB as [SongEntity]s,
  /// upserting new/changed rows and deleting stale ones, yielding progress.
  Stream<ScanProgress> syncLibrary(
    NetworkServerEntity server, {
    NetworkSyncContext? context,
  });
}

/// Protocol ids supported by the app.
class NetworkProtocol {
  static const subsonic = 'subsonic';
  static const jellyfin = 'jellyfin';
  static const webdav = 'webdav';
  static const upnp = 'upnp';
  static const smb = 'smb';

  static bool usesAuthenticatedHttp(String? protocol) =>
      protocol == subsonic || protocol == jellyfin || protocol == webdav;

  static const all = [subsonic, jellyfin, webdav, upnp, smb];
}

final Map<String, NetworkSourceService> _registry = {};
bool _seeded = false;

void _ensureSeeded() {
  if (_seeded) return;
  _seeded = true;
  for (final NetworkSourceService s in <NetworkSourceService>[
    SubsonicService.instance,
    JellyfinService.instance,
    WebdavService.instance,
    UpnpService.instance,
    SmbService.instance,
  ]) {
    _registry[s.protocol] = s;
  }
}

/// Look up the service for a protocol id. Throws [StateError] for unknown
/// protocols so callers fail loudly instead of silently no-op'ing.
NetworkSourceService networkSourceServiceFor(String protocol) {
  _ensureSeeded();
  final service = _registry[protocol];
  if (service != null) return service;
  throw StateError('Unsupported network protocol: "$protocol"');
}

/// True when a registered service exists for [protocol].
bool isSupportedNetworkProtocol(String? protocol) {
  if (protocol == null) return false;
  _ensureSeeded();
  return _registry.containsKey(protocol);
}

NetworkCapabilityProvider? networkCapabilityProviderFor(String protocol) {
  if (!isSupportedNetworkProtocol(protocol)) return null;
  final service = _registry[protocol];
  return service is NetworkCapabilityProvider
      ? service as NetworkCapabilityProvider
      : null;
}

/// Shared sync tail: delete rows that dropped off the server, then stamp
/// [NetworkServerEntity.lastSyncedAt]. Each protocol's `syncLibrary` does its
/// own per-batch upsert during the walk; this closes the loop identically.
///
/// [repo] is a test seam: production callers pass null and the shared
/// [Database] is used; tests inject an in-memory Isar so the full sync tail
/// can run headless.
Future<void> purgeAndStampNetworkSync(
  NetworkServerEntity server,
  Set<String> syncedRemoteIds, {
  SongRepository? repo,
}) async {
  final songs = repo ?? SongRepository();
  final existing = await songs.getSongsByRemoteServer(server.id);
  final stale = existing
      .where((e) => e.remoteId != null && !syncedRemoteIds.contains(e.remoteId))
      .toList();
  if (stale.isNotEmpty) {
    await songs.deleteSongsByIds(stale.map((e) => e.id).toList());
  }
  final isar = songs.isar;
  await isar.writeTxn(() async {
    final stored = await isar.networkServerEntitys.get(server.id);
    if (stored != null) {
      stored.lastSyncedAt = DateTime.now();
      await isar.networkServerEntitys.put(stored);
    }
  });
}
