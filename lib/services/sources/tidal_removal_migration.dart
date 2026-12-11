import 'package:isar_community/isar.dart';

import '../../core/utils/app_log.dart';
import '../../data/database.dart';
import '../network_cache_service.dart';
import 'network_credential_store.dart';

/// Removes rows left by the discontinued TIDAL source.
///
/// TIDAL was removed because its unofficial web API and full-track caching are
/// not permitted by TIDAL's developer terms. Existing installs can still hold
/// a `tidal` server row, synced favorites, cached audio, and cached OAuth
/// credentials. Clear them once at startup so the settings UI cannot open a
/// source that no longer has a registered service. Failures are logged and
/// retried on next launch.
class TidalRemovalMigration {
  const TidalRemovalMigration._();

  /// Protocol id written by builds that still shipped the TIDAL source.
  static const _legacyProtocol = 'tidal';

  static Future<void> run({
    Isar? isar,
    NetworkCredentialStore? store,
    NetworkCacheService? cache,
  }) async {
    final db = isar ?? Database.instance;
    final credentials = store ?? NetworkCredentialStore.instance;
    final mediaCache = cache ?? NetworkCacheService();
    final servers = db.networkServerEntitys;

    List<NetworkServerEntity> legacyServers;
    try {
      legacyServers = await servers
          .filter()
          .protocolEqualTo(_legacyProtocol)
          .findAll();
    } catch (e) {
      AppLog.instance.add(
        'TIDAL cleanup could not read servers (${e.runtimeType})',
      );
      return;
    }

    try {
      // Songs can outlive their server row (for example if the server was
      // deleted before this build shipped), so check both independently.
      final legacySongs = await db.songEntitys
          .where()
          .sourceTypeEqualTo(_legacyProtocol)
          .findAll();
      if (legacyServers.isEmpty && legacySongs.isEmpty) return;

      final serverIds = legacyServers.map((server) => server.id).toList();
      // Cache directories are keyed by server id. Include ids recovered from
      // orphaned tracks so their downloads do not linger either.
      final cacheIds = <int>{
        ...serverIds,
        ...legacySongs.map((song) => song.remoteServerId).whereType<int>(),
      };
      // Purge cached full tracks before dropping the rows that identify them.
      // A cache failure must not block the database cleanup.
      for (final id in cacheIds) {
        try {
          await mediaCache.purgeServer(id);
        } catch (e) {
          AppLog.instance.add(
            'TIDAL cleanup could not remove cached audio (${e.runtimeType})',
          );
        }
      }
      final removedSongs = await db.writeTxn(() async {
        var removed = 0;
        for (final id in serverIds) {
          removed += await db.songEntitys
              .where()
              .remoteServerIdEqualTo(id)
              .deleteAll();
        }
        removed += await db.songEntitys
            .where()
            .sourceTypeEqualTo(_legacyProtocol)
            .deleteAll();
        if (serverIds.isNotEmpty) await servers.deleteAll(serverIds);
        return removed;
      });
      for (final server in legacyServers) {
        await credentials.deleteRef(server.credentialRef);
      }
      AppLog.instance.add(
        'Removed ${legacyServers.length} discontinued TIDAL server(s) '
        'and $removedSongs legacy track(s)',
      );
    } catch (e) {
      AppLog.instance.add('TIDAL cleanup failed (${e.runtimeType})');
    }
  }
}
