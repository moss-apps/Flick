import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/models/song.dart';
import 'package:flick/services/album_art_import_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _song = Song(
  id: '1',
  title: 'First',
  artist: 'Artist',
  album: 'Album',
  filePath: '/1',
  duration: Duration.zero,
  fileType: 'FLAC',
);

class _Songs extends Fake implements SongRepository {
  final covers = <String, String>{};
  bool fail = false;

  @override
  Future<AlbumGroup?> getAlbumGroupForSong(Song song) async => AlbumGroup(
    key: 'album',
    albumName: 'Album',
    albumArtist: 'Artist',
    songs: [
      song,
      song.copyWith(filePath: '/2'),
    ],
  );

  @override
  Future<Set<String>> replaceArtwork(List<String> paths, String artwork) async {
    if (fail) throw StateError('commit failed');
    final previous = paths.map((p) => covers[p]).whereType<String>().toSet();
    for (final path in paths) {
      covers[path] = artwork;
    }
    return previous;
  }

  @override
  Future<Set<String>> getReferencedAlbumArtPaths() async =>
      covers.values.toSet();
}

http.Response _json(Object data) =>
    http.Response.bytes(utf8.encode(jsonEncode(data)), 200);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('empty results are distinct from failed lookups', () async {
    Future<void> search(http.Response response) {
      final service = AlbumArtImportService(
        songRepository: _Songs(),
        client: MockClient((_) async => response),
      );
      return service.searchOnlineCandidates(
        album: 'Unknown',
        artist: '',
        isCurrent: () => true,
        onResults: (_) => fail('No covers expected'),
      );
    }

    await search(
      _json({'data': [], 'results': [], 'release-groups': [], 'releases': []}),
    );
    await expectLater(
      search(http.Response('', 503)),
      throwsA(isA<AlbumArtImportException>()),
    );
  });

  test('progressive Unicode ranking, deduplication and warm refresh', () async {
    final slow = Completer<http.Response>();
    final first = Completer<void>();
    final snapshots = <List<AlbumArtCandidate>>[];
    final service = AlbumArtImportService(
      songRepository: _Songs(),
      client: MockClient((request) async {
        switch (request.url.host) {
          case 'itunes.apple.com':
            return _json({
              'results': [
                for (final entry in [('他', '别的'), ('月', '星'), ('月', '星')])
                  {
                    'collectionName': entry.$1,
                    'artistName': entry.$2,
                    'artworkUrl100':
                        'https://example.org/${entry.$1 == "月" ? "z" : "a"}/100x100bb.jpg',
                  },
              ],
            });
          case 'api.deezer.com':
            return slow.future;
          default:
            return http.Response('', 429);
        }
      }),
    );
    Future<void> search() => service.searchOnlineCandidates(
      album: '月',
      artist: '星',
      isCurrent: () => true,
      onResults: (items) {
        snapshots.add(items);
        if (!first.isCompleted) first.complete();
      },
    );
    final done = search();
    await first.future;
    expect(snapshots.single.map((c) => c.title), ['月']);
    slow.complete(
      _json({
        'data': [
          {
            'title': '月',
            'artist': {'name': '星'},
            'cover_big': 'https://example.org/b',
          },
        ],
      }),
    );
    await done;
    expect(snapshots.last.first.sourceLabel, 'Deezer');
    snapshots.clear();
    final refresh = search();
    expect(snapshots.single, hasLength(2));
    await refresh;
  });

  test('archive failure does not discard sibling covers', () async {
    final service = AlbumArtImportService(
      songRepository: _Songs(),
      client: MockClient((request) async {
        final uri = request.url;
        if (uri.path.endsWith('/release-group')) {
          return _json({
            'release-groups': [
              for (final id in ['bad', 'good']) {'id': id, 'title': 'Album'},
            ],
          });
        }
        if (uri.path.endsWith('/good')) {
          return _json({
            'images': [
              {'image': 'https://example.org/front', 'front': true},
            ],
          });
        }
        return http.Response('', 500);
      }),
    );
    final results = <AlbumArtCandidate>[];
    await service.searchOnlineCandidates(
      album: 'Album',
      artist: '',
      isCurrent: () => true,
      onResults: results.addAll,
    );
    expect(results.single.imageUrl, 'https://example.org/front');
  });

  test('album-only fallback recovers incorrect artist tags', () async {
    final service = AlbumArtImportService(
      songRepository: _Songs(),
      client: MockClient((request) async {
        if (request.url.queryParameters['term'] == 'Album') {
          return _json({
            'results': [
              {
                'collectionName': 'Album',
                'artworkUrl100': 'https://example.org/cover',
              },
            ],
          });
        }
        return _json({
          'data': [],
          'results': [],
          'release-groups': [],
          'releases': [],
        });
      }),
    );
    final results = <AlbumArtCandidate>[];
    await service.searchOnlineCandidates(
      album: 'Album',
      artist: 'Wrong',
      isCurrent: () => true,
      onResults: results.addAll,
    );
    expect(results.single.title, 'Album');
  });

  test(
    'prioritizes exact album and artist and discards unrelated covers',
    () async {
      final service = AlbumArtImportService(
        songRepository: _Songs(),
        client: MockClient((request) async {
          if (request.url.host == 'itunes.apple.com') {
            return _json({
              'results': [
                {
                  'collectionName': 'After Hours',
                  'artistName': 'Cover Band',
                  'artworkUrl100': 'https://example.org/wrong-artist',
                },
                {
                  'collectionName': 'Starboy',
                  'artistName': 'The Weeknd',
                  'artworkUrl100': 'https://example.org/wrong-album',
                },
                {
                  'collectionName': 'After Hours',
                  'artistName': 'The Weeknd',
                  'artworkUrl100': 'https://example.org/exact',
                  'releaseDate': '2020-03-20',
                },
                {
                  'collectionName': 'Random',
                  'artistName': 'Nobody',
                  'artworkUrl100': 'https://example.org/unrelated',
                },
              ],
            });
          }
          return _json({
            'data': [],
            'results': [],
            'release-groups': [],
            'releases': [],
          });
        }),
      );
      final results = <AlbumArtCandidate>[];
      await service.searchOnlineCandidates(
        album: 'After Hours',
        artist: 'The Weeknd',
        title: 'Blinding Lights',
        year: 2020,
        isCurrent: () => true,
        onResults: results.addAll,
      );
      expect(results.map((c) => c.imageUrl), [
        'https://example.org/exact',
        isNot('https://example.org/unrelated'),
        isNot('https://example.org/unrelated'),
      ]);
      expect(results.first.matchQuality, AlbumArtMatchQuality.exact);
      expect(
        results
            .skip(1)
            .every((c) => c.matchQuality == AlbumArtMatchQuality.broader),
        isTrue,
      );
      expect(results.any((c) => c.imageUrl.contains('unrelated')), isFalse);
    },
  );

  test(
    'normalizes deluxe editions, accents, featured artists and release type',
    () async {
      final service = AlbumArtImportService(
        songRepository: _Songs(),
        client: MockClient((request) async {
          if (request.url.host == 'itunes.apple.com') {
            final term = request.url.queryParameters['term'] ?? '';
            if (term == 'Déjà Vu Beyoncé') {
              return _json({
                'results': [
                  {
                    'collectionName': 'Deja Vu',
                    'artistName': 'Beyonce',
                    'artworkUrl100': 'https://example.org/standard',
                  },
                  {
                    'collectionName': 'Deja Vu (Deluxe Edition)',
                    'artistName': 'Beyoncé',
                    'artworkUrl100': 'https://example.org/deluxe',
                  },
                  {
                    'collectionName': 'Deja Vu (Remastered)',
                    'artistName': 'Beyonce',
                    'artworkUrl100': 'https://example.org/remaster',
                  },
                  {
                    'collectionName': 'Other Album',
                    'artistName': 'Beyonce',
                    'artworkUrl100': 'https://example.org/other-album',
                  },
                ],
              });
            }
            return _json({'results': []});
          }
          return _json({
            'data': [],
            'results': [],
            'release-groups': [],
            'releases': [],
          });
        }),
      );
      final results = <AlbumArtCandidate>[];
      await service.searchOnlineCandidates(
        album: 'Déjà Vu (Deluxe Edition)',
        artist: 'Beyoncé feat. Guest',
        isCurrent: () => true,
        onResults: results.addAll,
      );
      expect(results.first.imageUrl, 'https://example.org/deluxe');
      expect(results.first.matchQuality, AlbumArtMatchQuality.exact);
      expect(results.first.title, 'Deja Vu (Deluxe Edition)');
      expect(
        results
            .where((c) => c.title.startsWith('Deja Vu'))
            .every(
              (c) =>
                  c.matchQuality == AlbumArtMatchQuality.exact ||
                  c.matchQuality == AlbumArtMatchQuality.edition,
            ),
        isTrue,
      );
      expect(results.any((c) => c.title == 'Other Album'), isTrue);
      expect(results.last.matchQuality, AlbumArtMatchQuality.broader);
    },
  );

  test(
    'track lookup recovers artwork when local album metadata is wrong',
    () async {
      final service = AlbumArtImportService(
        songRepository: _Songs(),
        client: MockClient((request) async {
          if (request.url.host == 'itunes.apple.com') {
            if (request.url.queryParameters['entity'] == 'song') {
              return _json({
                'results': [
                  {
                    'trackName': 'Blinding Lights',
                    'collectionName': 'After Hours',
                    'artistName': 'The Weeknd',
                    'artworkUrl100': 'https://example.org/from-track',
                  },
                  {
                    'trackName': 'Different Song',
                    'collectionName': 'Wrong Result',
                    'artistName': 'The Weeknd',
                    'artworkUrl100': 'https://example.org/wrong-track',
                  },
                ],
              });
            }
            return _json({'results': []});
          }
          return _json({
            'data': [],
            'results': [],
            'release-groups': [],
            'releases': [],
          });
        }),
      );
      final results = <AlbumArtCandidate>[];
      await service.searchOnlineCandidates(
        album: 'Wrong Album',
        artist: 'The Weeknd',
        title: 'Blinding Lights',
        isCurrent: () => true,
        onResults: results.addAll,
      );
      expect(results.single.imageUrl, 'https://example.org/from-track');
      expect(results.single.title, 'After Hours');
      expect(results.single.matchQuality, AlbumArtMatchQuality.exact);
    },
  );

  test('deduplicates equivalent Deezer artwork at different sizes', () async {
    final service = AlbumArtImportService(
      songRepository: _Songs(),
      client: MockClient((request) async {
        if (request.url.host == 'api.deezer.com') {
          return _json({
            'data': [
              {
                'title': 'Album',
                'artist': {'name': 'Artist'},
                'cover_big':
                    'https://e-cdns-images.dzcdn.net/images/cover/abc/500x500-000000-80-0-0.jpg',
              },
              {
                'title': 'Album',
                'artist': {'name': 'Artist'},
                'cover_big':
                    'https://e-cdns-images.dzcdn.net/images/cover/abc/1000x1000-000000-80-0-0.jpg',
              },
            ],
          });
        }
        return _json({'results': [], 'release-groups': [], 'releases': []});
      }),
    );
    final results = <AlbumArtCandidate>[];
    await service.searchOnlineCandidates(
      album: 'Album',
      artist: 'Artist',
      isCurrent: () => true,
      onResults: results.addAll,
    );
    expect(results, hasLength(1));
  });

  test(
    'uses release year as a secondary signal for otherwise equal matches',
    () async {
      final service = AlbumArtImportService(
        songRepository: _Songs(),
        client: MockClient((request) async {
          if (request.url.host == 'itunes.apple.com') {
            return _json({
              'results': [
                {
                  'collectionName': 'Album',
                  'artistName': 'Artist',
                  'releaseDate': '2020-01-01',
                  'artworkUrl100': 'https://example.org/newer',
                },
                {
                  'collectionName': 'Album',
                  'artistName': 'Artist',
                  'releaseDate': '2018-01-01',
                  'artworkUrl100': 'https://example.org/matching-year',
                },
              ],
            });
          }
          return _json({
            'data': [],
            'results': [],
            'release-groups': [],
            'releases': [],
          });
        }),
      );
      final results = <AlbumArtCandidate>[];
      await service.searchOnlineCandidates(
        album: 'Album',
        artist: 'Artist',
        year: 2018,
        isCurrent: () => true,
        onResults: results.addAll,
      );
      expect(results.first.imageUrl, 'https://example.org/matching-year');
    },
  );

  test(
    'track artist recovers compilation covers labeled Various Artists',
    () async {
      final service = AlbumArtImportService(
        songRepository: _Songs(),
        client: MockClient((request) async {
          if (request.url.host == 'itunes.apple.com') {
            if (request.url.queryParameters['entity'] == 'song') {
              return _json({
                'results': [
                  {
                    'trackName': 'Compilation Track',
                    'collectionName': 'NOW 100',
                    'artistName': 'Hit Maker',
                    'artworkUrl100': 'https://example.org/compilation',
                  },
                ],
              });
            }
            return _json({'results': []});
          }
          return _json({
            'data': [],
            'results': [],
            'release-groups': [],
            'releases': [],
          });
        }),
      );
      final results = <AlbumArtCandidate>[];
      await service.searchOnlineCandidates(
        album: 'NOW 100',
        artist: 'Various Artists',
        title: 'Compilation Track',
        trackArtist: 'Hit Maker',
        isCurrent: () => true,
        onResults: results.addAll,
      );
      expect(results.single.title, 'NOW 100');
      expect(results.single.matchQuality, AlbumArtMatchQuality.exact);
    },
  );

  test(
    'replacing and rolling back preserves shared artwork across scopes',
    () async {
      final dir = await Directory.systemTemp.createTemp('flick-covers');
      const channel = MethodChannel('plugins.flutter.io/path_provider');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (_) async => dir.path);
      addTearDown(() async {
        messenger.setMockMethodCallHandler(channel, null);
        await dir.delete(recursive: true);
      });
      final songs = _Songs();
      final service = AlbumArtImportService(songRepository: songs);
      final bytes = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
      );
      final album = await service.applyImageBytes(song: _song, bytes: bytes);
      final track = await service.applyImageBytesToSong(
        song: _song,
        bytes: bytes,
      );
      expect(songs.covers, {
        '/1': track.albumArtPath,
        '/2': album.albumArtPath,
      });
      expect(File(album.albumArtPath!).existsSync(), isTrue);
      songs.fail = true;
      await expectLater(
        service.applyImageBytes(song: _song, bytes: bytes),
        throwsStateError,
      );
      expect(dir.listSync(recursive: true).whereType<File>(), hasLength(2));
      expect(File(track.albumArtPath!).readAsBytesSync(), bytes);
      songs.fail = false;
      final updated = await service.applyImageBytes(song: _song, bytes: bytes);
      expect(updated.albumArtPath, isNot(album.albumArtPath));
      expect(songs.covers.values.toSet(), {updated.albumArtPath});
      expect(
        dir.listSync(recursive: true).whereType<File>().single.path,
        updated.albumArtPath,
      );
    },
  );
}
