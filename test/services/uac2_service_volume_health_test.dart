import 'package:flutter_test/flutter_test.dart';
import 'package:flick/services/uac2_service.dart';

void main() {
  group('hardware volume health', () {
    test('native success stays healthy when the route read is stale', () async {
      var volumeReads = 0;
      var refreshes = 0;
      var muteReads = 0;
      final messages = <String>[];

      final healthy = await Uac2Service.evaluateHardwareVolumeHealth(
        readNativeResult: () async => 1,
        readVolume: () async {
          volumeReads++;
          return null;
        },
        refreshRouteStatus: () async {
          refreshes++;
        },
        readMute: () async {
          muteReads++;
        },
        log: messages.add,
      );

      expect(healthy, isTrue);
      expect(volumeReads, 2);
      expect(refreshes, 1);
      expect(muteReads, 1);
      expect(messages, hasLength(1));
    });

    test('route refresh recovers a transient stale volume read', () async {
      var volumeReads = 0;

      final healthy = await Uac2Service.evaluateHardwareVolumeHealth(
        readNativeResult: () async => 1,
        readVolume: () async {
          volumeReads++;
          return volumeReads == 1 ? null : 0.5;
        },
        refreshRouteStatus: () async {},
        readMute: () async {},
        log: (_) {},
      );

      expect(healthy, isTrue);
      expect(volumeReads, 2);
    });

    test('native control failure is still unhealthy', () async {
      var volumeReads = 0;
      var refreshes = 0;

      final healthy = await Uac2Service.evaluateHardwareVolumeHealth(
        readNativeResult: () async => 0,
        readVolume: () async {
          volumeReads++;
          return 0.5;
        },
        refreshRouteStatus: () async {
          refreshes++;
        },
        readMute: () async {},
        log: (_) {},
      );

      expect(healthy, isFalse);
      expect(volumeReads, 0);
      expect(refreshes, 0);
    });

    test('unavailable native result is ignored', () async {
      var volumeReads = 0;

      final healthy = await Uac2Service.evaluateHardwareVolumeHealth(
        readNativeResult: () async => -1,
        readVolume: () async {
          volumeReads++;
          return 0.5;
        },
        refreshRouteStatus: () async {},
        readMute: () async {},
        log: (_) {},
      );

      expect(healthy, isNull);
      expect(volumeReads, 0);
    });
  });
}
