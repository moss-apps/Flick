import 'dart:ffi';
import 'dart:io';

import 'package:flick/data/database.dart';
import 'package:flick/data/repositories/network_sync_schedule_repository.dart';
import 'package:flick/services/network_sync/schedule_policy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

import 'isar_core_test_helper.dart';

NetworkSyncScheduleEntity _schedule({
  bool enabled = true,
  int intervalHours = 24,
  bool wifiOnly = true,
  bool requiresCharging = false,
  DateTime? nextEligibleAt,
  String? suspensionReason,
}) {
  return NetworkSyncScheduleEntity()
    ..serverId = 1
    ..enabled = enabled
    ..intervalHours = intervalHours
    ..wifiOnly = wifiOnly
    ..requiresCharging = requiresCharging
    ..nextEligibleAt = nextEligibleAt
    ..suspensionReason = suspensionReason;
}

NetworkSyncConditionSnapshot _conditions({
  bool connected = true,
  Set<String> transports = const {'wifi'},
  bool vpn = false,
  bool charging = false,
}) {
  return NetworkSyncConditionSnapshot(
    isConnected: connected,
    transports: transports,
    hasVpn: vpn,
    isCharging: charging,
  );
}

void main() {
  group('NetworkSyncSchedulePolicy', () {
    test('supports flexible 6/12/24 hour intervals with 24h default', () {
      expect(NetworkSyncSchedulePolicy.supportedIntervals, [6, 12, 24]);
      expect(NetworkSyncSchedulePolicy.defaultIntervalHours, 24);
      expect(NetworkSyncSchedulePolicy.normalizeInterval(6), 6);
      expect(NetworkSyncSchedulePolicy.normalizeInterval(12), 12);
      expect(NetworkSyncSchedulePolicy.normalizeInterval(24), 24);
      expect(NetworkSyncSchedulePolicy.normalizeInterval(null), 24);
      expect(NetworkSyncSchedulePolicy.normalizeInterval(1), 24);
      expect(NetworkSyncSchedulePolicy.normalizeInterval(48), 24);
    });

    test('Wi-Fi or Ethernet policy is strict about VPN and unknown links', () {
      final wifiOnly = _schedule();
      expect(
        NetworkSyncSchedulePolicy.satisfiesTransport(
          wifiOnly,
          _conditions(connected: false, transports: {'wifi'}),
        ),
        isFalse,
      );
      expect(
        NetworkSyncSchedulePolicy.satisfiesTransport(
          wifiOnly,
          _conditions(transports: {'wifi'}),
        ),
        isTrue,
      );
      expect(
        NetworkSyncSchedulePolicy.satisfiesTransport(
          wifiOnly,
          _conditions(transports: {'ethernet'}),
        ),
        isTrue,
      );
      expect(
        NetworkSyncSchedulePolicy.satisfiesTransport(
          wifiOnly,
          _conditions(transports: {'mobile'}),
        ),
        isFalse,
      );
      expect(
        NetworkSyncSchedulePolicy.satisfiesTransport(
          wifiOnly,
          _conditions(transports: {'vpn', 'wifi'}, vpn: true),
        ),
        isFalse,
      );
      expect(
        NetworkSyncSchedulePolicy.satisfiesTransport(
          wifiOnly,
          _conditions(transports: {}),
        ),
        isFalse,
      );
      final anyNetwork = _schedule(wifiOnly: false);
      expect(
        NetworkSyncSchedulePolicy.satisfiesTransport(
          anyNetwork,
          _conditions(transports: {'mobile'}),
        ),
        isTrue,
      );
      expect(
        NetworkSyncSchedulePolicy.satisfiesTransport(
          anyNetwork,
          _conditions(connected: false, transports: {'mobile'}),
        ),
        isFalse,
      );
    });

    test('evaluate reports explicit blocks and ready times', () {
      final now = DateTime(2026, 1, 10, 12);
      final last = now.subtract(const Duration(hours: 25));
      final schedule = _schedule(
        nextEligibleAt: now.subtract(const Duration(minutes: 1)),
      );

      expect(
        NetworkSyncSchedulePolicy.evaluate(
          schedule: _schedule(enabled: false),
          now: now,
          lastSuccessfulLibrarySyncAt: last,
          conditions: _conditions(),
        ).block,
        NetworkSyncScheduleBlock.disabled,
      );
      expect(
        NetworkSyncSchedulePolicy.evaluate(
          schedule: schedule,
          now: now,
          lastSuccessfulLibrarySyncAt: null,
          conditions: _conditions(),
        ).block,
        NetworkSyncScheduleBlock.noCompletedLibrarySync,
      );
      expect(
        NetworkSyncSchedulePolicy.evaluate(
          schedule: schedule,
          now: now,
          lastSuccessfulLibrarySyncAt: last,
          conditions: _conditions(),
          serverExists: false,
        ).block,
        NetworkSyncScheduleBlock.disabled,
      );
      expect(
        NetworkSyncSchedulePolicy.evaluate(
          schedule: _schedule(suspensionReason: 'auth'),
          now: now,
          lastSuccessfulLibrarySyncAt: last,
          conditions: _conditions(),
        ).block,
        NetworkSyncScheduleBlock.suspended,
      );
      final pending = NetworkSyncSchedulePolicy.evaluate(
        schedule: schedule,
        now: now,
        lastSuccessfulLibrarySyncAt: last,
        conditions: _conditions(),
        hasPendingScope: true,
      );
      expect(pending.block, NetworkSyncScheduleBlock.pendingScope);
      expect(
        pending.nextCheckAt,
        now.add(NetworkSyncSchedulePolicy.conditionRecheckDelay),
      );

      final future = now.add(const Duration(hours: 2));
      final notDue = NetworkSyncSchedulePolicy.evaluate(
        schedule: _schedule(nextEligibleAt: future),
        now: now,
        lastSuccessfulLibrarySyncAt: last,
        conditions: _conditions(),
      );
      expect(notDue.block, NetworkSyncScheduleBlock.notYetDue);
      expect(notDue.nextCheckAt, future);

      expect(
        NetworkSyncSchedulePolicy.evaluate(
          schedule: schedule,
          now: now,
          lastSuccessfulLibrarySyncAt: last,
          conditions: _conditions(connected: false),
        ).block,
        NetworkSyncScheduleBlock.offline,
      );
      expect(
        NetworkSyncSchedulePolicy.evaluate(
          schedule: schedule,
          now: now,
          lastSuccessfulLibrarySyncAt: last,
          conditions: _conditions(transports: {'mobile'}),
        ).block,
        NetworkSyncScheduleBlock.wifiOrEthernetRequired,
      );
      expect(
        NetworkSyncSchedulePolicy.evaluate(
          schedule: _schedule(requiresCharging: true),
          now: now,
          lastSuccessfulLibrarySyncAt: last,
          conditions: _conditions(charging: false),
        ).block,
        NetworkSyncScheduleBlock.chargingRequired,
      );
      final ready = NetworkSyncSchedulePolicy.evaluate(
        schedule: _schedule(requiresCharging: true),
        now: now,
        lastSuccessfulLibrarySyncAt: last,
        conditions: _conditions(charging: true),
      );
      expect(ready.allowed, isTrue);
      expect(ready.block, isNull);
    });

    test('initial eligibility clamps missed intervals to now', () {
      final now = DateTime(2026, 2, 1, 12);
      expect(
        NetworkSyncSchedulePolicy.initialNextEligibleAt(
          lastSuccessfulSyncAt: now.subtract(const Duration(hours: 10)),
          intervalHours: 6,
          now: now,
        ),
        now,
      );
      expect(
        NetworkSyncSchedulePolicy.initialNextEligibleAt(
          lastSuccessfulSyncAt: now.subtract(const Duration(hours: 1)),
          intervalHours: 6,
          now: now,
        ),
        now.add(const Duration(hours: 5)),
      );
      expect(
        NetworkSyncSchedulePolicy.initialNextEligibleAt(
          lastSuccessfulSyncAt: null,
          intervalHours: 12,
          now: now,
        ),
        now,
      );
    });

    test('failure backoff grows and is capped by interval', () {
      expect(
        NetworkSyncSchedulePolicy.failureBackoff(1, 24),
        const Duration(minutes: 15),
      );
      expect(
        NetworkSyncSchedulePolicy.failureBackoff(2, 24),
        const Duration(hours: 1),
      );
      expect(
        NetworkSyncSchedulePolicy.failureBackoff(3, 24),
        const Duration(hours: 3),
      );
      expect(
        NetworkSyncSchedulePolicy.failureBackoff(4, 24),
        const Duration(hours: 6),
      );
      expect(
        NetworkSyncSchedulePolicy.failureBackoff(99, 6),
        const Duration(hours: 6),
      );
      expect(
        NetworkSyncSchedulePolicy.isTransientScheduleFailure('timeout'),
        isTrue,
      );
      expect(
        NetworkSyncSchedulePolicy.isTransientScheduleFailure('auth'),
        isFalse,
      );
      expect(
        NetworkSyncSchedulePolicy.isScheduleSuspendingFailure('auth'),
        isTrue,
      );
      expect(
        NetworkSyncSchedulePolicy.isScheduleSuspendingFailure('emptyLibrary'),
        isTrue,
      );
      expect(
        NetworkSyncSchedulePolicy.isScheduleSuspendingFailure('permissionDenied'),
        isFalse,
      );
    });
  });

  group('NetworkSyncScheduleRepository', skip: findIsarCoreLibrary() == null, () {
    final corePath = findIsarCoreLibrary();
    late Directory tempDir;
    late Isar isar;
    late NetworkSyncScheduleRepository repo;

    setUpAll(() async {
      Isar.initializeIsarCore(libraries: {Abi.current(): corePath!});
      tempDir = await Directory.systemTemp.createTemp('flick_schedule_repo_');
      isar = await Isar.open(
        [NetworkSyncScheduleEntitySchema, NetworkSyncCheckpointEntitySchema],
        directory: tempDir.path,
        name: 'network_sync_schedule_test',
      );
    });

    setUp(() async {
      await isar.writeTxn(() => isar.clear());
      repo = NetworkSyncScheduleRepository(isar: isar);
    });

    tearDownAll(() async {
      await isar.close();
      await tempDir.delete(recursive: true);
    });

    Future<void> writeCheckpoint(
      DateTime lastSuccess, {
      bool complete = true,
      bool zeroGuard = false,
    }) async {
      final checkpoint = NetworkSyncCheckpointEntity()
        ..serverId = 1
        ..protocol = 'webdav'
        ..configFingerprint = 'fp'
        ..generation = 1
        ..complete = complete
        ..lastSuccessfulSyncAt = lastSuccess
        ..zeroGuardPending = zeroGuard;
      await isar.writeTxn(
        () => isar.networkSyncCheckpointEntitys.put(checkpoint),
      );
    }

    test('manual default and enabling requires a completed library sync', () async {
      expect(await repo.getSchedule(1), isNull);
      await expectLater(
        repo.saveSettings(serverId: 1, enabled: true),
        throwsA(isA<NetworkSyncScheduleRequiresSyncException>()),
      );
      await writeCheckpoint(DateTime.now(), complete: false);
      expect(await repo.lastSuccessfulLibrarySyncAt(1), isNull);
      await expectLater(
        repo.saveSettings(serverId: 1, enabled: true),
        throwsA(isA<NetworkSyncScheduleRequiresSyncException>()),
      );
      final disabled = await repo.saveSettings(
        serverId: 1,
        enabled: false,
        intervalHours: 12,
        wifiOnly: false,
        requiresCharging: true,
      );
      expect(disabled.enabled, isFalse);
      expect(disabled.intervalHours, 12);
      expect(disabled.wifiOnly, isFalse);
      expect(disabled.requiresCharging, isTrue);
      expect(await repo.getEnabledSchedules(), isEmpty);
    });

    test('enable computes eligibility, enforces interval and keeps settings', () async {
      final now = DateTime(2026, 3, 1, 12);
      await writeCheckpoint(now.subtract(const Duration(hours: 1)));
      final enabled = await repo.saveSettings(
        serverId: 1,
        enabled: true,
        intervalHours: 6,
        wifiOnly: true,
        requiresCharging: true,
        now: now,
      );
      expect(enabled.enabled, isTrue);
      expect(enabled.intervalHours, 6);
      expect(enabled.wifiOnly, isTrue);
      expect(enabled.requiresCharging, isTrue);
      expect(enabled.nextEligibleAt, now.add(const Duration(hours: 5)));
      expect(
        (await repo.getEnabledSchedules()).map((s) => s.serverId),
        [1],
      );

      final updated = await repo.saveSettings(
        serverId: 1,
        enabled: true,
        intervalHours: 99,
        wifiOnly: false,
        requiresCharging: false,
        now: now,
      );
      expect(updated.intervalHours, 24);
      expect(updated.wifiOnly, isFalse);
      expect(updated.requiresCharging, isFalse);
      // Existing earlier nextEligibleAt is preserved while still enabled.
      expect(updated.nextEligibleAt, now.add(const Duration(hours: 5)));

      final disabled = await repo.saveSettings(
        serverId: 1,
        enabled: false,
        now: now,
      );
      expect(disabled.enabled, isFalse);
      expect(disabled.nextEligibleAt, isNull);
      expect(disabled.suspensionReason, isNull);
      expect(disabled.consecutiveFailures, 0);
    });

    test('manual library success resets failures, suspension and interval', () async {
      final now = DateTime(2026, 3, 1, 12);
      await writeCheckpoint(now.subtract(const Duration(hours: 30)));
      await repo.saveSettings(serverId: 1, enabled: true, intervalHours: 12, now: now);
      await repo.noteScheduledOutcome(serverId: 1, succeeded: false, failureCode: 'auth', now: now);
      expect((await repo.getSchedule(1))!.suspensionReason, 'auth');

      await repo.noteManualLibrarySuccess(1, now: now);
      final reset = await repo.getSchedule(1);
      expect(reset!.suspensionReason, isNull);
      expect(reset.consecutiveFailures, 0);
      expect(reset.nextEligibleAt, now.add(const Duration(hours: 12)));
    });

    test('scheduled outcomes apply backoff, suspension and system deferral', () async {
      final now = DateTime(2026, 3, 1, 12);
      await writeCheckpoint(now.subtract(const Duration(hours: 30)));
      await repo.saveSettings(serverId: 1, enabled: true, intervalHours: 24, now: now);

      await repo.noteScheduledOutcome(
        serverId: 1,
        succeeded: false,
        failureCode: 'timeout',
        now: now,
      );
      var row = (await repo.getSchedule(1))!;
      expect(row.consecutiveFailures, 1);
      expect(row.nextEligibleAt, now.add(const Duration(minutes: 15)));

      await repo.noteScheduledOutcome(
        serverId: 1,
        succeeded: false,
        failureCode: 'timeout',
        now: now.add(const Duration(minutes: 15)),
      );
      row = (await repo.getSchedule(1))!;
      expect(row.consecutiveFailures, 2);
      expect(
        row.nextEligibleAt,
        now.add(const Duration(minutes: 15)).add(const Duration(hours: 1)),
      );

      await repo.noteScheduledOutcome(
        serverId: 1,
        succeeded: false,
        systemInterrupted: true,
        now: now.add(const Duration(hours: 2)),
      );
      row = (await repo.getSchedule(1))!;
      expect(row.consecutiveFailures, 2);
      expect(
        row.nextEligibleAt,
        now.add(const Duration(hours: 2)).add(const Duration(minutes: 15)),
      );

      await repo.noteScheduledOutcome(
        serverId: 1,
        succeeded: false,
        userCancelled: true,
        now: now.add(const Duration(hours: 3)),
      );
      row = (await repo.getSchedule(1))!;
      expect(row.consecutiveFailures, 2);
      expect(
        row.nextEligibleAt,
        now.add(const Duration(hours: 3)).add(const Duration(hours: 24)),
      );

      await repo.noteScheduledOutcome(
        serverId: 1,
        succeeded: true,
        now: now.add(const Duration(hours: 4)),
      );
      row = (await repo.getSchedule(1))!;
      expect(row.consecutiveFailures, 0);
      expect(
        row.nextEligibleAt,
        now.add(const Duration(hours: 4)).add(const Duration(hours: 24)),
      );

      await repo.noteScheduledOutcome(
        serverId: 1,
        succeeded: false,
        failureCode: 'emptyLibrary',
        now: now,
      );
      row = (await repo.getSchedule(1))!;
      expect(row.suspensionReason, 'emptyLibrary');
      expect(row.nextEligibleAt, isNull);

      // Deferral is ignored while suspended; resume clears and re-eligibles.
      await repo.deferUntil(1, now.add(const Duration(hours: 5)), now: now);
      expect((await repo.getSchedule(1))!.nextEligibleAt, isNull);
      final resumed = await repo.resume(1, now: now);
      expect(resumed!.suspensionReason, isNull);
      expect(resumed.nextEligibleAt, now);
      expect(resumed.consecutiveFailures, 0);
    });

    test('deferUntil, delete and markScheduledAttemptStarted persist safely', () async {
      final now = DateTime(2026, 3, 1, 12);
      await writeCheckpoint(now.subtract(const Duration(hours: 30)));
      await repo.saveSettings(serverId: 1, enabled: true, now: now);
      final until = now.add(const Duration(minutes: 15));
      await repo.markScheduledAttemptStarted(1, now);
      await repo.deferUntil(1, until, now: now);
      var row = (await repo.getSchedule(1))!;
      expect(row.lastScheduledAttemptAt, now);
      expect(row.nextEligibleAt, until);

      await repo.deleteSchedule(1);
      expect(await repo.getSchedule(1), isNull);
      await repo.saveSettings(serverId: 2, enabled: false, now: now);
      await repo.deleteAllSchedules();
      expect(await repo.getSchedule(2), isNull);
    });
  });
}
