import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flick/widgets/common/flick_snackbar.dart';
import 'package:flick/widgets/common/offline_download_badge.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/utils/responsive.dart';
import 'package:flick/core/utils/navigation_helper.dart';
import 'package:flick/models/playback_context.dart';
import 'package:flick/models/song.dart';
import 'package:flick/models/playlist.dart';
import 'package:flick/services/album_art_service.dart';
import 'package:flick/services/color_extraction_service.dart';
import 'package:flick/services/offline_download_manager.dart';
import 'package:flick/services/offline_download_repository.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/data/repositories/recently_played_repository.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/providers/playlist_provider.dart';
import 'package:flick/providers/app_preferences_provider.dart';
import 'package:flick/widgets/common/cached_image_widget.dart';
import 'package:flick/widgets/common/animated_album_art.dart';
import 'package:flick/widgets/common/scroll_fade_wrapper.dart';
import 'package:flick/widgets/common/song_tile_thumbnail.dart';
import 'package:flick/widgets/common/detail_header.dart';
import 'package:flick/widgets/common/detail_description.dart';
import 'package:flick/widgets/common/flick_dialog.dart';
import 'package:flick/providers/detail_description_provider.dart';
import 'package:flick/features/player/widgets/sleep_timer_bottom_sheet.dart';
import 'package:flick/providers/favorites_provider.dart';
import 'package:flick/providers/songs_provider.dart';
import 'package:flick/widgets/common/surface_icon_button.dart';
import 'package:flick/features/playlists/playlist_cover_actions.dart';
import 'package:flick/features/playlists/playlist_header_meta.dart';
import 'package:flick/features/playlists/playlist_rename_action.dart';
import 'package:flick/features/playlists/widgets/playlist_sort_bottom_sheet.dart';
import 'package:flick/features/songs/widgets/song_actions_button.dart';
import 'package:flick/l10n/l10n.dart';

class PlaylistDetailScreen extends ConsumerStatefulWidget {
  final Playlist playlist;

  const PlaylistDetailScreen({super.key, required this.playlist});

  @override
  ConsumerState<PlaylistDetailScreen> createState() =>
      _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends ConsumerState<PlaylistDetailScreen>
    with ArtworkExtractionScrollGate {
  static const Color _darkBase = Color(0xFF121212);
  static const double _backgroundBlend = 0.22;
  static const String _sortPrefsKeyPrefix = 'playlist_sort_';

  final PlayerService _playerService = PlayerService();
  final SongRepository _songRepository = SongRepository();
  final RecentlyPlayedRepository _recentlyPlayedRepository =
      RecentlyPlayedRepository();
  final ColorExtractionService _colorService = ColorExtractionService();

  final ScrollController _scrollController = ScrollController();
  bool _showAppBarActions = false;

  List<Song> _songs = [];
  List<int> _songPositions = [];
  Playlist? _displayedPlaylist;
  (Playlist, List<int>)? _dragMembership;
  int _loadRevision = 0;
  bool _editingMembership = false;
  bool _isLoading = true;
  Color? _playlistColor;
  PlaylistSortOption _sortOption = PlaylistSortOption.manual;

  String get _sortPrefsKey => '$_sortPrefsKeyPrefix${widget.playlist.id}';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    unawaited(_init());
  }

  Future<void> _init() async {
    await _loadSortOption();
    await _loadSongs();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    disposeArtworkGate();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final show = _scrollController.offset > 250;
    if (show != _showAppBarActions) {
      setState(() => _showAppBarActions = show);
    }
  }

  Playlist get _currentPlaylist {
    return ref.read(playlistsProvider).value?.getPlaylist(widget.playlist.id) ??
        _displayedPlaylist ??
        widget.playlist;
  }

  Duration get _totalDuration {
    var total = Duration.zero;
    for (final song in _songs) {
      total += song.duration;
    }
    return total;
  }

  String get _formattedTotalDuration {
    final hours = _totalDuration.inHours;
    final minutes = _totalDuration.inMinutes.remainder(60);
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }

  /// First song that contributes artwork, so motion art can match the same
  /// album the hero image came from.
  Song? _getArtSong(List<Song> songs) {
    for (final song in songs) {
      if (song.albumArt != null && song.albumArt!.isNotEmpty) {
        return song;
      }
    }
    return null;
  }

  String? _getSourcePath(List<Song> songs) {
    for (final song in songs) {
      if (song.filePath != null && song.filePath!.isNotEmpty) {
        return song.filePath;
      }
    }
    return null;
  }

  bool get _hasLossless {
    const losslessTypes = {'FLAC', 'WAV', 'ALAC', 'AIFF', 'APE', 'WV'};
    for (final song in _songs) {
      if (song.isDsd) return true;
      if (losslessTypes.contains(song.fileType.toUpperCase())) return true;
      if ((song.bitDepth ?? 0) >= 24) return true;
      if ((song.sampleRate ?? 0) >= 88200) return true;
    }
    return false;
  }

  Future<void> _loadSortOption() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_sortPrefsKey);
    if (value == null) return;
    final option = PlaylistSortOption.values.firstWhere(
      (o) => o.name == value,
      orElse: () => PlaylistSortOption.manual,
    );
    if (mounted && option != _sortOption) {
      setState(() => _sortOption = option);
    }
  }

  void _setSortOption(PlaylistSortOption option) {
    if (option == _sortOption) return;
    final byId = {for (final song in _songs) song.id: song};
    setState(() {
      _sortOption = option;
      final playlist = _displayedPlaylist;
      if (playlist != null) _setVisibleSongs(playlist, byId);
    });
    unawaited(
      SharedPreferences.getInstance().then(
        (prefs) => prefs.setString(_sortPrefsKey, option.name),
      ),
    );
  }

  void _setVisibleSongs(Playlist playlist, Map<String, Song> byId) {
    final positions = <String, Queue<int>>{};
    final songs = <Song>[];
    for (var i = 0; i < playlist.songIds.length; i++) {
      final id = playlist.songIds[i];
      final song = byId[id];
      if (song == null) continue;
      songs.add(song);
      (positions[id] ??= Queue<int>()).addLast(i);
    }
    _songs = sortPlaylistSongs(
      songs: songs,
      playlist: playlist,
      option: _sortOption,
    );
    _songPositions = [
      for (final song in _songs) positions[song.id]!.removeFirst(),
    ];
  }

  Future<void> _loadSongs({Playlist? snapshot}) async {
    if (!mounted) return;
    final playlist = snapshot ?? _currentPlaylist;
    final revision = ++_loadRevision;
    final byId = await _songRepository.getSongsByIds(playlist.songIds);
    if (!mounted || revision != _loadRevision) return;
    setState(() {
      _displayedPlaylist = playlist;
      _setVisibleSongs(playlist, byId);
      _isLoading = false;
    });
    unawaited(_extractPlaylistColor(playlist));
  }

  Future<void> _extractPlaylistColor(Playlist playlist) async {
    final coverPath = playlist.coverPath;
    if (coverPath != null && coverPath.isNotEmpty) {
      final color = await _colorService.extractDominantColor(coverPath);
      if (!mounted) return;
      setState(() => _playlistColor = color);
      return;
    }

    final songIds = playlist.songIds;
    if (_songs.isEmpty) return;

    final mostPlayed = await _recentlyPlayedRepository.getMostPlayedSongAmong(
      songIds,
    );
    if (!mounted || _songs.isEmpty) return;
    final topSong =
        mostPlayed ??
        _songs.firstWhere(
          (s) => s.albumArt != null && s.albumArt!.isNotEmpty,
          orElse: () => _songs.first,
        );

    String? source = topSong.albumArt;
    if (source == null || source.isEmpty) {
      final sourcePath = topSong.filePath;
      if (sourcePath == null || sourcePath.isEmpty) return;
      source = await AlbumArtService.instance.resolveArtworkPath(
        existingPath: null,
        audioSourcePath: sourcePath,
      );
      if (source == null || !mounted) return;
    }
    final color = await _colorService.extractDominantColor(source);
    if (!mounted) return;
    setState(() => _playlistColor = color);
  }

  Color _tintBackground(double blend) {
    if (_playlistColor == null) return AppColors.background;
    return Color.lerp(_darkBase, _playlistColor!, blend)!;
  }

  PlaybackContext get _playlistContext {
    final playlist =
        ref.read(playlistProvider(widget.playlist.id)) ?? widget.playlist;
    return PlaybackContext(
      source: PlaybackSource.playlist,
      sourceId: playlist.id,
      sourceName: playlist.name,
    );
  }

  void _playSong(Song song) {
    if (_songs.isEmpty) return;
    _playerService.play(song, playlist: _songs, context: _playlistContext);
    NavigationHelper.navigateToFullPlayer(
      context,
      heroTag: 'playlist_song_${song.id}',
    );
  }

  void _playAll() {
    if (_songs.isEmpty) return;
    _playerService.play(
      _songs.first,
      playlist: _songs,
      context: _playlistContext,
    );
    NavigationHelper.navigateToFullPlayer(
      context,
      heroTag: 'playlist_play_all',
    );
  }

  void _shuffleAll() {
    if (_songs.isEmpty) return;
    final shuffled = List<Song>.from(_songs)..shuffle();
    _playerService.play(
      shuffled.first,
      playlist: shuffled,
      context: _playlistContext,
    );
    NavigationHelper.navigateToFullPlayer(context, heroTag: 'playlist_shuffle');
  }

  Future<void> _queueAll() async {
    if (_songs.isEmpty) return;
    for (final song in _songs) {
      await _playerService.addToQueue(song);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showFlickSnackBar(
      SnackBar(
        content: Text(l10n.englishForFilipino.queuedSongs(_songs.length)),
        action: SnackBarAction(
          label: l10n.englishForFilipino.viewQueue,
          onPressed: () => NavigationHelper.navigateToQueue(context),
        ),
      ),
    );
  }

  bool get _isAllFavorites {
    final favs = ref.watch(favoritesProvider).value;
    if (favs == null || _songs.isEmpty) return false;
    return _songs.every((s) => favs.isFavorite(s.id));
  }

  Future<void> _toggleFavoriteAll() async {
    if (_songs.isEmpty) return;
    final favIds =
        ref.read(favoritesProvider).value?.favoriteIds ?? const <String>{};
    final notifier = ref.read(favoritesProvider.notifier);
    final isAll = _songs.every((s) => favIds.contains(s.id));
    if (isAll) {
      for (final song in _songs) {
        await notifier.removeFavorite(song.id);
      }
    } else {
      for (final song in _songs) {
        if (!favIds.contains(song.id)) {
          await notifier.addFavorite(song.id);
        }
      }
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showFlickSnackBar(
      SnackBar(
        content: Text(
          isAll ? l10n.removedFromFavorites3 : l10n.addedToFavorites,
        ),
      ),
    );
  }

  String get _descriptionKey => 'playlist|${widget.playlist.id}';

  Future<void> _editDescription() async {
    final current = ref.read(detailDescriptionProvider(_descriptionKey));
    final result = await FlickDialogs.input(
      context,
      title: current.isEmpty ? l10n.addDescription : l10n.editDescription,
      hintText: l10n.writeADescription,
      initialValue: current,
      confirmLabel: l10n.save,
      keyboardType: TextInputType.multiline,
      validator: (_) => null,
    );
    if (result == null) return;
    await ref
        .read(detailDescriptionsProvider.notifier)
        .save(_descriptionKey, result);
  }

  Future<void> _renamePlaylist() async {
    await PlaylistRenameAction.show(context, ref, _currentPlaylist);
  }

  Future<void> _saveNetworkCopy({List<String>? intendedSongIds}) async {
    final copy = await ref
        .read(playlistServiceProvider)
        .saveNetworkPlaylistCopy(
          widget.playlist.id,
          intendedSongIds: intendedSongIds,
        );
    if (!mounted) return;
    if (copy != null) {
      ref.invalidate(playlistsProvider);
      ScaffoldMessenger.maybeOf(
        context,
      )?.showFlickSnackBar(SnackBar(content: Text(l10n.playlistSavedLocally)));
    }
  }

  Future<void> _reloadNetworkPlaylist() async {
    try {
      final updated = await ref
          .read(playlistServiceProvider)
          .reloadNetworkPlaylist(widget.playlist.id);
      if (!mounted) return;
      if (updated == null) {
        _showNetworkEditFailed(l10n.couldNotReloadPlaylist);
        return;
      }
      ref.invalidate(playlistsProvider);
      await _loadSongs(snapshot: updated);
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showFlickSnackBar(
        SnackBar(content: Text(l10n.reloadedPlaylistFromServer)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showFlickSnackBar(
        SnackBar(content: Text(l10n.couldNotReloadPlaylist)),
      );
    }
  }

  void _showNetworkEditFailed(String message, {List<String>? intendedSongIds}) {
    if (!mounted) return;
    final playlist = _currentPlaylist;
    ScaffoldMessenger.maybeOf(context)?.showFlickSnackBar(
      SnackBar(
        content: Text(message),
        action: playlist.isNetworkSource
            ? SnackBarAction(
                label: l10n.saveLocalCopy,
                onPressed: () => unawaited(
                  _saveNetworkCopy(intendedSongIds: intendedSongIds),
                ),
              )
            : null,
      ),
    );
  }

  Future<void> _reorderSongs(int oldIndex, int newIndex) async {
    final drag = _dragMembership;
    _dragMembership = null;
    if (drag == null ||
        _editingMembership ||
        _sortOption != PlaylistSortOption.manual ||
        oldIndex == newIndex ||
        oldIndex + 1 == newIndex) {
      return;
    }
    final (playlist, positions) = drag;
    if (oldIndex < 0 ||
        oldIndex >= positions.length ||
        newIndex < 0 ||
        newIndex > positions.length) {
      return;
    }
    final from = positions[oldIndex];
    final to = newIndex == positions.length
        ? positions.last + 1
        : positions[newIndex];
    final intended = List<String>.of(playlist.songIds);
    final moved = intended.removeAt(from);
    intended.insert(from < to ? to - 1 : to, moved);
    _editingMembership = true;
    try {
      final ok = await ref
          .read(playlistsProvider.notifier)
          .reorderSongs(playlist.id, from, to, expected: playlist);
      if (!mounted) return;
      if (!ok) {
        _showNetworkEditFailed(
          playlist.isNetworkSource
              ? l10n.playlistChangedReorder
              : l10n.couldNotReorderPlaylist,
          intendedSongIds: intended,
        );
        return;
      }
      await _refreshMembership();
    } finally {
      _editingMembership = false;
    }
  }

  Future<void> _removeSong(Playlist? playlist, Song song, int position) async {
    if (playlist == null ||
        _editingMembership ||
        position >= playlist.songIds.length ||
        playlist.songIds[position] != song.id) {
      return;
    }
    _editingMembership = true;
    try {
      final ok = await ref
          .read(playlistsProvider.notifier)
          .removeSongFromPlaylist(
            playlist.id,
            song.id,
            occurrenceIndex: position,
            expected: playlist,
          );
      if (!mounted) return;
      if (!ok) {
        _showNetworkEditFailed(
          playlist.isNetworkSource
              ? l10n.playlistChangedRemove
              : l10n.couldNotRemoveSong,
          intendedSongIds: List<String>.of(playlist.songIds)
            ..removeAt(position),
        );
        return;
      }
      await _refreshMembership();
    } finally {
      _editingMembership = false;
    }
  }

  Future<void> _refreshMembership() async {
    final playlist = await ref
        .read(playlistServiceProvider)
        .getPlaylist(widget.playlist.id);
    if (mounted && playlist != null) await _loadSongs(snapshot: playlist);
  }

  Future<void> _refreshCoverColor() async {
    final playlist = await ref
        .read(playlistServiceProvider)
        .getPlaylist(widget.playlist.id);
    if (!mounted) return;
    unawaited(_extractPlaylistColor(playlist ?? _currentPlaylist));
  }

  Future<void> _editCover() async {
    final changed = await PlaylistCoverActions.edit(
      context,
      ref,
      _currentPlaylist,
    );
    if (!mounted || !changed) return;
    unawaited(_refreshCoverColor());
  }

  Future<void> _changeCover() async {
    final changed = await PlaylistCoverActions.choose(
      context,
      ref,
      _currentPlaylist,
    );
    if (!mounted || !changed) return;
    unawaited(_refreshCoverColor());
  }

  Future<void> _removeCover() async {
    final changed = await PlaylistCoverActions.remove(
      context,
      ref,
      _currentPlaylist,
    );
    if (!mounted || !changed) return;
    unawaited(_refreshCoverColor());
  }

  void _showMore() {
    final hasCover = _currentPlaylist.coverPath != null;
    DetailMoreSheet.show(
      context,
      items: [
        if (_currentPlaylist.isNetworkSource) ...[
          DetailMoreSheetItem(
            icon: LucideIcons.copy,
            label: l10n.saveLocalCopy,
            onTap: _saveNetworkCopy,
          ),
          DetailMoreSheetItem(
            icon: LucideIcons.refreshCw,
            label: l10n.reloadFromServer,
            onTap: _reloadNetworkPlaylist,
          ),
        ],
        DetailMoreSheetItem(
          icon: LucideIcons.pencilLine,
          label: l10n.englishForFilipino.rename,
          onTap: _renamePlaylist,
        ),
        if (hasCover)
          DetailMoreSheetItem(
            icon: LucideIcons.pencil,
            label: l10n.englishForFilipino.editCover,
            onTap: _editCover,
          ),
        DetailMoreSheetItem(
          icon: LucideIcons.imagePlus,
          label: hasCover
              ? l10n.englishForFilipino.changeCover
              : l10n.englishForFilipino.setCover,
          onTap: _changeCover,
        ),
        if (hasCover)
          DetailMoreSheetItem(
            icon: LucideIcons.imageOff,
            label: l10n.englishForFilipino.removeCover,
            onTap: _removeCover,
          ),
        DetailMoreSheetItem(
          icon: LucideIcons.alignLeft,
          label: ref.read(detailDescriptionProvider(_descriptionKey)).isEmpty
              ? l10n.englishForFilipino.addDescription2
              : l10n.englishForFilipino.editDescription2,
          onTap: _editDescription,
        ),
        DetailMoreSheetItem(
          icon: LucideIcons.arrowDownAZ,
          label: l10n.englishForFilipino.sortSongs,
          onTap: () => PlaylistSortBottomSheet.show(
            context,
            currentSort: _sortOption,
            onSortChanged: _setSortOption,
          ),
        ),
        DetailMoreSheetItem(
          icon: LucideIcons.moonStar,
          label: l10n.englishForFilipino.sleepTimer,
          onTap: () => SleepTimerBottomSheet.show(context, _playerService),
        ),
      ],
    );
  }

  void _openPlaylist(Playlist playlist) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlaylistDetailScreen(playlist: playlist),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(playlistsProvider, (_, next) {
      final latest = next.value?.getPlaylist(widget.playlist.id);
      final displayed = _displayedPlaylist;
      if (latest != null &&
          !_editingMembership &&
          (displayed == null ||
              !listEquals(latest.songIds, displayed.songIds) ||
              !listEquals(latest.remoteEntryIds, displayed.remoteEntryIds))) {
        unawaited(_loadSongs(snapshot: latest));
      }
    });
    final playlist = _currentPlaylist;
    final displayed = _displayedPlaylist;
    final songs = _songs;
    final positions = _songPositions;
    final allPlaylists =
        ref.watch(playlistsProvider).value?.playlists ?? const <Playlist>[];
    final otherPlaylists = allPlaylists
        .where((p) => p.id != playlist.id)
        .toList();
    final bgColor = _tintBackground(_backgroundBlend);
    // The playlist header stays in English under Taglish, while the playlist
    // name, song metadata and the rest of the screen keep the active locale.
    final headerCopy = context.l10n.englishForFilipino;
    final meta = buildPlaylistHeaderMeta(
      l10n: headerCopy,
      songCount: _songs.length,
      totalDuration: _formattedTotalDuration,
      createdAt: playlist.createdAt,
      updatedAt: playlist.updatedAt,
    );

    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(begin: AppColors.background, end: bgColor),
      duration: AppConstants.animationSlow,
      curve: Curves.easeOut,
      builder: (context, animatedBg, _) {
        final resolvedBg = animatedBg ?? AppColors.background;
        final prefs = ref.watch(appPreferencesProvider);
        return Stack(
          children: [
            Scaffold(
              backgroundColor: resolvedBg,
              body: AdaptiveColorProvider(
                backgroundColor: resolvedBg,
                albumDominantColor: _playlistColor,
                child: NotificationListener<ScrollNotification>(
                  onNotification: onScrollNotification,
                  child: CustomScrollView(
                    controller: _scrollController,
                    slivers: [
                      DetailHeader(
                        expanded: prefs.detailHeaderArtExpanded,
                        centeredTitle: prefs.detailHeaderCenteredTitle,
                        artBuilder: (_) => _buildCollageBackground(),
                        artColor: _playlistColor,
                        title: playlist.name,
                        subtitle: null,
                        meta: meta,
                        lossless: _hasLossless,
                        losslessLabel: headerCopy.lossless,
                        fadeTo: resolvedBg,
                        onBack: () => Navigator.of(context).pop(),
                      ),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: AppConstants.spacingMd),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppConstants.spacingLg,
                            vertical: AppConstants.spacingXxs,
                          ),
                          child: DetailActionCapsule(
                            isFavorite: _isAllFavorites,
                            onToggleFavorite: _toggleFavoriteAll,
                            onShuffle: _shuffleAll,
                            onPlay: _playAll,
                            onQueue: _queueAll,
                            onMore: _showMore,
                            primaryColor: _playlistColor,
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppConstants.spacingLg,
                            vertical: AppConstants.spacingXxs,
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: OfflineDownloadSummaryLabel(songs: _songs),
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: DetailDescription(
                          descriptionKey: _descriptionKey,
                        ),
                      ),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: AppConstants.spacingLg),
                      ),
                      if (_isLoading)
                        SliverFillRemaining(
                          child: Center(
                            child: CircularProgressIndicator(
                              color: context.adaptiveTextSecondary,
                            ),
                          ),
                        )
                      else if (_songs.isEmpty)
                        SliverFillRemaining(
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  LucideIcons.music,
                                  size: context.responsiveIcon(
                                    AppConstants.iconSizeXl,
                                  ),
                                  color: context.adaptiveTextTertiary
                                      .withValues(alpha: 0.5),
                                ),
                                const SizedBox(height: AppConstants.spacingMd),
                                Text(
                                  l10n.noSongsInThisPlaylist,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        color: context.adaptiveTextSecondary,
                                      ),
                                ),
                                const SizedBox(height: AppConstants.spacingSm),
                                Text(
                                  l10n.addSongsFromThePlayerMenu,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: context.adaptiveTextTertiary,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else ...[
                        _buildSectionTitle(
                          context,
                          l10n.songs14,
                          trailing: _buildSortButton(context),
                        ),
                        SliverPadding(
                          padding: EdgeInsets.only(
                            bottom: AppConstants.navBarHeight + 80,
                          ),
                          sliver: SliverReorderableList(
                            proxyDecorator: (child, index, animation) {
                              return Material(
                                elevation: 4,
                                color: Colors.transparent,
                                borderRadius: BorderRadius.circular(
                                  AppConstants.radiusMd,
                                ),
                                child: child,
                              );
                            },
                            onReorderStart: (_) {
                              _dragMembership = displayed == null
                                  ? null
                                  : (displayed, positions);
                            },
                            onReorder: _reorderSongs,
                            itemBuilder: (context, index) {
                              final song = songs[index];
                              final position = positions[index];
                              return _SongTile(
                                key: ValueKey('${song.id}:$position'),
                                song: song,
                                index: _sortOption == PlaylistSortOption.manual
                                    ? index
                                    : null,
                                onTap: () => _playSong(song),
                                onRemove: () =>
                                    _removeSong(displayed, song, position),
                              );
                            },
                            itemCount: songs.length,
                          ),
                        ),
                      ],
                      if (otherPlaylists.isNotEmpty) ...[
                        _buildSectionTitle(context, l10n.otherPlaylists),
                        SliverToBoxAdapter(
                          child: SizedBox(
                            height: 180,
                            child: ListView.separated(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppConstants.spacingLg,
                              ),
                              scrollDirection: Axis.horizontal,
                              itemCount: otherPlaylists.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: AppConstants.spacingMd),
                              itemBuilder: (context, index) {
                                final other = otherPlaylists[index];
                                return _PlaylistCard(
                                  playlist: other,
                                  onTap: () => _openPlaylist(other),
                                );
                              },
                            ),
                          ),
                        ),
                        const SliverToBoxAdapter(
                          child: SizedBox(
                            height: AppConstants.navBarHeight + 120,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            _buildOverlayTopBar(context, resolvedBg),
          ],
        );
      },
    );
  }

  bool get _hasDownloadableSongs =>
      _songs.any((s) => s.isNetworkSource && s.remoteId != null);

  Future<void> _downloadPlaylist() async {
    if (!_hasDownloadableSongs) return;
    await OfflineDownloadManager.instance.enqueuePlaylist(
      playlistId: widget.playlist.id,
      songs: _songs,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showFlickSnackBar(SnackBar(content: Text(l10n.downloadQueued)));
  }

  Future<void> _removePlaylistDownloads() async {
    if (!_hasDownloadableSongs) return;
    final confirmed = await FlickDialogs.confirm(
      context,
      title: l10n.removeDownloadConfirmTitle,
      message: l10n.removeDownloadConfirmBody,
      confirmLabel: l10n.removePlaylistDownloads,
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    await OfflineDownloadManager.instance.removeOwner(
      OfflineDownloadRepository.playlistOwner(widget.playlist.id),
    );
    ref.invalidate(songsProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showFlickSnackBar(SnackBar(content: Text(l10n.downloadRemoved)));
  }

  Widget _buildOverlayTopBar(BuildContext context, Color bg) {
    final playlist = _currentPlaylist;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: AnimatedOpacity(
        duration: AppConstants.animationFast,
        opacity: _showAppBarActions ? 1.0 : 0.0,
        child: IgnorePointer(
          ignoring: !_showAppBarActions,
          child: Container(
            color: bg,
            padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                    LucideIcons.chevronLeft,
                    color: context.adaptiveTextPrimary,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          playlist.name,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: context.adaptiveTextPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                          maxLines: 1,
                        ),
                      ),
                      Text(
                        '${_songs.length} songs${_songs.isNotEmpty ? ' • $_formattedTotalDuration' : ''}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.adaptiveTextSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    LucideIcons.play,
                    color: context.adaptiveTextPrimary,
                    size: 20,
                  ),
                  onPressed: _playAll,
                ),
                IconButton(
                  icon: Icon(
                    LucideIcons.shuffle,
                    color: context.adaptiveTextPrimary,
                    size: 20,
                  ),
                  onPressed: _shuffleAll,
                ),
                if (_hasDownloadableSongs)
                  PopupMenuButton<String>(
                    icon: Icon(
                      LucideIcons.ellipsisVertical,
                      color: context.adaptiveTextPrimary,
                      size: 20,
                    ),
                    onSelected: (value) {
                      if (value == 'download') {
                        unawaited(_downloadPlaylist());
                      } else if (value == 'remove') {
                        unawaited(_removePlaylistDownloads());
                      }
                    },
                    itemBuilder: (menuContext) => [
                      PopupMenuItem(
                        value: 'download',
                        child: Text(l10n.downloadPlaylistForOffline),
                      ),
                      PopupMenuItem(
                        value: 'remove',
                        child: Text(l10n.removePlaylistDownloads),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCollageBackground() {
    final fallback = Container(
      color: AppColors.surface,
      child: Icon(
        LucideIcons.listMusic,
        size: 80,
        color: context.adaptiveTextTertiary,
      ),
    );
    final coverPath = _currentPlaylist.coverPath;
    if (coverPath != null) {
      return CachedImageWidget(
        imagePath: coverPath,
        fit: BoxFit.cover,
        placeholder: fallback,
        errorWidget: fallback,
      );
    }

    if (_songs.isEmpty) {
      return fallback;
    }

    final firstArtSong = _getArtSong(_songs);
    final firstArt = firstArtSong?.albumArt;
    final firstSource = _getSourcePath(_songs);
    if (firstArt != null) {
      final prefs = ref.watch(appPreferencesProvider);
      final animated = prefs.animatedAlbumArt && prefs.animationsEnabled;
      if (animated) {
        return ScrollFadeWrapper(
          scrollController: _scrollController,
          child: AnimatedAlbumArt(
            imagePath: firstArt,
            audioSourcePath: firstSource,
            dominantColor: _playlistColor,
            placeholder: fallback,
            errorWidget: fallback,
            albumName: firstArtSong?.album,
            artistName: firstArtSong?.albumArtist ?? firstArtSong?.artist,
            representativeSongTitle: firstArtSong?.title,
          ),
        );
      }
      return CachedImageWidget(
        imagePath: firstArt,
        audioSourcePath: firstSource,
        fit: BoxFit.cover,
        placeholder: fallback,
        errorWidget: fallback,
      );
    }

    return Container(
      color: AppColors.surface,
      child: Icon(
        LucideIcons.listMusic,
        size: 80,
        color: context.adaptiveTextTertiary,
      ),
    );
  }

  Widget _buildSectionTitle(
    BuildContext context,
    String title, {
    Widget? trailing,
  }) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppConstants.spacingLg,
          0,
          AppConstants.spacingLg,
          AppConstants.spacingSm,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: context.adaptiveTextSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }

  Widget _buildSortButton(BuildContext context) {
    final isSorted = _sortOption != PlaylistSortOption.manual;
    return SurfaceIconButton.icon(
      icon: LucideIcons.arrowDownAZ,
      compact: true,
      iconColor: isSorted ? AppColors.accent : context.adaptiveTextSecondary,
      onPressed: () {
        PlaylistSortBottomSheet.show(
          context,
          currentSort: _sortOption,
          onSortChanged: _setSortOption,
        );
      },
    );
  }
}

class _SongTile extends StatelessWidget {
  final Song song;
  final int? index;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  const _SongTile({
    super.key,
    required this.song,
    this.index,
    required this.onTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.spacingLg,
            vertical: AppConstants.spacingMd,
          ),
          child: Row(
            children: [
              if (index != null)
                ReorderableDragStartListener(
                  index: index!,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8, top: 8, bottom: 8),
                    child: Icon(
                      LucideIcons.gripVertical,
                      color: AppColors.textSecondary.withValues(alpha: 0.4),
                      size: 20,
                    ),
                  ),
                ),
              SongTileThumbnail(
                song: song,
                trackNumber: index != null ? index! + 1 : null,
              ),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: context.adaptiveTextPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      song.artist,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Text(
                song.formattedDuration,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.adaptiveTextTertiary,
                ),
              ),
              const SizedBox(width: 8),
              SongActionsButton(song: song, onRemoveFromPlaylist: onRemove),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlaylistCard extends StatelessWidget {
  final Playlist playlist;
  final VoidCallback onTap;

  const _PlaylistCard({required this.playlist, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 150,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                  child: playlist.coverPath == null
                      ? Icon(
                          LucideIcons.listMusic,
                          color: context.adaptiveTextTertiary,
                        )
                      : SizedBox.expand(
                          child: CachedImageWidget(
                            imagePath: playlist.coverPath,
                            fit: BoxFit.cover,
                            useThumbnail: true,
                            thumbnailWidth: 300,
                            thumbnailHeight: 300,
                            placeholder: Icon(
                              LucideIcons.listMusic,
                              color: context.adaptiveTextTertiary,
                            ),
                            errorWidget: Icon(
                              LucideIcons.listMusic,
                              color: context.adaptiveTextTertiary,
                            ),
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(height: AppConstants.spacingSm),
            Text(
              playlist.name,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.adaptiveTextPrimary,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              l10n.songs3(playlist.songIds.length),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.adaptiveTextTertiary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
