import 'dart:ffi';
import 'dart:io';

import 'package:flick/data/database.dart';
import 'package:flick/models/song.dart';
import 'package:flick/services/network_storage_service.dart';
import 'package:flick/services/offline_download_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

import 'isar_core_test_helper.dart';

Song _song(String id, {String remoteId = 'r1'}) => Song(
  id: id,
  title: 'Track $id',
  artist: 'Artist',
  album: 'Album',
  duration: const Duration(minutes: 3),
  fileType: 'FLAC',
  filePath: 'subsonic://7/$remoteId',
  sourceType: 'subsonic',
  remoteId: remoteId,
  remoteServerId: 7,
  sampleRate: 96000,
  bitDepth: 24,
);

void main() {
  final corePath = findIsarCoreLibrary();
  late Directory tempDir;
  late Isar isar;
  late OfflineDownloadRepository repository;

  setUpAll(() async {
    if (corePath == null) return;
    Isar.initializeIsarCore(libraries: {Abi.current(): corePath});
    tempDir = await Directory.systemTemp.createTemp('offline_repo_test');
    isar = await Isar.open(
      [
        OfflineDownloadEntitySchema,
        OfflineDownloadJobEntitySchema,
        OfflineDownloadMembershipEntitySchema,
      ],
      directory: tempDir.path,
      name: 'offline_repo_test',
    );
  });

  setUp(() async {
    if (corePath == null) return;
    await isar.writeTxn(() => isar.clear());
    repository = OfflineDownloadRepository(isar: isar);
  });

  tearDownAll(() async {
    if (corePath == null) return;
    await isar.close();
    await tempDir.delete(recursive: true);
  });

  test(
    'download metadata and file survive independent of the synced song row',
    () async {
      if (corePath == null) return;
      final song = _song('42');
      await repository.queueJob(
        song: song,
        serverId: 7,
        protocol: 'subsonic',
      );
      final jobs = await repository.getJobs();
      expect(jobs, hasLength(1));
      final file = File('${tempDir.path}/42.flac');
      await file.writeAsBytes(List<int>.filled(2048, 7));
      await repository.completeJob(
        job: jobs.single,
        localPath: file.path,
        volumeId: 'internal',
        relativePath: '7/42.flac',
        sizeBytes: 2048,
        extension: 'flac',
        downloadedRevision: 'etag-1',
      );

      expect(await repository.getJobs(), isEmpty);
      final saved = await repository.getByTrack(7, 'r1');
      expect(saved, isNotNull);
      expect(saved!.downloadedRevision, 'etag-1');
      expect(saved.sizeBytes, 2048);

      final downloaded = await repository.downloadedSongs();
      expect(downloaded, hasLength(1));
      expect(downloaded.single.id, '42');
      expect(downloaded.single.title, 'Track 42');
      expect(downloaded.single.album, 'Album');
      expect(downloaded.single.sampleRate, 96000);
      expect(downloaded.single.localDownloadPath, file.path);
      expect(downloaded.single.downloadAvailable, isTrue);
      expect(downloaded.single.isNetworkSource, isTrue);
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );

  test(
    'album and playlist snapshots share files until their final owner is removed',
    () async {
      if (corePath == null) return;
      final song = _song('42');
      final key = OfflineDownloadRepository.familyKey(7, 'r1');
      final album = OfflineDownloadRepository.albumOwner(7, 'Album');
      final playlist = OfflineDownloadRepository.playlistOwner('pl-1');
      await repository.queueJob(
        song: song,
        serverId: 7,
        protocol: 'subsonic',
        ownerKey: album,
      );
      await repository.addMembership(
        ownerKey: playlist,
        downloadKey: key,
        serverId: 7,
      );
      final job = (await repository.getJobs()).single;
      final file = File('${tempDir.path}/shared.flac');
      await file.writeAsBytes([1, 2, 3, 4]);
      await repository.completeJob(
        job: job,
        localPath: file.path,
        volumeId: 'internal',
        relativePath: '7/shared.flac',
        sizeBytes: 4,
        extension: 'flac',
      );

      await repository.removeOwner(album);
      expect(await file.exists(), isTrue);
      expect(await repository.downloadedSongs(), hasLength(1));

      await repository.removeOwner(playlist);
      expect(await file.exists(), isFalse);
      expect(await repository.downloadedSongs(), isEmpty);
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );

  test(
    'server removal cancels/removes rows and tombstones absent SD-card files',
    () async {
      if (corePath == null) return;
      final song = _song('42');
      await repository.queueJob(
        song: song,
        serverId: 7,
        protocol: 'subsonic',
      );
      final job = (await repository.getJobs()).single;
      final missingPath = '${tempDir.path}/removed-card/7/42.flac';
      await repository.completeJob(
        job: job,
        localPath: missingPath,
        volumeId: 'external:card',
        relativePath: '7/42.flac',
        sizeBytes: 123,
        extension: 'flac',
      );
      // Simulate the card being absent.
      final row = (await repository.listAll()).single;
      row.available = false;
      await isar.writeTxn(() => isar.offlineDownloadEntitys.put(row));

      await repository.removeAllForServer(7);
      expect(await repository.listAll(), isEmpty);
      expect(await repository.listPendingDeletions(), hasLength(1));

      final cardRoot = Directory('${tempDir.path}/removed-card');
      await cardRoot.create(recursive: true);
      final storage = NetworkStorageService(
        volumesLoader: () async => [
          OfflineStorageVolume(
            id: 'external:card',
            label: '',
            rootPath: cardRoot.path,
            availableBytes: 1 << 30,
            isInternal: false,
          ),
        ],
      );
      await storage.refreshAvailability(repository);
      expect(await repository.listPendingDeletions(), isEmpty);
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );

  test(
    'unavailable save stays visible in Downloaded with unavailability flag',
    () async {
      if (corePath == null) return;
      final song = _song('42');
      await repository.queueJob(
        song: song,
        serverId: 7,
        protocol: 'subsonic',
      );
      final job = (await repository.getJobs()).single;
      await repository.completeJob(
        job: job,
        localPath: '${tempDir.path}/missing.flac',
        volumeId: 'internal',
        relativePath: '7/missing.flac',
        sizeBytes: 100,
        extension: 'flac',
      );
      final row = (await repository.listAll()).single;
      row.available = false;
      await isar.writeTxn(() => isar.offlineDownloadEntitys.put(row));

      final songs = await repository.downloadedSongs();
      expect(songs, hasLength(1));
      expect(songs.single.downloadAvailable, isFalse);
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );
}
