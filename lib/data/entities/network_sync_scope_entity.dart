import 'package:isar_community/isar.dart';

part 'network_sync_scope_entity.g.dart';

/// Persisted per-server sync scope. Empty root lists with `isEntire` true mean
/// the whole server is in scope. A pending selection is only published by the
/// atomic sync finalizer after a complete authoritative walk.
@collection
class NetworkSyncScopeEntity {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  late int serverId;

  bool activeIsEntire = true;
  List<String> activeRootIds = [];

  bool hasPendingScope = false;
  bool pendingIsEntire = true;
  List<String> pendingRootIds = [];

  /// Monotonic revision incremented whenever active or pending scope changes.
  int revision = 0;

  DateTime? updatedAt;
}
