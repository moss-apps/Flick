import 'dart:async';
import 'dart:io';

import 'package:isar_community/isar.dart';
import 'package:path_provider/path_provider.dart';

import 'entities/artist_entity.dart';
import 'entities/folder_entity.dart';
import 'entities/network_playlist_entity.dart';
import 'entities/network_server_entity.dart';
import 'entities/network_sync_checkpoint_entity.dart';
import 'entities/network_sync_entry_entity.dart';
import 'entities/network_sync_history_entity.dart';
import 'entities/network_sync_job_entity.dart';
import 'entities/network_sync_schedule_entity.dart';
import 'entities/network_sync_scope_entity.dart';
import 'entities/offline_download_entity.dart';
import 'entities/offline_download_job_entity.dart';
import 'entities/offline_download_membership_entity.dart';
import 'entities/recently_played_entity.dart';
import 'entities/scan_index_entity.dart';
import 'entities/song_audio_cache_entity.dart';
import 'entities/song_entity.dart';

export 'entities/artist_entity.dart';
export 'entities/folder_entity.dart';
export 'entities/network_playlist_entity.dart';
export 'entities/network_server_entity.dart';
export 'entities/network_sync_checkpoint_entity.dart';
export 'entities/network_sync_entry_entity.dart';
export 'entities/network_sync_history_entity.dart';
export 'entities/network_sync_job_entity.dart';
export 'entities/network_sync_schedule_entity.dart';
export 'entities/network_sync_scope_entity.dart';
export 'entities/offline_download_entity.dart';
export 'entities/offline_download_job_entity.dart';
export 'entities/offline_download_membership_entity.dart';
export 'entities/recently_played_entity.dart';
export 'entities/scan_index_entity.dart';
export 'entities/song_audio_cache_entity.dart';
export 'entities/song_entity.dart';

/// Database singleton for Isar operations.
class Database {
  static const String _databaseName = 'flick_player';

  static Isar? _instance;

  /// Isar watchers are not tracked by `Isar.close()`: it drains async
  /// transactions but closes the native environment while a watcher cursor may
  /// still be open, which aborts libmdbx. Keep count of live watcher streams so
  /// [close] can wait until every subscription has cancelled first.
  static int _activeWatchers = 0;
  static final List<Completer<void>> _watchersIdleWaiters = <Completer<void>>[];

  static bool get isOpen => _instance != null;

  static Isar get instance {
    if (_instance == null) {
      throw StateError('Database not initialized. Call Database.init() first.');
    }
    return _instance!;
  }

  /// Initialize the database. Should be called once at app startup.
  static Future<void> init() async {
    if (_instance != null) return;

    final dir = await getApplicationDocumentsDirectory();
    final schemas = [
      SongEntitySchema,
      FolderEntitySchema,
      RecentlyPlayedEntitySchema,
      ArtistEntitySchema,
      SongAudioCacheEntitySchema,
      NetworkServerEntitySchema,
      NetworkSyncJobEntitySchema,
      NetworkSyncCheckpointEntitySchema,
      NetworkSyncEntryEntitySchema,
      NetworkSyncHistoryEntitySchema,
      NetworkSyncScheduleEntitySchema,
      NetworkSyncScopeEntitySchema,
      NetworkPlaylistEntitySchema,
      OfflineDownloadEntitySchema,
      OfflineDownloadJobEntitySchema,
      OfflineDownloadMembershipEntitySchema,
      ScanRootEntitySchema,
      ScanDirectoryEntitySchema,
    ];

    try {
      _instance = await Isar.open(
        schemas,
        directory: dir.path,
        name: _databaseName,
      );
    } on IsarError catch (e) {
      if (e.message.contains('MDBX_INCOMPATIBLE')) {
        await _deleteDatabaseFiles(dir.path);
        await _clearFingerprintCache(dir.path);
        _instance = await Isar.open(
          schemas,
          directory: dir.path,
          name: _databaseName,
        );
      } else {
        rethrow;
      }
    }
  }

  static Future<void> _deleteDatabaseFiles(String directory) async {
    final paths = [
      '$directory/$_databaseName.isar',
      '$directory/$_databaseName.isar.lock',
    ];

    for (final path in paths) {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    }

    // Defensive cleanup for older recovery code that treated the database file
    // path as a directory.
    final legacyDirectory = Directory('$directory/$_databaseName.isar');
    if (await legacyDirectory.exists()) {
      await legacyDirectory.delete(recursive: true);
    }
  }

  static const String _fingerprintCacheDirName = 'flick_fingerprints';

  static Future<void> _clearFingerprintCache(String directory) async {
    final cacheDir = Directory('$directory/$_fingerprintCacheDirName');
    if (await cacheDir.exists()) {
      await cacheDir.delete(recursive: true);
    }
  }

  /// Wraps an Isar watcher stream so [close] can wait for its subscription to
  /// cancel before tearing down the native database environment.
  static Stream<void> trackWatcher(Stream<void> stream) {
    late final StreamController<void> controller;
    StreamSubscription<void>? subscription;
    controller = StreamController<void>(
      onListen: () {
        _activeWatchers++;
        subscription = stream.listen(
          controller.add,
          onError: controller.addError,
          onDone: controller.close,
        );
      },
      onCancel: () async {
        await subscription?.cancel();
        _activeWatchers--;
        if (_activeWatchers == 0) {
          final waiters = List<Completer<void>>.of(_watchersIdleWaiters);
          _watchersIdleWaiters.clear();
          for (final waiter in waiters) {
            waiter.complete();
          }
        }
      },
    );
    return controller.stream;
  }

  static Future<void> _waitForWatchers() async {
    while (_activeWatchers > 0) {
      final waiter = Completer<void>();
      _watchersIdleWaiters.add(waiter);
      await waiter.future;
    }
  }

  /// Close the database connection.
  static Future<void> close() async {
    await _waitForWatchers();
    await _instance?.close();
    _instance = null;
  }

  /// Get the songs collection.
  static IsarCollection<SongEntity> get songs => instance.songEntitys;

  /// Get the folders collection.
  static IsarCollection<FolderEntity> get folders => instance.folderEntitys;

  /// Get the recently played collection.
  static IsarCollection<RecentlyPlayedEntity> get recentlyPlayed =>
      _instance!.recentlyPlayedEntitys;

  /// Get the artists collection.
  static IsarCollection<ArtistEntity> get artists => _instance!.artistEntitys;

  /// Get the song audio cache collection.
  static IsarCollection<SongAudioCacheEntity> get songAudioCache =>
      _instance!.songAudioCacheEntitys;

  /// Get the network server collection.
  static IsarCollection<NetworkServerEntity> get networkServers =>
      _instance!.networkServerEntitys;

  static IsarCollection<NetworkSyncJobEntity> get networkSyncJobs =>
      _instance!.networkSyncJobEntitys;

  static IsarCollection<NetworkSyncCheckpointEntity> get networkSyncCheckpoints =>
      _instance!.networkSyncCheckpointEntitys;

  static IsarCollection<NetworkSyncEntryEntity> get networkSyncEntries =>
      _instance!.networkSyncEntryEntitys;

  static IsarCollection<NetworkPlaylistEntity> get networkPlaylists =>
      _instance!.networkPlaylistEntitys;

  static IsarCollection<NetworkSyncScheduleEntity> get networkSyncSchedules =>
      instance.networkSyncScheduleEntitys;

  static IsarCollection<NetworkSyncHistoryEntity> get networkSyncHistory =>
      instance.networkSyncHistoryEntitys;

  static IsarCollection<OfflineDownloadEntity> get offlineDownloads =>
      instance.offlineDownloadEntitys;

  static IsarCollection<OfflineDownloadJobEntity> get offlineDownloadJobs =>
      instance.offlineDownloadJobEntitys;

  static IsarCollection<OfflineDownloadMembershipEntity>
  get offlineDownloadMemberships =>
      instance.offlineDownloadMembershipEntitys;
}
