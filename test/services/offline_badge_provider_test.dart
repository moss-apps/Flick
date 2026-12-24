import 'dart:ffi';
import 'dart:io';

import 'package:flick/data/database.dart';
import 'package:flick/models/song.dart';
import 'package:flick/providers/offline_download_provider.dart';
import 'package:flick/services/offline_download_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

import 'isar_core_test_helper.dart';

OfflineDownloadEntity _row({
  required String key,
  int serverId = 1,
  String remoteId = 'track-1',
  bool available = true,
  bool updateAvailable = false,
  bool sourceMissing = false,
  bool pendingDeletion = false,
}) {
  return OfflineDownloadEntity()
    ..identityKey = key
    ..serverId = serverId
    ..protocol = 'jellyfin'
    ..remoteId = remoteId
    ..songId = 'song-$remoteId'
    ..localPath = '/storage/music/$remoteId.flac'
    ..volumeId = 'volume-1'
    ..relativePath = 'network_downloads/$remoteId.flac'
    ..sizeBytes = 1000
    ..extension = 'flac'
    ..fileType = 'FLAC'
    ..available = available
    ..updateAvailable = updateAvailable
    ..sourceMissing = sourceMissing
    ..pendingDeletion = pendingDeletion
    ..savedAt = DateTime(2026, 1, 1)
    ..metadataJson = '{}';
}

OfflineDownloadJobEntity _job({
  required String key,
  int serverId = 1,
  String remoteId = 'track-1',
  required String status,
  int receivedBytes = 0,
  int totalBytes = 0,
}) {
  return OfflineDownloadJobEntity()
    ..identityKey = key
    ..serverId = serverId
    ..protocol = 'jellyfin'
    ..remoteId = remoteId
    ..songId = 'song-$remoteId'
    ..extension = 'flac'
    ..ownerKey = 'track:song-$remoteId'
    ..status = status
    ..receivedBytes = receivedBytes
    ..totalBytes = totalBytes
    ..metadataJson = '{}'
    ..createdAt = DateTime(2026, 1, 1)
    ..updatedAt = DateTime(2026, 1, 1);
}

Song _song({required String id, int? serverId = 1, String? remoteId}) {
  return Song(
    id: id,
    title: 'Song $id',
    artist: 'Artist',
    duration: const Duration(minutes: 3),
    fileType: 'FLAC',
    remoteServerId: serverId,
    remoteId: remoteId ?? id,
    sourceType: 'jellyfin',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final core = findIsarCoreLibrary();
  if (core == null) return;

  late Directory directory;

  setUpAll(() async {
    Isar.initializeIsarCore(libraries: {Abi.current(): core});
    directory = await Directory.systemTemp.createTemp('flick_offline_badge_');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    messenger.setMockMethodCallHandler(
      pathProvider,
      (_) async => directory.path,
    );
    await Database.init();
  });

  setUp(() async {
    await Database.instance.writeTxn(() => Database.instance.clear());
  });

  tearDownAll(() async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await Database.close();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    messenger.setMockMethodCallHandler(pathProvider, null);
    await directory.delete(recursive: true);
  });

  ProviderContainer makeContainer() {
    final container = ProviderContainer();
    addTearDown(() async {
      container.dispose();
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    return container;
  }

  Future<void> waitForBadge(
    ProviderContainer container,
    String key,
    OfflineBadgeState expected,
  ) async {
    final deadline = DateTime.now().add(const Duration(seconds: 5));
    while (container.read(offlineBadgeStateProvider(key)) != expected) {
      if (DateTime.now().isAfter(deadline)) {
        fail(
          'Timed out waiting for $expected; got '
          '${container.read(offlineBadgeStateProvider(key))}',
        );
      }
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  test(
    'badge follows persisted rows and active jobs with precedence',
    () async {
      final container = makeContainer();
      final key = OfflineDownloadRepository.familyKey(1, 'track-1');
      final subscription = container.listen(
        offlineBadgeStateProvider(key),
        (_, _) {},
      );
      addTearDown(subscription.close);
      await waitForBadge(container, key, OfflineBadgeState.none);

      await Database.instance.writeTxn(
        () => Database.instance.offlineDownloadEntitys.put(_row(key: key)),
      );
      await waitForBadge(
        container,
        key,
        const OfflineBadgeState(OfflineBadgeStatus.downloaded),
      );

      await Database.instance.writeTxn(() async {
        final row = (await Database.instance.offlineDownloadEntitys
            .getByIdentityKey(key))!;
        row.updateAvailable = true;
        await Database.instance.offlineDownloadEntitys.put(row);
      });
      await waitForBadge(
        container,
        key,
        const OfflineBadgeState(OfflineBadgeStatus.updateAvailable),
      );

      await Database.instance.writeTxn(() async {
        final row = (await Database.instance.offlineDownloadEntitys
            .getByIdentityKey(key))!;
        row.sourceMissing = true;
        await Database.instance.offlineDownloadEntitys.put(row);
      });
      await waitForBadge(
        container,
        key,
        const OfflineBadgeState(OfflineBadgeStatus.sourceMissing),
      );

      await Database.instance.writeTxn(() async {
        final row = (await Database.instance.offlineDownloadEntitys
            .getByIdentityKey(key))!;
        row.available = false;
        await Database.instance.offlineDownloadEntitys.put(row);
      });
      await waitForBadge(
        container,
        key,
        const OfflineBadgeState(OfflineBadgeStatus.storageUnavailable),
      );

      await Database.instance.writeTxn(() async {
        final row = (await Database.instance.offlineDownloadEntitys
            .getByIdentityKey(key))!;
        row
          ..available = true
          ..sourceMissing = false
          ..updateAvailable = false;
        await Database.instance.offlineDownloadEntitys.put(row);
        await Database.instance.offlineDownloadJobEntitys.put(
          _job(key: key, status: 'running', receivedBytes: 40, totalBytes: 100),
        );
      });
      await waitForBadge(
        container,
        key,
        const OfflineBadgeState(OfflineBadgeStatus.downloading, percent: 40),
      );

      await Database.instance.writeTxn(() async {
        final job = (await Database.instance.offlineDownloadJobEntitys
            .getByIdentityKey(key))!;
        job.status = 'queued';
        await Database.instance.offlineDownloadJobEntitys.put(job);
      });
      await waitForBadge(
        container,
        key,
        const OfflineBadgeState(OfflineBadgeStatus.queued),
      );

      await Database.instance.writeTxn(() async {
        final job = (await Database.instance.offlineDownloadJobEntitys
            .getByIdentityKey(key))!;
        job.status = 'waiting_sd';
        await Database.instance.offlineDownloadJobEntitys.put(job);
      });
      await waitForBadge(
        container,
        key,
        const OfflineBadgeState(OfflineBadgeStatus.storageUnavailable),
      );

      // A failed job does not hide an intact downloaded copy.
      await Database.instance.writeTxn(() async {
        final job = (await Database.instance.offlineDownloadJobEntitys
            .getByIdentityKey(key))!;
        job.status = 'failed';
        await Database.instance.offlineDownloadJobEntitys.put(job);
      });
      await waitForBadge(
        container,
        key,
        const OfflineBadgeState(OfflineBadgeStatus.downloaded),
      );

      // Pending deletion rows are excluded from listAll().
      await Database.instance.writeTxn(() async {
        final jobs =
          await Database.instance.offlineDownloadJobEntitys.where().findAll();
      await Database.instance.offlineDownloadJobEntitys.deleteAll(
        jobs.map((job) => job.id).toList(),
      );
        final row = (await Database.instance.offlineDownloadEntitys
            .getByIdentityKey(key))!;
        row.pendingDeletion = true;
        await Database.instance.offlineDownloadEntitys.put(row);
      });
      await waitForBadge(container, key, OfflineBadgeState.none);
    },
  );

  test(
    'summarizeOfflineSongs aggregates unique states and waiting jobs',
    () async {
      final s1 = _song(id: '1');
      final s2 = _song(id: '2');
      final s3 = _song(id: '3');
      final s4 = _song(id: '4');
      final s5 = _song(id: '5');
      final s6 = _song(id: '6');
      final local = _song(id: 'local', serverId: null, remoteId: null);
      final k1 = offlineKeyForSong(s1)!;
      final k2 = offlineKeyForSong(s2)!;
      final k3 = offlineKeyForSong(s3)!;
      final k4 = offlineKeyForSong(s4)!;
      final k5 = offlineKeyForSong(s5)!;
      final k6 = offlineKeyForSong(s6)!;

      final rows = {
        k1: _row(key: k1, remoteId: '1'),
        k2: _row(key: k2, remoteId: '2', updateAvailable: true),
        k3: _row(key: k3, remoteId: '3', sourceMissing: true),
        k4: _row(key: k4, remoteId: '4', available: false),
      };
      final jobs = {
        k5: _job(key: k5, remoteId: '5', status: 'waiting_storage'),
        k6: _job(
          key: k6,
          remoteId: '6',
          status: 'running',
          receivedBytes: 30,
          totalBytes: 100,
        ),
      };

      final summary = summarizeOfflineSongs(
        [s1, s2, s3, s4, s5, s6, local, s1],
        rows,
        jobs,
      );
      expect(summary.total, 6);
      expect(summary.downloaded, 1);
      expect(summary.updateAvailable, 1);
      expect(summary.sourceMissing, 1);
      expect(summary.unavailable, 2);
      expect(summary.active, 1);
      expect(summary.receivedBytes, 30);
      expect(summary.totalBytes, 100);
      expect(summary.isComplete, isFalse);
      expect(summary.hasUpdates, isTrue);
      expect(summary.hasMissingSource, isTrue);
      expect(summary.hasUnavailable, isTrue);
      expect(summary.progress, closeTo((1 + 0.3) / 6, 0.0001));

      final complete = summarizeOfflineSongs(
        [s1],
        {k1: _row(key: k1, remoteId: '1')},
        const {},
      );
      expect(complete.isComplete, isTrue);
      expect(complete.progress, 1.0);
      expect(OfflineDownloadSummary.empty.total, 0);
      expect(OfflineDownloadSummary.empty.progress, isNull);
    },
  );
}
