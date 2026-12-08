import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/models/song.dart';
import 'package:flutter_test/flutter_test.dart';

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
