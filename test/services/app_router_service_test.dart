import 'dart:async';

import 'package:flick/services/app_router_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _channel = MethodChannel('flick/app-router-test');
const _source = AppRouterSource(
  packageName: 'org.example.music',
  label: 'Music',
);
const _stopped = <String, Object?>{
  'supported': true,
  'ownsUsb': false,
  'phase': 'stopped',
};
const _capturing = <String, Object?>{
  'supported': true,
  'ownsUsb': true,
  'phase': 'capturing',
  'active': true,
  'sourcePackage': 'org.example.music',
  'sourceLabel': 'Music',
  'deviceName': '/dev/usb/dac',
  'dacSampleRate': 48000,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late AppRouterService router;
  late Map<String, Object?> native;
  late List<MethodCall> calls;
  Future<Object?> Function(MethodCall)? override;

  Future<void> start({Future<void> Function()? prepare}) => router.start(
    source: _source,
    deviceName: '/dev/usb/dac',
    hardwareVolume: 0.25,
    prepareLocalPlayback: prepare ?? () async {},
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    native = Map.of(_stopped);
    calls = [];
    override = null;
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      final handler = override;
      if (handler != null) return handler(call);
      switch (call.method) {
        case 'getAppRouterState':
          return Map.of(native);
        case 'startAppRouter':
          native = Map.of(_capturing);
          return Map.of(native);
        case 'stopAppRouter':
          native = Map.of(_stopped);
          return null;
        case 'listAppRouterApps':
          return [
            {'packageName': _source.packageName, 'label': _source.label},
          ];
      }
      throw MissingPluginException();
    });
    router = AppRouterService.forTesting(channel: _channel);
  });

  tearDown(() {
    router.dispose();
    messenger.setMockMethodCallHandler(_channel, null);
  });

  test('off by default; initialization never starts capture', () async {
    await router.initialize();
    expect(router.enabled.value, isFalse);
    expect(router.silencePhoneOutput.value, isFalse);
    expect(router.status.value.phoneOutputSilenced, isFalse);
    expect(router.blocksLocalPlayback, isFalse);
    expect(calls.map((call) => call.method), ['getAppRouterState']);
    await expectLater(start(), throwsStateError);
    expect(calls.where((call) => call.method == 'startAppRouter'), isEmpty);
  });

  test('saved availability never restarts a previous session', () async {
    SharedPreferences.setMockInitialValues({
      'app_router_enabled': true,
      'app_router_silence_phone_output': true,
    });
    await router.initialize();
    expect(router.enabled.value, isTrue);
    expect(router.silencePhoneOutput.value, isTrue);
    expect(router.blocksLocalPlayback, isFalse);
    expect(calls.map((call) => call.method), ['getAppRouterState']);
  });

  test('recovers service ownership after Flutter restarts', () async {
    native = Map.of(_capturing);
    await router.initialize();
    expect(router.blocksLocalPlayback, isTrue);
    expect(router.status.value.sourceLabel, 'Music');
    expect(router.status.value.dacSampleRate, 48000);
    await expectLater(start(), throwsStateError);
  });

  test(
    'silencing is configuration only and never changes DAC volume',
    () async {
      await router.initialize();
      await router.setSilencePhoneOutput(true);
      expect(router.silencePhoneOutput.value, isTrue);
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getBool('app_router_silence_phone_output'), isTrue);
      expect(router.status.value.phoneOutputSilenced, isFalse);
      expect(calls.map((call) => call.method), ['getAppRouterState']);
      await router.setSilencePhoneOutput(false);
      expect(preferences.getBool('app_router_silence_phone_output'), isFalse);
    },
  );

  test('silencing cannot be reconfigured during an owned session', () async {
    native = {..._capturing, 'phoneOutputSilenced': true};
    await router.initialize();
    expect(router.status.value.phoneOutputSilenced, isTrue);
    await expectLater(router.setSilencePhoneOutput(true), throwsStateError);
    expect(router.silencePhoneOutput.value, isFalse);
    await router.stop();
    expect(router.status.value.phoneOutputSilenced, isFalse);
  });

  test('unsupported Android cannot prepare or start output', () async {
    native = {'supported': false};
    await router.setEnabled(true);
    var prepared = false;
    await expectLater(
      start(prepare: () async => prepared = true),
      throwsStateError,
    );
    expect(prepared, isFalse);
    expect(calls.where((call) => call.method == 'startAppRouter'), isEmpty);
  });

  test('reserves output before awaiting local engine disposal', () async {
    await router.initialize();
    await router.setEnabled(true);
    final preparing = Completer<void>();
    final disposeEngine = Completer<void>();
    final started = start(
      prepare: () {
        expect(router.blocksLocalPlayback, isTrue);
        preparing.complete();
        return disposeEngine.future;
      },
    );
    await preparing.future;
    await expectLater(router.setSilencePhoneOutput(true), throwsStateError);
    expect(router.status.value.phase, 'preparing');
    expect(calls.where((call) => call.method == 'startAppRouter'), isEmpty);
    await expectLater(start(), throwsStateError);
    disposeEngine.complete();
    await started;
    expect(router.blocksLocalPlayback, isTrue);
    expect(router.status.value.active, isTrue);
    expect(
      calls.singleWhere((call) => call.method == 'startAppRouter').arguments,
      {
        'packageName': 'org.example.music',
        'deviceName': '/dev/usb/dac',
        'restoreVolume': 0.25,
      },
    );
    // Only controls and snapshots cross the Flutter channel, never PCM.
    expect(
      calls.every(
        (call) => {'getAppRouterState', 'startAppRouter'}.contains(call.method),
      ),
      isTrue,
    );
  });

  test('stop cancels handoff without starting native capture', () async {
    await router.initialize();
    await router.setEnabled(true);
    final preparing = Completer<void>();
    final disposeEngine = Completer<void>();
    final started = start(
      prepare: () {
        preparing.complete();
        return disposeEngine.future;
      },
    );
    await preparing.future;
    await router.stop();
    // Output cannot be reused until the old engine has finished disposing.
    expect(router.blocksLocalPlayback, isTrue);
    disposeEngine.complete();
    await started;
    expect(router.blocksLocalPlayback, isFalse);
    expect(calls.where((call) => call.method == 'startAppRouter'), isEmpty);
  });

  test('disabling stops capture; enabling again does not resume', () async {
    await router.initialize();
    await router.setEnabled(true);
    await start();
    await router.setEnabled(false);
    expect(router.blocksLocalPlayback, isFalse);
    expect(router.enabled.value, isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('app_router_enabled'), isFalse);
    await router.setEnabled(true);
    expect(
      calls.where((call) => call.method == 'startAppRouter'),
      hasLength(1),
    );
    expect(calls.where((call) => call.method == 'stopAppRouter'), hasLength(1));
  });

  test(
    'handoff failure never opens capture and releases reservation',
    () async {
      await router.initialize();
      await router.setEnabled(true);
      await expectLater(
        start(prepare: () async => throw StateError('Engine still owns USB')),
        throwsStateError,
      );
      expect(router.blocksLocalPlayback, isFalse);
      expect(calls.where((call) => call.method == 'startAppRouter'), isEmpty);
    },
  );

  test('denied consent does not resume local playback', () async {
    await router.initialize();
    await router.setEnabled(true);
    override = (call) async => Map.of(_stopped);
    var prepared = 0;
    await start(
      prepare: () async {
        prepared++;
      },
    );
    expect(prepared, 1);
    expect(router.blocksLocalPlayback, isFalse);
    expect(router.status.value.active, isFalse);
  });

  test(
    'revocation releases reservation only after native reports release',
    () async {
      await router.initialize();
      await router.setEnabled(true);
      await start();
      native = {..._capturing, 'phase': 'stopping', 'active': false};
      await router.refresh();
      expect(router.blocksLocalPlayback, isTrue);
      native = {..._stopped, 'phase': 'error', 'error': 'Consent revoked'};
      await router.refresh();
      expect(router.blocksLocalPlayback, isFalse);
      expect(router.status.value.error, 'Consent revoked');
    },
  );

  test('failed and missing native queries retain ownership', () async {
    await router.initialize();
    await router.setEnabled(true);
    await start();
    override = (_) async => throw PlatformException(code: 'QUERY_FAILED');
    await router.refresh();
    expect(router.blocksLocalPlayback, isTrue);
    override = (_) async => throw MissingPluginException();
    await router.refresh();
    expect(router.blocksLocalPlayback, isTrue);
  });

  test(
    'retains completed diagnostics on stopped and missing-plugin queries',
    () async {
      native = {
        ..._stopped,
        'diagnostics': {
          'lastSession': {
            'sourceLabel': 'Music',
            'stopReason': 'usb_disconnected',
            'underruns': 5,
            'droppedSamples': 8,
            'elapsedMs': 60000,
          },
        },
      };
      await router.initialize();
      expect(router.blocksLocalPlayback, isFalse);
      final last = router.status.value.diagnostics.lastSession!;
      expect(last.stopReason, 'usb_disconnected');
      expect(last.underruns, 5);
      override = (_) async => throw MissingPluginException();
      await router.refresh();
      expect(router.status.value.diagnostics.lastSession, same(last));
      expect(router.blocksLocalPlayback, isFalse);
      expect(
        calls.where((call) => call.method != 'getAppRouterState'),
        isEmpty,
      );
    },
  );

  test(
    'live telemetry becomes a last-session report without retaining ownership',
    () async {
      final session = <String, Object?>{
        'sourceLabel': 'Music',
        'elapsedMs': 30000,
        'underruns': 4,
        'droppedSamples': 6,
        'nativeStatsAvailable': true,
      };
      native = {
        ..._capturing,
        'diagnostics': {'currentSession': session},
      };
      await router.initialize();
      expect(router.status.value.diagnostics.currentSession!.underruns, 4);
      native = {
        ..._stopped,
        'diagnostics': {
          'lastSession': {...session, 'stopReason': 'capture_revoked'},
        },
      };
      await router.refresh();
      expect(router.blocksLocalPlayback, isFalse);
      expect(router.status.value.diagnostics.currentSession, isNull);
      expect(router.status.value.diagnostics.lastSession!.droppedSamples, 6);
      expect(
        router.status.value.diagnostics.lastSession!.stopReason,
        'capture_revoked',
      );
    },
  );

  test(
    'uncertain start response fails closed until release is confirmed',
    () async {
      await router.initialize();
      await router.setEnabled(true);
      override = (_) async => throw PlatformException(code: 'CHANNEL_FAILED');
      await expectLater(start(), throwsA(isA<PlatformException>()));
      expect(router.blocksLocalPlayback, isTrue);
      override = null;
      await router.refresh();
      expect(router.blocksLocalPlayback, isFalse);
    },
  );

  test('a stale pre-start query cannot release a new USB owner', () async {
    await router.initialize();
    await router.setEnabled(true);
    final staleReply = Completer<Object?>();
    final queryStarted = Completer<void>();
    override = (call) async {
      if (!queryStarted.isCompleted && call.method == 'getAppRouterState') {
        queryStarted.complete();
        return staleReply.future;
      }
      return Map.of(_capturing);
    };
    final staleQuery = router.refresh();
    await queryStarted.future;
    await start();
    staleReply.complete(Map.of(_stopped));
    await staleQuery;
    expect(router.blocksLocalPlayback, isTrue);
    expect(router.status.value.active, isTrue);
  });

  test('invalid hardware volume cannot prepare output', () async {
    await router.initialize();
    await router.setEnabled(true);
    for (final level in [-1.0, 1.1, double.nan, double.infinity]) {
      await expectLater(
        router.start(
          source: _source,
          deviceName: '/dev/usb/dac',
          hardwareVolume: level,
          prepareLocalPlayback: () async => fail('Must not dispose output'),
        ),
        throwsArgumentError,
      );
    }
  });

  test(
    'missing native implementation is unavailable, not an auto-start',
    () async {
      override = (_) async => throw MissingPluginException();
      await router.initialize();
      expect(router.status.value.supported, isFalse);
      expect(router.blocksLocalPlayback, isFalse);
      expect(await router.listSources(), isEmpty);
    },
  );
}
