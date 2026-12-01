import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flick/services/apple_music/apple_music_metadata_service.dart';
import 'package:flick/services/motion_art/animated_artwork_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status);

http.Response _motion(String id, String name, String artist) => _json({
  'name': name,
  'artist': artist,
  'albumId': id,
  'static': 'https://cdn.example/$id.jpg',
  'animated': 'https://cdn.example/$id.m3u8',
});

http.Response _staticOnly(String id, String name, String artist) => _json({
  'name': name,
  'artist': artist,
  'albumId': id,
  'static': 'https://cdn.example/$id.jpg',
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory cacheDir;

  setUp(() async {
    cacheDir = await Directory.systemTemp.createTemp('motion_art_test_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => cacheDir.path,
        );
  });

  tearDown(() async {
    if (await cacheDir.exists()) {
      await cacheDir.delete(recursive: true);
    }
  });

  group('AnimatedArtworkService album resolution', () {
    test('recovers motion art from a track-name text result (DRIVE)', () async {
      final requests = <Uri>[];
      final client = MockClient((request) async {
        requests.add(request.url);
        final url = request.url;
        if (url.host == 'itunes.apple.com') {
          // The real album search returns nothing for "Tiësto DRIVE".
          return _json({'resultCount': 0, 'results': []});
        }
        if (url.host == 'artwork.boidu.dev') {
          final id = url.queryParameters['id'] ?? '';
          if (id.isEmpty) {
            // boidu's song search labels the right collection "All Nighter".
            return _json({
              'name': 'All Nighter',
              'artist': 'Tiësto',
              'albumId': '1652508659',
              'animated': 'https://cdn.example/drive.m3u8',
            });
          }
          if (id == '1652508659') {
            return _motion(id, 'DRIVE', 'Tiësto');
          }
        }
        return _json({'error': 'unexpected $url'}, 500);
      });

      final service = AnimatedArtworkService.create(client: client);
      final art = await service.getAnimatedArtworkForAlbum(
        albumName: 'DRIVE',
        artist: 'Tiësto',
        representativeSongTitle: '10:35',
      );

      expect(art, isNotNull);
      expect(art!.name, 'DRIVE');
      expect(art.albumId, '1652508659');
      expect(art.hasMotion, isTrue);

      final boidu = requests
          .where((u) => u.host == 'artwork.boidu.dev')
          .toList();
      expect(boidu.map((u) => u.queryParameters['s']), ['DRIVE', null]);
      expect(boidu.map((u) => u.queryParameters['id']), [null, '1652508659']);
    });

    test('probes song-search candidates until one has motion', () async {
      final boiduIds = <String?>[];
      final client = MockClient((request) async {
        final url = request.url;
        if (url.host == 'itunes.apple.com') {
          if (url.queryParameters['entity'] == 'song') {
            return _json({
              'resultCount': 2,
              'results': [
                {
                  'wrapperType': 'track',
                  'collectionId': 1690274141,
                  'collectionName': 'DRIVE',
                  'artistName': 'Tiësto & Tate McRae',
                  'trackName': '10:35',
                },
                {
                  'wrapperType': 'track',
                  'collectionId': 1652508659,
                  'collectionName': 'DRIVE',
                  'artistName': 'Tiësto',
                  'trackName': '10:35',
                },
              ],
            });
          }
          return _json({'resultCount': 0, 'results': []});
        }
        if (url.host == 'artwork.boidu.dev') {
          final id = url.queryParameters['id'];
          if (id != null) {
            boiduIds.add(id);
            // The edition the file's tags point at is static-only.
            return id == '1652508659'
                ? _motion(id, 'DRIVE', 'Tiësto')
                : _staticOnly(id, 'DRIVE', 'Tiësto');
          }
        }
        return _json({'error': 'unexpected $url'}, 500);
      });

      final service = AnimatedArtworkService.create(client: client);
      final art = await service.getAnimatedArtworkForAlbum(
        albumName: 'DRIVE',
        artist: 'Tiësto',
        representativeSongTitle: '10:35',
      );

      expect(boiduIds, ['1690274141', '1652508659']);
      expect(art, isNotNull);
      expect(art!.albumId, '1652508659');
    });

    test('stops at the first album-search candidate with motion', () async {
      final entities = <String?>[];
      final client = MockClient((request) async {
        final url = request.url;
        if (url.host == 'itunes.apple.com') {
          entities.add(url.queryParameters['entity']);
          return _json({
            'resultCount': 1,
            'results': [
              {
                'collectionId': 555,
                'collectionName': 'DRIVE',
                'artistName': 'Tiësto',
              },
            ],
          });
        }
        if (url.host == 'artwork.boidu.dev' &&
            url.queryParameters['id'] == '555') {
          return _motion('555', 'DRIVE', 'Tiësto');
        }
        return _json({'error': 'unexpected $url'}, 500);
      });

      final service = AnimatedArtworkService.create(client: client);
      final art = await service.getAnimatedArtworkForAlbum(
        albumName: 'DRIVE',
        artist: 'Tiësto',
        representativeSongTitle: '10:35',
      );

      expect(entities, ['album']);
      expect(art, isNotNull);
      expect(art!.albumId, '555');
    });

    test('rejects an id probe that names another album', () async {
      final client = MockClient((request) async {
        final url = request.url;
        if (url.host == 'itunes.apple.com') {
          if (url.queryParameters['entity'] == 'song') {
            return _json({'resultCount': 0, 'results': []});
          }
          return _json({
            'resultCount': 1,
            'results': [
              {
                'collectionId': 555,
                'collectionName': 'DRIVE',
                'artistName': 'Tiësto',
              },
            ],
          });
        }
        if (url.host == 'artwork.boidu.dev') {
          final id = url.queryParameters['id'];
          if (id == '555') {
            // The proxy echoes the requested id for an unrelated album.
            return _motion(id!, 'Wrong Album', 'Other Artist');
          }
          // The text search finds the real collection.
          return _motion('1652508659', 'DRIVE', 'Tiësto');
        }
        return _json({'error': 'unexpected $url'}, 500);
      });

      final service = AnimatedArtworkService.create(client: client);
      final art = await service.getAnimatedArtworkForAlbum(
        albumName: 'DRIVE',
        artist: 'Tiësto',
        representativeSongTitle: '10:35',
      );

      expect(art, isNotNull);
      expect(art!.name, 'DRIVE');
      expect(art.albumId, '1652508659');
    });

    test('accepts an id probe that matches the album', () async {
      final boiduIds = <String?>[];
      final client = MockClient((request) async {
        final url = request.url;
        if (url.host == 'itunes.apple.com') {
          return _json({
            'resultCount': 1,
            'results': [
              {
                'collectionId': 555,
                'collectionName': 'DRIVE',
                'artistName': 'Tiësto',
              },
            ],
          });
        }
        if (url.host == 'artwork.boidu.dev') {
          boiduIds.add(url.queryParameters['id']);
          return _motion('555', 'DRIVE', 'Tiësto');
        }
        return _json({'error': 'unexpected $url'}, 500);
      });

      final service = AnimatedArtworkService.create(client: client);
      final art = await service.getAnimatedArtworkForAlbum(
        albumName: 'DRIVE',
        artist: 'Tiësto',
        representativeSongTitle: '10:35',
      );

      expect(boiduIds, ['555']);
      expect(art, isNotNull);
      expect(art!.albumId, '555');
    });

    test('rejects a text result whose canonical id is another album', () async {
      final client = MockClient((request) async {
        final url = request.url;
        if (url.host == 'itunes.apple.com') {
          return _json({'resultCount': 0, 'results': []});
        }
        if (url.host == 'artwork.boidu.dev') {
          final id = url.queryParameters['id'] ?? '';
          if (id == '777') {
            return _motion(id, 'Gamma', 'Someone');
          }
          // Track-name echo for an unrelated collection.
          return _json({
            'name': 'Beta Track',
            'artist': 'Someone',
            'albumId': '777',
            'animated': 'https://cdn.example/beta.m3u8',
          });
        }
        return _json({'error': 'unexpected $url'}, 500);
      });

      final service = AnimatedArtworkService.create(client: client);
      final art = await service.getAnimatedArtworkForAlbum(
        albumName: 'Alpha',
        artist: 'Someone',
      );

      expect(art, isNull);
    });

    test('retries the text search with the primary artist', () async {
      final textArtists = <String?>[];
      final boiduIds = <String?>[];
      final client = MockClient((request) async {
        final url = request.url;
        if (url.host == 'itunes.apple.com') {
          return _json({'resultCount': 0, 'results': []});
        }
        if (url.host == 'artwork.boidu.dev') {
          final id = url.queryParameters['id'];
          if (id == null) {
            final artist = url.queryParameters['a'];
            textArtists.add(artist);
            if (artist == 'Tiësto & Tate McRae') {
              // boidu matches the collab credit to Tate McRae's catalog.
              return _json({
                'name': 'greedy',
                'artist': 'Tate McRae',
                'albumId': '1716102849',
                'animated': 'https://cdn.example/greedy.m3u8',
              });
            }
            return _json({
              'name': 'All Nighter',
              'artist': 'Tiësto',
              'albumId': '1652508659',
              'animated': 'https://cdn.example/drive.m3u8',
            });
          }
          boiduIds.add(id);
          if (id == '1716102849') {
            return _motion(id, 'THINK LATER', 'Tate McRae');
          }
          if (id == '1652508659') {
            return _motion(id, 'DRIVE', 'Tiësto');
          }
        }
        return _json({'error': 'unexpected $url'}, 500);
      });

      final service = AnimatedArtworkService.create(client: client);
      final art = await service.getAnimatedArtworkForAlbum(
        albumName: 'DRIVE',
        artist: 'Tiësto & Tate McRae',
        representativeSongTitle: '10:35',
      );

      expect(textArtists, ['Tiësto & Tate McRae', 'Tiësto']);
      expect(boiduIds, ['1716102849', '1652508659']);
      expect(art, isNotNull);
      expect(art!.name, 'DRIVE');
      expect(art.albumId, '1652508659');
    });
  });

  group('AnimatedArtworkService.refreshAlbumArtwork', () {
    test('drops a negative entry so a later lookup re-queries', () async {
      var boiduCalls = 0;
      var hasMotion = false;
      final client = MockClient((request) async {
        final url = request.url;
        if (url.host == 'itunes.apple.com') {
          return _json({
            'resultCount': 1,
            'results': [
              {
                'collectionId': 42,
                'collectionName': 'DRIVE',
                'artistName': 'Tiësto',
              },
            ],
          });
        }
        if (url.host == 'artwork.boidu.dev') {
          boiduCalls++;
          final id = url.queryParameters['id'] ?? '42';
          return hasMotion
              ? _motion(id, 'DRIVE', 'Tiësto')
              : _staticOnly(id, 'DRIVE', 'Tiësto');
        }
        return _json({'error': 'unexpected $url'}, 500);
      });

      final service = AnimatedArtworkService.create(client: client);
      final first = await service.getAnimatedArtworkForAlbum(
        albumName: 'DRIVE',
        artist: 'Tiësto',
      );
      expect(first, isNull);
      final callsAfterFirst = boiduCalls;

      // The negative is cached: a second lookup makes no boidu request.
      await service.getAnimatedArtworkForAlbum(
        albumName: 'DRIVE',
        artist: 'Tiësto',
      );
      expect(boiduCalls, callsAfterFirst);

      // Upstream gains motion art; the manual refresh must drop the negative.
      hasMotion = true;
      var revisions = 0;
      void onRevision() => revisions++;
      service.revision.addListener(onRevision);
      await service.refreshAlbumArtwork(artist: 'Tiësto', albumName: 'DRIVE');
      service.revision.removeListener(onRevision);
      expect(revisions, 1);

      final refreshed = await service.getAnimatedArtworkForAlbum(
        albumName: 'DRIVE',
        artist: 'Tiësto',
      );
      expect(refreshed, isNotNull);
      expect(refreshed!.hasMotion, isTrue);
      expect(boiduCalls, greaterThan(callsAfterFirst));
    });

    test('orders an overlapping write, refresh and lookup', () async {
      final writeStarted = Completer<void>();
      final releaseWrite = Completer<void>();
      var diskOperations = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (call) async {
              if (++diskOperations == 2) {
                writeStarted.complete();
                await releaseWrite.future;
              }
              return cacheDir.path;
            },
          );

      var hasMotion = false;
      final service = AnimatedArtworkService.create(
        client: MockClient((request) async {
          if (request.url.host == 'itunes.apple.com') {
            return _json({'resultCount': 0, 'results': []});
          }
          return hasMotion
              ? _motion('42', 'DRIVE', 'Tiësto')
              : _staticOnly('42', 'DRIVE', 'Tiësto');
        }),
      );
      Future<AnimatedArtwork?> lookup() => service.getAnimatedArtworkForAlbum(
        albumName: 'DRIVE',
        artist: 'Tiësto',
      );

      final first = lookup();
      await writeStarted.future;

      hasMotion = true;
      final refresh = service.refreshAlbumArtwork(
        artist: 'Tiësto',
        albumName: 'DRIVE',
      );
      final second = lookup();
      await Future<void>.delayed(Duration.zero);
      final operationsWhileWriteWasPending = diskOperations;
      releaseWrite.complete();

      final firstResult = await first;
      await refresh;
      final secondResult = await second;
      expect(operationsWhileWriteWasPending, 2);
      expect(firstResult, isNull);
      expect(secondResult?.hasMotion, isTrue);
    });
  });

  group('AnimatedArtworkService.lookupAnimatedArtwork', () {
    test('reports a definitive miss as final', () async {
      final client = MockClient((request) async {
        final url = request.url;
        if (url.host == 'itunes.apple.com') {
          return _json({
            'resultCount': 1,
            'results': [
              {
                'collectionId': 42,
                'collectionName': 'DRIVE',
                'artistName': 'Tiësto',
              },
            ],
          });
        }
        if (url.host == 'artwork.boidu.dev') {
          final id = url.queryParameters['id'] ?? '42';
          return _staticOnly(id, 'DRIVE', 'Tiësto');
        }
        return _json({'error': 'unexpected $url'}, 500);
      });

      final service = AnimatedArtworkService.create(client: client);
      final lookup = await service.lookupAnimatedArtworkForAlbum(
        albumName: 'DRIVE',
        artist: 'Tiësto',
      );

      expect(lookup.artwork, isNull);
      expect(lookup.transient, isFalse);
    });

    test('reports a rate-limited lookup as transient, even from cache', () async {
      final client = MockClient((request) async {
        final url = request.url;
        if (url.host == 'itunes.apple.com') {
          return _json({
            'resultCount': 1,
            'results': [
              {
                'collectionId': 42,
                'collectionName': 'DRIVE',
                'artistName': 'Tiësto',
              },
            ],
          });
        }
        if (url.host == 'artwork.boidu.dev') {
          return _json({'error': 'busy'}, 503);
        }
        return _json({'error': 'unexpected $url'}, 500);
      });

      final service = AnimatedArtworkService.create(client: client);
      final first = await service.lookupAnimatedArtworkForAlbum(
        albumName: 'DRIVE',
        artist: 'Tiësto',
      );
      expect(first.artwork, isNull);
      expect(first.transient, isTrue);

      // The 30s transient entry must stay flagged as retryable.
      final cached = await service.lookupAnimatedArtworkForAlbum(
        albumName: 'DRIVE',
        artist: 'Tiësto',
      );
      expect(cached.artwork, isNull);
      expect(cached.transient, isTrue);
    });
  });

  group('AnimatedArtworkService storefront', () {
    test('defaults to the device storefront', () async {
      final expected = AppleMusicMetadataService.instance.deviceStorefront;
      final requests = <Uri>[];
      final client = MockClient((request) async {
        requests.add(request.url);
        if (request.url.host == 'itunes.apple.com') {
          return _json({'resultCount': 0, 'results': []});
        }
        return _json({'error': 'not found'}, 404);
      });

      final service = AnimatedArtworkService.create(client: client);
      await service.lookupAnimatedArtworkForAlbum(
        albumName: 'DRIVE',
        artist: 'Tiësto',
      );

      expect(requests.first.queryParameters['country'], expected);
      final boidu = requests.where((u) => u.host == 'artwork.boidu.dev');
      expect(boidu, isNotEmpty);
      expect(boidu.first.queryParameters['storefront'], expected);
    });

    test('an explicit storefront overrides the device locale', () async {
      final requests = <Uri>[];
      final client = MockClient((request) async {
        requests.add(request.url);
        return _json({'resultCount': 0, 'results': []});
      });

      final service = AnimatedArtworkService.create(client: client);
      await service.lookupAnimatedArtworkForAlbum(
        albumName: 'DRIVE',
        artist: 'Tiësto',
        storefront: 'gb',
      );

      expect(requests.first.queryParameters['country'], 'gb');
    });
  });
}
