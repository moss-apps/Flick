import 'package:flick/services/tv_listening_service.dart';
import 'package:flick/services/uac2_preferences_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.mossapps.flick/tv_listening');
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

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'developer_mode_enabled': true,
    });
  });

  tearDown(() async {
    if (TvListeningService.instance.status.value.active) {
      await TvListeningService.instance.stop();
    }
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('disabling developer mode stops a running TV Listening receiver', () async {
    var active = true;
    var stopCalls = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'getTvListeningState':
          return active ? waitingState() : stoppedState();
        case 'stopTvListening':
          stopCalls++;
          active = false;
          return stoppedState();
        default:
          throw PlatformException(code: 'unexpected', message: call.method);
      }
    });

    await TvListeningService.instance.initialize();
    expect(TvListeningService.instance.status.value.active, isTrue);

    final prefs = Uac2PreferencesService();
    await prefs.setDeveloperModeEnabled(false);

    expect(stopCalls, 1);
    expect(TvListeningService.instance.status.value.active, isFalse);
    expect(await prefs.getDeveloperModeEnabled(), isFalse);
  });

  test('clearing all preferences stops a running TV Listening receiver', () async {
    var active = true;
    var stopCalls = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'getTvListeningState':
          return active ? waitingState() : stoppedState();
        case 'stopTvListening':
          stopCalls++;
          active = false;
          return stoppedState();
        default:
          throw PlatformException(code: 'unexpected', message: call.method);
      }
    });

    await TvListeningService.instance.refresh();
    expect(TvListeningService.instance.status.value.active, isTrue);

    final prefs = Uac2PreferencesService();
    await prefs.clearAllPreferences();

    expect(stopCalls, 1);
    expect(TvListeningService.instance.status.value.active, isFalse);
    expect(await prefs.getDeveloperModeEnabled(), isFalse);
  });
}
