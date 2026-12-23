import 'dart:ffi';
import 'dart:io';

import 'package:flick/data/database.dart';
import 'package:flick/data/repositories/network_sync_repository.dart';
import 'package:flick/models/song.dart';
import 'package:flick/services/network_sync/context.dart';
import 'package:flick/services/network_sync/network_sync_models.dart';
import 'package:flick/services/network_sync/writer.dart';
import 'package:flick/services/offline_download_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

import 'isar_core_test_helper.dart';

SongEntity _song(String remoteId, {int fileSize = 100}) => SongEntity()
  ..filePath = 'subsonic://1/$remoteId'
  ..title = remoteId
  ..artist = 'Artist'
  ..dateAdded = DateTime.now()
  ..sourceType = 'subsonic'
  ..remoteId = remoteId
  ..remoteServerId = 1
  ..fileSize = fileSize
  ..metadataComplete = true;

void main() {
  final corePath = findIsarCoreLibrary();
  late Directory tempDir;
  late Isar isar;
  late NetworkServerEntity server;
  late NetworkSyncRepository repo;
  late NetworkSyncWriter writer;

  setUpAll(() async {
    if (corePath == null) return;
    Isar.initializeIsarCore(libraries: {Abi.current(): corePath});
    tempDir = await Directory.systemTemp.createTemp('offline_sync_test');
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
        NetworkSyncScopeEntitySchema,
        NetworkPlaylistEntitySchema,
        OfflineDownloadEntitySchema,
        OfflineDownloadJobEntitySchema,
        OfflineDownloadMembershipEntitySchema,
      ],
      directory: tempDir.path,
      name: 'offline_sync_test',
    );
  });

  setUp(() async {
    if (corePath == null) return;
    await isar.writeTxn(() => isar.clear());
    server = NetworkServerEntity()
      ..id = 1
      ..label = 'Server'
      ..protocol = 'subsonic'
      ..baseUrl = 'https://music.example.com'
      ..lastSyncedAt = DateTime(2026, 1, 1);
    await isar.writeTxn(() => isar.networkServerEntitys.put(server));
    repo = NetworkSyncRepository(isar: isar);
    writer = NetworkSyncWriter(isar: isar, repository: repo);
  });

  tearDownAll(() async {
    if (corePath == null) return;
    await isar.close();
    await tempDir.delete(recursive: true);
  });

  Future<void> startJob(int generation) async {
    final now = DateTime.now();
    final job = NetworkSyncJobEntity()
      ..serverId = 1
      ..status = 'queued'
      ..stage = 'connecting'
      ..mode = 'full'
      ..protocol = 'subsonic'
      ..generation = generation
      ..queuedAt = now
      ..configFingerprint = NetworkSyncRepository.configFingerprint(server);
    await isar.writeTxn(() async {
      final existing = await isar.networkSyncJobEntitys.getByServerId(1);
      if (existing != null) await isar.networkSyncJobEntitys.delete(existing.id);
      await isar.networkSyncJobEntitys.put(job);
    });
    await repo.startJob(
      1,
      generation,
      mode: 'full',
      configFingerprint: NetworkSyncRepository.configFingerprint(server),
    );
  }

  Future<OfflineDownloadEntity> saveDownload(String remoteId) async {
    final offline = OfflineDownloadRepository(isar: isar);
    final song = _song(remoteId);
    final file = File('${tempDir.path}/$remoteId.flac');
    await file.writeAsBytes([1, 2, 3]);
    await offline.queueJob(
      song: Song(
        id: song.id.toString(),
        title: remoteId,
        artist: 'Artist',
        duration: const Duration(minutes: 1),
        fileType: 'FLAC',
        filePath: song.filePath,
        sourceType: 'subsonic',
        remoteId: remoteId,
        remoteServerId: 1,
      ),
      serverId: 1,
      protocol: 'subsonic',
    );
    final job = (await offline.getJobs()).single;
    await offline.completeJob(
      job: job,
      localPath: file.path,
      volumeId: 'internal',
      relativePath: '1/$remoteId.flac',
      sizeBytes: 3,
      extension: 'flac',
      downloadedRevision: 'etag-1',
    );
    return (await offline.getByTrack(1, remoteId))!;
  }

  test(
    'successful sync flags replacements and keeps deleted downloads playable',
    () async {
      if (corePath == null) return;
      await isar.writeTxn(() async {
        await isar.songEntitys.putAll([_song('a'), _song('b')]);
      });
      final offline = OfflineDownloadRepository(isar: isar);
      await saveDownload('a');
      await saveDownload('b');

      await startJob(1);
      await writer.writeObservations(
        server: server,
        generation: 1,
        observations: [
          NetworkSongObservation(entity: _song('a', fileSize: 200), revision: 'etag-2'),
          NetworkSongObservation(entity: _song('b'), revision: 'etag-1'),
        ],
      );
      var result = await writer.finalize(
        server: server,
        generation: 1,
        mode: NetworkSyncMode.full,
        context: NetworkSyncContext(
          server: server,
          generation: 1,
          mode: NetworkSyncMode.full,
          writeSongsCallback: (_) async {},
        ),
      );
      expect(result.outcome, NetworkSyncFinalizeOutcome.success);
      var a = await offline.getByTrack(1, 'a');
      var b = await offline.getByTrack(1, 'b');
      expect(a!.updateAvailable, isTrue);
      expect(a.sourceMissing, isFalse);
      expect(b!.updateAvailable, isFalse);

      // Next authoritative scan removes 'a' on the server but keeps 'b'.
      await startJob(2);
      await writer.writeObservations(
        server: server,
        generation: 2,
        observations: [
          NetworkSongObservation(entity: _song('b'), revision: 'etag-1'),
        ],
      );
      result = await writer.finalize(
        server: server,
        generation: 2,
        mode: NetworkSyncMode.full,
        context: NetworkSyncContext(
          server: server,
          generation: 2,
          mode: NetworkSyncMode.full,
          writeSongsCallback: (_) async {},
        ),
      );
      expect(result.outcome, NetworkSyncFinalizeOutcome.success);
      a = await offline.getByTrack(1, 'a');
      expect(a!.sourceMissing, isTrue);
      expect(a.updateAvailable, isFalse);
      final originalFile = File('${tempDir.path}/a.flac');
      expect(await originalFile.exists(), isTrue);
      final downloaded = await offline.downloadedSongs();
      expect(downloaded.map((s) => s.remoteId), containsAll(['a', 'b']));
      final row = await isar.songEntitys.where().remoteIdEqualTo('a').findFirst();
      expect(row, isNotNull);
      expect(row!.hiddenBySourceScope, isTrue);
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );
}
