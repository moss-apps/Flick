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

  test('Better Lyrics sends metadata and parses TTML', () async {
    final service = OnlineLyricsService(
      client: MockClient((request) async {
        expect(request.url.host, 'api.betterlyrics.org');
        expect(request.url.path, '/getLyrics');
        expect(request.url.queryParameters, {
          's': 'Paranoid Android',
          'a': 'Radiohead',
          'al': 'OK Computer',
          'd': '387',
        });
        return http.Response(
          jsonEncode({
            'ttml':
                '<tt><body><div><p begin="1s">'
                '<span begin="1s">Please</span> '
                '<span begin="2s">could</span> '
                '<span begin="3s">you</span>'
                '</p></div></body></tt>',
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final result = await service.fetchExact(
      artist: 'Radiohead',
      title: 'Paranoid Android',
      album: 'OK Computer',
      duration: const Duration(seconds: 387),
      provider: OnlineLyricsProvider.betterLyrics,
    );

    expect(result, isNotNull);
    expect(result!.provider, OnlineLyricsProvider.betterLyrics);
    expect(result.hasSyncedLyrics, isTrue);
    expect(result.syncedLyrics, contains('<00:02.00>could'));
    expect(result.plainLyrics, contains('Please could you'));
  });

  test('KuGou returns line-synced LRC', () async {
    final service = OnlineLyricsService(
      client: MockClient((request) async {
        expect(request.url.path, '/kugou/getLyrics');
        return http.Response(
          jsonEncode({
            'lyrics': '[00:01.00]First line\n[00:03.00]Second line',
            'provider': 'kugou',
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final result = await service.fetchExact(
      artist: 'Radiohead',
      title: 'Kugou Test',
      provider: OnlineLyricsProvider.kugou,
    );

    expect(result, isNotNull);
    expect(result!.provider, OnlineLyricsProvider.kugou);
    expect(result.syncedLyrics, contains('[00:03.00]Second line'));
    expect(result.plainLyrics, 'First line\nSecond line');
  });

  test('QQ Music parses QRC word timings', () async {
    final service = OnlineLyricsService(
      client: MockClient((request) async {
        expect(request.url.path, '/qq/getLyrics');
        return http.Response(
          jsonEncode({
            'lyrics':
                '<QrcInfos><LyricInfo><Lyric_1 LyricContent="[1000,500]Hello [1500,500]world&#10;[3000,500]Second line" /></LyricInfo></QrcInfos>',
            'provider': 'qq',
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final result = await service.fetchExact(
      artist: 'Radiohead',
      title: 'QQ Test',
      provider: OnlineLyricsProvider.qqMusic,
    );

    expect(result, isNotNull);
    expect(result!.provider, OnlineLyricsProvider.qqMusic);
    expect(result.syncedLyrics, contains('<00:01.50>world'));
    expect(result.plainLyrics, contains('Hello world'));
  });

  test('Better Lyrics key-required errors are not cached', () async {
    var requests = 0;
    final service = OnlineLyricsService(
      client: MockClient((request) async {
        requests++;
        return http.Response(
          jsonEncode({'error': 'API key required'}),
          401,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    for (var i = 0; i < 2; i++) {
      await expectLater(
        service.fetchExact(
          artist: 'Radiohead',
          title: 'Not Cached',
          provider: OnlineLyricsProvider.betterLyrics,
        ),
        throwsA(
          isA<OnlineLyricsException>().having(
            (error) => error.isKeyRequired,
            'isKeyRequired',
            isTrue,
          ),
        ),
      );
    }

    expect(requests, 2);
  });

  test('Better Lyrics search parses artist and title from a query', () async {
    final service = OnlineLyricsService(
      client: MockClient((request) async {
        expect(request.url.queryParameters['s'], 'No Surprises');
        expect(request.url.queryParameters['a'], 'Radiohead');
        return http.Response(
          jsonEncode({
            'lyrics': '[00:01.00]A heart that\'s full',
            'provider': 'kugou',
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final results = await service.search(
      query: 'Radiohead - No Surprises',
      provider: OnlineLyricsProvider.kugou,
    );

    expect(results, hasLength(1));
    expect(results.single.provider, OnlineLyricsProvider.kugou);
  });

  test('LyricsPlus sends metadata and parses TTML', () async {
    final service = OnlineLyricsService(
      client: MockClient((request) async {
        expect(request.url.host, 'lyricsplus.prjktla.my.id');
        expect(request.url.path, '/v1/ttml/get');
        expect(request.url.queryParameters, {
          'title': 'LyricsPlus Test Song',
          'artist': 'Test Artist LP',
          'album': 'Test Album',
          'duration': '258.500',
        });
        return http.Response(
          jsonEncode({
            'ttml':
                '<tt><body><div><p begin="1s">'
                '<span begin="1s">Optimistic</span> '
                '<span begin="2s">loading</span> '
                '<span begin="3s">works</span>'
                '</p></div></body></tt>',
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final result = await service.fetchExact(
      artist: 'Test Artist LP',
      title: 'LyricsPlus Test Song',
      album: 'Test Album',
      duration: const Duration(milliseconds: 258500),
      provider: OnlineLyricsProvider.lyricsPlus,
    );

    expect(result, isNotNull);
    expect(result!.provider, OnlineLyricsProvider.lyricsPlus);
    expect(result.hasSyncedLyrics, isTrue);
    expect(result.syncedLyrics, contains('<00:02.00>loading'));
    expect(result.plainLyrics, contains('Optimistic loading works'));

    final cached = service.exactCacheEntry(
      artist: 'Test Artist LP',
      title: 'LyricsPlus Test Song',
      album: 'Test Album',
      duration: const Duration(milliseconds: 258500),
      provider: OnlineLyricsProvider.lyricsPlus,
    );
    expect(cached.cached, isTrue);
    expect(cached.value, isNotNull);
  });

  test('LyricsPlus 404 is cached as an optimistic miss', () async {
    var requests = 0;
    final service = OnlineLyricsService(
      client: MockClient((request) async {
        requests++;
        expect(request.url.path, '/v1/ttml/get');
        return http.Response('', 404);
      }),
    );

    expect(
      await service.fetchExact(
        artist: 'Nobody LP',
        title: 'Not In Catalog',
        provider: OnlineLyricsProvider.lyricsPlus,
      ),
      isNull,
    );
    final miss = service.exactCacheEntry(
      artist: 'Nobody LP',
      title: 'Not In Catalog',
      provider: OnlineLyricsProvider.lyricsPlus,
    );
    expect(miss.cached, isTrue);
    expect(miss.value, isNull);

    expect(
      await service.fetchExact(
        artist: 'Nobody LP',
        title: 'Not In Catalog',
        provider: OnlineLyricsProvider.lyricsPlus,
      ),
      isNull,
    );
    expect(requests, 1);
  });
}
