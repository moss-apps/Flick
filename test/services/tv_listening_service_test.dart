import 'dart:async';

import 'package:flick/services/tv_listening_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('test/tv_listening');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  Map<String, Object?> waitingState() => <String, Object?>{
    'supported': true,
    'phase': 'waiting',
    'active': true,
    'port': 43210,
    'token': '12345678',
    'addresses': <String>['192.168.1.25'],
    'peer': null,
    'routeName': null,
    'wiredOutputName': 'USB DAC',
    'frames': 0,
    'underruns': 0,
    'bufferMs': 0,
    'connectedSeconds': 0,
    'error': null,
  };

  Map<String, Object?> stoppedState() => <String, Object?>{
    'supported': true,
    'phase': 'stopped',
    'active': false,
  };

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  Future<void> preparePlayback() async {}

  test('formats the endpoint and pairing code', () {
    expect(
      formatTvListeningEndpoint('192.168.1.25', 43210),
      '192.168.1.25:43210',
    );
    expect(formatTvListeningEndpoint(null, 43210), '');
    expect(formatTvListeningEndpoint('fd00::42', 43210), '[fd00::42]:43210');
    expect(formatTvListeningEndpoint('192.168.1.25', 0), '');
    expect(formatTvPairingCode('12345678'), '1234 5678');
    expect(formatTvPairingCode(' 12345678 '), '1234 5678');
    expect(formatTvPairingCode(null), '');
  });

  test('initialize publishes the native stopped state', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'getTvListeningState');
      return stoppedState();
    });
    final service = TvListeningService.forTesting(channel: channel);
    addTearDown(service.dispose);

    await service.initialize();

    expect(service.status.value.supported, isTrue);
    expect(service.status.value.phase, 'stopped');
    expect(service.status.value.active, isFalse);
    expect(service.blocksLocalPlayback, isFalse);
  });

  test('start publishes waiting state and blocks local playback', () async {
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return switch (call.method) {
        'getTvListeningState' => stoppedState(),
        'startTvListening' => waitingState(),
        _ => throw PlatformException(code: 'unexpected'),
      };
    });
    final service = TvListeningService.forTesting(channel: channel);
    addTearDown(service.dispose);

    await service.start(prepareLocalPlayback: preparePlayback);

    expect(calls, <String>['getTvListeningState', 'startTvListening']);
    final status = service.status.value;
    expect(status.active, isTrue);
    expect(status.phase, 'waiting');
    expect(status.endpoint, '192.168.1.25:43210');
    expect(status.pairingCode, '1234 5678');
    expect(status.wiredOutputName, 'USB DAC');
    expect(service.blocksLocalPlayback, isTrue);
  });

  test('stop clears active state after the native stop', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      return switch (call.method) {
        'startTvListening' => waitingState(),
        'stopTvListening' => stoppedState(),
        'getTvListeningState' => stoppedState(),
        _ => throw PlatformException(code: 'unexpected'),
      };
    });
    final service = TvListeningService.forTesting(channel: channel);
    addTearDown(service.dispose);

    await service.start(prepareLocalPlayback: preparePlayback);
    await service.stop();

    expect(service.status.value.active, isFalse);
    expect(service.status.value.phase, 'stopped');
    expect(service.blocksLocalPlayback, isFalse);
  });

  test('missing plugin falls back to unsupported stopped state', () async {
    final service = TvListeningService.forTesting(
      channel: const MethodChannel('test/tv_listening_missing'),
    );
    addTearDown(service.dispose);

    await service.initialize();

    expect(service.status.value.supported, isFalse);
    expect(service.status.value.phase, 'stopped');
    expect(service.status.value.active, isFalse);
  });

  test('a failed refresh keeps the last known active state', () async {
    var failRefresh = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'startTvListening') return waitingState();
      if (failRefresh) throw PlatformException(code: 'temporarily_unavailable');
      return stoppedState();
    });
    final service = TvListeningService.forTesting(channel: channel);
    addTearDown(service.dispose);

    await service.start(prepareLocalPlayback: preparePlayback);
    failRefresh = true;
    await service.refresh();

    expect(service.status.value.active, isTrue);
    expect(service.status.value.phase, 'waiting');
    expect(service.blocksLocalPlayback, isTrue);
  });

  test(
    'reserves playback before handoff and coalesces a second start',
    () async {
      final preparing = Completer<void>();
      final released = Completer<void>();
      var nativeStarts = 0;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'getTvListeningState') return stoppedState();
        expect(call.method, 'startTvListening');
        nativeStarts++;
        return waitingState();
      });
      final service = TvListeningService.forTesting(channel: channel);
      addTearDown(service.dispose);

      final start = service.start(
        prepareLocalPlayback: () {
          preparing.complete();
          return released.future;
        },
      );
      await preparing.future;
      expect(service.blocksLocalPlayback, isTrue);
      expect(nativeStarts, 0);

      final duplicate = service.start(
        prepareLocalPlayback: () async => fail('handoff already in progress'),
      );
      released.complete();
      await Future.wait([start, duplicate]);
      expect(nativeStarts, 1);
      expect(service.blocksLocalPlayback, isTrue);
    },
  );

  test(
    'a failed handoff releases playback without starting native audio',
    () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'getTvListeningState');
        return stoppedState();
      });
      final service = TvListeningService.forTesting(channel: channel);
      addTearDown(service.dispose);

      await expectLater(
        service.start(
          prepareLocalPlayback: () async => throw StateError('handoff failed'),
        ),
        throwsStateError,
      );
      expect(service.blocksLocalPlayback, isFalse);
    },
  );
}
