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
                for (final title in ['他', '月', '月'])
                  {
                    'collectionName': title,
                    'artworkUrl100':
                        'https://example.org/${title == "月" ? "z" : "a"}',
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
    expect(snapshots.single.map((c) => c.title), ['月', '他']);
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
    expect(snapshots.single, hasLength(3));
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
