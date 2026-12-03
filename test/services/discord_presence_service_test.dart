import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:flick/models/song.dart';
import 'package:flick/services/discord_presence_service.dart';

Song _song({
  String title = 'Windowlicker',
  String artist = 'Aphex Twin',
  String? album = 'Windowlicker',
  String? albumArt,
  String? albumArtist,
}) {
  return Song(
    id: 'song-1',
    title: title,
    artist: artist,
    album: album,
    albumArt: albumArt,
    albumArtist: albumArtist,
    duration: const Duration(minutes: 6),
    fileType: 'FLAC',
  );
}

void main() {
  final now = DateTime.utc(2026, 1, 1, 12);

  group('DiscordPresencePayload.fromSong', () {
    test('maps title, artist/album and a count-up start timestamp', () {
      final payload = DiscordPresencePayload.fromSong(
        song: _song(),
        position: const Duration(minutes: 1, seconds: 30),
        now: now,
        artworkUrl: 'https://example.com/cover.jpg',
        smallImageUrl: kFlickPresenceLogoUrl,
      );

      expect(payload.title, 'Windowlicker');
      expect(payload.subtitle, 'Aphex Twin • Windowlicker');
      expect(payload.startMillis, now.millisecondsSinceEpoch - 90000);
      expect(payload.largeImageUrl, 'https://example.com/cover.jpg');
      expect(payload.smallImageUrl, kFlickPresenceLogoUrl);
    });

    test('falls back gracefully when artist or album is missing', () {
      final artistOnly = DiscordPresencePayload.fromSong(
        song: _song(album: null),
        position: Duration.zero,
        now: now,
      );
      final albumOnly = DiscordPresencePayload.fromSong(
        song: _song(artist: ''),
        position: Duration.zero,
        now: now,
      );
      final neither = DiscordPresencePayload.fromSong(
        song: _song(artist: '', album: null),
        position: Duration.zero,
        now: now,
      );

      expect(artistOnly.subtitle, 'Aphex Twin');
      expect(albumOnly.subtitle, 'Windowlicker');
      expect(neither.subtitle, 'Flick');
    });

    test('never produces less than two characters for details or state', () {
      final payload = DiscordPresencePayload.fromSong(
        song: _song(title: 'A', artist: 'B', album: ''),
        position: Duration.zero,
        now: now,
      );

      expect(payload.title.runes.length, greaterThanOrEqualTo(2));
      expect(payload.subtitle.runes.length, greaterThanOrEqualTo(2));
    });

    test('truncates very long details to Discord\'s 128 character limit', () {
      final payload = DiscordPresencePayload.fromSong(
        song: _song(title: 'x' * 300),
        position: Duration.zero,
        now: now,
      );

      expect(payload.title.runes.length, 128);
    });

    test('drops local artwork and uses the Flick logo instead', () {
      final payload = DiscordPresencePayload.fromSong(
        song: _song(albumArt: '/data/user/0/com.mossapps.flick/cover.jpg'),
        position: Duration.zero,
        now: now,
        smallImageUrl: kFlickPresenceLogoUrl,
      );

      expect(payload.largeImageUrl, kFlickPresenceLogoUrl);
      expect(payload.smallImageUrl, kFlickPresenceLogoUrl);
    });

    test('upgrades plain HTTP artwork to HTTPS', () {
      final payload = DiscordPresencePayload.fromSong(
        song: _song(),
        position: Duration.zero,
        now: now,
        artworkUrl: 'http://example.com/cover.jpg',
      );

      expect(payload.largeImageUrl, 'https://example.com/cover.jpg');
    });

    test('clamps negative positions to now', () {
      final payload = DiscordPresencePayload.fromSong(
        song: _song(),
        position: const Duration(seconds: -5),
        now: now,
      );

      expect(payload.startMillis, now.millisecondsSinceEpoch);
    });
  });

  group('DiscordPresencePayload.toMap', () {
    test('exposes every value the native bridge reads', () {
      final payload = DiscordPresencePayload.fromSong(
        song: _song(),
        position: Duration.zero,
        now: now,
        artworkUrl: 'https://example.com/cover.jpg',
        smallImageUrl: kFlickPresenceLogoUrl,
      );

      expect(payload.toMap(), {
        'title': 'Windowlicker',
        'subtitle': 'Aphex Twin • Windowlicker',
        'startMillis': now.millisecondsSinceEpoch,
        'largeImageUrl': 'https://example.com/cover.jpg',
        'smallImageUrl': kFlickPresenceLogoUrl,
      });
    });
  });

  group('DiscordArtworkResolver', () {
    test('returns remote artwork without a request', () async {
      var requests = 0;
      final resolver = DiscordArtworkResolver(
        client: MockClient((_) async {
          requests++;
          return http.Response('{}', 200);
        }),
      );

      final resolved = await resolver.resolve(
        _song(albumArt: 'https://example.com/cover.jpg'),
      );

      expect(resolved, 'https://example.com/cover.jpg');
      expect(requests, 0);
    });

    test(
      'looks local artwork up on iTunes and requests a large cover',
      () async {
        Uri? requested;
        final resolver = DiscordArtworkResolver(
          client: MockClient((request) async {
            requested = request.url;
            return http.Response(
              '{"results":[{"artworkUrl100":'
              '"https://is1-ssl.mzstatic.com/image/thumb/100x100bb.jpg"}]}',
              200,
            );
          }),
        );

        final resolved = await resolver.resolve(
          _song(albumArt: '/data/local/cover.jpg'),
        );

        expect(
          resolved,
          'https://is1-ssl.mzstatic.com/image/thumb/600x600bb.jpg',
        );
        expect(requested?.host, 'itunes.apple.com');
        expect(requested?.queryParameters['term'], 'Aphex Twin Windowlicker');
      },
    );

    test('caches failed lookups instead of retrying every track', () async {
      var requests = 0;
      final resolver = DiscordArtworkResolver(
        client: MockClient((_) async {
          requests++;
          return http.Response('{"results":[]}', 200);
        }),
      );

      expect(
        await resolver.resolve(_song(albumArt: '/local/cover.jpg')),
        isNull,
      );
      expect(
        await resolver.resolve(_song(albumArt: '/local/cover.jpg')),
        isNull,
      );
      expect(requests, 1);
    });
  });
}
