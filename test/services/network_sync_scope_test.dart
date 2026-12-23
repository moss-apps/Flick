import 'dart:ffi';
import 'dart:io';

import 'package:flick/data/database.dart';
import 'package:flick/data/repositories/network_sync_repository.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/services/library_scanner_service.dart' show ScanProgress;
import 'package:flick/services/network_sync/context.dart';
import 'package:flick/services/network_sync/network_sync_models.dart';
import 'package:flick/services/network_sync/runner.dart';
import 'package:flick/services/network_sync/writer.dart';
import 'package:flick/services/sources/network_source_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

import 'isar_core_test_helper.dart';

NetworkServerEntity _server() => NetworkServerEntity()
  ..id = 1
  ..label = 'Test'
  ..protocol = 'webdav'
  ..baseUrl = 'https://dav.example.com/music'
  ..username = 'alice';

SongEntity _song(String remoteId) => SongEntity()
  ..filePath = 'webdav://1/$remoteId'
  ..title = remoteId
  ..artist = 'Artist'
  ..dateAdded = DateTime.now()
  ..sourceType = 'webdav'
  ..remoteId = remoteId
  ..remoteServerId = 1
  ..metadataComplete = true;

NetworkSongObservation _observation(String id, String rootId) =>
    NetworkSongObservation(
      entity: _song(id),
      revision: 'rev-$id',
      rootId: rootId,
    );

class _Source extends Fake implements NetworkSourceService {
  _Source(this.walk);
  final Future<void> Function(NetworkSyncContext) walk;

  @override
  Stream<ScanProgress> syncLibrary(
    NetworkServerEntity server, {
    NetworkSyncContext? context,
  }) async* {
    await walk(context!);
  }
}

void main() {
  final corePath = findIsarCoreLibrary();
  late Directory tempDir;
  late Isar isar;

  setUpAll(() async {
    if (corePath == null) return;
    Isar.initializeIsarCore(libraries: {Abi.current(): corePath});
    tempDir = await Directory.systemTemp.createTemp('flick_network_scope_');
    isar = await Isar.open(
      [
        SongEntitySchema,
        NetworkServerEntitySchema,
        NetworkSyncJobEntitySchema,
        NetworkSyncCheckpointEntitySchema,
        NetworkSyncEntryEntitySchema,
        NetworkSyncScopeEntitySchema,
        NetworkPlaylistEntitySchema,
      ],
      directory: tempDir.path,
      name: 'network_sync_scope_test',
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

  Future<NetworkSyncJobEntity> queueJob(
    NetworkSyncRepository repo,
    NetworkServerEntity server,
    int generation, {
    NetworkSyncMode mode = NetworkSyncMode.full,
  }) async {
    final now = DateTime.now();
    final job = NetworkSyncJobEntity()
      ..serverId = server.id
      ..status = 'queued'
      ..stage = 'connecting'
      ..mode = mode.name
      ..protocol = server.protocol
      ..generation = generation
      ..queuedAt = now
      ..configFingerprint = NetworkSyncRepository.configFingerprint(server);
    await repo.deleteJob(server.id);
    await repo.putJob(job);
    return job;
  }

  Future<void> startJob(
    NetworkSyncRepository repo,
    NetworkServerEntity server,
    int generation,
  ) async {
    await queueJob(repo, server, generation);
    await repo.startJob(
      server.id,
      generation,
      mode: 'full',
      configFingerprint: NetworkSyncRepository.configFingerprint(server),
    );
  }

  Future<void> runSync(
    NetworkServerEntity server,
    NetworkSyncRepository repo,
    int generation,
    NetworkSyncMode mode,
    Future<void> Function(NetworkSyncContext) walk,
  ) async {
    final job = await queueJob(repo, server, generation, mode: mode);
    final result = await NetworkSyncRunner(
      repository: repo,
      writer: NetworkSyncWriter(isar: isar, repository: repo),
      serviceResolver: (_) => _Source(walk),
    ).run(server: server, queuedJob: job, onUpdate: (_) {});
    expect(result.status, NetworkSyncStatus.success, reason: result.failureCode);
  }

  test(
    'playlist-only sync leaves a pending selection and library intact',
    () async {
      final server = _server()..protocol = 'jellyfin';
      await isar.writeTxn(() => isar.networkServerEntitys.put(server));
      final repo = NetworkSyncRepository(isar: isar);
      final songs = SongRepository(isar: isar);
      await runSync(server, repo, 1, NetworkSyncMode.full, (context) {
        return context.writeSongs([
          _observation('a', 'rootA'),
          _observation('b', 'rootB'),
        ]);
      });
      final pending = await repo.setPendingScope(
        server.id,
        isEntire: false,
        rootIds: ['rootA'],
      );

      await runSync(server, repo, 2, NetworkSyncMode.playlistsOnly, (context) async {
        expect(context.selectedRootIds, isNull);
        await context.writeSongs([
          NetworkSongObservation(entity: _song('c'), playlistReference: true),
        ]);
        await context.flushSongs();
        context.markPlaylistsAuthoritative();
      });

      final scope = (await repo.getScopeEntity(server.id))!;
      expect(scope.hasPendingScope, isTrue);
      expect(scope.activeIsEntire, isTrue);
      expect(scope.revision, pending.revision);
      expect(scope.pendingRootIds, ['rootA']);
      expect((await songs.getAllSongs()).map((s) => s.remoteId), ['a', 'b']);
      expect((await songs.getNetworkSongByRemoteId(server.id, 'c')), isNotNull);
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );

  test(
    'a playlist retains a moved track without confirming its old selected root',
    () async {
      final server = _server()..protocol = 'jellyfin';
      await isar.writeTxn(() => isar.networkServerEntitys.put(server));
      final repo = NetworkSyncRepository(isar: isar);
      final songs = SongRepository(isar: isar);
      await runSync(server, repo, 1, NetworkSyncMode.full, (context) {
        return context.writeSongs([
          _observation('stays', 'rootA'),
          _observation('moves', 'rootA'),
        ]);
      });
      final moved = (await songs.getNetworkSongByRemoteId(server.id, 'moves'))!;
      final movedId = moved.id.toString();
      await repo.setPendingScope(server.id, isEntire: false, rootIds: ['rootA']);

      await runSync(server, repo, 2, NetworkSyncMode.full, (context) async {
        await context.writeSongs([
          _observation('stays', 'rootA'),
          NetworkSongObservation(
            entity: _song('moves'),
            playlistReference: true,
          ),
        ]);
        context.stagePlaylist(
          StagedNetworkPlaylist(
            serverId: server.id,
            remoteId: 'playlist',
            name: 'Playlist',
            protocol: server.protocol,
            songIds: [movedId],
          ),
        );
        context.markPlaylistsAuthoritative();
      });

      expect((await songs.getAllSongs()).map((s) => s.remoteId), ['stays']);
      expect((await songs.getSongsByIds([movedId])).keys, [movedId]);
      expect(await isar.networkSyncEntryEntitys.getByServerIdRemoteId(1, 'moves'), isNull);
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );

  test(
    'scoped sync hides excluded tracks, keeps edits and restores on re-selection',
    () async {
      if (corePath == null) return;
      final server = _server();
      await isar.writeTxn(() => isar.networkServerEntitys.put(server));
      final repo = NetworkSyncRepository(isar: isar);
      final writer = NetworkSyncWriter(isar: isar, repository: repo);
      final songs = SongRepository(isar: isar);

      // Initial full sync records both roots.
      await startJob(repo, server, 1);
      await writer.writeObservations(
        server: server,
        generation: 1,
        observations: [
          _observation('a', 'rootA'),
          _observation('b', 'rootB'),
        ],
      );
      final full = NetworkSyncContext(
        server: server,
        generation: 1,
        mode: NetworkSyncMode.full,
        scopeTracking: true,
        scopeIsEntire: true,
        scopeRevision: 0,
        writeSongsCallback: (_) async {},
      );
      expect(
        (await writer.finalize(
          server: server,
          generation: 1,
          mode: NetworkSyncMode.full,
          context: full,
        )).outcome,
        NetworkSyncFinalizeOutcome.success,
      );
      expect((await songs.getAllSongs()).length, 2);

      // Hide and retain rootB by syncing only rootA.
      final pending = await repo.setPendingScope(
        server.id,
        isEntire: false,
        rootIds: ['rootA'],
      );
      expect(pending.hasPendingScope, isTrue);
      await startJob(repo, server, 2);
      await writer.writeObservations(
        server: server,
        generation: 2,
        observations: [_observation('a', 'rootA')],
      );
      final scoped = NetworkSyncContext(
        server: server,
        generation: 2,
        mode: NetworkSyncMode.full,
        scopeTracking: true,
        scopeIsEntire: false,
        scopeRootIds: const ['rootA'],
        scopeRevision: pending.revision,
        writeSongsCallback: (_) async {},
      );
      expect(
        (await writer.finalize(
          server: server,
          generation: 2,
          mode: NetworkSyncMode.full,
          context: scoped,
        )).outcome,
        NetworkSyncFinalizeOutcome.success,
      );
      final visible = await songs.getAllSongs();
      expect(visible.map((s) => s.title), ['a']);
      expect((await songs.getAllSongs(includeHidden: true)).length, 2);
      final hiddenRow =
          await isar.songEntitys.where().remoteIdEqualTo('b').findFirst();
      expect(hiddenRow, isNotNull);
      expect(hiddenRow!.hiddenBySourceScope, isTrue);
      // Local edit survives while hidden.
      hiddenRow
        ..hasLocalEdits = true
        ..title = 'Edited B';
      await isar.writeTxn(() => isar.songEntitys.put(hiddenRow));
      final storedScope = await repo.getScopeEntity(server.id);
      expect(storedScope!.activeIsEntire, isFalse);
      expect(storedScope.activeRootIds, ['rootA']);
      expect(storedScope.hasPendingScope, isFalse);

      // Re-select both roots and confirm hidden track becomes visible again.
      final reselect = await repo.setPendingScope(
        server.id,
        isEntire: false,
        rootIds: ['rootA', 'rootB'],
      );
      await startJob(repo, server, 3);
      await writer.writeObservations(
        server: server,
        generation: 3,
        observations: [
          _observation('a', 'rootA'),
          _observation('b', 'rootB'),
        ],
      );
      final restored = NetworkSyncContext(
        server: server,
        generation: 3,
        mode: NetworkSyncMode.full,
        scopeTracking: true,
        scopeIsEntire: false,
        scopeRootIds: const ['rootA', 'rootB'],
        scopeRevision: reselect.revision,
        writeSongsCallback: (_) async {},
      );
      expect(
        (await writer.finalize(
          server: server,
          generation: 3,
          mode: NetworkSyncMode.full,
          context: restored,
        )).outcome,
        NetworkSyncFinalizeOutcome.success,
      );
      final visibleAgain = await songs.getAllSongs();
      expect(visibleAgain.map((s) => s.title).toSet(), {'a', 'Edited B'});
      final restoredB =
          await isar.songEntitys.where().remoteIdEqualTo('b').findFirst();
      expect(restoredB!.hiddenBySourceScope, isFalse);
      expect(restoredB.hasLocalEdits, isTrue);
      expect(restoredB.title, 'Edited B');
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );

  test(
    'cancelled or failed scope change never publishes visibility or active scope',
    () async {
      if (corePath == null) return;
      final server = _server();
      await isar.writeTxn(() => isar.networkServerEntitys.put(server));
      final repo = NetworkSyncRepository(isar: isar);
      final writer = NetworkSyncWriter(isar: isar, repository: repo);
      await startJob(repo, server, 1);
      await writer.writeObservations(
        server: server,
        generation: 1,
        observations: [
          _observation('a', 'rootA'),
          _observation('b', 'rootB'),
        ],
      );
      final full = NetworkSyncContext(
        server: server,
        generation: 1,
        mode: NetworkSyncMode.full,
        scopeTracking: true,
        scopeIsEntire: true,
        scopeRevision: 0,
        writeSongsCallback: (_) async {},
      );
      await writer.finalize(
        server: server,
        generation: 1,
        mode: NetworkSyncMode.full,
        context: full,
      );

      final pending = await repo.setPendingScope(
        server.id,
        isEntire: false,
        rootIds: ['rootA'],
      );
      await startJob(repo, server, 2);
      await repo.requestCancel(server.id);
      final cancelled = NetworkSyncContext(
        server: server,
        generation: 2,
        mode: NetworkSyncMode.full,
        scopeTracking: true,
        scopeIsEntire: false,
        scopeRootIds: const ['rootA'],
        scopeRevision: pending.revision,
        writeSongsCallback: (_) async {},
      );
      expect(
        (await writer.finalize(
          server: server,
          generation: 2,
          mode: NetworkSyncMode.full,
          context: cancelled,
        )).outcome,
        NetworkSyncFinalizeOutcome.cancelled,
      );
      final rows = await isar.songEntitys.where().findAll();
      expect(rows.every((r) => !r.hiddenBySourceScope), isTrue);
      final stored = await repo.getScopeEntity(server.id);
      expect(stored!.activeIsEntire, isTrue);
      expect(stored.hasPendingScope, isTrue);
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );
}
