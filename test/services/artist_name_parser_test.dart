import 'package:flick/models/song.dart';
import 'package:flick/services/artist_name_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    ArtistNameParser.configure(ArtistSeparationSettings.defaults);
  });
  tearDown(() => ArtistNameParser.configure(ArtistSeparationSettings.defaults));

  group('defaults', () {
    test('semicolon splits a credit', () {
      expect(ArtistNameParser.resolve(artist: 'Artist A; Artist B'), [
        'Artist A',
        'Artist B',
      ]);
    });

    test('comma is left untouched until enabled', () {
      expect(ArtistNameParser.resolve(artist: 'Artist A, Artist B'), [
        'Artist A, Artist B',
      ]);
    });

    test('single artist stays a single entry', () {
      expect(ArtistNameParser.resolve(artist: 'Artist A'), ['Artist A']);
    });

    test('blank credit resolves to no artists', () {
      expect(ArtistNameParser.resolve(artist: '   '), isEmpty);
    });

    test('whitespace and empty entries are trimmed away', () {
      expect(ArtistNameParser.resolve(artist: ' A ;; B ; '), ['A', 'B']);
    });

    test('duplicates are removed case-insensitively', () {
      expect(ArtistNameParser.resolve(artist: 'A; a; B'), ['A', 'B']);
    });
  });

  group('opt-in separators', () {
    test('comma splits when enabled', () {
      final settings = ArtistSeparationSettings.defaults.copyWith(
        separators: {ArtistSeparator.semicolon, ArtistSeparator.comma},
      );

      expect(
        ArtistNameParser.resolve(
          artist: 'Artist A, Artist B',
          settings: settings,
        ),
        ['Artist A', 'Artist B'],
      );
    });

    test('featuring splits on feat, feat. ft and ft.', () {
      final settings = ArtistSeparationSettings.defaults.copyWith(
        separators: {ArtistSeparator.featuring},
      );

      expect(
        ArtistNameParser.resolve(
          artist: 'Artist A feat. Artist B ft. Artist C',
          settings: settings,
        ),
        ['Artist A', 'Artist B', 'Artist C'],
      );
    });

    test('custom separators are treated literally', () {
      final settings = ArtistSeparationSettings.defaults.copyWith(
        separators: {},
        customSeparators: [' with '],
      );

      expect(
        ArtistNameParser.resolve(
          artist: 'Without You WITH Artist B',
          settings: settings,
        ),
        ['Without You', 'Artist B'],
      );
    });

    test('custom regex characters are escaped', () {
      final settings = ArtistSeparationSettings.defaults.copyWith(
        separators: {},
        customSeparators: [' | '],
      );

      expect(
        ArtistNameParser.resolve(
          artist: 'Artist A | Artist B',
          settings: settings,
        ),
        ['Artist A', 'Artist B'],
      );
    });
  });

  group('exceptions', () {
    test('comma inside a protected name is not a separator', () {
      final settings = ArtistSeparationSettings.defaults.copyWith(
        separators: {ArtistSeparator.semicolon, ArtistSeparator.comma},
        exceptions: ['Tyler, The Creator'],
      );

      expect(
        ArtistNameParser.resolve(
          artist: 'Tyler, The Creator, Kali Uchis',
          settings: settings,
        ),
        ['Tyler, The Creator', 'Kali Uchis'],
      );
    });

    test('a protected name keeps the tagged capitalisation', () {
      final settings = ArtistSeparationSettings.defaults.copyWith(
        separators: {ArtistSeparator.semicolon, ArtistSeparator.comma},
        exceptions: ['tyler, the creator'],
      );

      expect(
        ArtistNameParser.resolve(
          artist: 'Tyler, The Creator; Artist B',
          settings: settings,
        ),
        ['Tyler, The Creator', 'Artist B'],
      );
    });

    test('unprotected commas still split around a protected name', () {
      final settings = ArtistSeparationSettings.defaults.copyWith(
        separators: {ArtistSeparator.comma},
        exceptions: ['Earth, Wind & Fire'],
      );

      expect(
        ArtistNameParser.resolve(
          artist: 'Earth, Wind & Fire, Artist B',
          settings: settings,
        ),
        ['Earth, Wind & Fire', 'Artist B'],
      );
    });

    test('an exception does not protect a substring of an artist name', () {
      expect(
        ArtistNameParser.resolve(
          artist: 'AC/DC Cover Band / AC/DC',
          settings: const ArtistSeparationSettings(
            separators: {ArtistSeparator.slash},
            exceptions: ['AC/DC'],
          ),
        ),
        ['AC', 'DC Cover Band', 'AC/DC'],
      );
    });
  });

  group('native multi-value tags', () {
    test('repeated native values win over parsing', () {
      expect(
        ArtistNameParser.resolve(
          artist: 'Artist A; Artist B',
          nativeArtists: const ['Artist A', 'Artist B'],
        ),
        ['Artist A', 'Artist B'],
      );
    });

    test('disabling grouping keeps the display credit', () {
      final settings = ArtistSeparationSettings.defaults.copyWith(
        enabled: false,
      );

      expect(
        ArtistNameParser.resolve(
          artist: 'Artist A; Artist B',
          nativeArtists: const ['Artist A', 'Artist B'],
          settings: settings,
        ),
        ['Artist A; Artist B'],
      );
    });

    test('explicit repeated values are not split after deduplication', () {
      expect(
        ArtistNameParser.resolve(
          artist: 'AC/DC',
          nativeArtists: ['AC/DC', 'ac/dc'],
          settings: const ArtistSeparationSettings(
            separators: {ArtistSeparator.slash},
          ),
        ),
        ['AC/DC'],
      );
    });

    test('a single joined native value is still parsed', () {
      expect(
        ArtistNameParser.resolve(
          artist: 'Artist A; Artist B',
          nativeArtists: const ['Artist A; Artist B'],
        ),
        ['Artist A', 'Artist B'],
      );
    });
  });

  group('grouping disabled', () {
    test('the display credit is kept whole', () {
      final settings = ArtistSeparationSettings.defaults.copyWith(
        enabled: false,
      );

      expect(
        ArtistNameParser.resolve(
          artist: 'Artist A; Artist B',
          settings: settings,
        ),
        ['Artist A; Artist B'],
      );
    });
  });

  group('Song.resolvedArtists', () {
    Song song({
      String artist = 'Artist A',
      List<String> nativeArtists = const [],
    }) {
      return Song(
        id: 'id',
        title: 'Title',
        artist: artist,
        nativeArtists: nativeArtists,
        duration: const Duration(seconds: 1),
        fileType: 'FLAC',
      );
    }

    test('preserves native values through a copy until the credit changes', () {
      final track = song(nativeArtists: const ['Artist A', 'Artist B']);
      expect(track.copyWith(title: 'New title').resolvedArtists, [
        'Artist A',
        'Artist B',
      ]);
      expect(track.copyWith(artist: 'Artist C').resolvedArtists, ['Artist C']);
    });

    test('existing songs reflect settings changes without a scan', () {
      final track = song(artist: 'Artist A, Artist B');
      expect(track.resolvedArtists, ['Artist A, Artist B']);
      ArtistNameParser.configure(
        const ArtistSeparationSettings(separators: {ArtistSeparator.comma}),
      );
      expect(track.resolvedArtists, ['Artist A', 'Artist B']);
      expect(track.artist, 'Artist A, Artist B');
    });

    test('falls back to the display credit', () {
      expect(song().resolvedArtists, ['Artist A']);
    });

    test('blank credits resolve to no artists', () {
      expect(song(artist: '  ').resolvedArtists, isEmpty);
    });
  });
}
