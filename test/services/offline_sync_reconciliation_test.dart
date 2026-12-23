import 'dart:ffi';
import 'dart:io';

import 'package:flick/data/database.dart';
import 'package:flick/data/repositories/network_sync_repository.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/models/song.dart';
import 'package:flick/services/network_sync/context.dart';
import 'package:flick/services/network_sync/network_sync_models.dart';
import 'package:flick/services/network_sync/writer.dart';
import 'package:flick/services/offline_download_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

import 'isar_core_test_helper.dart';

SongEntity _song(
  String remoteId, {
  int fileSize = 100,
  String protocol = 'subsonic',
}) => SongEntity()
  ..filePath = '$protocol://1/$remoteId'
  ..title = remoteId
  ..artist = 'Artist'
  ..dateAdded = DateTime.now()
  ..sourceType = protocol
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

  Future<void> startJob(
    int generation, {
    NetworkSyncMode mode = NetworkSyncMode.full,
  }) async {
    final now = DateTime.now();
    final job = NetworkSyncJobEntity()
      ..serverId = 1
      ..status = 'queued'
      ..stage = 'connecting'
      ..mode = mode.name
      ..protocol = server.protocol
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
      mode: mode.name,
      configFingerprint: NetworkSyncRepository.configFingerprint(server),
    );
  }

  Future<OfflineDownloadEntity> saveDownload(
    String remoteId, {
    String revision = 'etag-1',
  }) async {
    final offline = OfflineDownloadRepository(isar: isar);
    final song = _song(remoteId, protocol: server.protocol);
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
        sourceType: server.protocol,
        remoteId: remoteId,
        remoteServerId: 1,
      ),
      serverId: 1,
      protocol: server.protocol,
    );
    final job = (await offline.getJobs()).single;
    await offline.completeJob(
      job: job,
      localPath: file.path,
      volumeId: 'internal',
      relativePath: '1/$remoteId.flac',
      sizeBytes: 3,
      extension: 'flac',
      downloadedRevision: revision,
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

  test(
    'WebDAV delta keeps a deleted saved track hidden until it is listed again',
    () async {
      server.protocol = 'webdav';
      await isar.writeTxn(() => isar.networkServerEntitys.put(server));
      final songs = SongRepository(isar: isar);
      final offline = OfflineDownloadRepository(isar: isar);
      final remoteId = Uri.encodeComponent('/library/album/track.flac');
      final observation = NetworkSongObservation(
        entity: _song(remoteId, protocol: server.protocol),
        revision: 'etag-1',
      );
      final saved = await saveDownload(remoteId);

      Future<void> sync(
        int generation, {
        NetworkSyncMode mode = NetworkSyncMode.full,
        bool delete = false,
      }) async {
        await startJob(generation, mode: mode);
        final scope = await repo.getScopeEntity(server.id);
        final context = NetworkSyncContext(
          server: server,
          generation: generation,
          mode: mode,
          scopeTracking: true,
          scopeRevision: scope?.revision ?? 0,
          hasCompletedCheckpoint: mode == NetworkSyncMode.incremental,
          writeSongsCallback: (_) async {},
        )..setCursor('token-$generation');
        if (!delete) {
          await writer.writeObservations(
            server: server,
            generation: generation,
            observations: [observation],
          );
        }
        if (mode == NetworkSyncMode.incremental) {
          context.markDelta(
            deletedPrefixes: delete ? ['/library/album/'] : [],
          );
        }
        final result = await writer.finalize(
          server: server,
          generation: generation,
          mode: mode,
          context: context,
        );
        expect(result.outcome, NetworkSyncFinalizeOutcome.success);
      }

      await sync(1);
      expect((await songs.getAllSongs()).single.remoteId, remoteId);
      await sync(2, mode: NetworkSyncMode.incremental, delete: true);
      expect(await songs.getAllSongs(), isEmpty);
      expect((await offline.getByTrack(server.id, remoteId))!.sourceMissing, isTrue);
      expect(await File(saved.localPath).exists(), isTrue);
      expect((await offline.downloadedSongs()).single.remoteId, remoteId);

      await sync(3, mode: NetworkSyncMode.incremental);
      expect((await songs.getAllSongs()).single.remoteId, remoteId);
      expect((await offline.getByTrack(server.id, remoteId))!.sourceMissing, isFalse);
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );

  test(
    'a legacy SMB download adopts one timestamp and detects later same-size changes',
    () async {
      server.protocol = 'smb';
      await isar.writeTxn(() => isar.networkServerEntitys.put(server));
      final offline = OfflineDownloadRepository(isar: isar);

      Future<void> sync(int generation, String revision) async {
        await startJob(generation);
        await writer.writeObservations(
          server: server,
          generation: generation,
          observations: [
            NetworkSongObservation(
              entity: _song('a', protocol: server.protocol),
              revision: revision,
            ),
          ],
        );
        final result = await writer.finalize(
          server: server,
          generation: generation,
          mode: NetworkSyncMode.full,
          context: NetworkSyncContext(
            server: server,
            generation: generation,
            mode: NetworkSyncMode.full,
            writeSongsCallback: (_) async {},
          ),
        );
        expect(result.outcome, NetworkSyncFinalizeOutcome.success);
      }

      await sync(1, 'size:100');
      await saveDownload('a', revision: 'size:100');
      await sync(2, 'size:100:mtime:1000');
      final first = (await offline.getByTrack(server.id, 'a'))!;
      expect(first.downloadedRevision, 'size:100:mtime:1000');
      expect(first.updateAvailable, isFalse);

      await sync(3, 'size:100:mtime:2000');
      final later = (await offline.getByTrack(server.id, 'a'))!;
      expect(later.downloadedRevision, 'size:100:mtime:1000');
      expect(later.remoteRevision, 'size:100:mtime:2000');
      expect(later.updateAvailable, isTrue);
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );
}
