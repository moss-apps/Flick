import 'dart:ffi';
import 'dart:io';

import 'package:flick/data/database.dart';
import 'package:flick/data/repositories/network_sync_repository.dart';
import 'package:flick/data/repositories/network_sync_schedule_repository.dart';
import 'package:flick/services/network_sync/network_sync_models.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

import 'isar_core_test_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final corePath = findIsarCoreLibrary();
  if (corePath == null) return;

  setUpAll(() {
    Isar.initializeIsarCore(libraries: {Abi.current(): corePath});
  });

  test(
    'Phase 5 database upgrades with schedules/history and stable property ids',
    () async {
      final tempDir = await Directory.systemTemp.createTemp(
        'flick_schema_upgrade_',
      );
      final oldSchemas = [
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
        ScanRootEntitySchema,
        ScanDirectoryEntitySchema,
      ];
      final oldIsar = await Isar.open(
        oldSchemas,
        directory: tempDir.path,
        name: 'flick_player',
      );
      final now = DateTime(2026, 1, 2, 3, 4, 5);
      final server = NetworkServerEntity()
        ..id = 1
        ..label = 'Existing Server'
        ..protocol = 'jellyfin'
        ..baseUrl = 'https://music.example.com'
        ..lastSyncedAt = now;
      final job = NetworkSyncJobEntity()
        ..serverId = 1
        ..protocol = 'jellyfin'
        ..status = 'success'
        ..stage = 'finalizing'
        ..mode = 'automatic'
        ..generation = 7
        ..queuedAt = now
        ..startedAt = now
        ..finishedAt = now
        ..updatedAt = now
        ..configFingerprint = NetworkSyncRepository.configFingerprint(server)
        ..songsFound = 123
        ..songsProcessed = 120;
      final song = SongEntity()
        ..filePath = 'jellyfin://1/track-1'
        ..title = 'Existing Track'
        ..artist = 'Artist'
        ..sourceType = 'jellyfin'
        ..remoteId = 'track-1'
        ..remoteServerId = 1
        ..dateAdded = now
        ..metadataComplete = true;
      await oldIsar.writeTxn(() async {
        await oldIsar.networkServerEntitys.put(server);
        await oldIsar.networkSyncJobEntitys.put(job);
        await oldIsar.songEntitys.put(song);
      });
      await oldIsar.close();

      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
      messenger.setMockMethodCallHandler(
        pathProvider,
        (_) async => tempDir.path,
      );

      try {
        // Generated property ids for existing columns must never shift.
        final properties = NetworkSyncJobEntitySchema.properties;
        const oldIds = {
          'cancelRequested': 0,
          'configFingerprint': 1,
          'currentItem': 2,
          'failureCode': 3,
          'finalizationStarted': 4,
          'finishedAt': 5,
          'generation': 6,
          'itemsProcessed': 7,
          'mode': 8,
          'progressFraction': 9,
          'progressProcessed': 10,
          'progressTotal': 11,
          'protocol': 12,
          'queuedAt': 13,
          'serverId': 14,
          'songsFound': 15,
          'songsProcessed': 16,
          'stage': 17,
          'startedAt': 18,
          'status': 19,
          'totalItems': 20,
          'updatedAt': 21,
        };
        for (final entry in oldIds.entries) {
          expect(properties[entry.key]!.id, entry.value, reason: entry.key);
        }
        expect(properties['zEffectiveMode']!.id, 22);
        expect(properties['zTrigger']!.id, 29);

        await Database.init();
        final isar = Database.instance;
        final upgradedServer = (await isar.networkServerEntitys.get(1))!;
        expect(upgradedServer.label, 'Existing Server');
        expect(upgradedServer.lastSyncedAt, now);

        final upgradedJob = (await NetworkSyncRepository(
          isar: isar,
        ).getJobEntity(1))!;
        expect(upgradedJob.generation, 7);
        expect(upgradedJob.status, 'success');
        expect(upgradedJob.songsFound, 123);
        expect(upgradedJob.songsProcessed, 120);
        expect(upgradedJob.mode, 'automatic');
        expect(upgradedJob.trigger, isNull);
        expect(upgradedJob.requestedMode, isNull);
        expect(upgradedJob.effectiveMode, isNull);
        expect(upgradedJob.reconciliation, isNull);
        expect(upgradedJob.songsAdded, isNull);
        expect(upgradedJob.songsUpdated, isNull);
        expect(upgradedJob.songsRemoved, isNull);
        expect(upgradedJob.retryCount, isNull);

        final upgradedSong = await isar.songEntitys
            .filter()
            .remoteIdEqualTo('track-1')
            .findFirst();
        expect(upgradedSong!.title, 'Existing Track');
        expect(upgradedSong.hiddenBySourceScope, isFalse);

        // New collections exist and are usable after upgrade.
        final scheduleRepo = NetworkSyncScheduleRepository(isar: isar);
        final historyRepo = NetworkSyncRepository(isar: isar);
        expect(scheduleRepo.isSupported, isTrue);
        expect(await scheduleRepo.getSchedule(1), isNull);
        expect(await historyRepo.getHistory(1), isEmpty);

        final checkpoint = NetworkSyncCheckpointEntity()
          ..serverId = 1
          ..protocol = 'jellyfin'
          ..configFingerprint = NetworkSyncRepository.configFingerprint(
            upgradedServer,
          )
          ..generation = 7
          ..complete = true
          ..lastSuccessfulSyncAt = now;
        await isar.writeTxn(
          () => isar.networkSyncCheckpointEntitys.put(checkpoint),
        );
        final schedule = await scheduleRepo.saveSettings(
          serverId: 1,
          enabled: true,
          intervalHours: 12,
          wifiOnly: false,
          requiresCharging: true,
          now: now,
        );
        expect(schedule.enabled, isTrue);
        expect(schedule.intervalHours, 12);
        expect(schedule.wifiOnly, isFalse);
        expect(schedule.requiresCharging, isTrue);

        final secondServer = NetworkServerEntity()
          ..id = 2
          ..label = 'Second'
          ..protocol = 'jellyfin'
          ..baseUrl = 'https://second.example.com';
        final queuedJob = NetworkSyncJobEntity()
          ..serverId = 2
          ..protocol = 'jellyfin'
          ..status = 'running'
          ..stage = 'finalizing'
          ..mode = 'automatic'
          ..requestedMode = 'automatic'
          ..trigger = 'scheduled'
          ..generation = 1
          ..queuedAt = now
          ..startedAt = now
          ..configFingerprint = NetworkSyncRepository.configFingerprint(
            secondServer,
          )
          ..songsAdded = 3
          ..songsUpdated = 2
          ..songsRemoved = 1;
        await isar.writeTxn(() async {
          await isar.networkServerEntitys.put(secondServer);
          await isar.networkSyncJobEntitys.put(queuedJob);
        });
        await historyRepo.finishJob(
          2,
          1,
          NetworkSyncStatus.cancelled,
          effectiveMode: NetworkSyncMode.automatic,
          reconciliation: NetworkSyncReconciliation.delta,
        );
        final history = await historyRepo.getHistory(2);
        expect(history, hasLength(1));
        expect(history.single.trigger, 'scheduled');
        expect(history.single.songsAdded, 3);
        expect(history.single.songsUpdated, 2);
        expect(history.single.songsRemoved, 1);
        expect(history.single.status, 'cancelled');

        await Database.close();
      } finally {
        messenger.setMockMethodCallHandler(pathProvider, null);
        // Database.close sets instance null but Isar may remain loaded if a test
        // failed before close; close once more if needed.
        if (Database.isOpen) await Database.close();
        await tempDir.delete(recursive: true);
      }
    },
  );
}
