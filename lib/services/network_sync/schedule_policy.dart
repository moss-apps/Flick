import '../../data/entities/network_sync_schedule_entity.dart';

/// Sanitized connectivity/charging snapshot supplied by Android.
///
/// [transports] uses lowercase transport names (`wifi`, `ethernet`, `mobile`,
/// `bluetooth`, `usb`, `other`). When a VPN is active, Android reports both the
/// VPN interface and its underlying transports; [hasVpn] is true in that case.
class NetworkSyncConditionSnapshot {
  const NetworkSyncConditionSnapshot({
    required this.isConnected,
    this.transports = const {},
    this.hasVpn = false,
    this.isCharging = false,
  });

  final bool isConnected;
  final Set<String> transports;
  final bool hasVpn;
  final bool isCharging;
}

/// Why an otherwise-enabled schedule cannot start right now.
enum NetworkSyncScheduleBlock {
  disabled,
  noCompletedLibrarySync,
  suspended,
  pendingScope,
  notYetDue,
  offline,
  wifiOrEthernetRequired,
  chargingRequired,
}

class NetworkSyncScheduleDecision {
  const NetworkSyncScheduleDecision._(this.block, this.nextCheckAt);

  const NetworkSyncScheduleDecision.ready({DateTime? nextCheckAt})
    : this._(null, nextCheckAt);

  const NetworkSyncScheduleDecision.blocked(
    NetworkSyncScheduleBlock reason, {
    DateTime? nextCheckAt,
  }) : this._(reason, nextCheckAt);

  final NetworkSyncScheduleBlock? block;
  final DateTime? nextCheckAt;
  bool get allowed => block == null;
}

/// Pure scheduling policy shared by the Android bridge, coordinator and tests.
class NetworkSyncSchedulePolicy {
  const NetworkSyncSchedulePolicy._();

  static const List<int> supportedIntervals = [6, 12, 24];
  static const int defaultIntervalHours = 24;

  /// Short recheck delay when Android's coarse network/charging constraints
  /// cannot express the exact Dart policy (for example VPN underlying wifi).
  static const Duration conditionRecheckDelay = Duration(minutes: 15);

  static int normalizeInterval(int? hours) {
    if (hours != null && supportedIntervals.contains(hours)) return hours;
    return defaultIntervalHours;
  }

  /// Strict Wi-Fi-or-Ethernet check. Unlike download policy, VPN and unknown
  /// transports defer rather than fail open, and metered mobile is never
  /// treated as Wi-Fi merely because another API cannot classify it.
  static bool satisfiesTransport(
    NetworkSyncScheduleEntity schedule,
    NetworkSyncConditionSnapshot snapshot,
  ) {
    if (!snapshot.isConnected) return false;
    if (!schedule.wifiOnly) return true;
    if (snapshot.hasVpn) return false;
    return snapshot.transports.contains('wifi') ||
        snapshot.transports.contains('ethernet');
  }

  static NetworkSyncScheduleBlock? conditionBlock(
    NetworkSyncScheduleEntity schedule,
    NetworkSyncConditionSnapshot snapshot,
  ) {
    if (!satisfiesTransport(schedule, snapshot)) {
      if (!snapshot.isConnected) return NetworkSyncScheduleBlock.offline;
      return NetworkSyncScheduleBlock.wifiOrEthernetRequired;
    }
    if (schedule.requiresCharging && !snapshot.isCharging) {
      return NetworkSyncScheduleBlock.chargingRequired;
    }
    return null;
  }

  static NetworkSyncScheduleDecision evaluate({
    required NetworkSyncScheduleEntity schedule,
    required DateTime now,
    required DateTime? lastSuccessfulLibrarySyncAt,
    required NetworkSyncConditionSnapshot conditions,
    bool hasPendingScope = false,
    bool serverExists = true,
  }) {
    if (!serverExists || !schedule.enabled) {
      return const NetworkSyncScheduleDecision.blocked(
        NetworkSyncScheduleBlock.disabled,
      );
    }
    if (lastSuccessfulLibrarySyncAt == null) {
      return const NetworkSyncScheduleDecision.blocked(
        NetworkSyncScheduleBlock.noCompletedLibrarySync,
      );
    }
    if (schedule.suspensionReason != null) {
      return NetworkSyncScheduleDecision.blocked(
        NetworkSyncScheduleBlock.suspended,
        nextCheckAt: schedule.nextEligibleAt,
      );
    }
    if (hasPendingScope) {
      return NetworkSyncScheduleDecision.blocked(
        NetworkSyncScheduleBlock.pendingScope,
        nextCheckAt: now.add(conditionRecheckDelay),
      );
    }
    final nextEligible = schedule.nextEligibleAt;
    if (nextEligible != null && nextEligible.isAfter(now)) {
      return NetworkSyncScheduleDecision.blocked(
        NetworkSyncScheduleBlock.notYetDue,
        nextCheckAt: nextEligible,
      );
    }
    final condition = conditionBlock(schedule, conditions);
    if (condition != null) {
      return NetworkSyncScheduleDecision.blocked(
        condition,
        nextCheckAt: now.add(conditionRecheckDelay),
      );
    }
    return NetworkSyncScheduleDecision.ready(nextCheckAt: nextEligible ?? now);
  }

  static DateTime initialNextEligibleAt({
    required DateTime? lastSuccessfulSyncAt,
    required int intervalHours,
    required DateTime now,
  }) {
    final interval = Duration(hours: normalizeInterval(intervalHours));
    final anchor = lastSuccessfulSyncAt;
    if (anchor == null) return now;
    final candidate = anchor.add(interval);
    return candidate.isAfter(now) ? candidate : now;
  }

  static Duration failureBackoff(int consecutiveFailures, int intervalHours) {
    const steps = [
      Duration(minutes: 15),
      Duration(hours: 1),
      Duration(hours: 3),
      Duration(hours: 6),
    ];
    final index = (consecutiveFailures - 1).clamp(0, steps.length - 1);
    final cap = Duration(hours: normalizeInterval(intervalHours));
    final step = steps[index];
    return step < cap ? step : cap;
  }

  static bool isTransientScheduleFailure(String? code) {
    switch (code) {
      case 'timeout':
      case 'unreachable':
      case 'rateLimited':
      case 'serverError':
      case 'interrupted':
      case 'incompleteTraversal':
      case 'invalidResponse':
      case 'unknown':
      case 'storage':
        return true;
      default:
        return false;
    }
  }

  static bool isScheduleSuspendingFailure(String? code) =>
      code == 'auth' || code == 'emptyLibrary';
}
