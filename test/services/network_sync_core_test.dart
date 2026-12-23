import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flick/data/database.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/services/network_sync/context.dart';
import 'package:flick/services/network_sync/failure.dart';
import 'package:flick/services/network_sync/network_sync_models.dart';
import 'package:flick/services/network_sync/retry_policy.dart';
import 'package:flutter_test/flutter_test.dart';

SongEntity _song({
  String? source = 'webdav',
  int? serverId = 1,
  String remoteId = 'track-1',
  String? title = 'Server Title',
  String? artist = 'Server Artist',
  int? duration,
  int? sampleRate,
  int? bitDepth,
  int? bitrate,
  int? fileSize = 1000,
}) {
  return SongEntity()
    ..id = 10
    ..filePath = '$source://$serverId/$remoteId'
    ..title = title!
    ..artist = artist!
    ..sourceType = source
    ..remoteServerId = serverId
    ..remoteId = remoteId
    ..durationMs = duration
    ..sampleRate = sampleRate
    ..bitDepth = bitDepth
    ..bitrate = bitrate
    ..fileSize = fileSize
    ..dateAdded = DateTime.utc(2024, 1, 2)
    ..lastModified = DateTime.utc(2024, 1, 3);
}

void main() {
  group('mergeNetworkListing', () {
    test('preserves id, dateAdded, local edits and learned audio metadata', () {
      final existing = _song(title: 'Local Title', duration: 1234, sampleRate: 96000, bitDepth: 24)
        ..id = 42
        ..hasLocalEdits = true;
      final listing = _song(title: 'Remote Title', artist: 'Remote Artist', fileSize: 1000);

      final merged = SongRepository.mergeNetworkListing(listing, existing);

      expect(merged.id, 42);
      expect(merged.dateAdded, DateTime.utc(2024, 1, 2));
      expect(merged.hasLocalEdits, isTrue);
      expect(merged.title, 'Local Title');
      expect(merged.artist, 'Server Artist');
      expect(merged.durationMs, 1234);
      expect(merged.sampleRate, 96000);
      expect(merged.bitDepth, 24);
    });

    test('updates non-edited text metadata', () {
      final existing = _song(title: 'Old', bitDepth: 16);
      final listing = _song(title: 'New', artist: 'New Artist');
      final merged = SongRepository.mergeNetworkListing(listing, existing);
      expect(merged.title, 'New');
      expect(merged.artist, 'New Artist');
      expect(merged.bitDepth, 16);
    });

    test('invalidates learned audio metadata when content is replaced', () {
      final existing = _song(duration: 1234, sampleRate: 96000, bitDepth: 24, bitrate: 4000);
      final listing = _song(fileSize: 1000);
      final merged = SongRepository.mergeNetworkListing(
        listing,
        existing,
        contentChanged: true,
      );
      expect(merged.durationMs, isNull);
      expect(merged.sampleRate, isNull);
      expect(merged.bitDepth, isNull);
      expect(merged.bitrate, isNull);
    });

    test('invalidates when file size changed', () {
      final existing = _song(sampleRate: 44100, fileSize: 1000);
      final listing = _song(sampleRate: null, fileSize: 2000);
      final merged = SongRepository.mergeNetworkListing(listing, existing);
      expect(merged.sampleRate, isNull);
      expect(merged.fileSize, 2000);
    });

    test('does not merge rows from different remote identities', () {
      final existing = _song(remoteId: 'a');
      final listing = _song(remoteId: 'b')..id = 99;
      final merged = SongRepository.mergeNetworkListing(listing, existing);
      expect(identical(merged, listing), isTrue);
      expect(merged.id, 99);
    });
  });

  group('NetworkSyncRetryPolicy', () {
    test('retries transient failures then succeeds', () async {
      var attempts = 0;
      final sleeps = <Duration>[];
      final policy = NetworkSyncRetryPolicy(random: Random(1));
      final result = await policy.run(() async {
        attempts++;
        if (attempts < 3) {
          throw const SocketException('down');
        }
        return 'ok';
      }, sleep: (d) async => sleeps.add(d));
      expect(result, 'ok');
      expect(attempts, 3);
      expect(sleeps.length, 2);
    });

    test('does not retry auth or invalid response', () async {
      for (final code in [
        NetworkSyncFailureCode.auth,
        NetworkSyncFailureCode.invalidResponse,
        NetworkSyncFailureCode.permissionDenied,
      ]) {
        var attempts = 0;
        final policy = NetworkSyncRetryPolicy(random: Random(1));
        await expectLater(
          policy.run(() async {
            attempts++;
            throw NetworkSyncFailure(code);
          }, sleep: (_) async {}),
          throwsA(isA<NetworkSyncFailure>()),
        );
        expect(attempts, 1);
      }
    });

    test('retries 429 with bounded Retry-After', () async {
      var attempts = 0;
      Duration? slept;
      final policy = NetworkSyncRetryPolicy(random: Random(1));
      final result = await policy.run(() async {
        attempts++;
        if (attempts == 1) {
          throw const NetworkSyncFailure(
            NetworkSyncFailureCode.rateLimited,
            statusCode: 429,
            retryAfter: Duration(milliseconds: 500),
          );
        }
        return 1;
      }, sleep: (d) async => slept = d);
      expect(result, 1);
      expect(slept, const Duration(milliseconds: 500));
    });

    test('stops when cancelled during backoff', () async {
      var cancelled = false;
      final policy = NetworkSyncRetryPolicy(random: Random(1));
      await expectLater(
        policy.run(() async {
          cancelled = true;
          throw const SocketException('down');
        }, sleep: (d) async {
          expect(cancelled, isTrue);
        }, isCancelled: () async => cancelled),
        throwsA(isA<NetworkSyncCancelledException>()),
      );
    });
  });

  test('failure classification maps typed and HTTP failures safely', () {
    expect(
      classifyNetworkSyncFailure(
        const NetworkSyncFailure(NetworkSyncFailureCode.rateLimited),
      ).code,
      NetworkSyncFailureCode.rateLimited,
    );
    expect(
      classifyNetworkSyncFailure(Exception('HTTP 401')).code,
      NetworkSyncFailureCode.auth,
    );
    expect(
      classifyNetworkSyncFailure(Exception('HTTP 403')).code,
      NetworkSyncFailureCode.permissionDenied,
    );
    expect(
      classifyNetworkSyncFailure(Exception('HTTP 503')).code,
      NetworkSyncFailureCode.serverError,
    );
    expect(
      classifyNetworkSyncFailure(TimeoutException('x')).code,
      NetworkSyncFailureCode.timeout,
    );
    expect(classifyNetworkSyncFailure(StateError('bad json')).code,
        NetworkSyncFailureCode.invalidResponse);
  });

  group('retryAfterFromHeaders', () {
    test('parses integer seconds case-insensitively', () {
      expect(
        retryAfterFromHeaders({'Retry-After': '12'}),
        const Duration(seconds: 12),
      );
      expect(
        retryAfterFromHeaders({'retry-after': ' 0 '}),
        Duration.zero,
      );
    });

    test('parses HTTP-date values and clamps past dates to zero', () {
      final future = DateTime.now().toUtc().add(const Duration(seconds: 45));
      final parsed = retryAfterFromHeaders({
        'Retry-After': HttpDate.format(future),
      });
      expect(parsed, isNotNull);
      expect(parsed!.inSeconds, inInclusiveRange(35, 50));

      final past = DateTime.now().toUtc().subtract(const Duration(minutes: 5));
      expect(
        retryAfterFromHeaders({'retry-after': HttpDate.format(past)}),
        Duration.zero,
      );
    });
  });

  test('context records incomplete failure without throwing', () async {
    final server = _server();
    final context = NetworkSyncContext(
      server: server,
      generation: 1,
      mode: NetworkSyncMode.full,
      writeSongsCallback: (_) async {},
      checkCancelledCallback: () async {},
    );
    context.markIncomplete(const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse));
    expect(context.incomplete, isTrue);
    expect(context.incompleteFailure?.code, NetworkSyncFailureCode.invalidResponse);
  });

  test('coordinator context stages playlists and flushes batches', () async {
    final captured = <List<NetworkSongObservation>>[];
    final context = NetworkSyncContext(
      server: _server(),
      generation: 2,
      mode: NetworkSyncMode.full,
      writeSongsCallback: (batch) async => captured.add(batch),
    );
    await context.writeSongs([
      NetworkSongObservation(entity: _song(remoteId: 'x')),
    ]);
    expect(captured, isEmpty);
    await context.flushSongs();
    expect(captured.single.single.entity.remoteId, 'x');
    context.stagePlaylist(
      const StagedNetworkPlaylist(serverId: 1, remoteId: 'p', name: 'P'),
    );
    expect(context.stagedPlaylists.single.name, 'P');
    expect(context.hasStagedPlaylistChanges, isTrue);
  });
}

NetworkServerEntity _server() {
  return NetworkServerEntity()
    ..id = 1
    ..label = 'Test'
    ..protocol = 'webdav'
    ..baseUrl = 'https://example.com/dav'
    ..username = 'u';
}
