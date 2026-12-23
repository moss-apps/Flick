import 'dart:ffi';
import 'dart:io';

import 'package:flick/data/database.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/services/network_cache_service.dart';
import 'package:flick/services/network_server_management_service.dart';
import 'package:flick/services/playlist_service.dart';
import 'package:flick/services/sources/network_credential_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'isar_core_test_helper.dart';

NetworkServerEntity _server({int id = 7, String protocol = 'subsonic'}) {
  return NetworkServerEntity()
    ..id = id
    ..label = 'Home'
    ..protocol = protocol
    ..baseUrl = 'https://music.example.com'
    ..username = 'alice';
}

SongEntity _song(
  int serverId,
  String remoteId, {
  String? title,
  String artist = 'Artist',
  String? album,
  String? folder,
  String? folderUri,
  int fileSize = 100,
}) {
  return SongEntity()
    ..filePath = 'subsonic://$serverId/$remoteId'
    ..title = title ?? remoteId
    ..artist = artist
    ..album = album
    ..relativeFolderPath = folder
    ..folderUri = folderUri
    ..dateAdded = DateTime.now()
    ..sourceType = 'subsonic'
    ..remoteId = remoteId
    ..remoteServerId = serverId
    ..fileSize = fileSize
    ..metadataComplete = true;
}

void main() {
  final corePath = findIsarCoreLibrary();
  late Directory tempDir;
  late Directory cacheRoot;
  late Isar isar;
  late NetworkCredentialStore credentials;

  setUpAll(() async {
    if (corePath == null) return;
    Isar.initializeIsarCore(libraries: {Abi.current(): corePath});
    tempDir = await Directory.systemTemp.createTemp(
      'flick_network_management_',
    );
    isar = await Isar.open(
      [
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
        NetworkPlaylistEntitySchema,
      ],
      directory: tempDir.path,
      name: 'network_server_management_test',
    );
  });

  setUp(() async {
    if (corePath == null) return;
    await isar.writeTxn(() => isar.clear());
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    credentials = NetworkCredentialStore(
      storage: const FlutterSecureStorage(),
      flush: () async => true,
    );
    cacheRoot = await Directory.systemTemp.createTemp(
      'flick_cache_management_',
    );
  });

  tearDownAll(() async {
    if (corePath == null) return;
    await isar.close();
    await tempDir.delete(recursive: true);
  });

  tearDown(() async {
    if (corePath == null) return;
    if (await cacheRoot.exists()) await cacheRoot.delete(recursive: true);
  });

  Future<NetworkServerManagementService> createService() async {
    final cache = NetworkCacheService(rootDirectory: cacheRoot);
    return NetworkServerManagementService(
      isar: isar,
      credentials: credentials,
      songRepository: SongRepository(isar: isar),
      cache: cache,
      playlists: PlaylistService(),
    );
  }

  test('library summary counts distinct trimmed metadata and bytes', () async {
    if (corePath == null) return;
    await isar.writeTxn(() async {
      await isar.songEntitys.putAll([
        _song(
          7,
          'r1',
          artist: 'Artist A',
          album: 'Album X',
          folder: 'Rock',
          fileSize: 100,
        ),
        _song(
          7,
          'r2',
          artist: 'Artist B',
          album: ' Album X ',
          folderUri: 'content://folder',
          fileSize: 250,
        ),
        _song(7, 'r3', artist: 'Artist A', album: '', folder: 'Rock'),
        _song(8, 'other', artist: 'Other', album: 'Other', fileSize: 999),
      ]);
    });
    final service = await createService();

    final summary = await service.loadLibrarySummary(7);

    expect(summary.songs, 3);
    expect(summary.albums, 1);
    expect(summary.artists, 2);
    expect(summary.folders, 2);
    expect(summary.totalBytes, 450);
  }, skip: corePath == null ? 'Isar native core unavailable' : false);

  test(
    'storage summary reports cached audio and permanent placeholders',
    () async {
      if (corePath == null) return;
      final cache = NetworkCacheService(rootDirectory: cacheRoot);
      await cache.stash(7, 'r1', List.filled(12, 1), extension: 'flac');
      await cache.stash(7, 'r2', List.filled(20, 2), extension: 'mp3');
      await cache.stash(8, 'other', List.filled(30, 3), extension: 'flac');
      final service = await createService();

      final summary = await service.loadStorageSummary(7);

      expect(summary.cachedFiles, 2);
      expect(summary.cachedBytes, 32);
      expect(summary.permanentBytes, 0);
      expect(summary.permanentFiles, 0);
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );

  test(
    'removeServer cleans database, credentials, songs, and cache idempotently',
    () async {
      if (corePath == null) return;
      final server = _server();
      server.credentialRef = await credentials.stage(
        NetworkCredential.forServer(server, 'secret'),
      );
      await isar.writeTxn(() async {
        await isar.networkServerEntitys.put(server);
        await isar.songEntitys.putAll([
          _song(7, 'r1'),
          _song(7, 'r2'),
          _song(8, 'keep'),
        ]);
        await isar.networkSyncScheduleEntitys.putAll([
          NetworkSyncScheduleEntity()
            ..serverId = 7
            ..enabled = true
            ..nextEligibleAt = DateTime.now(),
          NetworkSyncScheduleEntity()
            ..serverId = 8
            ..enabled = true
            ..nextEligibleAt = DateTime.now(),
        ]);
        await isar.networkSyncHistoryEntitys.putAll([
          NetworkSyncHistoryEntity()
            ..serverId = 7
            ..generation = 1
            ..trigger = 'manual'
            ..protocol = 'subsonic'
            ..requestedMode = 'full'
            ..status = 'success'
            ..stage = 'finalizing'
            ..finishedAt = DateTime.now()
            ..durationMs = 1000,
          NetworkSyncHistoryEntity()
            ..serverId = 8
            ..generation = 1
            ..trigger = 'manual'
            ..protocol = 'subsonic'
            ..requestedMode = 'full'
            ..status = 'success'
            ..stage = 'finalizing'
            ..finishedAt = DateTime.now()
            ..durationMs = 1000,
        ]);
      });
      final cache = NetworkCacheService(rootDirectory: cacheRoot);
      await cache.stash(7, 'r1', List.filled(10, 1), extension: 'flac');
      await cache.stash(8, 'keep', List.filled(10, 2), extension: 'flac');
      final service = await createService();
      var preparedServerId = -1;

      final result = await service.removeServer(
        server,
        prepareRemoval: (serverId) async {
          preparedServerId = serverId;
        },
      );

      expect(result.removedFromDatabase, isTrue);
      expect(preparedServerId, 7);
      expect(await isar.networkServerEntitys.get(7), isNull);
      expect(
        await isar.songEntitys.where().remoteServerIdEqualTo(7).count(),
        0,
      );
      expect(
        await isar.songEntitys.where().remoteServerIdEqualTo(8).count(),
        1,
      );
      await expectLater(
        credentials.read(server),
        throwsA(isA<NetworkCredentialException>()),
      );
      expect((await cache.usageForServer(7)).files, 0);
      expect((await cache.usageForServer(8)).files, 1);
      expect(await isar.networkSyncScheduleEntitys.getByServerId(7), isNull);
      expect(
        await isar.networkSyncHistoryEntitys
            .filter()
            .serverIdEqualTo(7)
            .count(),
        0,
      );
      expect(await isar.networkSyncScheduleEntitys.getByServerId(8), isNotNull);
      expect(
        await isar.networkSyncHistoryEntitys
            .filter()
            .serverIdEqualTo(8)
            .count(),
        1,
      );

      final second = await service.removeServer(server);
      expect(second.removedFromDatabase, isFalse);
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );
}
