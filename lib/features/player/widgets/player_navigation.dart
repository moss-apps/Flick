import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flick/widgets/common/flick_snackbar.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/navigation/root_navigator.dart';
import 'package:flick/core/utils/navigation_helper.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/features/albums/screens/album_detail_screen.dart';
import 'package:flick/features/artists/screens/artist_detail_screen.dart';
import 'package:flick/models/song.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/widgets/common/glass_bottom_sheet.dart';

class PlayerNavigation {
  final PlayerService playerService;
  final SongRepository songRepository;

  const PlayerNavigation({
    required this.playerService,
    required this.songRepository,
  });

  Future<void> queueSong(BuildContext context, Song song) async {
    await playerService.addToQueue(song);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showFlickSnackBar(
      SnackBar(
        content: Text(l10n.englishForFilipino.queued(song.title)),
        duration: const Duration(seconds: 2),
        action: SnackBarAction(
          label: l10n.englishForFilipino.viewQueue,
          onPressed: () {
            NavigationHelper.navigateToQueue(context);
          },
        ),
      ),
    );
  }

  Future<void> openQueue(BuildContext context) async {
    await NavigationHelper.navigateToQueue(context);
  }

  Future<void> openArtistFromSong(BuildContext context, Song song) async {
    final savedSong = await songRepository.getSongById(song.id);
    if (!context.mounted) return;
    final artistNames = (savedSong ?? song).resolvedArtists;
    if (artistNames.isEmpty) {
      ScaffoldMessenger.of(context).showFlickSnackBar(
        SnackBar(
          content: Text(l10n.englishForFilipino.artistIsNotAvailableForThis),
        ),
      );
      return;
    }

    var artistName = artistNames.first;
    if (artistNames.length > 1) {
      final selected = await GlassBottomSheet.show<String>(
        context: context,
        title: l10n.englishForFilipino.goToArtist,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final name in artistNames)
              ListTile(
                leading: const Icon(LucideIcons.userRound),
                title: Text(name),
                trailing: const Icon(LucideIcons.chevronRight),
                onTap: () => Navigator.of(context, rootNavigator: true).pop(name),
              ),
          ],
        ),
      );
      if (selected == null || !context.mounted) return;
      artistName = selected;
    }

    final artistMap = await songRepository.getSongsByArtist();
    final artistKey = artistName.toLowerCase();
    final groupName = artistMap.keys
        .where((name) => name.toLowerCase() == artistKey)
        .firstOrNull;
    final artistSongs = artistMap[groupName];
    if (!context.mounted) return;

    if (groupName == null || artistSongs == null || artistSongs.isEmpty) {
      ScaffoldMessenger.of(context).showFlickSnackBar(
        SnackBar(
          content: Text(l10n.englishForFilipino.couldNotLoadArtistSongs),
        ),
      );
      return;
    }

    final route = MaterialPageRoute<void>(
      builder: (_) => ArtistDetailScreen(
        artistName: groupName,
        songs: artistSongs,
        artistArt: _firstArt(artistSongs),
        artistArtSourcePath: _firstSourcePath(artistSongs),
        playerService: playerService,
      ),
    );

    if (_isFullPlayerContext(context)) {
      await _popFullPlayerAndPushNested(context, route);
      return;
    }

    await Navigator.of(context).push(route);
  }

  Future<void> openAlbumFromSong(BuildContext context, Song song) async {
    final albumGroup = await songRepository.getAlbumGroupForSong(song);
    if (!context.mounted) return;

    if (albumGroup == null || albumGroup.songs.isEmpty) {
      ScaffoldMessenger.of(context).showFlickSnackBar(
        SnackBar(content: Text(l10n.englishForFilipino.couldNotLoadAlbumSongs)),
      );
      return;
    }

    final route = MaterialPageRoute<void>(
      builder: (_) => AlbumDetailScreen(
        albumName: albumGroup.albumName,
        albumArtist: albumGroup.albumArtist,
        songs: albumGroup.songs,
        albumArt: _firstArt(albumGroup.songs),
        albumArtSourcePath: _firstSourcePath(albumGroup.songs),
        playerService: playerService,
      ),
    );

    if (_isFullPlayerContext(context)) {
      await _popFullPlayerAndPushNested(context, route);
      return;
    }

    await Navigator.of(context).push(route);
  }

  bool _isFullPlayerContext(BuildContext context) {
    if (NavigationHelper.isFullPlayerOpen) return true;
    final route = ModalRoute.of(context);
    return route?.settings.name == '/full_player';
  }

  Future<void> _popFullPlayerAndPushNested(
    BuildContext context,
    Route<void> route,
  ) async {
    if (context.mounted) Navigator.of(context).pop();
    final delay = AppConstants.animationNormal;
    if (delay != Duration.zero) {
      await Future.delayed(delay);
    } else {
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
    final nested = nestedNavigatorKey.currentState;
    if (nested != null) {
      await nested.push(route);
      return;
    }
    final root = rootNavigatorKey.currentState;
    if (root != null) {
      await root.push(route);
    }
  }
}

String? _firstArt(List<Song> songs) {
  for (final item in songs) {
    final art = item.albumArt;
    if (art != null && art.isNotEmpty) {
      return art;
    }
  }
  return null;
}

String? _firstSourcePath(List<Song> songs) {
  for (final item in songs) {
    final filePath = item.filePath;
    if (filePath != null && filePath.isNotEmpty) {
      return filePath;
    }
  }
  return null;
}
