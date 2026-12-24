import 'dart:async';
import 'dart:collection';
import 'dart:ffi';
import 'dart:io';

import 'package:flick/data/database.dart';
import 'package:flick/data/repositories/network_sync_repository.dart';
import 'package:flick/data/repositories/network_sync_schedule_repository.dart';
import 'package:flick/providers/connectivity_provider.dart';
import 'package:flick/providers/network_sync_provider.dart';
import 'package:flick/services/network_sync/network_sync_models.dart';
import 'package:flick/services/network_sync/runner.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/isar_core_test_helper.dart';

class _TestConnectivityNotifier extends ConnectivityNotifier {
  @override
  ConnectivityStatus build() => ConnectivityStatus.online;

  @override
  Future<bool> refresh() async => true;
}

class _RunCall {
  const _RunCall({
    required this.serverId,
    required this.generation,
    required this.trigger,
    required this.requestedMode,
  });

  final int serverId;
  final int generation;
  final NetworkSyncTrigger trigger;
  final NetworkSyncMode requestedMode;
}

class _FakeRunner implements NetworkSyncRunner {
  _FakeRunner(this.repo);

  final NetworkSyncRepository repo;
  final List<_RunCall> calls = [];
  final Queue<Completer<void>> _gates = Queue<Completer<void>>();
  Completer<void>? _activeGate;
  NetworkSyncStatus resultStatus = NetworkSyncStatus.success;
  String? failureCode;

  void pauseNext() => _gates.add(Completer<void>());

  void releaseNext() {
    final gate =
        _activeGate ?? (_gates.isNotEmpty ? _gates.removeFirst() : null);
    if (gate != null && !gate.isCompleted) gate.complete();
  }

  @override
  Future<NetworkSyncJobSnapshot> run({
    required NetworkServerEntity server,
    required NetworkSyncJobEntity queuedJob,
    required void Function(NetworkSyncJobSnapshot snapshot) onUpdate,
  }) async {
    final trigger = NetworkSyncTrigger.parse(queuedJob.trigger);
    calls.add(
      _RunCall(
        serverId: server.id,
        generation: queuedJob.generation,
        trigger: trigger,
        requestedMode: NetworkSyncMode.parse(
          queuedJob.requestedMode ?? queuedJob.mode,
        ),
      ),
    );
    final started = await repo.startJob(
      server.id,
      queuedJob.generation,
      mode: queuedJob.requestedMode ?? queuedJob.mode,
      configFingerprint: NetworkSyncRepository.configFingerprint(server),
    );
    if (_gates.isNotEmpty) {
      final gate = _gates.removeFirst();
      _activeGate = gate;
      await gate.future;
      _activeGate = null;
    }
    final done = await repo.finishJob(
      server.id,
      queuedJob.generation,
      resultStatus,
      failureCode: failureCode,
      effectiveMode: resultStatus == NetworkSyncStatus.success
          ? NetworkSyncMode.automatic
          : null,
      reconciliation: resultStatus == NetworkSyncStatus.success
          ? NetworkSyncReconciliation.authoritativeInventory
          : null,
    );
    final snapshot = NetworkSyncRepository.jobToSnapshot(
      done ?? started ?? queuedJob,
    );
    onUpdate(snapshot);
    return snapshot;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final core = findIsarCoreLibrary();
  if (core == null) return;

  late Directory directory;

  Future<void> waitForCondition(
    bool Function() condition, {
    Duration timeout = const Duration(seconds: 5),
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (!condition()) {
      if (DateTime.now().isAfter(deadline)) {
        fail('Timed out waiting for condition');
      }
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  NetworkServerEntity server(int id) => NetworkServerEntity()
    ..id = id
    ..label = 'Server $id'
    ..protocol = 'jellyfin'
    ..baseUrl = 'https://server$id.example.com'
    ..username = 'user$id';

  Future<void> writeCompletedCheckpoint(
    NetworkServerEntity s, {
    DateTime? lastSuccess,
  }) async {
    final row = NetworkSyncCheckpointEntity()
      ..serverId = s.id
      ..protocol = s.protocol
      ..configFingerprint = NetworkSyncRepository.configFingerprint(s)
      ..generation = 1
      ..complete = true
      ..lastSuccessfulSyncAt =
          lastSuccess ?? DateTime.now().subtract(const Duration(hours: 30));
    await Database.instance.writeTxn(
      () => Database.instance.networkSyncCheckpointEntitys.put(row),
    );
  }

  setUpAll(() async {
    Isar.initializeIsarCore(libraries: {Abi.current(): core});
    directory = await Directory.systemTemp.createTemp(
      'flick_sync_coordinator_test_',
    );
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
    SharedPreferences.setMockInitialValues({});
    await Database.instance.writeTxn(() => Database.instance.clear());
  });

  tearDownAll(() async {
    await Database.close();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    messenger.setMockMethodCallHandler(pathProvider, null);
    await directory.delete(recursive: true);
  });

  Future<
    (
      ProviderContainer,
      NetworkSyncCoordinator,
      _FakeRunner,
      NetworkSyncScheduleRepository,
    )
  >
  harness() async {
    final isar = Database.instance;
    final repo = NetworkSyncRepository(isar: isar);
    final scheduleRepo = NetworkSyncScheduleRepository(isar: isar);
    final runner = _FakeRunner(repo);
    final coordinator = NetworkSyncCoordinator(
      isar: isar,
      repository: repo,
      runner: runner,
      scheduleRepository: scheduleRepo,
      onSyncCommitted: (_) async {},
    );
    final container = ProviderContainer(
      overrides: [
        connectivityProvider.overrideWith(_TestConnectivityNotifier.new),
        networkSyncProvider.overrideWith(() => coordinator),
      ],
    );
    addTearDown(container.dispose);
    container.read(networkSyncProvider);
    return (
      container,
      container.read(networkSyncProvider.notifier),
      runner,
      scheduleRepo,
    );
  }

  test(
    'scheduled enqueue requires enabled, unsuspended schedule and no pending scope',
    () async {
      final (container, coordinator, runner, scheduleRepo) = await harness();
      final s = server(1);
      await Database.instance.writeTxn(
        () => Database.instance.networkServerEntitys.put(s),
      );
      await writeCompletedCheckpoint(s);

      // No schedule row: manual default blocks scheduled work.
      expect(
        await coordinator.enqueue(1, trigger: NetworkSyncTrigger.scheduled),
        isNull,
      );
      expect(runner.calls, isEmpty);

      await scheduleRepo.saveSettings(
        serverId: 1,
        enabled: true,
        intervalHours: 24,
      );
      await scheduleRepo.noteScheduledOutcome(
        serverId: 1,
        succeeded: false,
        failureCode: 'auth',
      );
      expect(
        await coordinator.enqueue(1, trigger: NetworkSyncTrigger.scheduled),
        isNull,
      );
      expect(runner.calls, isEmpty);

      await scheduleRepo.resume(1);
      await NetworkSyncRepository(
        isar: Database.instance,
      ).setPendingScope(1, isEntire: false, rootIds: ['folder']);
      expect(
        await coordinator.enqueue(1, trigger: NetworkSyncTrigger.scheduled),
        isNull,
      );
      expect(runner.calls, isEmpty);
      expect(await repoJobExists(1), isFalse);
    },
  );

  test(
    'queued scheduled work upgrades to manual and coalesces duplicate mode',
    () async {
      final (container, coordinator, runner, scheduleRepo) = await harness();
      final active = server(1);
      final queued = server(2);
      await Database.instance.writeTxn(() async {
        await Database.instance.networkServerEntitys.putAll([active, queued]);
      });
      await writeCompletedCheckpoint(queued);
      await scheduleRepo.saveSettings(
        serverId: 2,
        enabled: true,
        intervalHours: 24,
      );

      runner.pauseNext();
      await coordinator.enqueue(1, mode: NetworkSyncMode.automatic);
      await waitForCondition(() => runner.calls.length == 1);

      await coordinator.enqueue(2, trigger: NetworkSyncTrigger.scheduled);
      var job = await NetworkSyncRepository(
        isar: Database.instance,
      ).getJobEntity(2);
      expect(job!.trigger, 'scheduled');
      expect(job.requestedMode, 'automatic');
      expect(job.mode, 'automatic');

      await coordinator.enqueue(
        2,
        mode: NetworkSyncMode.full,
        trigger: NetworkSyncTrigger.manual,
      );
      job = await NetworkSyncRepository(
        isar: Database.instance,
      ).getJobEntity(2);
      expect(job!.trigger, 'manual');
      expect(job.requestedMode, 'full');
      expect(job.mode, 'full');
      expect(coordinator.state.queue.where((id) => id == 2), hasLength(1));

      runner.releaseNext();
      await coordinator.waitForIdle();
      final queuedRun = runner.calls.firstWhere((c) => c.serverId == 2);
      expect(queuedRun.trigger, NetworkSyncTrigger.manual);
      expect(queuedRun.requestedMode, NetworkSyncMode.full);
      expect(runner.calls.where((c) => c.serverId == 2), hasLength(1));
    },
  );

  test(
    'manual request during running scheduled work runs as a deferred manual sync',
    () async {
      final (container, coordinator, runner, scheduleRepo) = await harness();
      final s = server(1);
      await Database.instance.writeTxn(
        () => Database.instance.networkServerEntitys.put(s),
      );
      await writeCompletedCheckpoint(s);
      await scheduleRepo.saveSettings(
        serverId: 1,
        enabled: true,
        intervalHours: 24,
      );

      runner.pauseNext();
      await coordinator.enqueue(1, trigger: NetworkSyncTrigger.scheduled);
      await waitForCondition(() => runner.calls.length == 1);

      await coordinator.enqueue(
        1,
        mode: NetworkSyncMode.full,
        trigger: NetworkSyncTrigger.manual,
      );
      expect(runner.calls, hasLength(1));
      runner.releaseNext();
      await coordinator.waitForIdle();

      expect(runner.calls, hasLength(2));
      expect(runner.calls[0].trigger, NetworkSyncTrigger.scheduled);
      expect(runner.calls[1].trigger, NetworkSyncTrigger.manual);
      expect(runner.calls[1].requestedMode, NetworkSyncMode.full);
    },
  );

  test(
    'scheduled auth failure suspends automation while manual success resets it',
    () async {
      final (container, coordinator, runner, scheduleRepo) = await harness();
      final s = server(1);
      await Database.instance.writeTxn(
        () => Database.instance.networkServerEntitys.put(s),
      );
      await writeCompletedCheckpoint(s);
      await scheduleRepo.saveSettings(
        serverId: 1,
        enabled: true,
        intervalHours: 12,
      );

      runner.resultStatus = NetworkSyncStatus.failed;
      runner.failureCode = 'auth';
      await coordinator.enqueue(1, trigger: NetworkSyncTrigger.scheduled);
      await coordinator.waitForIdle();
      var schedule = (await scheduleRepo.getSchedule(1))!;
      expect(schedule.suspensionReason, 'auth');
      expect(schedule.nextEligibleAt, isNull);
      final history = await NetworkSyncRepository(
        isar: Database.instance,
      ).getHistory(1);
      expect(history, hasLength(1));
      expect(history.single.trigger, 'scheduled');
      expect(history.single.status, 'failed');
      expect(history.single.failureCode, 'auth');

      // Suspended automation does not enqueue another scheduled run; the
      // existing terminal snapshot is returned without changing the job.
      await coordinator.enqueue(1, trigger: NetworkSyncTrigger.scheduled);
      expect(runner.calls, hasLength(1));
      expect(
        (await NetworkSyncRepository(
          isar: Database.instance,
        ).getJobEntity(1))!.generation,
        1,
      );

      // A manual library sync is allowed and resets the schedule.
      runner.resultStatus = NetworkSyncStatus.success;
      runner.failureCode = null;
      await coordinator.enqueue(1, trigger: NetworkSyncTrigger.manual);
      await coordinator.waitForIdle();
      schedule = (await scheduleRepo.getSchedule(1))!;
      expect(schedule.suspensionReason, isNull);
      expect(schedule.consecutiveFailures, 0);
      expect(schedule.nextEligibleAt, isNotNull);
      expect(runner.calls, hasLength(2));
      expect(runner.calls.last.trigger, NetworkSyncTrigger.manual);
    },
  );

  test(
    'cancelling queued scheduled work pushes it to the next interval',
    () async {
      final (container, coordinator, runner, scheduleRepo) = await harness();
      final active = server(1);
      final queued = server(2);
      await Database.instance.writeTxn(() async {
        await Database.instance.networkServerEntitys.putAll([active, queued]);
      });
      await writeCompletedCheckpoint(queued);
      await scheduleRepo.saveSettings(
        serverId: 2,
        enabled: true,
        intervalHours: 6,
      );
      final beforeCancel = DateTime.now();

      runner.pauseNext();
      await coordinator.enqueue(1, mode: NetworkSyncMode.automatic);
      await waitForCondition(() => runner.calls.length == 1);
      await coordinator.enqueue(2, trigger: NetworkSyncTrigger.scheduled);
      await waitForCondition(() => coordinator.state.queue.contains(2));

      expect(await coordinator.cancel(2), isTrue);
      final job = await NetworkSyncRepository(
        isar: Database.instance,
      ).getJobEntity(2);
      expect(job!.status, 'cancelled');
      final schedule = (await scheduleRepo.getSchedule(2))!;
      expect(schedule.consecutiveFailures, 0);
      expect(
        schedule.nextEligibleAt!.isAfter(
          beforeCancel
              .add(const Duration(hours: 6))
              .subtract(const Duration(minutes: 1)),
        ),
        isTrue,
      );
      final history = await NetworkSyncRepository(
        isar: Database.instance,
      ).getHistory(2);
      expect(history, hasLength(1));
      expect(history.single.status, 'cancelled');
      expect(history.single.trigger, 'scheduled');

      runner.releaseNext();
      await coordinator.waitForIdle();
    },
  );
}

Future<bool> repoJobExists(int serverId) async {
  final job = await NetworkSyncRepository(
    isar: Database.instance,
  ).getJobEntity(serverId);
  return job != null;
}
