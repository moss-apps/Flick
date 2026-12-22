import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flick/core/utils/string_sort_utils.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/models/playlist.dart';
import 'package:flick/models/song.dart';
import 'package:flick/providers/artist_separation_provider.dart';
import 'package:flick/providers/playlist_provider.dart';
import 'package:flick/providers/library_source_provider.dart';
import 'package:flick/providers/songs_provider.dart';
import '../models/global_search_results.dart';
import 'package:flick/l10n/l10n.dart';

final globalSearchResultsProvider =
    FutureProvider.autoDispose.family<GlobalSearchResults, String>((ref, rawQuery) async {
  final query = rawQuery.trim();
  if (query.isEmpty) return GlobalSearchResults.empty;

  final lower = query.toLowerCase();

  ref.watch(artistSeparationSettingsProvider);
  ref.watch(libraryChangeRevisionProvider);
  final repo = ref.watch(songRepositoryProvider);
  final source = ref.watch(librarySourceProvider);
  final allSongs = await repo.getSongsForSource(source);

  // Playlists – via service provider.
  List<Playlist> allPlaylists = const [];
  try {
    final service = ref.watch(playlistServiceProvider);
    allPlaylists = await service.getPlaylists();
  } catch (_) {
    // Fallback via playlistsProvider if service fails.
    final asyncPlaylists = ref.watch(playlistsProvider);
    allPlaylists = asyncPlaylists.value?.playlists ?? const [];
  }

  // --- Songs: title contains ---
  final songs = allSongs
      .where((s) => s.title.toLowerCase().contains(lower))
      .toList()
    ..sort((a, b) => compareCaseInsensitive(a.title, b.title));

  // --- Artists: distinct source-aware artist groups where name contains ---
  final artists = SongRepository.groupSongsByArtistSource(allSongs)
      .where((group) => group.name.toLowerCase().contains(lower))
      .map((group) => MapEntry(group.key, group.songs))
      .toList()
    ..sort((a, b) => compareCaseInsensitive(
          a.key.substring(a.key.indexOf('|') + 1),
          b.key.substring(b.key.indexOf('|') + 1),
        ));

  // --- Album Artists: distinct resolved albumArtist per source ---
  final albumArtistMap = <String, List<Song>>{};
  final albumArtistNames = <String, String>{};
  for (final s in allSongs) {
    final resolved = SongRepository.albumArtistForSong(s);
    if (!resolved.toLowerCase().contains(lower)) continue;
    final key = s.sourceIdentity == 'local'
        ? resolved
        : '${s.sourceIdentity}|$resolved';
    albumArtistNames[key] = resolved;
    albumArtistMap.putIfAbsent(key, () => []).add(s);
  }
  for (final list in albumArtistMap.values) {
    list.sort((a, b) => compareCaseInsensitive(a.title, b.title));
  }
  final albumArtists = albumArtistMap.entries.toList()
    ..sort((a, b) => compareCaseInsensitive(
          albumArtistNames[a.key] ?? a.key,
          albumArtistNames[b.key] ?? b.key,
        ));

  // --- Albums: source-aware grouped AlbumGroups where albumName contains ---
  final albums = SongRepository.groupAlbumSongs(allSongs)
      .where((album) => album.albumName.toLowerCase().contains(lower))
      .toList()
    ..sort((a, b) {
      final c = compareCaseInsensitive(a.albumArtist, b.albumArtist);
      if (c != 0) return c;
      final n = compareCaseInsensitive(a.albumName, b.albumName);
      if (n != 0) return n;
      return compareCaseInsensitive(a.sourceIdentity, b.sourceIdentity);
    });

  // --- Folders: FolderGroup where folder display name contains ---
  final folderGroups = <String, FolderGroup>{};
  for (final s in allSongs) {
    final rel =
        s.relativeFolderPath ??
        SongsState.extractRelativeSubfolder(s.folderUri, s.filePath);
    final folderUri = s.folderUri ?? '';
    String name;
    String key;
    if (rel.isEmpty) {
      name = SongsState.folderDisplayName(s.folderUri, s.filePath);
      if (name.isEmpty) name = l10n.unknownFolder;
      key = folderUri.isEmpty ? 'unknown::$name' : folderUri;
    } else {
      final parts = rel.split('/');
      name = parts.last;
      if (name.isEmpty) name = rel;
      key = folderUri.isEmpty ? rel : '$folderUri::$rel';
    }
    // Ensure decoded display.
    final decodedName = name;
    final existing = folderGroups[key];
    if (existing == null) {
      folderGroups[key] = FolderGroup(
        name: decodedName,
        key: key,
        folderUri: s.folderUri,
        songs: [s],
      );
    } else {
      existing.songs.add(s);
    }
  }
  // Filter folder groups by name match, then sort.
  final folders = folderGroups.values
      .where((g) => g.name.toLowerCase().contains(lower))
      .toList()
    ..sort((a, b) => compareCaseInsensitive(a.name, b.name));

  // --- Year: songs where year string contains query ---
  final yearMatches = allSongs.where((s) {
    final y = s.year;
    if (y == null) return false;
    return y.toString().contains(lower);
  }).toList()
    ..sort((a, b) {
      final yA = a.year ?? 0;
      final yB = b.year ?? 0;
      final cmp = yB.compareTo(yA);
      if (cmp != 0) return cmp;
      return compareCaseInsensitive(a.title, b.title);
    });

  // --- Playlists: name contains ---
  final playlists = allPlaylists
      .where((p) => p.name.toLowerCase().contains(lower))
      .toList()
    ..sort((a, b) => compareCaseInsensitive(a.name, b.name));

  return GlobalSearchResults(
    query: query,
    songs: songs,
    artists: artists,
    albums: albums,
    albumArtists: albumArtists,
    folders: folders,
    yearMatches: yearMatches,
    playlists: playlists,
  );
});

