import 'package:isar_community/isar.dart';

import '../data/database.dart';
import '../data/repositories/network_sync_repository.dart';
import '../data/repositories/network_sync_schedule_repository.dart';
import '../data/repositories/song_repository.dart';
import 'network_cache_service.dart';
import 'network_sync/network_sync_scheduler.dart';
import 'network_transfer_service.dart';
import 'offline_download_manager.dart';
import 'offline_download_repository.dart';
import 'playlist_service.dart';
import 'sources/jellyfin_password_store.dart';
import 'sources/network_credential_store.dart';

/// Library counts shown on server cards and the server detail screen.
class NetworkServerLibrarySummary {
  const NetworkServerLibrarySummary({
    this.songs = 0,
    this.albums = 0,
    this.artists = 0,
    this.folders = 0,
    this.totalBytes = 0,
  });

  final int songs;
  final int albums;
  final int artists;
  final int folders;
  final int totalBytes;
}

/// On-device storage used by a server.
class NetworkServerStorageSummary {
  const NetworkServerStorageSummary({
    required this.cachedBytes,
    required this.cachedFiles,
    this.permanentBytes = 0,
    this.permanentFiles = 0,
  });

  final int cachedBytes;
  final int cachedFiles;
  final int permanentBytes;
  final int permanentFiles;
}

class NetworkServerRemovalResult {
  const NetworkServerRemovalResult({required this.removedFromDatabase});

  final bool removedFromDatabase;
}

/// Server-level removal that cleans every trace of a source: coordinator
/// jobs/checkpoints/playlists, Isar row, credential slot, synced tracks,
/// cached audio and legacy Jellyfin password. Safe to call again after a
/// partial failure.
class NetworkServerManagementService {
  NetworkServerManagementService({
    Isar? isar,
    NetworkCredentialStore? credentials,
    SongRepository? songRepository,
    NetworkCacheService? cache,
    PlaylistService? playlists,
    JellyfinPasswordStore? jellyfinPasswords,
  }) : _isar = isar,
       _credentials = credentials ?? NetworkCredentialStore.instance,
       _songs = songRepository,
       _cache = cache ?? NetworkCacheService(),
       _playlists = playlists ?? PlaylistService.instance,
       _jellyfinPasswords = jellyfinPasswords ?? JellyfinPasswordStore();

  final Isar? _isar;
  final NetworkCredentialStore _credentials;
  final SongRepository? _songs;
  final NetworkCacheService _cache;
  final PlaylistService _playlists;
  final JellyfinPasswordStore _jellyfinPasswords;

  Isar get _db => _isar ?? Database.instance;
  SongRepository get _repo => _songs ?? SongRepository();

  Future<NetworkServerLibrarySummary> loadLibrarySummary(int serverId) async {
    final entities = await _repo.getSongsByRemoteServer(serverId);
    final albums = <String>{};
    final artists = <String>{};
    final folders = <String>{};
    var totalBytes = 0;
    for (final song in entities) {
      final album = song.album?.trim();
      if (album != null && album.isNotEmpty) albums.add(album);
      final artist = song.artist.trim();
      if (artist.isNotEmpty) artists.add(artist);
      final folder = song.relativeFolderPath?.trim();
      final folderUri = song.folderUri?.trim();
      if (folder != null && folder.isNotEmpty) {
        folders.add(folder);
      } else if (folderUri != null && folderUri.isNotEmpty) {
        folders.add(folderUri);
      }
      totalBytes += song.fileSize ?? 0;
    }
    return NetworkServerLibrarySummary(
      songs: entities.length,
      albums: albums.length,
      artists: artists.length,
      folders: folders.length,
      totalBytes: totalBytes,
    );
  }

  Future<NetworkServerStorageSummary> loadStorageSummary(
    int serverId, {
    NetworkServerStorageSummary permanent = const NetworkServerStorageSummary(
      cachedBytes: 0,
      cachedFiles: 0,
    ),
  }) async {
    final cached = await _cache.usageForServer(serverId);
    var permanentBytes = permanent.permanentBytes;
    var permanentFiles = permanent.permanentFiles;
    try {
      final offline = await OfflineDownloadRepository(
        isar: _db,
      ).usageForServer(serverId);
      permanentBytes = offline.bytes;
      permanentFiles = offline.files;
    } catch (_) {
      // Legacy/test schemas without Phase 4 collections fall back to the
      // injected/placeholder value.
    }
    return NetworkServerStorageSummary(
      cachedBytes: cached.bytes,
      cachedFiles: cached.files,
      permanentBytes: permanentBytes,
      permanentFiles: permanentFiles,
    );
  }

  Future<NetworkServerRemovalResult> removeServer(
    NetworkServerEntity server, {
    Future<void> Function(int serverId)? prepareRemoval,
  }) async {
    await prepareRemoval?.call(server.id);
    NetworkTransferCoordinator.instance.cancelServer(server.id);
    OfflineDownloadManager.instance.cancelServerTransfers(server.id);
    final removed = await _db.writeTxn(() async {
      final current = await _db.networkServerEntitys.get(server.id);
      final existed = current != null;
      if (existed) {
        await _db.networkServerEntitys.delete(server.id);
      }
      return (existed: existed, entity: current);
    });
    final credentialRefs = <String>{
      if (server.credentialRef != null) server.credentialRef!,
      if (removed.entity?.credentialRef != null) removed.entity!.credentialRef!,
    };
    for (final ref in credentialRefs) {
      await _credentials.deleteRef(ref);
    }
    await _repo.deleteSongsForRemoteServer(server.id);
    await _playlists.removeNetworkPlaylistsForServer('${server.id}');
    try {
      await NetworkSyncScheduleRepository(isar: _db).deleteSchedule(server.id);
    } catch (_) {
      // Idempotent best effort on legacy/test schemas without schedule rows.
    }
    try {
      await NetworkSyncRepository(isar: _db).clearHistory(server.id);
    } catch (_) {
      // Idempotent best effort on legacy/test schemas without history rows.
    }
    try {
      await NetworkSyncScheduler.instance.notifySchedulesChanged();
    } catch (_) {
      // Native scheduling is best effort.
    }
    try {
      await OfflineDownloadRepository(isar: _db).removeAllForServer(server.id);
    } catch (_) {
      // Idempotent best effort on legacy schemas; cache cleanup still runs.
    }
    OfflineDownloadManager.instance.forgetServer(server.id);
    await _cache.purgeServer(server.id);
    if (server.protocol == 'jellyfin' ||
        removed.entity?.protocol == 'jellyfin') {
      await _jellyfinPasswords.delete(server.id);
    }
    return NetworkServerRemovalResult(removedFromDatabase: removed.existed);
  }
}
