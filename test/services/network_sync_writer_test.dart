import 'dart:io';

import 'package:isar_community/isar.dart';
import 'package:flick/data/database.dart';
import 'package:flick/data/repositories/network_sync_repository.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/services/network_sync/context.dart';
import 'package:flick/services/network_sync/network_sync_models.dart';
import 'package:flick/services/network_sync/writer.dart';
import 'dart:ffi';

import 'package:flutter_test/flutter_test.dart';

import 'isar_core_test_helper.dart';

NetworkServerEntity _server({String baseUrl = 'https://dav.example.com/music'}) {
  return NetworkServerEntity()
    ..id = 1
    ..label = 'Test'
    ..protocol = 'webdav'
    ..baseUrl = baseUrl
    ..username = 'alice';
}

SongEntity _song(
  String remoteId, {
  String? title,
  int? fileSize,
  int? durationMs,
}) {
  return SongEntity()
    ..filePath = 'webdav://1/$remoteId'
    ..title = title ?? remoteId
    ..artist = 'Artist'
    ..dateAdded = DateTime.now()
    ..sourceType = 'webdav'
    ..remoteId = remoteId
    ..remoteServerId = 1
    ..fileSize = fileSize ?? 100
    ..durationMs = durationMs
    ..metadataComplete = true;
}

void main() {
  final corePath = findIsarCoreLibrary();
  late Directory tempDir;
  late Isar isar;

  setUpAll(() async {
    if (corePath == null) return;
    Isar.initializeIsarCore(libraries: {Abi.current(): corePath});
    tempDir = await Directory.systemTemp.createTemp('flick_network_sync_');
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
      ],
      directory: tempDir.path,
      name: 'network_sync_writer_test',
    );
  });

  setUp(() async {
    if (corePath == null) return;
    await isar.writeTxn(() => isar.clear());
  });

  tearDownAll(() async {
    if (corePath == null) return;
    await isar.close();
    await tempDir.delete(recursive: true);
  });

  Future<void> startJob(
    NetworkSyncRepository repo,
    NetworkServerEntity server, {
    int generation = 1,
    String mode = 'full',
  }) async {
    final now = DateTime.now();
    final job = NetworkSyncJobEntity()
      ..serverId = server.id
      ..status = 'queued'
      ..stage = 'connecting'
      ..mode = mode
      ..protocol = server.protocol
      ..generation = generation
      ..queuedAt = now
      ..configFingerprint = NetworkSyncRepository.configFingerprint(server);
    await isar.writeTxn(() async {
      final existing = await isar.networkSyncJobEntitys.getByServerId(server.id);
      if (existing != null) await isar.networkSyncJobEntitys.delete(existing.id);
      await isar.networkSyncJobEntitys.put(job);
    });
    await repo.startJob(
      server.id,
      generation,
      mode: mode,
      configFingerprint: NetworkSyncRepository.configFingerprint(server),
    );
  }

  test(
    'repeated sync preserves id, local edits and learned audio; replacement invalidates',
    () async {
      if (corePath == null) return;
      final server = _server();
      await isar.writeTxn(() => isar.networkServerEntitys.put(server));
      final repo = NetworkSyncRepository(isar: isar);
      final writer = NetworkSyncWriter(isar: isar, repository: repo);
      await startJob(repo, server);

      final existing = _song('a', title: 'Old', durationMs: 1234)
        ..sampleRate = 44100
        ..bitDepth = 16
        ..hasLocalEdits = true
        ..title = 'My Title';
      await isar.writeTxn(() => isar.songEntitys.put(existing));
      final originalId = existing.id;
      final originalAdded = existing.dateAdded;

      await writer.writeObservations(
        server: server,
        generation: 1,
        observations: [
          NetworkSongObservation(
            entity: _song('a', title: 'Server Title', durationMs: null),
            revision: 'etag-1',
          ),
        ],
      );

      var row = await isar.songEntitys.where().remoteIdEqualTo('a').findFirst();
      expect(row, isNotNull);
      expect(row!.id, originalId);
      expect(row.dateAdded, originalAdded);
      expect(row.title, 'My Title');
      expect(row.durationMs, 1234);
      expect(row.sampleRate, 44100);
      expect(row.bitDepth, 16);

      await writer.writeObservations(
        server: server,
        generation: 1,
        observations: [
          NetworkSongObservation(
            entity: _song('a', title: 'Changed Size', fileSize: 200),
            revision: 'etag-2',
          ),
        ],
      );
      row = await isar.songEntitys.where().remoteIdEqualTo('a').findFirst();
      expect(row!.id, originalId);
      expect(row.title, 'My Title');
      expect(row.durationMs, isNull);
      expect(row.sampleRate, isNull);
      expect(row.bitDepth, isNull);
      expect(row.fileSize, 200);
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );

  test(
    'metadata enrichment rejects a replacement with the same size and opt-out',
    () async {
      final server = _server();
      await isar.writeTxn(() => isar.networkServerEntitys.put(server));
      final repo = NetworkSyncRepository(isar: isar);
      final songs = SongRepository(isar: isar);
      final writer = NetworkSyncWriter(isar: isar, repository: repo);
      for (var generation = 1; generation <= 2; generation++) {
        await startJob(repo, server, generation: generation);
        await writer.writeObservations(
          server: server,
          generation: generation,
          observations: [
            NetworkSongObservation(entity: _song('a'), revision: 'etag-$generation'),
          ],
        );
      }

      Future<bool> apply(int generation, {bool Function()? isCancelled}) =>
          songs.applyRemoteMetadataEnrichment(
            serverId: server.id,
            remoteId: 'a',
            expectedFileSize: 100,
            expectedGeneration: generation,
            contentRevision: 'etag-$generation',
            isCancelled: isCancelled,
            title: 'Embedded title',
          );

      expect(await apply(1), isFalse);
      var checks = 0;
      expect(await apply(2, isCancelled: () => ++checks > 1), isFalse);
      expect((await songs.getNetworkSongByRemoteId(server.id, 'a'))!.title, 'a');

      expect(await apply(2), isTrue);
      final enriched = await songs.getNetworkSongByRemoteId(server.id, 'a');
      expect(enriched!.title, 'Embedded title');
      expect(enriched.remoteMetadataRevision, 'etag-2');
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );

  test(
    'finalize atomically deletes stale tracks and publishes staged playlists',
    () async {
      if (corePath == null) return;
      final server = _server();
      final oldPlaylist = NetworkPlaylistEntity()
        ..serverId = 1
        ..remoteId = 'old-pl'
        ..playlistId = 'subsonic:1:old-pl'
        ..name = 'Old'
        ..songIds = const ['999']
        ..sourcePath = 'subsonic://1/old-pl'
        ..createdAt = DateTime.now();
      await isar.writeTxn(() async {
        await isar.networkServerEntitys.put(server);
        await isar.networkPlaylistEntitys.put(oldPlaylist);
        await isar.songEntitys.putAll([_song('keep'), _song('stale')]);
      });
      final repo = NetworkSyncRepository(isar: isar);
      final writer = NetworkSyncWriter(isar: isar, repository: repo);
      await startJob(repo, server);

      await writer.writeObservations(
        server: server,
        generation: 1,
        observations: [
          NetworkSongObservation(entity: _song('keep'), revision: 'e1'),
        ],
      );
      final ctx = NetworkSyncContext(
        server: server,
        generation: 1,
        mode: NetworkSyncMode.full,
        writeSongsCallback: (_) async {},
      )
        ..stagePlaylist(
          const StagedNetworkPlaylist(
            serverId: 1,
            remoteId: 'new-pl',
            name: 'New',
            songIds: ['1'],
          ),
        )
        ..markPlaylistsAuthoritative();

      final result = await writer.finalize(
        server: server,
        generation: 1,
        mode: NetworkSyncMode.full,
        context: ctx,
      );
      expect(result.outcome, NetworkSyncFinalizeOutcome.success);
      expect(
        await isar.songEntitys.where().remoteIdEqualTo('keep').count(),
        1,
      );
      expect(
        await isar.songEntitys.where().remoteIdEqualTo('stale').count(),
        0,
      );
      final playlists = await isar.networkPlaylistEntitys.where().findAll();
      expect(playlists.map((p) => p.remoteId), ['new-pl']);
      final storedServer = await isar.networkServerEntitys.get(1);
      expect(storedServer!.lastSyncedAt, isNotNull);
      final checkpoint =
          await isar.networkSyncCheckpointEntitys.getByServerId(1);
      expect(checkpoint!.complete, isTrue);
      expect(checkpoint.lastFailureCode, isNull);
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );

  test(
    'zero guard preserves library on first empty scan and allows second',
    () async {
      if (corePath == null) return;
      final server = _server();
      await isar.writeTxn(() async {
        await isar.networkServerEntitys.put(server);
        await isar.songEntitys.put(_song('keep'));
      });
      final repo = NetworkSyncRepository(isar: isar);
      final writer = NetworkSyncWriter(isar: isar, repository: repo);

      await startJob(repo, server, generation: 1);
      final first = await writer.finalize(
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
      expect(first.outcome, NetworkSyncFinalizeOutcome.emptyLibraryRefused);
      expect(await isar.songEntitys.where().remoteIdEqualTo('keep').count(), 1);
      var stored = await isar.networkServerEntitys.get(1);
      expect(stored!.lastSyncedAt, isNull);
      var checkpoint =
          await isar.networkSyncCheckpointEntitys.getByServerId(1);
      expect(checkpoint!.zeroGuardPending, isTrue);

      await startJob(repo, server, generation: 2);
      final second = await writer.finalize(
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
      expect(second.outcome, NetworkSyncFinalizeOutcome.success);
      expect(await isar.songEntitys.where().remoteIdEqualTo('keep').count(), 0);
      stored = await isar.networkServerEntitys.get(1);
      expect(stored!.lastSyncedAt, isNotNull);
      checkpoint = await isar.networkSyncCheckpointEntitys.getByServerId(1);
      expect(checkpoint!.zeroGuardPending, isFalse);
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );

  test(
    'finalize refuses cancelled and configuration-changed jobs without deleting',
    () async {
      if (corePath == null) return;
      final server = _server();
      await isar.writeTxn(() async {
        await isar.networkServerEntitys.put(server);
        await isar.songEntitys.put(_song('keep'));
      });
      final repo = NetworkSyncRepository(isar: isar);
      final writer = NetworkSyncWriter(isar: isar, repository: repo);

      await startJob(repo, server, generation: 1);
      expect(await repo.requestCancel(server.id), isTrue);
      final cancelled = await writer.finalize(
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
      expect(cancelled.outcome, NetworkSyncFinalizeOutcome.cancelled);
      expect(await isar.songEntitys.where().remoteIdEqualTo('keep').count(), 1);

      await startJob(repo, server, generation: 2);
      final changed = _server(baseUrl: 'https://other.example.com/music');
      await isar.writeTxn(() => isar.networkServerEntitys.put(changed));
      final configResult = await writer.finalize(
        server: changed,
        generation: 2,
        mode: NetworkSyncMode.full,
        context: NetworkSyncContext(
          server: changed,
          generation: 2,
          mode: NetworkSyncMode.full,
          writeSongsCallback: (_) async {},
        ),
      );
      expect(
        configResult.outcome,
        NetworkSyncFinalizeOutcome.configurationChanged,
      );
      expect(await isar.songEntitys.where().remoteIdEqualTo('keep').count(), 1);
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );

  test(
    'recoverInterruptedJobs marks active jobs manually resumable',
    () async {
      if (corePath == null) return;
      final server = _server();
      await isar.writeTxn(() => isar.networkServerEntitys.put(server));
      final repo = NetworkSyncRepository(isar: isar);
      await startJob(repo, server, generation: 1);
      await repo.recoverInterruptedJobs();
      final job = await repo.getJobEntity(1);
      expect(job!.status, NetworkSyncStatus.failed.name);
      expect(job.failureCode, 'interrupted');
      expect(job.stage, 'connecting');
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );
}

// Keep analyzer aware that NetworkSyncExtensions are in scope.
// ignore: unused_element
