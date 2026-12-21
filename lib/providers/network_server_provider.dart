import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database.dart';
import '../services/network_connection/connection_result.dart';
import '../services/network_connection/network_connection_service.dart';
import '../services/network_server_management_service.dart';
import 'network_sync_provider.dart';

final networkConnectionServiceProvider = Provider<NetworkConnectionService>(
  (ref) => NetworkConnectionService(),
);

/// Connectivity, sign-in and library-access health for one configured server.
/// Auto-disposed with the screen that watches it; invalidate after edits or a
/// manual re-check. The entity is used as the family key so a configuration
/// change starts a fresh probe instead of reusing an old destination result.
final networkServerConnectionProvider =
    FutureProvider.autoDispose.family<NetworkConnectionResult, NetworkServerEntity>(
      (ref, server) {
        final service = ref.watch(networkConnectionServiceProvider);
        return service.check(server);
      },
    );

class NetworkServerSummaryBundle {
  const NetworkServerSummaryBundle({
    required this.library,
    required this.storage,
  });

  final NetworkServerLibrarySummary library;
  final NetworkServerStorageSummary storage;
}

final networkServerManagementServiceProvider =
    Provider<NetworkServerManagementService>(
      (ref) => NetworkServerManagementService(),
    );

/// Combined library counts and on-device storage for one server. Rebuilds
/// when that server's sync finishes so counts stay aligned with the library.
final networkServerSummaryProvider =
    FutureProvider.autoDispose.family<NetworkServerSummaryBundle, int>((
      ref,
      serverId,
    ) async {
      ref.watch(
        networkSyncProvider.select((state) => state.jobFor(serverId)?.status),
      );
      final management = ref.watch(networkServerManagementServiceProvider);
      final library = await management.loadLibrarySummary(serverId);
      final storage = await management.loadStorageSummary(serverId);
      return NetworkServerSummaryBundle(library: library, storage: storage);
    });
