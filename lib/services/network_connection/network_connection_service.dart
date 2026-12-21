import '../../data/entities/network_server_entity.dart';
import '../network_sync/failure.dart';
import '../sources/network_source_service.dart';
import 'connection_result.dart';

/// Runs a bounded, user-initiated connection check (transport, sign-in and
/// library access) through the registered protocol service.
class NetworkConnectionService {
  NetworkConnectionService({
    this.timeout = const Duration(seconds: 25),
    NetworkSourceService Function(String protocol)? serviceFor,
  }) : _serviceFor = serviceFor ?? networkSourceServiceFor;

  final Duration timeout;
  final NetworkSourceService Function(String protocol) _serviceFor;

  Future<NetworkConnectionResult> check(NetworkServerEntity server) async {
    final clock = Stopwatch()..start();
    if (!isSupportedNetworkProtocol(server.protocol)) {
      return NetworkConnectionResult(
        checkedAt: DateTime.now(),
        elapsed: clock.elapsed,
        failureCode: NetworkSyncFailureCode.invalidResponse,
        failedStage: NetworkConnectionStage.endpoint,
      );
    }
    try {
      final service = _serviceFor(server.protocol);
      final result = await service
          .diagnoseConnection(server)
          .timeout(timeout, onTimeout: () {
            return NetworkConnectionResult(
              checkedAt: DateTime.now(),
              elapsed: clock.elapsed,
              failureCode: NetworkSyncFailureCode.timeout,
              failedStage: NetworkConnectionStage.connecting,
            );
          });
      return result.copyWith(elapsed: clock.elapsed);
    } catch (error) {
      return connectionFailureFrom(
        error,
        clock: clock,
        stage: NetworkConnectionStage.connecting,
      );
    }
  }
}
