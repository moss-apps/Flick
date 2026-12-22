import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/features/search/providers/global_search_provider.dart';
import 'package:flick/models/song.dart';
import 'package:flick/providers/artist_separation_provider.dart';
import 'package:flick/providers/playlist_provider.dart';
import 'package:flick/providers/songs_provider.dart';
import 'package:flick/services/artist_name_parser.dart';
import 'package:flick/services/playlist_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Songs implements SongRepository {
  _Songs(this.songs);

  final List<Song> songs;

  @override
  Future<List<Song>> getAllSongs({bool includeHidden = false}) async => songs;

  @override
  Future<List<Song>> getSongsForSource(dynamic source) async => songs;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'artist search updates immediately when comma grouping is enabled',
    () async {
      SharedPreferences.setMockInitialValues({});
      ArtistNameParser.configure(ArtistSeparationSettings.defaults);
      addTearDown(
        () => ArtistNameParser.configure(ArtistSeparationSettings.defaults),
      );
      const track = Song(
        id: '1',
        title: 'Collaboration',
        artist: 'Artist A, Artist B',
        albumArtist: 'Album Artist',
        duration: Duration(minutes: 3),
        fileType: 'FLAC',
      );
      final container = ProviderContainer.test(
        overrides: [
          songRepositoryProvider.overrideWithValue(_Songs([track])),
          songLibraryWatchProvider.overrideWithValue(const Stream.empty()),
          playlistServiceProvider.overrideWithValue(PlaylistService()),
        ],
      );
      final provider = globalSearchResultsProvider('Artist B');
      container.listen(provider, (_, _) {});

      final before = await container.read(provider.future);
      expect(before.artists.single.key, track.artist);

      await container
          .read(artistSeparationSettingsProvider.notifier)
          .setSeparator(ArtistSeparator.comma, true);

      final after = await container.read(provider.future);
      expect(after.artists.single.key, 'Artist B');
      expect(after.artists.single.value, [track]);
      expect(after.artists.single.value.single.artist, 'Artist A, Artist B');
    },
  );
}
