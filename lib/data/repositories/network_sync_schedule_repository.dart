import 'package:isar_community/isar.dart';

import '../../services/network_sync/schedule_policy.dart';
import '../database.dart';

class NetworkSyncScheduleRequiresSyncException implements Exception {
  const NetworkSyncScheduleRequiresSyncException();
}

/// Persistence for opt-in per-server automatic sync schedules.
class NetworkSyncScheduleRepository {
  NetworkSyncScheduleRepository({Isar? isar})
    : _isar = isar ?? Database.instance;

  final Isar _isar;

  bool get isSupported {
    try {
      _isar.collection<NetworkSyncScheduleEntity>();
      return true;
    } on IsarError {
      return false;
    }
  }

  Future<NetworkSyncScheduleEntity?> getSchedule(int serverId) {
    if (!isSupported) return Future.value(null);
    return _isar.networkSyncScheduleEntitys.getByServerId(serverId);
  }

  Stream<NetworkSyncScheduleEntity?> watchSchedule(int serverId) {
    if (!isSupported) return Stream<NetworkSyncScheduleEntity?>.value(null);
    return Database.trackWatcher(
      _isar.networkSyncScheduleEntitys
          .where()
          .serverIdEqualTo(serverId)
          .watch(fireImmediately: true),
    ).asyncMap((_) => getSchedule(serverId));
  }

  Future<List<NetworkSyncScheduleEntity>> getEnabledSchedules() {
    if (!isSupported) return Future.value(const []);
    return _isar.networkSyncScheduleEntitys
        .filter()
        .enabledEqualTo(true)
        .findAll();
  }

  Future<DateTime?> lastSuccessfulLibrarySyncAt(int serverId) async {
    try {
      _isar.collection<NetworkSyncCheckpointEntity>();
    } on IsarError {
      return null;
    }
    final checkpoint = await _isar.networkSyncCheckpointEntitys.getByServerId(
      serverId,
    );
    if (checkpoint == null || !checkpoint.complete) return null;
    return checkpoint.lastSuccessfulSyncAt;
  }

  /// Saves per-server automation settings. Enabling requires a completed prior
  /// library sync. Manual sync remains the default when disabled.
  Future<NetworkSyncScheduleEntity> saveSettings({
    required int serverId,
    required bool enabled,
    int intervalHours = NetworkSyncSchedulePolicy.defaultIntervalHours,
    bool wifiOnly = true,
    bool requiresCharging = false,
    DateTime? now,
  }) async {
    if (!isSupported) {
      throw StateError('networkSyncScheduleSchemaMissing');
    }
    final clock = now ?? DateTime.now();
    final interval = NetworkSyncSchedulePolicy.normalizeInterval(intervalHours);
    DateTime? lastSuccess;
    if (enabled) {
      lastSuccess = await lastSuccessfulLibrarySyncAt(serverId);
      if (lastSuccess == null) {
        throw const NetworkSyncScheduleRequiresSyncException();
      }
    }
    return _isar.writeTxn(() async {
      final existing = await _isar.networkSyncScheduleEntitys.getByServerId(
        serverId,
      );
      final row =
          existing ?? (NetworkSyncScheduleEntity()..serverId = serverId);
      final wasEnabled = row.enabled;
      row
        ..enabled = enabled
        ..intervalHours = interval
        ..wifiOnly = wifiOnly
        ..requiresCharging = requiresCharging
        ..updatedAt = clock;
      if (!enabled) {
        row
          ..nextEligibleAt = null
          ..suspensionReason = null
          ..consecutiveFailures = 0;
      } else if (!wasEnabled || row.suspensionReason == null) {
        if (!wasEnabled) {
          row
            ..suspensionReason = null
            ..consecutiveFailures = 0;
        }
        final intervalBased = NetworkSyncSchedulePolicy.initialNextEligibleAt(
          lastSuccessfulSyncAt: lastSuccess,
          intervalHours: interval,
          now: clock,
        );
        final current = row.nextEligibleAt;
        row.nextEligibleAt = current == null || intervalBased.isBefore(current)
            ? intervalBased
            : current;
      }
      await _isar.networkSyncScheduleEntitys.put(row);
      return row;
    });
  }

  Future<void> markScheduledAttemptStarted(int serverId, DateTime at) async {
    if (!isSupported) return;
    await _isar.writeTxn(() async {
      final row = await _isar.networkSyncScheduleEntitys.getByServerId(
        serverId,
      );
      if (row == null) return;
      row
        ..lastScheduledAttemptAt = at
        ..updatedAt = at;
      await _isar.networkSyncScheduleEntitys.put(row);
    });
  }

  /// Any successful user-initiated library sync resets interval, backoff and
  /// suspension. Playlist-only and scheduled syncs never call this.
  Future<void> noteManualLibrarySuccess(int serverId, {DateTime? now}) async {
    if (!isSupported) return;
    final at = now ?? DateTime.now();
    await _isar.writeTxn(() async {
      final row = await _isar.networkSyncScheduleEntitys.getByServerId(
        serverId,
      );
      if (row == null || !row.enabled) return;
      row
        ..consecutiveFailures = 0
        ..suspensionReason = null
        ..nextEligibleAt = at.add(Duration(hours: row.intervalHours))
        ..updatedAt = at;
      await _isar.networkSyncScheduleEntitys.put(row);
    });
  }

  Future<void> noteScheduledOutcome({
    required int serverId,
    required bool succeeded,
    String? failureCode,
    bool userCancelled = false,
    bool systemInterrupted = false,
    DateTime? now,
  }) async {
    if (!isSupported) return;
    final at = now ?? DateTime.now();
    await _isar.writeTxn(() async {
      final row = await _isar.networkSyncScheduleEntitys.getByServerId(
        serverId,
      );
      if (row == null) return;
      row.updatedAt = at;
      if (succeeded) {
        row
          ..consecutiveFailures = 0
          ..suspensionReason = null
          ..nextEligibleAt = at.add(Duration(hours: row.intervalHours));
      } else if (systemInterrupted) {
        // Android stopped the job (Doze, constraints, timeout). Retry soon
        // without counting a failure or skipping the whole interval.
        row.nextEligibleAt = at.add(const Duration(minutes: 15));
      } else if (userCancelled) {
        // A user cancelling a scheduled run asks for quiet until next period.
        row.nextEligibleAt = at.add(Duration(hours: row.intervalHours));
      } else if (failureCode == 'auth') {
        row
          ..consecutiveFailures = row.consecutiveFailures + 1
          ..suspensionReason = 'auth'
          ..nextEligibleAt = null;
      } else if (failureCode == 'emptyLibrary') {
        row
          ..consecutiveFailures = row.consecutiveFailures + 1
          ..suspensionReason = 'emptyLibrary'
          ..nextEligibleAt = null;
      } else {
        row.consecutiveFailures = row.consecutiveFailures + 1;
        final delay = NetworkSyncSchedulePolicy.failureBackoff(
          row.consecutiveFailures,
          row.intervalHours,
        );
        row.nextEligibleAt = at.add(delay);
      }
      await _isar.networkSyncScheduleEntitys.put(row);
    });
  }

  /// Clears an auth/safety pause and makes the server immediately eligible.
  Future<NetworkSyncScheduleEntity?> resume(
    int serverId, {
    DateTime? now,
  }) async {
    if (!isSupported) return null;
    final at = now ?? DateTime.now();
    return _isar.writeTxn(() async {
      final row = await _isar.networkSyncScheduleEntitys.getByServerId(
        serverId,
      );
      if (row == null || !row.enabled) return row;
      row
        ..suspensionReason = null
        ..consecutiveFailures = 0
        ..nextEligibleAt = at
        ..updatedAt = at;
      await _isar.networkSyncScheduleEntitys.put(row);
      return row;
    });
  }

  /// Records an OS/condition deferral without counting it as a sync failure.
  Future<void> deferUntil(int serverId, DateTime until, {DateTime? now}) async {
    if (!isSupported) return;
    await _isar.writeTxn(() async {
      final row = await _isar.networkSyncScheduleEntitys.getByServerId(
        serverId,
      );
      if (row == null || !row.enabled || row.suspensionReason != null) return;
      row
        ..nextEligibleAt = until
        ..updatedAt = now ?? DateTime.now();
      await _isar.networkSyncScheduleEntitys.put(row);
    });
  }

  Future<void> deleteSchedule(int serverId) async {
    if (!isSupported) return;
    await _isar.writeTxn(() async {
      final row = await _isar.networkSyncScheduleEntitys.getByServerId(
        serverId,
      );
      if (row != null) await _isar.networkSyncScheduleEntitys.delete(row.id);
    });
  }

  Future<void> deleteAllSchedules() async {
    if (!isSupported) return;
    await _isar.writeTxn(() async {
      await _isar.networkSyncScheduleEntitys.clear();
    });
  }
}
