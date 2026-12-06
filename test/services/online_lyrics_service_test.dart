import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flick/services/online_lyrics_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('LRCLIB exact result keeps the provider identity', () async {
    final service = OnlineLyricsService(
      client: MockClient((request) async {
        expect(request.url.host, 'lrclib.net');
        expect(request.url.path, '/api/get');
        return http.Response(
          jsonEncode({
            'id': 42,
            'trackName': 'Creep',
            'artistName': 'Radiohead',
            'albumName': 'Pablo Honey',
            'duration': 238,
            'instrumental': false,
            'plainLyrics': 'When you were here before',
            'syncedLyrics': '[00:01.00]When you were here before',
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final result = await service.fetchExact(
      artist: 'Radiohead',
      title: 'Creep',
    );

    expect(result, isNotNull);
    expect(result!.provider, OnlineLyricsProvider.lrclib);
    expect(result.hasSyncedLyrics, isTrue);
    expect(result.bestLyrics, contains('When you were here before'));
  });

  test('lyrics.ovh returns a plain-only result with encoded path', () async {
    Uri? requested;
    final service = OnlineLyricsService(
      client: MockClient((request) async {
        requested = request.url;
        return http.Response(
          jsonEncode({'lyrics': 'Soy un perdedor\r\nI am a loser'}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final result = await service.fetchExact(
      artist: 'Beck',
      title: 'Loser',
      provider: OnlineLyricsProvider.lyricsOvh,
    );

    expect(requested!.host, 'api.lyrics.ovh');
    expect(requested!.pathSegments, ['v1', 'Beck', 'Loser']);
    expect(result, isNotNull);
    expect(result!.provider, OnlineLyricsProvider.lyricsOvh);
    expect(result.hasPlainLyrics, isTrue);
    expect(result.hasSyncedLyrics, isFalse);
    expect(result.plainLyrics, contains('Soy un perdedor\nI am a loser'));
  });

  test('definitive 404 is cached, rate limits are not', () async {
    var misses = 0;
    var limited = 0;
    final service = OnlineLyricsService(
      client: MockClient((request) async {
        if (request.url.queryParameters['track_name'] == 'Missing') {
          misses++;
          return http.Response('', 404);
        }
        limited++;
        return http.Response('', 429);
      }),
    );

    expect(
      await service.fetchExact(artist: 'No One', title: 'Missing'),
      isNull,
    );
    expect(
      await service.fetchExact(artist: 'No One', title: 'Missing'),
      isNull,
    );
    expect(misses, 1);

    await expectLater(
      service.fetchExact(artist: 'Rate', title: 'Limited'),
      throwsA(isA<OnlineLyricsException>()),
    );
    await expectLater(
      service.fetchExact(artist: 'Rate', title: 'Limited'),
      throwsA(isA<OnlineLyricsException>()),
    );
    expect(limited, 2);
  });

  test('lyrics.ovh search parses an artist - title query', () async {
    final service = OnlineLyricsService(
      client: MockClient((request) async {
        expect(request.url.pathSegments, ['v1', 'Daft Punk', 'Get Lucky']);
        return http.Response(
          jsonEncode({'lyrics': 'Like the legend of the phoenix'}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final results = await service.search(
      query: 'Daft Punk - Get Lucky',
      provider: OnlineLyricsProvider.lyricsOvh,
    );

    expect(results, hasLength(1));
    expect(results.single.provider, OnlineLyricsProvider.lyricsOvh);
    expect(results.single.plainLyrics, contains('phoenix'));
  });
}
