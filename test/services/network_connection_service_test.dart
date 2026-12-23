import 'dart:async';

import 'package:flick/data/database.dart';
import 'package:flick/services/library_scanner_service.dart' show ScanProgress;
import 'package:flick/services/network_connection/connection_result.dart';
import 'package:flick/services/network_connection/network_connection_service.dart';
import 'package:flick/services/network_sync/context.dart';
import 'package:flick/services/network_transfer_service.dart';
import 'package:flick/services/network_sync/failure.dart';
import 'package:flick/services/sources/network_source_service.dart';
import 'package:flutter_test/flutter_test.dart';

NetworkServerEntity _server({String protocol = 'subsonic'}) {
  return NetworkServerEntity()
    ..id = 1
    ..label = 'Home'
    ..protocol = protocol
    ..baseUrl = 'https://music.example.com';
}

class _FakeSource extends NetworkSourceService {
  _FakeSource({
    this.protocol = 'subsonic',
    this.pingResult = true,
    this.error,
    this.result,
    this.failureDetail,
  });

  @override
  final String protocol;

  bool pingResult;
  Object? error;
  NetworkConnectionResult? result;
  String? failureDetail;

  @override
  String get coverScheme => '$protocol-cover://';

  @override
  String? get lastPingError => failureDetail;

  @override
  Future<String?> resolveToken(
    NetworkServerEntity server,
    String password,
  ) async => null;

  @override
  Future<bool> ping(NetworkServerEntity server) async {
    final error = this.error;
    if (error != null) throw error;
    return pingResult;
  }

  @override
  Future<NetworkConnectionResult> diagnoseConnection(
    NetworkServerEntity server,
  ) {
    final result = this.result;
    if (result != null) return Future.value(result);
    return super.diagnoseConnection(server);
  }

  @override
  Future<List<int>> getCoverArt(
    NetworkServerEntity server,
    String marker,
  ) async => const [];

  @override
  Future<String> stream(
    NetworkServerEntity server,
    String remoteId, {
    String? extension,
    void Function(double progress)? onProgress,
    NetworkTransferCancelToken? cancelToken,
    bool durable = false,
  }) async => '';

  @override
  Stream<ScanProgress> syncLibrary(
    NetworkServerEntity server, {
    NetworkSyncContext? context,
  }) => const Stream.empty();
}

void main() {
  test('unsupported protocol fails at the endpoint stage', () async {
    final service = NetworkConnectionService(
      serviceFor: (protocol) => _FakeSource(protocol: protocol),
    );

    final result = await service.check(_server(protocol: 'nope'));

    expect(result.success, isFalse);
    expect(result.failureCode, NetworkSyncFailureCode.invalidResponse);
    expect(result.failedStage, NetworkConnectionStage.endpoint);
    expect(result.authenticated, isFalse);
  });

  test(
    'successful check records elapsed time and all access getters',
    () async {
      final service = NetworkConnectionService(
        serviceFor: (_) => _FakeSource(),
      );

      final result = await service.check(_server());

      expect(result.success, isTrue);
      expect(result.failureCode, isNull);
      expect(result.failedStage, NetworkConnectionStage.complete);
      expect(result.elapsed, greaterThanOrEqualTo(Duration.zero));
      expect(result.reachable, isTrue);
      expect(result.authenticated, isTrue);
      expect(result.libraryAccessible, isTrue);
    },
  );

  test('default diagnoseConnection wraps ping false with SMB detail', () async {
    final source = _FakeSource(pingResult: false, failureDetail: 'SMB fail');
    final service = NetworkConnectionService(serviceFor: (_) => source);

    final result = await service.check(_server(protocol: 'smb'));

    expect(result.success, isFalse);
    expect(result.failureCode, NetworkSyncFailureCode.unreachable);
    expect(result.failedStage, NetworkConnectionStage.connecting);
    expect(result.detail, 'SMB fail');
    expect(result.reachable, isFalse);
  });

  test('auth failures report the authenticating stage', () async {
    final source = _FakeSource(
      error: const NetworkSyncFailure(NetworkSyncFailureCode.auth),
    );
    final service = NetworkConnectionService(serviceFor: (_) => source);

    final result = await service.check(_server());

    expect(result.failureCode, NetworkSyncFailureCode.auth);
    expect(result.failedStage, NetworkConnectionStage.authenticating);
    expect(result.reachable, isTrue);
    expect(result.authenticated, isFalse);
  });

  test(
    'permission failure during library access stays at library stage',
    () async {
      final source = _FakeSource(
        result: NetworkConnectionResult(
          checkedAt: DateTime.now(),
          elapsed: const Duration(milliseconds: 5),
          failureCode: NetworkSyncFailureCode.permissionDenied,
          failedStage: NetworkConnectionStage.library,
        ),
      );
      final service = NetworkConnectionService(serviceFor: (_) => source);

      final result = await service.check(_server());

      expect(result.failureCode, NetworkSyncFailureCode.permissionDenied);
      expect(result.failedStage, NetworkConnectionStage.library);
      expect(result.reachable, isTrue);
      expect(result.authenticated, isTrue);
      expect(result.libraryAccessible, isFalse);
    },
  );

  test('unreachable failures report the connecting stage', () async {
    final source = _FakeSource(
      error: const NetworkSyncFailure(NetworkSyncFailureCode.unreachable),
    );
    final service = NetworkConnectionService(serviceFor: (_) => source);

    final result = await service.check(_server());

    expect(result.failureCode, NetworkSyncFailureCode.unreachable);
    expect(result.failedStage, NetworkConnectionStage.connecting);
    expect(result.reachable, isFalse);
  });

  test('a hung probe produces a typed timeout', () async {
    final completer = Completer<NetworkConnectionResult>();
    final source = _HangingSource(completer);
    final service = NetworkConnectionService(
      timeout: const Duration(milliseconds: 10),
      serviceFor: (_) => source,
    );

    final result = await service.check(_server());
    completer.complete(
      NetworkConnectionResult(
        checkedAt: DateTime.now(),
        elapsed: Duration.zero,
      ),
    );

    expect(result.failureCode, NetworkSyncFailureCode.timeout);
    expect(result.failedStage, NetworkConnectionStage.connecting);
    expect(result.reachable, isFalse);
  });
}

class _HangingSource extends _FakeSource {
  _HangingSource(this.completer);

  final Completer<NetworkConnectionResult> completer;

  @override
  Future<NetworkConnectionResult> diagnoseConnection(
    NetworkServerEntity server,
  ) => completer.future;
}
