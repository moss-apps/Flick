import 'dart:async';
import 'dart:ffi';
import 'dart:io';

import 'package:flick/data/database.dart';
import 'package:flick/data/repositories/network_sync_repository.dart';
import 'package:flick/services/library_scanner_service.dart' show ScanProgress;
import 'package:flick/services/network_sync/context.dart';
import 'package:flick/services/network_sync/failure.dart';
import 'package:flick/services/network_sync/network_sync_models.dart';
import 'package:flick/services/network_sync/retry_policy.dart';
import 'package:flick/services/network_sync/runner.dart';
import 'package:flick/services/network_sync/writer.dart';
import 'package:flick/services/offline_download_repository.dart';
import 'package:flick/services/sources/network_source_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

import 'isar_core_test_helper.dart';

String _remoteId(int index) => 'track-${index.toString().padLeft(5, '0')}';

NetworkSongObservation _observation(int index, {bool changed = false}) {
  final remoteId = _remoteId(index);
  final entity = SongEntity()
    ..filePath = 'jellyfin://1/$remoteId'
    ..title = changed ? 'Updated Track $index' : 'Track $index'
    ..artist = 'Artist ${index % 500}'
    ..album = 'Album ${index ~/ 100}'
    ..albumArtist = 'Album Artist ${index ~/ 100}'
    ..trackNumber = (index % 100) + 1
    ..durationMs = 180000 + (index % 60) * 1000
    ..fileSize = 1000 + (index % 997)
    ..dateAdded = DateTime(2024, 1, 1)
    ..sourceType = 'jellyfin'
    ..remoteId = remoteId
    ..remoteServerId = 1
    ..metadataComplete = true;
  return NetworkSongObservation(
    entity: entity,
    revision: 'rev-${index.isEven ? 'a' : 'b'}',
  );
}

/// Deterministic generated library fixture. Full walks page through
/// [activeIndices]; incremental walks only send changed/added observations and
/// explicit deletions.
class _FixtureSource extends Fake implements NetworkSourceService {
  _FixtureSource({this.total = 50000});

  final int total;
  final int pageSize = 250;
  final bool stagePlaylist = true;

  final Set<int> deleted = {};
  final Set<int> changed = {};
  final List<int> added = [];

  int? faultOnceAtPage;
  int? loseConnectionAfterPage;
  bool pauseBeforeFinish = false;
  Completer<void>? reachedEnd;
  Completer<void>? endGate;

  bool _faulted = false;
  int fullPages = 0;
  int syncCalls = 0;
  int maxPageSizeObserved = 0;
  bool failAfterWriteAtEnd = false;

  List<int> get activeIndices => [
    for (var i = 0; i < total; i++)
      if (!deleted.contains(i)) i,
    ...added,
  ];

  void _stageFixturePlaylist(NetworkSyncContext context) {
    if (!stagePlaylist) return;
    context
      ..stagePlaylist(
        StagedNetworkPlaylist(
          serverId: context.serverId,
          remoteId: 'playlist-fixture',
          name: 'Fixture Playlist',
          protocol: 'jellyfin',
          songIds: const ['placeholder-a', 'placeholder-b', 'placeholder-a'],
          remoteEntryIds: const ['entry-1', 'entry-2', 'entry-3'],
        ),
      )
      ..markPlaylistsAuthoritative();
  }

  @override
  Stream<ScanProgress> syncLibrary(
    NetworkServerEntity server, {
    NetworkSyncContext? context,
  }) async* {
    syncCalls++;
    final ctx = context!;
    if (ctx.mode == NetworkSyncMode.incremental && ctx.hasCompletedCheckpoint) {
      if (deleted.isEmpty && changed.isEmpty && added.isEmpty) {
        ctx.markUnchanged();
        _stageFixturePlaylist(ctx);
        yield ScanProgress(
          songsFound: 0,
          totalFiles: 0,
          filesProcessed: 0,
          isComplete: true,
        );
        return;
      }
      ctx.markDelta(deletedRemoteIds: deleted.map(_remoteId).toList());
      final observations = [
        for (final index in changed)
          if (!deleted.contains(index)) _observation(index, changed: true),
        for (final index in added) _observation(index),
      ];
      if (observations.length > pageSize) {
        maxPageSizeObserved = pageSize;
      }
      await ctx.writeSongs(observations);
      _stageFixturePlaylist(ctx);
      ctx
        ..setCursor('cursor-delta')
        ..setRevision('revision-delta');
      yield ScanProgress(
        songsFound: observations.length,
        totalFiles: observations.length,
        filesProcessed: observations.length,
        isComplete: true,
      );
      return;
    }

    final indices = activeIndices;
    for (var start = 0; start < indices.length; start += pageSize) {
      final pageIndex = start ~/ pageSize;
      await ctx.runWithRetry(() async {
        if (faultOnceAtPage == pageIndex && !_faulted) {
          _faulted = true;
          throw TimeoutException('fixture transient fault');
        }
        if (loseConnectionAfterPage == pageIndex) {
          throw const SocketException('fixture connection loss');
        }
      });
      if (pageIndex % 100 == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      final end = (start + pageSize).clamp(0, indices.length);
      final page = [for (var i = start; i < end; i++) indices[i]];
      fullPages++;
      maxPageSizeObserved = pageSize > maxPageSizeObserved
          ? pageSize
          : maxPageSizeObserved;
      await ctx.writeSongs([
        for (final index in page)
          _observation(index, changed: changed.contains(index)),
      ]);
      yield ScanProgress(
        songsFound: end,
        totalFiles: indices.length,
        filesProcessed: end,
        currentFile: _remoteId(page.last),
      );
    }
    _stageFixturePlaylist(ctx);
    ctx
      ..setCursor('cursor-full-$fullPages')
      ..setRevision('revision-full');
    if (pauseBeforeFinish || failAfterWriteAtEnd) {
      reachedEnd?.complete();
      await (endGate ??= Completer<void>()).future;
    }
    if (failAfterWriteAtEnd) {
      throw const SocketException('fixture mid-scan loss after walk');
    }
  }
}

void main() {
  final corePath = findIsarCoreLibrary();
  late Directory tempDir;
  late Isar isar;
  late NetworkServerEntity server;
  late NetworkSyncRepository repo;

  setUpAll(() async {
    if (corePath == null) return;
    Isar.initializeIsarCore(libraries: {Abi.current(): corePath});
    tempDir = await Directory.systemTemp.createTemp(
      'flick_network_sync_fixture_',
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
        NetworkSyncScopeEntitySchema,
        NetworkPlaylistEntitySchema,
        OfflineDownloadEntitySchema,
        OfflineDownloadJobEntitySchema,
        OfflineDownloadMembershipEntitySchema,
      ],
      directory: tempDir.path,
      name: 'network_sync_fixture_stress_test',
    );
  });

  setUp(() async {
    if (corePath == null) return;
    await isar.writeTxn(() => isar.clear());
    server = NetworkServerEntity()
      ..id = 1
      ..label = 'Fixture Server'
      ..protocol = 'jellyfin'
      ..baseUrl = 'https://music.example.com'
      ..lastSyncedAt = DateTime(2026, 1, 1);
    await isar.writeTxn(() => isar.networkServerEntitys.put(server));
    repo = NetworkSyncRepository(isar: isar);
  });

  tearDownAll(() async {
    if (corePath == null) return;
    await isar.close();
    await tempDir.delete(recursive: true);
  });

  Future<NetworkSyncJobSnapshot> runFixtureJob(
    _FixtureSource source, {
    required int generation,
    required String mode,
    NetworkSyncTrigger trigger = NetworkSyncTrigger.manual,
  }) async {
    final now = DateTime.now();
    final job = NetworkSyncJobEntity()
      ..serverId = server.id
      ..status = 'queued'
      ..stage = 'connecting'
      ..mode = mode
      ..requestedMode = mode
      ..trigger = trigger.name
      ..protocol = server.protocol
      ..generation = generation
      ..queuedAt = now
      ..updatedAt = now
      ..songsFound = 0
      ..songsProcessed = 0
      ..totalItems = 0
      ..itemsProcessed = 0
      ..songsAdded = 0
      ..songsUpdated = 0
      ..songsRemoved = 0
      ..retryCount = 0
      ..configFingerprint = NetworkSyncRepository.configFingerprint(server);
    await isar.writeTxn(() async {
      final existing = await isar.networkSyncJobEntitys.getByServerId(
        server.id,
      );
      if (existing != null) {
        await isar.networkSyncJobEntitys.delete(existing.id);
      }
      await isar.networkSyncJobEntitys.put(job);
    });
    final writer = NetworkSyncWriter(isar: isar, repository: repo);
    final runner = NetworkSyncRunner(
      repository: repo,
      writer: writer,
      retryPolicy: NetworkSyncRetryPolicy(
        baseDelay: Duration.zero,
        maxDelay: Duration.zero,
      ),
      serviceResolver: (_) => source,
    );
    return runner.run(server: server, queuedJob: job, onUpdate: (_) {});
  }

  Future<SongEntity?> songByRemote(int index) {
    return isar.songEntitys
        .filter()
        .remoteServerIdEqualTo(server.id)
        .and()
        .remoteIdEqualTo(_remoteId(index))
        .findFirst();
  }

  test(
    '50,000-track fixture handles initial retry, repeat, delta changes, local edits and downloads',
    () async {
      if (corePath == null) return;
      final source = _FixtureSource()
        ..faultOnceAtPage = 4
        ..changed.addAll([for (var i = 200; i < 220; i++) i]);
      // Start without changes so the first full walk is deterministic.
      source.changed.clear();
      source.faultOnceAtPage = 4;

      final first = await runFixtureJob(source, generation: 1, mode: 'full');
      expect(first.status, NetworkSyncStatus.success);
      expect(first.failureCode, isNull);
      expect(first.effectiveMode, NetworkSyncMode.full);
      expect(
        first.reconciliation,
        NetworkSyncReconciliation.authoritativeInventory,
      );
      expect(first.retryCount, 1);
      expect(first.songsAdded, 50000);
      expect(first.songsProcessed, 50000);
      expect(await isar.songEntitys.count(), 50000);
      expect(source.fullPages, 200);
      expect(source.maxPageSizeObserved, 250);

      final initialId0 = (await songByRemote(0))!.id;
      final initialId42 = (await songByRemote(42))!.id;
      final initialId100 = (await songByRemote(100))!.id;
      final initialId49999 = (await songByRemote(49999))!.id;
      final checkpoint = (await repo.getCheckpointEntity(server.id))!;
      expect(checkpoint.complete, isTrue);
      expect(checkpoint.lastSuccessfulSyncAt, isNotNull);
      expect(checkpoint.cursor, 'cursor-full-200');
      final firstSuccessAt = checkpoint.lastSuccessfulSyncAt!;

      final playlists = await isar.networkPlaylistEntitys
          .filter()
          .serverIdEqualTo(server.id)
          .findAll();
      expect(playlists, hasLength(1));
      expect(playlists.single.name, 'Fixture Playlist');
      expect(playlists.single.songIds, [
        'placeholder-a',
        'placeholder-b',
        'placeholder-a',
      ]);
      expect(playlists.single.remoteEntryIds, [
        'entry-1',
        'entry-2',
        'entry-3',
      ]);

      final firstHistory = await repo.getHistory(server.id);
      expect(firstHistory, hasLength(1));
      expect(firstHistory.single.committed, isTrue);
      expect(firstHistory.single.songsAdded, 50000);
      expect(firstHistory.single.retryCount, 1);
      expect(firstHistory.single.trigger, 'manual');

      // Local edit + downloaded copy that will disappear from the server.
      final localEdit = (await songByRemote(42))!
        ..title = 'My Local Edit'
        ..hasLocalEdits = true;
      await isar.writeTxn(() => isar.songEntitys.put(localEdit));
      final offline = OfflineDownloadEntity()
        ..identityKey = OfflineDownloadRepository.familyKey(
          server.id,
          _remoteId(100),
        )
        ..serverId = server.id
        ..protocol = 'jellyfin'
        ..remoteId = _remoteId(100)
        ..songId = '$initialId100'
        ..localPath = '/storage/music/track-00100.flac'
        ..volumeId = 'primary'
        ..relativePath = 'network_downloads/track-00100.flac'
        ..sizeBytes = 2048
        ..extension = 'flac'
        ..fileType = 'FLAC'
        ..downloadedRevision = 'rev-a'
        ..remoteRevision = 'rev-a'
        ..available = true
        ..savedAt = DateTime(2026, 1, 2)
        ..metadataJson = '{}';
      await isar.writeTxn(() => isar.offlineDownloadEntitys.put(offline));

      // Repeat with no changes: incremental walk is unchanged and stable.
      final second = await runFixtureJob(
        source,
        generation: 2,
        mode: 'automatic',
      );
      expect(second.status, NetworkSyncStatus.success);
      expect(second.effectiveMode, NetworkSyncMode.incremental);
      expect(second.reconciliation, NetworkSyncReconciliation.unchanged);
      expect(second.songsAdded, 0);
      expect(second.songsUpdated, 0);
      expect(second.songsRemoved, 0);
      expect(await isar.songEntitys.count(), 50000);
      expect((await songByRemote(0))!.id, initialId0);
      expect((await songByRemote(49999))!.id, initialId49999);
      expect((await songByRemote(42))!.title, 'My Local Edit');

      // Delta run: add 100, change 20 (+ the locally edited row), delete 100
      // including the downloaded copy.
      source.deleted.addAll([for (var i = 100; i < 200; i++) i]);
      source.changed
        ..clear()
        ..addAll([for (var i = 200; i < 220; i++) i, 42]);
      source.added.addAll([for (var i = 50000; i < 50100; i++) i]);

      final third = await runFixtureJob(
        source,
        generation: 3,
        mode: 'automatic',
      );
      expect(third.status, NetworkSyncStatus.success);
      expect(third.effectiveMode, NetworkSyncMode.incremental);
      expect(third.reconciliation, NetworkSyncReconciliation.delta);
      expect(third.songsAdded, 100);
      expect(third.songsUpdated, 20);
      expect(third.songsRemoved, 100);

      final rows = await isar.songEntitys
          .filter()
          .remoteServerIdEqualTo(server.id)
          .findAll();
      final visible = rows.where((row) => !row.hiddenBySourceScope).toList();
      expect(rows, hasLength(50001));
      expect(visible, hasLength(50000));
      expect((await songByRemote(0))!.id, initialId0);
      expect((await songByRemote(49999))!.id, initialId49999);
      expect((await songByRemote(50000))!.title, 'Track 50000');
      expect((await songByRemote(200))!.title, 'Updated Track 200');
      final preservedEdit = (await songByRemote(42))!;
      expect(preservedEdit.id, initialId42);
      expect(preservedEdit.title, 'My Local Edit');
      expect(preservedEdit.hasLocalEdits, isTrue);
      final deleted150 = await songByRemote(150);
      expect(deleted150, isNull);
      final downloaded100 = (await songByRemote(100))!;
      expect(downloaded100.id, initialId100);
      expect(downloaded100.hiddenBySourceScope, isTrue);

      final reconciled = (await isar.offlineDownloadEntitys.getByIdentityKey(
        OfflineDownloadRepository.familyKey(server.id, _remoteId(100)),
      ))!;
      expect(reconciled.sourceMissing, isTrue);
      expect(reconciled.updateAvailable, isFalse);
      expect(reconciled.available, isTrue);

      final checkpointAfter = (await repo.getCheckpointEntity(server.id))!;
      expect(checkpointAfter.complete, isTrue);
      expect(checkpointAfter.cursor, 'cursor-delta');
      expect(
        checkpointAfter.lastSuccessfulSyncAt!.isAfter(firstSuccessAt) ||
            checkpointAfter.lastSuccessfulSyncAt!.isAtSameMomentAs(
              firstSuccessAt,
            ),
        isTrue,
      );

      final history = await repo.getHistory(server.id);
      expect(history, hasLength(3));
      expect(history.first.generation, 3);
      expect(history.first.reconciliation, 'delta');
      expect(history.first.songsAdded, 100);
      expect(history.first.songsUpdated, 20);
      expect(history.first.songsRemoved, 100);
      expect(history.first.committed, isTrue);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  test(
    'mid-scan connection loss preserves library and recovers on retry',
    () async {
      if (corePath == null) return;
      final source = _FixtureSource(total: 500);
      final initial = await runFixtureJob(source, generation: 1, mode: 'full');
      expect(initial.status, NetworkSyncStatus.success);
      expect(await isar.songEntitys.count(), 500);
      final ids = {
        for (final index in [0, 123, 250, 499])
          index: (await songByRemote(index))!.id,
      };
      final checkpointBefore = (await repo.getCheckpointEntity(server.id))!;
      final lastSuccessBefore = checkpointBefore.lastSuccessfulSyncAt!;

      source.loseConnectionAfterPage = 1;
      final lost = await runFixtureJob(source, generation: 2, mode: 'full');
      expect(lost.status, NetworkSyncStatus.failed);
      expect(lost.failureCode, NetworkSyncFailureCode.unreachable.name);
      expect(lost.retryCount, 2);
      expect(await isar.songEntitys.count(), 500);
      for (final entry in ids.entries) {
        expect((await songByRemote(entry.key))!.id, entry.value);
      }
      final checkpointAfterLoss = (await repo.getCheckpointEntity(server.id))!;
      expect(checkpointAfterLoss.complete, isTrue);
      expect(checkpointAfterLoss.lastSuccessfulSyncAt, lastSuccessBefore);
      expect(
        checkpointAfterLoss.lastFailureCode,
        NetworkSyncFailureCode.unreachable.name,
      );
      final historyAfterLoss = await repo.getHistory(server.id);
      expect(historyAfterLoss.first.status, 'failed');
      expect(historyAfterLoss.first.committed, isFalse);
      expect(historyAfterLoss.first.failureCode, 'unreachable');

      source.loseConnectionAfterPage = null;
      final recovered = await runFixtureJob(
        source,
        generation: 3,
        mode: 'full',
      );
      expect(recovered.status, NetworkSyncStatus.success);
      expect(await isar.songEntitys.count(), 500);
      for (final entry in ids.entries) {
        expect((await songByRemote(entry.key))!.id, entry.value);
      }
      final checkpointAfterRecovery = (await repo.getCheckpointEntity(
        server.id,
      ))!;
      expect(checkpointAfterRecovery.complete, isTrue);
      expect(checkpointAfterRecovery.lastFailureCode, isNull);
      expect(
        checkpointAfterRecovery.lastSuccessfulSyncAt!.isBefore(
          lastSuccessBefore,
        ),
        isFalse,
      );
      final history = await repo.getHistory(server.id);
      expect(history, hasLength(3));
      expect(history.first.committed, isTrue);
    },
  );

  test(
    'cancel near finalization leaves library intact and retry succeeds',
    () async {
      if (corePath == null) return;
      final source = _FixtureSource(total: 500)
        ..pauseBeforeFinish = true
        ..reachedEnd = Completer<void>()
        ..endGate = Completer<void>();
      final job = NetworkSyncJobEntity()
        ..serverId = server.id
        ..status = 'queued'
        ..stage = 'connecting'
        ..mode = 'full'
        ..requestedMode = 'full'
        ..trigger = NetworkSyncTrigger.manual.name
        ..protocol = server.protocol
        ..generation = 1
        ..queuedAt = DateTime.now()
        ..updatedAt = DateTime.now()
        ..songsFound = 0
        ..songsProcessed = 0
        ..totalItems = 0
        ..itemsProcessed = 0
        ..songsAdded = 0
        ..songsUpdated = 0
        ..songsRemoved = 0
        ..retryCount = 0
        ..configFingerprint = NetworkSyncRepository.configFingerprint(server);
      await isar.writeTxn(() => isar.networkSyncJobEntitys.put(job));
      final writer = NetworkSyncWriter(isar: isar, repository: repo);
      final runner = NetworkSyncRunner(
        repository: repo,
        writer: writer,
        retryPolicy: NetworkSyncRetryPolicy(
          baseDelay: Duration.zero,
          maxDelay: Duration.zero,
        ),
        serviceResolver: (_) => source,
      );

      final future = runner.run(
        server: server,
        queuedJob: job,
        onUpdate: (_) {},
      );
      await source.reachedEnd!.future;
      expect(await repo.requestCancel(server.id), isTrue);
      source.endGate!.complete();
      final cancelled = await future;
      expect(cancelled.status, NetworkSyncStatus.cancelled);
      expect(cancelled.failureCode, isNull);
      expect(cancelled.finalizationStarted, isFalse);
      final checkpointAfterCancel = (await repo.getCheckpointEntity(
        server.id,
      ))!;
      expect(checkpointAfterCancel.complete, isFalse);
      expect(checkpointAfterCancel.lastSuccessfulSyncAt, isNull);
      final cancelledHistory = await repo.getHistory(server.id);
      expect(cancelledHistory.single.status, 'cancelled');
      expect(cancelledHistory.single.committed, isFalse);

      source.pauseBeforeFinish = false;
      final retried = await runFixtureJob(source, generation: 2, mode: 'full');
      expect(retried.status, NetworkSyncStatus.success);
      expect(await isar.songEntitys.count(), 500);
      final checkpoint = (await repo.getCheckpointEntity(server.id))!;
      expect(checkpoint.complete, isTrue);
      expect(checkpoint.lastSuccessfulSyncAt, isNotNull);
      final history = await repo.getHistory(server.id);
      expect(history, hasLength(2));
      expect(history.first.committed, isTrue);
    },
  );
}
