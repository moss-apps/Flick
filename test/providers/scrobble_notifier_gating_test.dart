import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flick/providers/app_preferences_provider.dart';
import 'package:flick/providers/lastfm_provider.dart';
import 'package:flick/providers/listenbrainz_provider.dart';
import 'package:flick/services/app_preferences_service.dart';
import 'package:flick/services/lastfm/lastfm_models.dart';
import 'package:flick/services/lastfm/lastfm_scrobble_queue.dart';
import 'package:flick/services/lastfm/lastfm_scrobble_service.dart';
import 'package:flick/services/listenbrainz/listenbrainz_models.dart';
import 'package:flick/services/listenbrainz/listenbrainz_scrobble_queue.dart';
import 'package:flick/services/listenbrainz/listenbrainz_scrobble_service.dart';

class _LastFmScrobbler extends Fake implements LastFmScrobbleService {
  bool active = false;
  int nowPlayingCalls = 0;
  final batches = <List<ScrobbleEntry>>[];

  @override
  Future<bool> hasActiveSession() async => active;

  @override
  bool isEligibleToScrobble({
    required int trackDurationSeconds,
    required int listenedSeconds,
  }) => true;

  @override
  Future<void> updateNowPlaying(ScrobbleEntry entry) async {
    nowPlayingCalls++;
  }

  @override
  Future<void> scrobbleBatch(List<ScrobbleEntry> entries) async {
    batches.add(entries);
  }
}

class _ListenBrainzScrobbler extends Fake
    implements ListenBrainzScrobbleService {
  bool active = false;
  int nowPlayingCalls = 0;
  final batches = <List<ListenBrainzListenEntry>>[];

  @override
  Future<bool> hasActiveSession() async => active;

  @override
  bool isEligibleToScrobble({
    required int trackDurationSeconds,
    required int listenedSeconds,
  }) => true;

  @override
  Future<void> updateNowPlaying(ListenBrainzListenEntry entry) async {
    nowPlayingCalls++;
  }

  @override
  Future<void> scrobbleBatch(List<ListenBrainzListenEntry> entries) async {
    batches.add(entries);
  }
}

Future<void> _playAndEnd(dynamic notifier) async {
  await notifier.onTrackStarted(
    artist: 'Artist',
    track: 'Track',
    durationSeconds: 180,
  );
  await notifier.onTrackEnded(
    artist: 'Artist',
    track: 'Track',
    listenedSeconds: 120,
    trackDurationSeconds: 180,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'Last.fm tracks and queues nothing while disabled or disconnected',
    () async {
      final scrobbler = _LastFmScrobbler()..active = true;
      final queue = LastFmScrobbleQueue(service: scrobbler);
      final preferences = AppPreferencesService();
      await preferences.setLastFmScrobblingEnabled(false);
      final container = ProviderContainer(
        overrides: [
          appPreferencesServiceProvider.overrideWithValue(preferences),
          lastFmScrobbleServiceProvider.overrideWithValue(scrobbler),
          lastFmScrobbleQueueProvider.overrideWithValue(queue),
        ],
      );
      addTearDown(container.dispose);
      final notifier = container.read(lastFmScrobbleProvider.notifier);

      await _playAndEnd(notifier);
      expect(scrobbler.nowPlayingCalls, 0);
      expect(scrobbler.batches, isEmpty);
      expect(await queue.pendingCount, 0);

      await preferences.setLastFmScrobblingEnabled(true);
      scrobbler.active = false;
      await _playAndEnd(notifier);
      expect(scrobbler.nowPlayingCalls, 0);
      expect(scrobbler.batches, isEmpty);

      scrobbler.active = true;
      await _playAndEnd(notifier);
      expect(scrobbler.nowPlayingCalls, 1);
      expect(scrobbler.batches, hasLength(1));
      expect(await queue.pendingCount, 0);
    },
  );

  test(
    'ListenBrainz tracks and queues nothing while disabled or disconnected',
    () async {
      final scrobbler = _ListenBrainzScrobbler()..active = true;
      final queue = ListenBrainzScrobbleQueue(service: scrobbler);
      final preferences = AppPreferencesService();
      await preferences.setListenBrainzScrobblingEnabled(false);
      final container = ProviderContainer(
        overrides: [
          appPreferencesServiceProvider.overrideWithValue(preferences),
          listenbrainzScrobbleServiceProvider.overrideWithValue(scrobbler),
          listenbrainzScrobbleQueueProvider.overrideWithValue(queue),
        ],
      );
      addTearDown(container.dispose);
      final notifier = container.read(listenBrainzScrobbleProvider.notifier);

      await _playAndEnd(notifier);
      expect(scrobbler.nowPlayingCalls, 0);
      expect(scrobbler.batches, isEmpty);
      expect(await queue.pendingCount, 0);

      await preferences.setListenBrainzScrobblingEnabled(true);
      scrobbler.active = false;
      await _playAndEnd(notifier);
      expect(scrobbler.nowPlayingCalls, 0);
      expect(scrobbler.batches, isEmpty);

      scrobbler.active = true;
      await _playAndEnd(notifier);
      expect(scrobbler.nowPlayingCalls, 1);
      expect(scrobbler.batches, hasLength(1));
      expect(await queue.pendingCount, 0);
    },
  );
}
