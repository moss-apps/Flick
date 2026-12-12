import 'dart:ffi';
import 'dart:io';

import 'package:flick/data/entities/song_entity.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/models/song.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

import '../../services/isar_core_test_helper.dart';

Song _song({required String artist, String? albumArtist, int? year}) => Song(
  id: artist,
  title: 'T',
  artist: artist,
  albumArtist: albumArtist,
  year: year,
  duration: Duration(seconds: 1),
  fileType: 'FLAC',
);

void main() {
  test('artist groups share collaborations and merge case variants', () {
    final solo = _song(artist: 'Artist A');
    final collab = _song(artist: 'artist a; Artist B; ARTIST B');
    final groups = SongRepository.groupSongsByArtist([solo, collab]);

    expect(groups, {
      'Artist A': [solo, collab],
      'Artist B': [collab],
    });
  });

  final library = findIsarCoreLibrary();
  test('native artist refresh preserves legacy credits and newer edits', () async {
    Isar.initializeIsarCore(libraries: {Abi.current(): library!});
    final dir = await Directory.systemTemp.createTemp('flick_artist_tags');
    addTearDown(() => dir.delete(recursive: true));
    final isar = await Isar.open([SongEntitySchema], directory: dir.path);
    addTearDown(isar.close);
    final repository = SongRepository(isar: isar);

    SongEntity track(int id) => SongEntity()
      ..id = id
      ..filePath = '/music/$id.flac'
      ..title = 'Track $id'
      ..artist = 'Artist A'
      ..albumArtist = 'Album Artist'
      ..dateAdded = DateTime(2025)
      ..metadataComplete = true;

    await repository.upsertSongs([
      track(1),
      track(2),
      track(3)..nativeArtists = [],
      track(4)..hasLocalEdits = true,
      track(5)..startOffsetMs = 0,
      track(6)..sourceType = 'smb',
    ]);
    final candidates = await repository.getSongsMissingNativeArtistTags(
      afterId: 0,
      limit: 24,
    );
    expect(candidates.map((track) => track.id), [1, 2]);
    await repository.updateSongMetadata('/music/2.flac', artist: 'Local Artist');

    await repository.saveRefreshedNativeArtistTags([
      for (final candidate in candidates)
        (song: candidate, artists: ['Artist A', 'Artist B']),
    ]);
    final recovered = (await repository.getSongById('1'))!;
    expect(recovered.artist, 'Artist A');
    expect(recovered.albumArtist, 'Album Artist');
    expect(recovered.resolvedArtists, ['Artist A', 'Artist B']);
    expect(await repository.searchSongs('Artist B'), [recovered]);
    expect((await repository.getSongById('2'))!.resolvedArtists, ['Local Artist']);
    expect(await repository.getSongCount(), 6);
    expect(
      await repository.getSongsMissingNativeArtistTags(afterId: 0, limit: 24),
      isEmpty,
    );

    await repository.updateSongMetadata(
      '/music/1.flac',
      title: 'Edited title',
      artist: 'Artist A',
    );
    expect((await repository.getSongById('1'))!.resolvedArtists, [
      'Artist A', 'Artist B',
    ]);
  }, skip: library == null ? 'Isar native test library unavailable' : false);

  group('SongRepository.albumArtistForSong', () {
    test('literal Various Artists tag falls back to per-track artist', () {
      expect(
        SongRepository.albumArtistForSong(
          _song(artist: 'Kendrick Lamar', albumArtist: 'Various Artists'),
        ),
        'Kendrick Lamar',
      );
    });

    test('Various Artists track artist keeps the tag', () {
      expect(
        SongRepository.albumArtistForSong(
          _song(artist: 'Various Artists', albumArtist: 'various artists'),
        ),
        'various artists',
      );
    });

    test('real albumArtist tag is untouched', () {
      expect(
        SongRepository.albumArtistForSong(
          _song(artist: 'Kendrick Lamar', albumArtist: 'ScHoolboy Q'),
        ),
        'ScHoolboy Q',
      );
    });
  });

  group('SongRepository.releaseYearForSongs', () {
    test('uses the first positive year in album order', () {
      expect(
        SongRepository.releaseYearForSongs([
          _song(artist: 'A', year: null),
          _song(artist: 'B', year: 0),
          _song(artist: 'C', year: 1999),
          _song(artist: 'D', year: 2004),
        ]),
        1999,
      );
    });

    test('returns null when no track has a usable year', () {
      expect(
        SongRepository.releaseYearForSongs([
          _song(artist: 'A'),
          _song(artist: 'B', year: 0),
        ]),
        isNull,
      );
      expect(SongRepository.releaseYearForSongs(const []), isNull);
    });
  });

  group('AlbumGroup.compareByReleaseYear', () {
    AlbumGroup album(String name, String artist, int? year) => AlbumGroup(
      key: name,
      albumName: name,
      albumArtist: artist,
      songs: const [],
      releaseYear: year,
    );

    test('sorts newest first with unknown years last', () {
      final albums = [
        album('No Year', 'A', null),
        album('Old', 'A', 1970),
        album('Zero', 'A', 0),
        album('New', 'A', 2024),
      ]..sort(AlbumGroup.compareByReleaseYear);

      expect(
        albums.map((album) => album.albumName),
        ['New', 'Old', 'No Year', 'Zero'],
      );
    });

    test('ties break by album name and then artist', () {
      final albums = [
        album('Zulu', 'Z', 2000),
        album('Alpha', 'B', 2000),
        album('Alpha', 'A', 2000),
        album('Alpha', 'A', 1999),
      ]..sort(AlbumGroup.compareByReleaseYear);

      expect(
        albums.map((album) => '${album.albumName}/${album.albumArtist}'),
        ['Alpha/A', 'Alpha/B', 'Zulu/Z', 'Alpha/A'],
      );
    });
  });

  group('SongRepository.resolveGroupArtist', () {
    test('single artist stays as-is', () {
      expect(SongRepository.resolveGroupArtist({'Pink Floyd'}), 'Pink Floyd');
    });

    test('distinct albumArtists resolve to comma-joined names (untagged comp)',
        () {
      expect(
        SongRepository.resolveGroupArtist({'A Tribe Called Quest', 'De La Soul'}),
        'A Tribe Called Quest, De La Soul',
      );
    });

    test('Various Artists tag stays stable when mixed with poisoned values',
        () {
      expect(
        SongRepository.resolveGroupArtist(
          {'Various Artists', 'Kanye West', 'Jay‑Z'},
        ),
        'Various Artists',
      );
    });

    test('empty/blank values fall back to Unknown Artist', () {
      expect(SongRepository.resolveGroupArtist({''}), 'Unknown Artist');
      expect(SongRepository.resolveGroupArtist(<String>{}), 'Unknown Artist');
    });
  });
}
