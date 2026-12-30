import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flick/services/lastfm/lastfm_models.dart';
import 'package:flick/services/lastfm/lastfm_scrobble_queue.dart';
import 'package:flick/services/lastfm/lastfm_scrobble_service.dart';
import 'package:flick/services/listenbrainz/listenbrainz_models.dart';
import 'package:flick/services/listenbrainz/listenbrainz_scrobble_queue.dart';
import 'package:flick/services/listenbrainz/listenbrainz_scrobble_service.dart';

class _FakeLastFmService extends Fake implements LastFmScrobbleService {
  bool active = false;
  bool fail = false;
  final batches = <List<ScrobbleEntry>>[];

  @override
  Future<bool> hasActiveSession() async => active;

  @override
  Future<void> scrobbleBatch(List<ScrobbleEntry> entries) async {
    if (fail) throw Exception('offline');
    batches.add(entries);
  }
}

class _FakeListenBrainzService extends Fake
    implements ListenBrainzScrobbleService {
  bool active = false;
  bool fail = false;
  final batches = <List<ListenBrainzListenEntry>>[];

  @override
  Future<bool> hasActiveSession() async => active;

  @override
  Future<void> scrobbleBatch(List<ListenBrainzListenEntry> entries) async {
    if (fail) throw Exception('offline');
    batches.add(entries);
  }
}

const _lastFmEntry = ScrobbleEntry(
  artist: 'Artist',
  track: 'Track',
  timestamp: 1700000000,
  durationSeconds: 180,
);

const _listenBrainzEntry = ListenBrainzListenEntry(
  artistName: 'Artist',
  trackName: 'Track',
  listenedAt: 1700000000,
  durationSeconds: 180,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Last.fm queue submission gate', () {
    test(
      'disabled or disconnected queue refuses enqueue and discards stale entries',
      () async {
        SharedPreferences.setMockInitialValues({
          'lastfm_scrobble_queue_v1': jsonEncode([_lastFmEntry.toJson()]),
        });
        final service = _FakeLastFmService();
        final queue = LastFmScrobbleQueue(
          service: service,
          canSubmit: () async => false,
        );

        expect(await queue.enqueue(_lastFmEntry), isFalse);
        await queue.flush();

        expect(await queue.pendingCount, 0);
        expect(service.batches, isEmpty);
      },
    );

    test(
      'missing stored session is enforced without an injected callback',
      () async {
        final service = _FakeLastFmService();
        final queue = LastFmScrobbleQueue(service: service);

        expect(await queue.enqueue(_lastFmEntry), isFalse);
        expect(await queue.pendingCount, 0);
      },
    );

    test(
      'offline failure with enabled session keeps entries for retry',
      () async {
        final service = _FakeLastFmService()
          ..active = true
          ..fail = true;
        final queue = LastFmScrobbleQueue(service: service);

        expect(await queue.enqueue(_lastFmEntry), isTrue);
        await expectLater(queue.flush(), throwsException);

        expect(await queue.pendingCount, 1);
        expect(service.batches, isEmpty);

        service.fail = false;
        await queue.flush();
        expect(await queue.pendingCount, 0);
        expect(service.batches.single, hasLength(1));
      },
    );

    test('clear discards pending entries', () async {
      final service = _FakeLastFmService()..active = true;
      final queue = LastFmScrobbleQueue(service: service);
      await queue.enqueue(_lastFmEntry);

      await queue.clear();

      expect(await queue.pendingCount, 0);
    });
  });

  group('ListenBrainz queue submission gate', () {
    test(
      'disabled or disconnected queue refuses enqueue and discards stale entries',
      () async {
        SharedPreferences.setMockInitialValues({
          'listenbrainz_scrobble_queue_v1': jsonEncode([
            _listenBrainzEntry.toJson(),
          ]),
        });
        final service = _FakeListenBrainzService();
        final queue = ListenBrainzScrobbleQueue(
          service: service,
          canSubmit: () async => false,
        );

        expect(await queue.enqueue(_listenBrainzEntry), isFalse);
        await queue.flush();

        expect(await queue.pendingCount, 0);
        expect(service.batches, isEmpty);
      },
    );

    test(
      'missing stored token is enforced without an injected callback',
      () async {
        final service = _FakeListenBrainzService();
        final queue = ListenBrainzScrobbleQueue(service: service);

        expect(await queue.enqueue(_listenBrainzEntry), isFalse);
        expect(await queue.pendingCount, 0);
      },
    );

    test(
      'offline failure with enabled token keeps entries for retry',
      () async {
        final service = _FakeListenBrainzService()
          ..active = true
          ..fail = true;
        final queue = ListenBrainzScrobbleQueue(service: service);

        expect(await queue.enqueue(_listenBrainzEntry), isTrue);
        await expectLater(queue.flush(), throwsException);

        expect(await queue.pendingCount, 1);
        expect(service.batches, isEmpty);

        service.fail = false;
        await queue.flush();
        expect(await queue.pendingCount, 0);
        expect(service.batches.single, hasLength(1));
      },
    );

    test('clear discards pending entries', () async {
      final service = _FakeListenBrainzService()..active = true;
      final queue = ListenBrainzScrobbleQueue(service: service);
      await queue.enqueue(_listenBrainzEntry);

      await queue.clear();

      expect(await queue.pendingCount, 0);
    });
  });
}
