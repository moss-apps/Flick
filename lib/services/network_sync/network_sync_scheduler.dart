import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar_community/isar.dart';

import '../../data/database.dart';
import '../../data/repositories/network_sync_repository.dart';
import '../../data/repositories/network_sync_schedule_repository.dart';
import '../../providers/network_sync_provider.dart';
import 'network_sync_models.dart';
import 'schedule_policy.dart';

/// Bridge to the Android JobScheduler used for opt-in background library
/// syncs, plus the Dart-side scheduler that evaluates per-server conditions.
///
/// The native side is deliberately a thin wake-up/constraint layer: Dart owns
/// the persisted schedule rows, strict Wi-Fi/Ethernet/VPN policy, global sync
/// coordinator queue and retry/backoff decisions.
class NetworkSyncScheduler {
  NetworkSyncScheduler({
    MethodChannel? channel,
    Isar? isar,
    NetworkSyncScheduleRepository? repository,
    DateTime Function()? clock,
  }) : _channelOverride = channel,
       _injectedIsar = isar,
       _injectedRepository = repository,
       _clock = clock;

  static final NetworkSyncScheduler instance = NetworkSyncScheduler();

  static const String channelName =
      'com.mossapps.flick/network_sync_background';

  final MethodChannel? _channelOverride;
  final Isar? _injectedIsar;
  final NetworkSyncScheduleRepository? _injectedRepository;
  final DateTime Function()? _clock;

  MethodChannel get _channel =>
      _channelOverride ?? const MethodChannel(channelName);

  bool _callbacksRegistered = false;
  bool _runningDue = false;

  DateTime get _now => _clock?.call() ?? DateTime.now();

  Isar? get _isar {
    if (_injectedIsar != null) return _injectedIsar;
    return Database.isOpen ? Database.instance : null;
  }

  NetworkSyncScheduleRepository? get _repository {
    if (_injectedRepository != null) return _injectedRepository;
    final isar = _isar;
    return isar == null ? null : NetworkSyncScheduleRepository(isar: isar);
  }

  /// Registers the Dart methods Android invokes for background wakes and UI
  /// attachment. Safe to call once from `main()`.
  void registerMethodCallHandlers({
    required Future<void> Function(int? runId) onStartScheduledSync,
    required Future<void> Function() onInterruptScheduledSync,
    required void Function() onAttachUi,
  }) {
    if (_callbacksRegistered) return;
    _callbacksRegistered = true;
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'startScheduledSync':
          final args = call.arguments;
          final runId = args is Map && args['runId'] is num
              ? (args['runId'] as num).toInt()
              : null;
          unawaited(onStartScheduledSync(runId));
          return true;
        case 'interruptScheduledSync':
          unawaited(onInterruptScheduledSync());
          return true;
        case 'attachUi':
          onAttachUi();
          return true;
        default:
          throw MissingPluginException(
            'Unknown network sync background method ${call.method}',
          );
      }
    });
  }

  /// Returns `background` when Android started this engine for a scheduled
  /// sync, otherwise `ui`. Missing plugins (tests, unsupported platforms) are
  /// treated as a normal UI launch.
  Future<String> consumeLaunchMode() async {
    try {
      final mode = await _channel.invokeMethod<String>('consumeLaunchMode');
      return mode == 'background' ? 'background' : 'ui';
    } on MissingPluginException {
      return 'ui';
    } on PlatformException {
      return 'ui';
    }
  }

  Future<void> markUiAttached() async {
    try {
      await _channel.invokeMethod<void>('markUiAttached');
    } on MissingPluginException {
      // Non-Android / test environment.
    } on PlatformException {
      // Best effort: the UI is already attached.
    }
  }

  /// Strict connectivity/charging snapshot. Any platform failure is treated as
  /// offline (fail closed) so scheduled Wi-Fi-only syncs never accidentally
  /// run over unknown or metered links.
  Future<NetworkSyncConditionSnapshot> readConditions() async {
    try {
      final raw = await _channel.invokeMapMethod<Object?, Object?>(
        'readConditions',
      );
      if (raw == null) {
        return const NetworkSyncConditionSnapshot(isConnected: false);
      }
      final transports = <String>{};
      final rawTransports = raw['transports'];
      if (rawTransports is List) {
        for (final item in rawTransports) {
          final value = item?.toString().toLowerCase();
          if (value != null && value.isNotEmpty) transports.add(value);
        }
      }
      return NetworkSyncConditionSnapshot(
        isConnected: raw['connected'] == true,
        transports: transports,
        hasVpn: raw['vpn'] == true,
        isCharging: raw['charging'] == true,
      );
    } on MissingPluginException {
      return const NetworkSyncConditionSnapshot(isConnected: false);
    } on PlatformException {
      return const NetworkSyncConditionSnapshot(isConnected: false);
    }
  }

  Future<void> notifyJobFinished({int? runId}) async {
    try {
      await _channel.invokeMethod<void>('jobFinished', {'runId': ?runId});
    } on MissingPluginException {
      // Test/non-Android environment.
    } on PlatformException {
      // The JobService may already have been torn down.
    }
  }

  /// Recomputes the earliest due enabled schedule and asks Android to schedule
  /// (or cancel) the one-shot background wake-up job.
  Future<void> notifySchedulesChanged() async {
    try {
      await rescheduleFromDatabase();
    } catch (_) {
      // Scheduling is best-effort; the in-app coordinator still works.
    }
  }

  Future<void> rescheduleFromDatabase() async {
    final isar = _isar;
    final repo = _repository;
    if (isar == null || repo == null) return;
    final schedules = await repo.getEnabledSchedules();
    DateTime? earliest;
    var activeCount = 0;
    var allWifiOnly = true;
    var allRequireCharging = true;
    final now = _now;
    for (final schedule in schedules) {
      if (schedule.suspensionReason != null) continue;
      final server = await isar.networkServerEntitys.get(schedule.serverId);
      if (server == null) continue;
      final lastSuccess = await repo.lastSuccessfulLibrarySyncAt(
        schedule.serverId,
      );
      if (lastSuccess == null) continue;
      var due = schedule.nextEligibleAt ?? now;
      if (due.isBefore(now)) due = now;
      if (earliest == null || due.isBefore(earliest)) earliest = due;
      activeCount++;
      if (!schedule.wifiOnly) allWifiOnly = false;
      if (!schedule.requiresCharging) allRequireCharging = false;
    }
    if (activeCount == 0) {
      allWifiOnly = true;
      allRequireCharging = false;
    }
    try {
      await _channel.invokeMethod<void>('reschedule', {
        'enabledCount': activeCount,
        'earliestDueAtMs': earliest?.millisecondsSinceEpoch,
        'wifiOnly': allWifiOnly,
        'requiresCharging': allRequireCharging,
      });
    } on MissingPluginException {
      // Test/non-Android environment.
    } on PlatformException {
      // JobScheduler may reject constraints for an unusual network state;
      // the schedule remains persisted in Isar and will be rescheduled later.
    }
  }

  /// Runs every scheduled server that is due and satisfies its conditions.
  /// Called by Android when the background job fires (headless or attached to
  /// the running UI engine).
  Future<void> runDueScheduledSync({
    required ProviderContainer container,
    int? runId,
  }) async {
    if (_runningDue) {
      await notifyJobFinished(runId: runId);
      return;
    }
    _runningDue = true;
    try {
      final isar = _isar;
      final repo = _repository;
      if (isar == null || repo == null) return;
      final now = _now;
      final schedules = await repo.getEnabledSchedules();
      if (schedules.isEmpty) {
        await rescheduleFromDatabase();
        return;
      }
      final conditions = await readConditions();
      final syncRepo = NetworkSyncRepository(isar: isar);
      final coordinator = container.read(networkSyncProvider.notifier);
      for (final schedule in schedules) {
        final server = await isar.networkServerEntitys.get(schedule.serverId);
        if (server == null) continue;
        final lastSuccess = await repo.lastSuccessfulLibrarySyncAt(
          schedule.serverId,
        );
        final scope = await syncRepo.getScopeEntity(schedule.serverId);
        final decision = NetworkSyncSchedulePolicy.evaluate(
          schedule: schedule,
          now: now,
          lastSuccessfulLibrarySyncAt: lastSuccess,
          conditions: conditions,
          hasPendingScope: scope?.hasPendingScope ?? false,
          serverExists: true,
        );
        if (decision.allowed) {
          final snapshot = await coordinator.enqueue(
            schedule.serverId,
            mode: NetworkSyncMode.automatic,
            trigger: NetworkSyncTrigger.scheduled,
          );
          if (snapshot != null &&
              snapshot.status.isActive &&
              snapshot.trigger != NetworkSyncTrigger.scheduled) {
            // A user-initiated run for this server is already active; let it
            // finish and re-check in 15 minutes instead of spinning.
            await repo.deferUntil(
              schedule.serverId,
              now.add(NetworkSyncSchedulePolicy.conditionRecheckDelay),
              now: now,
            );
          }
        } else if (decision.nextCheckAt != null &&
            (decision.block == NetworkSyncScheduleBlock.offline ||
                decision.block == NetworkSyncScheduleBlock.pendingScope ||
                decision.block ==
                    NetworkSyncScheduleBlock.wifiOrEthernetRequired ||
                decision.block == NetworkSyncScheduleBlock.chargingRequired)) {
          await repo.deferUntil(
            schedule.serverId,
            decision.nextCheckAt!,
            now: now,
          );
        }
      }
      await coordinator.waitForIdle();
    } finally {
      try {
        await notifyJobFinished(runId: runId);
      } finally {
        _runningDue = false;
        await notifySchedulesChanged();
      }
    }
  }

  /// Cooperatively cancels a scheduled run when Android stops the job.
  Future<void> interruptForSystem({
    required ProviderContainer container,
  }) async {
    try {
      final coordinator = container.read(networkSyncProvider.notifier);
      await coordinator.interruptScheduledForSystem();
      await coordinator.waitForScheduledIdle();
    } catch (_) {
      // Best effort when the process is being torn down.
    } finally {
      await notifySchedulesChanged();
    }
  }
}
