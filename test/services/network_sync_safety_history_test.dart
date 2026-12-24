import 'dart:ffi';
import 'dart:io';

import 'package:flick/data/database.dart';
import 'package:flick/data/repositories/network_sync_repository.dart';
import 'package:flick/services/network_sync/context.dart';
import 'package:flick/services/network_sync/failure.dart';
import 'package:flick/services/network_sync/network_sync_models.dart';
import 'package:flick/services/network_sync/writer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

import 'isar_core_test_helper.dart';

NetworkServerEntity _server() {
  return NetworkServerEntity()
    ..id = 1
    ..label = 'Test'
    ..protocol = 'webdav'
    ..baseUrl = 'https://dav.example.com/private-library'
    ..username = 'alice-secret-user';
}

SongEntity _song(String remoteId, {String? title, String? filePath}) {
  return SongEntity()
    ..filePath = filePath ?? 'webdav://1/private-path/$remoteId.flac'
    ..title = title ?? remoteId
    ..artist = 'Artist'
    ..dateAdded = DateTime.now()
    ..sourceType = 'webdav'
    ..remoteId = remoteId
    ..remoteServerId = 1
    ..fileSize = 100
    ..metadataComplete = true;
}

void main() {
  final corePath = findIsarCoreLibrary();
  late Directory tempDir;
  late Isar isar;

  setUpAll(() async {
    if (corePath == null) return;
    Isar.initializeIsarCore(libraries: {Abi.current(): corePath});
    tempDir = await Directory.systemTemp.createTemp(
      'flick_network_safety_history_',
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
        NetworkSyncScopeEntitySchema,
        NetworkPlaylistEntitySchema,
        NetworkSyncScheduleEntitySchema,
        NetworkSyncHistoryEntitySchema,
      ],
      directory: tempDir.path,
      name: 'network_sync_safety_history_test',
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

  Future<void> enqueueJob(
    NetworkServerEntity server, {
    int generation = 1,
    String trigger = 'scheduled',
    String requestedMode = 'automatic',
    String? mode,
    String status = 'queued',
    DateTime? startedAt,
  }) async {
    final now = DateTime.now();
    final job = NetworkSyncJobEntity()
      ..serverId = server.id
      ..status = status
      ..stage = 'connecting'
      ..mode = mode ?? requestedMode
      ..trigger = trigger
      ..requestedMode = requestedMode
      ..protocol = server.protocol
      ..generation = generation
      ..queuedAt = now.subtract(const Duration(seconds: 2))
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
    if (status == 'running') {
      await isar.writeTxn(() async {
        final stored = await isar.networkSyncJobEntitys.getByServerId(
          server.id,
        );
        stored!
          ..startedAt = startedAt ?? now
          ..status = 'running';
        await isar.networkSyncJobEntitys.put(stored);
      });
    } else {
      await NetworkSyncRepository(isar: isar).startJob(
        server.id,
        generation,
        mode: mode ?? requestedMode,
        configFingerprint: NetworkSyncRepository.configFingerprint(server),
      );
    }
  }

  Future<void> writeCheckpoint(
    DateTime lastSuccess, {
    bool zeroGuardPending = false,
  }) async {
    final checkpoint = NetworkSyncCheckpointEntity()
      ..serverId = 1
      ..protocol = 'webdav'
      ..configFingerprint = NetworkSyncRepository.configFingerprint(_server())
      ..generation = 1
      ..complete = true
      ..lastSuccessfulSyncAt = lastSuccess
      ..zeroGuardPending = zeroGuardPending;
    await isar.writeTxn(
      () => isar.networkSyncCheckpointEntitys.put(checkpoint),
    );
  }

  test(
    'scheduled empty scan refuses wipe without zeroGuardPending and records history',
    () async {
      final server = _server();
      final lastSuccess = DateTime(2026, 3, 1, 9);
      await isar.writeTxn(() async {
        await isar.networkServerEntitys.put(server);
        await isar.songEntitys.put(_song('keep', title: 'Keep me'));
      });
      await writeCheckpoint(lastSuccess);
      final repo = NetworkSyncRepository(isar: isar);
      final writer = NetworkSyncWriter(isar: isar, repository: repo);
      await enqueueJob(server, generation: 2);

      final result = await writer.finalize(
        server: server,
        generation: 2,
        mode: NetworkSyncMode.automatic,
        context: NetworkSyncContext(
          server: server,
          generation: 2,
          mode: NetworkSyncMode.automatic,
          writeSongsCallback: (_) async {},
        ),
      );

      expect(result.outcome, NetworkSyncFinalizeOutcome.emptyLibraryRefused);
      expect(result.failure?.code, NetworkSyncFailureCode.emptyLibrary);
      expect(await isar.songEntitys.where().remoteIdEqualTo('keep').count(), 1);
      final checkpoint = await isar.networkSyncCheckpointEntitys.getByServerId(
        1,
      );
      expect(checkpoint!.zeroGuardPending, isFalse);
      expect(checkpoint.lastSuccessfulSyncAt, lastSuccess);
      expect(checkpoint.lastFailureCode, isNot('emptyLibrary'));
      final job = await repo.getJobEntity(1);
      expect(job!.status, NetworkSyncStatus.failed.name);
      expect(job.failureCode, 'emptyLibrary');
      expect(job.trigger, 'scheduled');
      final history = await repo.getHistory(1);
      expect(history, hasLength(1));
      expect(history.single.generation, 2);
      expect(history.single.trigger, 'scheduled');
      expect(history.single.requestedMode, 'automatic');
      expect(history.single.mode, 'automatic');
      expect(history.single.status, 'failed');
      expect(history.single.failureCode, 'emptyLibrary');
      expect(history.single.committed, isFalse);
      expect(history.single.songsRemoved, 0);
      final storedServer = await isar.networkServerEntitys.get(1);
      expect(storedServer!.lastSyncedAt, isNull);

      // A scheduled run still refuses even if a legacy zero guard was pending.
      await isar.writeTxn(() async {
        final row = (await isar.networkSyncCheckpointEntitys.getByServerId(1))!;
        row.zeroGuardPending = true;
        await isar.networkSyncCheckpointEntitys.put(row);
      });
      await enqueueJob(server, generation: 3);
      final again = await writer.finalize(
        server: server,
        generation: 3,
        mode: NetworkSyncMode.full,
        context: NetworkSyncContext(
          server: server,
          generation: 3,
          mode: NetworkSyncMode.full,
          writeSongsCallback: (_) async {},
        ),
      );
      expect(again.outcome, NetworkSyncFinalizeOutcome.emptyLibraryRefused);
      expect(await isar.songEntitys.where().remoteIdEqualTo('keep').count(), 1);
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );

  test('scheduled delta cannot reduce an existing library to zero', () async {
    final server = _server();
    final lastSuccess = DateTime(2026, 3, 1, 9);
    await isar.writeTxn(() async {
      await isar.networkServerEntitys.put(server);
      await isar.songEntitys.put(_song('only'));
    });
    await writeCheckpoint(lastSuccess);
    final repo = NetworkSyncRepository(isar: isar);
    final writer = NetworkSyncWriter(isar: isar, repository: repo);
    await enqueueJob(server, generation: 2);

    final context = NetworkSyncContext(
      server: server,
      generation: 2,
      mode: NetworkSyncMode.automatic,
      hasCompletedCheckpoint: true,
      writeSongsCallback: (_) async {},
    )..markDelta(deletedRemoteIds: const ['only']);
    final result = await writer.finalize(
      server: server,
      generation: 2,
      mode: NetworkSyncMode.automatic,
      context: context,
    );

    expect(result.outcome, NetworkSyncFinalizeOutcome.emptyLibraryRefused);
    expect(await isar.songEntitys.where().remoteIdEqualTo('only').count(), 1);
    final checkpoint = await isar.networkSyncCheckpointEntitys.getByServerId(1);
    expect(checkpoint!.lastSuccessfulSyncAt, lastSuccess);
    expect(checkpoint.zeroGuardPending, isFalse);
    expect(checkpoint.cursor, isNull);
    final job = await repo.getJobEntity(1);
    expect(job!.status, 'failed');
    expect(job.failureCode, 'emptyLibrary');
    final history = await repo.getHistory(1);
    expect(history, hasLength(1));
    expect(history.single.failureCode, 'emptyLibrary');
    expect(history.single.songsRemoved, 0);
  }, skip: corePath == null ? 'Isar native core unavailable' : false);

  test(
    'scheduled finalize refuses pending scope and keeps existing data',
    () async {
      final server = _server();
      await isar.writeTxn(() async {
        await isar.networkServerEntitys.put(server);
        await isar.songEntitys.put(_song('keep'));
        await isar.networkSyncScopeEntitys.put(
          NetworkSyncScopeEntity()
            ..serverId = 1
            ..activeIsEntire = true
            ..activeRootIds = const []
            ..hasPendingScope = true
            ..pendingIsEntire = false
            ..pendingRootIds = const ['folder-a']
            ..revision = 3
            ..updatedAt = DateTime(2026, 3, 1),
        );
      });
      final repo = NetworkSyncRepository(isar: isar);
      final writer = NetworkSyncWriter(isar: isar, repository: repo);
      await enqueueJob(server, generation: 2);

      final result = await writer.finalize(
        server: server,
        generation: 2,
        mode: NetworkSyncMode.automatic,
        context: NetworkSyncContext(
          server: server,
          generation: 2,
          mode: NetworkSyncMode.automatic,
          scopeTracking: true,
          scopeRevision: 3,
          writeSongsCallback: (_) async {},
        ),
      );

      expect(result.outcome, NetworkSyncFinalizeOutcome.configurationChanged);
      expect(await isar.songEntitys.where().remoteIdEqualTo('keep').count(), 1);
      final scope = await isar.networkSyncScopeEntitys.getByServerId(1);
      expect(scope!.hasPendingScope, isTrue);
      expect(scope.activeIsEntire, isTrue);
      expect(scope.revision, 3);
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );

  test(
    'scheduled success records sanitized history counters in one transaction',
    () async {
      final server = _server();
      await isar.writeTxn(() async {
        await isar.networkServerEntitys.put(server);
        await isar.songEntitys.put(_song('existing', title: 'Old title'));
      });
      final repo = NetworkSyncRepository(isar: isar);
      final writer = NetworkSyncWriter(isar: isar, repository: repo);
      await enqueueJob(server, generation: 4);
      await repo.updateRunningJob(
        1,
        4,
        (job) => job
          ..songsFound = 2
          ..songsProcessed = 2
          ..songsAdded = 2
          ..songsUpdated = 1
          ..retryCount = 2,
      );

      await writer.writeObservations(
        server: server,
        generation: 4,
        observations: [
          NetworkSongObservation(
            entity: _song('existing', title: 'New title'),
            revision: 'etag-2',
          ),
          NetworkSongObservation(
            entity: _song('added', title: 'Added track'),
            revision: 'etag-1',
          ),
        ],
      );
      final result = await writer.finalize(
        server: server,
        generation: 4,
        mode: NetworkSyncMode.automatic,
        context: NetworkSyncContext(
          server: server,
          generation: 4,
          mode: NetworkSyncMode.automatic,
          hasCompletedCheckpoint: true,
          writeSongsCallback: (_) async {},
        )..markUnchanged(),
      );
      expect(result.outcome, NetworkSyncFinalizeOutcome.success);

      final history = await repo.getHistory(1);
      expect(history, hasLength(1));
      final entry = history.single;
      expect(entry.serverId, 1);
      expect(entry.generation, 4);
      expect(entry.trigger, 'scheduled');
      expect(entry.protocol, 'webdav');
      expect(entry.requestedMode, 'automatic');
      expect(entry.mode, 'automatic');
      expect(entry.reconciliation, 'unchanged');
      expect(entry.status, 'success');
      expect(entry.committed, isTrue);
      expect(entry.songsFound, 2);
      expect(entry.songsProcessed, 2);
      expect(entry.songsAdded, 2);
      expect(entry.songsUpdated, 1);
      expect(entry.retryCount, 2);
      expect(entry.failureCode, isNull);
      expect(entry.durationMs, greaterThanOrEqualTo(0));

      // History must never contain URLs, paths, titles, credentials or tokens.
      final serialized = [
        entry.trigger,
        entry.protocol,
        entry.requestedMode,
        entry.mode,
        entry.reconciliation,
        entry.status,
        entry.stage,
        entry.failureCode,
      ].whereType<String>().join('|');
      expect(serialized, isNot(contains('example.com')));
      expect(serialized, isNot(contains('private-library')));
      expect(serialized, isNot(contains('private-path')));
      expect(serialized, isNot(contains('alice')));
      expect(serialized, isNot(contains('New title')));
      expect(serialized, isNot(contains('webdav://')));
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );

  test(
    'history deduplicates generations, is idempotent and retains newest 50',
    () async {
      final server = _server();
      await isar.writeTxn(() => isar.networkServerEntitys.put(server));
      final repo = NetworkSyncRepository(isar: isar);
      await enqueueJob(server, generation: 1);
      final first = await repo.finishJob(
        1,
        1,
        NetworkSyncStatus.success,
        effectiveMode: NetworkSyncMode.automatic,
        reconciliation: NetworkSyncReconciliation.authoritativeInventory,
      );
      expect(first!.status, 'success');
      final repeat = await repo.finishJob(
        1,
        1,
        NetworkSyncStatus.failed,
        failureCode: 'timeout',
      );
      expect(repeat!.status, 'success');
      expect(await repo.getHistory(1), hasLength(1));

      for (var generation = 2; generation <= 55; generation++) {
        await enqueueJob(server, generation: generation);
        await repo.finishJob(
          1,
          generation,
          NetworkSyncStatus.success,
          effectiveMode: NetworkSyncMode.automatic,
        );
        // Ensure distinct finishedAt ordering across tight test iterations.
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }

      final history = await repo.getHistory(1);
      expect(history, hasLength(50));
      expect(history.first.generation, 55);
      expect(history.last.generation, 6);
      final unique = {
        for (final row in history) '${row.serverId}:${row.generation}',
      };
      expect(unique, hasLength(50));
      final overflow = await isar.networkSyncHistoryEntitys
          .filter()
          .serverIdEqualTo(1)
          .count();
      expect(overflow, 50);

      // Another server's history is independent and clearing is scoped.
      final other = NetworkServerEntity()
        ..id = 2
        ..label = 'Other'
        ..protocol = 'webdav'
        ..baseUrl = 'https://other.example.com/music';
      await isar.writeTxn(() => isar.networkServerEntitys.put(other));
      await enqueueJob(other, generation: 1);
      await repo.finishJob(2, 1, NetworkSyncStatus.success);
      expect(await repo.getHistory(2), hasLength(1));

      await repo.clearHistory(1);
      expect(await repo.getHistory(1), isEmpty);
      expect(await repo.getHistory(2), hasLength(1));
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );

  test(
    'recoverInterruptedJobs writes history atomically for each active job',
    () async {
      final server = _server();
      await isar.writeTxn(() => isar.networkServerEntitys.put(server));
      final repo = NetworkSyncRepository(isar: isar);
      await enqueueJob(
        server,
        generation: 3,
        trigger: 'scheduled',
        status: 'running',
      );
      final recovered = await repo.recoverInterruptedJobs();
      expect(recovered, hasLength(1));
      final job = await repo.getJobEntity(1);
      expect(job!.status, 'failed');
      expect(job.failureCode, 'interrupted');
      final history = await repo.getHistory(1);
      expect(history, hasLength(1));
      expect(history.single.generation, 3);
      expect(history.single.trigger, 'scheduled');
      expect(history.single.status, 'failed');
      expect(history.single.failureCode, 'interrupted');
      expect(history.single.committed, isFalse);

      final again = await repo.recoverInterruptedJobs();
      expect(again, isEmpty);
      expect(await repo.getHistory(1), hasLength(1));
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );

  test(
    'recordAttemptFailure initializes checkpoint fingerprint and deleteAll cleans new collections',
    () async {
      final server = _server();
      await isar.writeTxn(() async {
        await isar.networkServerEntitys.put(server);
        await isar.networkSyncScheduleEntitys.put(
          NetworkSyncScheduleEntity()
            ..serverId = 1
            ..enabled = true
            ..intervalHours = 12
            ..updatedAt = DateTime(2026, 3, 1),
        );
      });
      final repo = NetworkSyncRepository(isar: isar);
      await enqueueJob(server, generation: 1);
      await repo.finishJob(1, 1, NetworkSyncStatus.success);

      await repo.recordAttemptFailure(
        server: server,
        generation: 2,
        failureCode: NetworkSyncFailureCode.timeout,
      );
      final checkpoint = await isar.networkSyncCheckpointEntitys.getByServerId(
        1,
      );
      expect(checkpoint, isNotNull);
      expect(
        checkpoint!.configFingerprint,
        NetworkSyncRepository.configFingerprint(server),
      );
      expect(checkpoint.complete, isFalse);
      expect(checkpoint.lastFailureCode, 'timeout');

      await repo.deleteAllForServer(1);
      expect(await repo.getJobEntity(1), isNull);
      expect(await repo.getCheckpointEntity(1), isNull);
      expect(await repo.getHistory(1), isEmpty);
      expect(await isar.networkSyncScheduleEntitys.getByServerId(1), isNull);
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );
}
