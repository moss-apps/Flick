import 'package:isar_community/isar.dart';

part 'network_sync_schedule_entity.g.dart';

/// Opt-in automatic sync configuration for one network server.
///
/// Kept separate from [NetworkServerEntity] and its sync checkpoints so
/// schedule state can be reset, suspended or removed without touching server
/// credentials or library reconciliation state. Absence of a row means manual
/// sync only.
@collection
class NetworkSyncScheduleEntity {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  late int serverId;

  bool enabled = false;
  int intervalHours = 24;
  bool wifiOnly = true;
  bool requiresCharging = false;

  DateTime? lastScheduledAttemptAt;
  DateTime? nextEligibleAt;
  int consecutiveFailures = 0;

  /// Non-null while automatic runs are paused pending user action. Values are
  /// stable machine codes (`auth`, `emptyLibrary`), never server messages.
  String? suspensionReason;

  DateTime? updatedAt;
}
