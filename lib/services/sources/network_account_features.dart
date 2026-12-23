import '../../data/entities/network_server_entity.dart';

/// Server-side favorite operations, enabled only by an explicit per-server
/// switch. Implementations must never treat a failed request as a local
/// favorite change.
abstract interface class NetworkFavoriteProvider {
  Future<Set<String>> getFavoriteRemoteIds(NetworkServerEntity server);

  Future<void> setRemoteFavorite(
    NetworkServerEntity server,
    String remoteId, {
    required bool favorite,
  });
}

enum NetworkPlaybackEvent {
  started,
  progress,
  paused,
  resumed,
  stopped,
  completed,
}

/// Playback reporting for an originating network server. Callers emit only
/// real playback transitions, never prefetch/cache activity.
abstract interface class NetworkPlaybackReportingProvider {
  Future<void> reportPlayback(
    NetworkServerEntity server, {
    required String remoteId,
    required NetworkPlaybackEvent event,
    int positionMs = 0,
  });
}
