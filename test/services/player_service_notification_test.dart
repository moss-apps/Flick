import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flick/models/song.dart';
import 'package:flick/services/notification_service.dart';
import 'package:flick/services/player_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'stopped notification stays hidden until playback starts again',
    () async {
      const channel = MethodChannel('com.mossapps.flick/player');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      const song = Song(
        id: 'notification-track',
        title: 'Track',
        artist: 'Artist',
        duration: Duration(minutes: 1),
        fileType: 'WAV',
      );
      final service = NotificationService();
      await service.updateNotification(song: song, isPlaying: true);
      await service.hideNotification();
      await service.updateNotification(song: song, isPlaying: false);
      expect(service.isNotificationVisible, isFalse);
      expect(calls, ['updateNotification', 'hideNotification']);

      await service.updateNotification(song: song, isPlaying: true);
      await service.updateNotification(song: song, isPlaying: false);
      expect(service.isNotificationVisible, isTrue);
      expect(calls, [
        'updateNotification',
        'hideNotification',
        'updateNotification',
        'updateNotification',
      ]);
    },
  );

  group('notificationProgressIntervalForVisibility', () {
    test('keeps 2s progress updates while the app is visible', () {
      expect(
        notificationProgressIntervalForVisibility(true),
        const Duration(seconds: 2),
      );
    });

    test('slows progress updates to 5s while backgrounded or screen-off', () {
      expect(
        notificationProgressIntervalForVisibility(false),
        const Duration(seconds: 5),
      );
    });

    test('slows visible progress updates to 5s in battery saver', () {
      expect(
        notificationProgressIntervalForVisibility(
          true,
          batterySaverActive: true,
        ),
        const Duration(seconds: 5),
      );
      expect(
        notificationProgressIntervalForVisibility(
          false,
          batterySaverActive: true,
        ),
        const Duration(seconds: 5),
      );
      expect(
        notificationProgressIntervalForVisibility(
          true,
          batterySaverActive: false,
        ),
        const Duration(seconds: 2),
      );
    });
  });

  group('shouldSyncNotificationForRepeatOneLoop', () {
    test('returns true when repeat-one wraps from the end to the start', () {
      expect(
        shouldSyncNotificationForRepeatOneLoop(
          loopMode: LoopMode.one,
          sameTrack: true,
          previousPosition: const Duration(minutes: 2, seconds: 58),
          currentPosition: const Duration(milliseconds: 120),
          trackDuration: const Duration(minutes: 3),
        ),
        isTrue,
      );
    });

    test('returns false for normal progress updates on the same track', () {
      expect(
        shouldSyncNotificationForRepeatOneLoop(
          loopMode: LoopMode.one,
          sameTrack: true,
          previousPosition: const Duration(minutes: 1),
          currentPosition: const Duration(minutes: 1, seconds: 2),
          trackDuration: const Duration(minutes: 3),
        ),
        isFalse,
      );
    });

    test('returns false when repeat-one is not active', () {
      expect(
        shouldSyncNotificationForRepeatOneLoop(
          loopMode: LoopMode.all,
          sameTrack: true,
          previousPosition: const Duration(minutes: 2, seconds: 58),
          currentPosition: const Duration(milliseconds: 120),
          trackDuration: const Duration(minutes: 3),
        ),
        isFalse,
      );
    });
  });

  group('shouldTrackReplayFromPlaybackState', () {
    test('tracks progress updates for non-Rust playback', () {
      expect(
        shouldTrackReplayFromPlaybackState(
          usingRustBackend: false,
          previousPosition: const Duration(seconds: 10),
          currentPosition: const Duration(seconds: 11),
        ),
        isTrue,
      );
    });

    test('ignores duplicate playback-state positions', () {
      expect(
        shouldTrackReplayFromPlaybackState(
          usingRustBackend: false,
          previousPosition: const Duration(seconds: 10),
          currentPosition: const Duration(seconds: 10),
        ),
        isFalse,
      );
    });

    test('defers to the dedicated Rust position listener', () {
      expect(
        shouldTrackReplayFromPlaybackState(
          usingRustBackend: true,
          previousPosition: const Duration(seconds: 10),
          currentPosition: const Duration(seconds: 11),
        ),
        isFalse,
      );
    });
  });
}
