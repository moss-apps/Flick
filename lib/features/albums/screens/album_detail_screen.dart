import 'dart:async';

import 'package:flick/core/utils/coalesced_refresh.dart';
import 'package:flutter/material.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flick/widgets/common/flick_snackbar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/utils/navigation_helper.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/features/albums/widgets/identify_album_sheet.dart';
import 'package:flick/features/albums/widgets/album_completeness_status.dart';
import 'package:flick/features/artists/screens/artist_detail_screen.dart';
import 'package:flick/models/album_completeness.dart';
import 'package:flick/models/playback_context.dart';
import 'package:flick/models/song.dart';
import 'package:flick/providers/apple_music_provider.dart';
import 'package:flick/services/album_art_service.dart';
import 'package:flick/services/apple_music/apple_music_metadata_service.dart';
import 'package:flick/services/color_extraction_service.dart';
import 'package:flick/services/offline_download_manager.dart';
import 'package:flick/services/offline_download_repository.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/widgets/common/cached_image_widget.dart';
import 'package:flick/widgets/common/animated_album_art.dart';
import 'package:flick/widgets/common/scroll_fade_wrapper.dart';
import 'package:flick/widgets/common/song_tile_thumbnail.dart';
import 'package:flick/widgets/common/offline_download_badge.dart';
import 'package:flick/widgets/common/detail_header.dart';
import 'package:flick/widgets/common/detail_description.dart';
import 'package:flick/widgets/common/fetched_description.dart';
import 'package:flick/widgets/common/flick_dialog.dart';
import 'package:flick/providers/detail_description_provider.dart';
import 'package:flick/features/player/widgets/add_to_playlist_sheet.dart';
import 'package:flick/features/player/widgets/sleep_timer_bottom_sheet.dart';
import 'package:flick/features/songs/widgets/song_actions_button.dart';
import 'package:flick/providers/favorites_provider.dart';
import 'package:flick/providers/songs_provider.dart';
import 'package:flick/providers/app_preferences_provider.dart';
import 'package:flick/l10n/l10n.dart';

/// Album detail screen showing songs, album info, and more from the artist.
class AlbumDetailScreen extends ConsumerStatefulWidget {
  final String albumName;
  final String albumArtist;
  final List<Song> songs;
  final String? albumArt;
  final String? albumArtSourcePath;
  final PlayerService playerService;

  const AlbumDetailScreen({
    super.key,
    required this.albumName,
    required this.albumArtist,
    required this.songs,
    required this.albumArt,
    required this.albumArtSourcePath,
    required this.playerService,
  });

  @override
  ConsumerState<AlbumDetailScreen> createState() => _AlbumDetailScreenState();
}

class _AlbumDetailScreenState extends ConsumerState<AlbumDetailScreen>
    with ArtworkExtractionScrollGate {
  static const Color _darkBase = Color(0xFF121212);
  static const double _backgroundBlend = 0.22;

  final SongRepository _songRepository = SongRepository();
  final ColorExtractionService _colorService = ColorExtractionService();

  final ScrollController _scrollController = ScrollController();
  bool _showAppBarActions = false;

  AlbumCompleteness _completeness = AlbumCompleteness.unknown;
  bool _completenessLoaded = false;
  StreamSubscription<void>? _songsSubscription;
  late final CoalescedRefresh _completenessRefresh;

  List<AlbumGroup> _moreAlbums = [];
  Map<String, List<Song>> _moreArtists = {};
  Color? _albumColor;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _completenessRefresh = CoalescedRefresh(
      run: _refreshCompleteness,
      delay: const Duration(milliseconds: 400),
    );
    _songsSubscription = _songRepository.watchSongs().listen((_) {
      _completenessRefresh.trigger();
    });
    _loadExtras();
    _extractAlbumColor();
  }

  @override
  void dispose() {
    _completenessRefresh.dispose();
    _songsSubscription?.cancel();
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

  String _sourceIdentity(Song song) =>
      song.remoteServerId != null ? 'server:${song.remoteServerId}' : 'local';

  String get _detailSourceIdentity =>
      widget.songs.isEmpty ? 'local' : _sourceIdentity(widget.songs.first);

  List<AlbumGroup> _sameSourceAlbums(List<AlbumGroup> albums) => albums
      .where(
        (a) =>
            a.songs.isNotEmpty &&
            _sourceIdentity(a.songs.first) == _detailSourceIdentity,
      )
      .toList();

  Future<void> _loadExtras() async {
    final allAlbums = _sameSourceAlbums(await _songRepository.getAlbumGroups());
    final allArtists = await _songRepository.getSongsByArtist();
    final completeness = _completenessFor(allAlbums);

    final moreAlbums = allAlbums
        .where(
          (a) =>
              !a.songs.any((s) => widget.songs.any((w) => w.id == s.id)) &&
              (a.albumArtist.toLowerCase() == widget.albumArtist.toLowerCase()),
        )
        .toList();

    final moreArtists = Map<String, List<Song>>.from(allArtists)
      ..remove(widget.albumArtist);

    if (mounted) {
      setState(() {
        _moreAlbums = moreAlbums;
        _moreArtists = moreArtists;
        _completeness = completeness;
        _completenessLoaded = true;
      });
    }
  }

  Future<void> _refreshCompleteness() async {
    try {
      final allAlbums = _sameSourceAlbums(
        await _songRepository.getAlbumGroups(),
      );
      if (!mounted) return;
      setState(() {
        _completeness = _completenessFor(allAlbums);
        _completenessLoaded = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _completeness = AlbumCompleteness.unknown);
    }
  }

  AlbumCompleteness _completenessFor(List<AlbumGroup> albums) {
    return SongRepository.resolveAlbumCompleteness(
      albums,
      albumName: widget.albumName,
      albumArtist: widget.albumArtist,
    );
  }

  String? _getArt(List<Song> songs) {
    for (final song in songs) {
      if (song.albumArt != null && song.albumArt!.isNotEmpty) {
        return song.albumArt;
      }
    }
    return null;
  }

  // ponytail: pick the source path of the SAME song whose albumArt we'd use,
  // so CachedImageWidget's embedded-art fallback targets the matching track.
  String? _getSourcePath(List<Song> songs) {
    for (final song in songs) {
      if (song.albumArt != null && song.albumArt!.isNotEmpty) {
        final fp = song.filePath;
        if (fp != null && fp.isNotEmpty) return fp;
      }
    }
    for (final song in songs) {
      if (song.filePath != null && song.filePath!.isNotEmpty) {
        return song.filePath;
      }
    }
    return null;
  }

  Duration get _totalDuration {
    var total = Duration.zero;
    for (final song in widget.songs) {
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

  int? get _albumYear => SongRepository.releaseYearForSongs(widget.songs);

  String? get _albumGenre {
    for (final song in widget.songs) {
      final genre = song.genre?.trim();
      if (genre != null && genre.isNotEmpty) {
        return genre;
      }
    }
    return null;
  }

  bool get _hasLossless {
    const losslessTypes = {'FLAC', 'WAV', 'ALAC', 'AIFF', 'APE', 'WV'};
    for (final song in widget.songs) {
      if (song.isDsd) return true;
      if (losslessTypes.contains(song.fileType.toUpperCase())) return true;
      if ((song.bitDepth ?? 0) >= 24) return true;
      if ((song.sampleRate ?? 0) >= 88200) return true;
    }
    return false;
  }

  String get _metaLine {
    return [
      ?_albumGenre,
      if (_albumYear != null) '${_albumYear!}',
      l10n.tracks2(widget.songs.length),
      _formattedTotalDuration,
    ].join(' · ');
  }

  Future<void> _extractAlbumColor() async {
    String? source = widget.albumArt;
    if (source == null || source.isEmpty) {
      final sourcePath = widget.albumArtSourcePath;
      if (sourcePath == null || sourcePath.isEmpty) return;
      source = await AlbumArtService.instance.resolveArtworkPath(
        existingPath: null,
        audioSourcePath: sourcePath,
      );
      if (source == null || !mounted) return;
    }
    final color = await _colorService.extractDominantColor(source);
    if (!mounted || color == null) return;
    setState(() => _albumColor = color);
  }

  Color _tintBackground(double blend) {
    if (_albumColor == null) return AppColors.background;
    return Color.lerp(_darkBase, _albumColor!, blend)!;
  }

  PlaybackContext get _albumContext => PlaybackContext(
    source: PlaybackSource.album,
    sourceId: widget.albumName,
    sourceName: widget.albumName,
  );

  void _playSong(Song song) {
    widget.playerService.play(
      song,
      playlist: widget.songs,
      context: _albumContext,
    );
    NavigationHelper.navigateToFullPlayer(
      context,
      heroTag: 'album_song_${song.id}',
    );
  }

  void _playAll() {
    if (widget.songs.isEmpty) return;
    widget.playerService.play(
      widget.songs.first,
      playlist: widget.songs,
      context: _albumContext,
    );
    NavigationHelper.navigateToFullPlayer(context, heroTag: 'album_play_all');
  }

  void _shuffleAll() {
    if (widget.songs.isEmpty) return;
    final shuffled = List<Song>.from(widget.songs)..shuffle();
    widget.playerService.play(
      shuffled.first,
      playlist: shuffled,
      context: _albumContext,
    );
    NavigationHelper.navigateToFullPlayer(context, heroTag: 'album_shuffle');
  }

  Future<void> _queueAll() async {
    if (widget.songs.isEmpty) return;
    for (final song in widget.songs) {
      await widget.playerService.addToQueue(song);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showFlickSnackBar(
      SnackBar(
        content: Text(l10n.englishForFilipino.queuedSongs(widget.songs.length)),
        action: SnackBarAction(
          label: l10n.englishForFilipino.viewQueue,
          onPressed: () => NavigationHelper.navigateToQueue(context),
        ),
      ),
    );
  }

  bool get _isAllFavorites {
    final favs = ref.watch(favoritesProvider).value;
    if (favs == null || widget.songs.isEmpty) return false;
    return widget.songs.every((s) => favs.isFavorite(s.id));
  }

  Future<void> _toggleFavoriteAll() async {
    if (widget.songs.isEmpty) return;
    final favIds =
        ref.read(favoritesProvider).value?.favoriteIds ?? const <String>{};
    final notifier = ref.read(favoritesProvider.notifier);
    final isAll = widget.songs.every((s) => favIds.contains(s.id));
    if (isAll) {
      for (final song in widget.songs) {
        await notifier.removeFavorite(song.id);
      }
    } else {
      for (final song in widget.songs) {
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

  String get _descriptionKey =>
      'album|${widget.albumArtist.toLowerCase()}|${widget.albumName.toLowerCase()}';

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

  void _showMore() {
    final pageInfoEnabled =
        ref.read(appleMusicPageInfoEnabledProvider).value ?? true;
    final appleMusic = pageInfoEnabled
        ? ref
              .read(
                appleMusicAlbumProvider((widget.albumName, widget.albumArtist)),
              )
              .value
        : null;
    DetailMoreSheet.show(
      context,
      items: [
        DetailMoreSheetItem(
          icon: LucideIcons.alignLeft,
          label: ref.read(detailDescriptionProvider(_descriptionKey)).isEmpty
              ? l10n.englishForFilipino.addDescription2
              : l10n.englishForFilipino.editDescription2,
          onTap: _editDescription,
        ),
        DetailMoreSheetItem(
          icon: LucideIcons.listPlus,
          label: l10n.englishForFilipino.addToPlaylist,
          onTap: () => AddToPlaylistSheet.showSongs(context, widget.songs),
        ),
        DetailMoreSheetItem(
          icon: LucideIcons.sparkles,
          label: l10n.englishForFilipino.identifyAlbum,
          onTap: () => IdentifyAlbumSheet.show(
            context,
            songs: widget.songs,
            initialArtist: widget.albumArtist,
            initialAlbum: widget.albumName,
          ),
        ),
        if (pageInfoEnabled && appleMusic != null)
          DetailMoreSheetItem(
            icon: LucideIcons.externalLink,
            label: l10n.englishForFilipino.openInAppleMusic,
            onTap: () => _openAppleMusic(_albumAppleMusicUri(appleMusic)),
          ),
        if (pageInfoEnabled)
          DetailMoreSheetItem(
            icon: LucideIcons.refreshCw,
            label: l10n.englishForFilipino.refreshAppleMusic,
            onTap: _refreshAppleMusic,
          ),
        DetailMoreSheetItem(
          icon: LucideIcons.moonStar,
          label: l10n.englishForFilipino.sleepTimer,
          onTap: () =>
              SleepTimerBottomSheet.show(context, widget.playerService),
        ),
      ],
    );
  }

  Uri _albumAppleMusicUri(AppleMusicAlbumData data) {
    final url = data.match.url;
    if (url.isNotEmpty) return Uri.parse(url);
    return _appleMusicSearchUri('${widget.albumArtist} ${widget.albumName}');
  }

  Uri _appleMusicSearchUri(String term) {
    final storefront = AppleMusicMetadataService.instance.deviceStorefront;
    return Uri.parse(
      'https://music.apple.com/$storefront/search?term=${Uri.encodeComponent(term)}',
    );
  }

  Future<void> _openAppleMusic(Uri uri) async {
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // Browser unavailable; nothing to surface.
    }
  }

  Future<void> _refreshAppleMusic() async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showFlickSnackBar(
      SnackBar(content: Text(l10n.englishForFilipino.refreshingAppleMusicData)),
    );
    final updated = await ref
        .read(
          appleMusicAlbumProvider((
            widget.albumName,
            widget.albumArtist,
          )).notifier,
        )
        .refresh();
    if (!mounted) return;
    messenger.showFlickSnackBar(
      SnackBar(
        content: Text(
          updated
              ? l10n.englishForFilipino.appleMusicDataUpdated
              : l10n.englishForFilipino.appleMusicDataUnavailable,
        ),
      ),
    );
  }

  void _openAlbum(AlbumGroup album) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AlbumDetailScreen(
          albumName: album.albumName,
          albumArtist: album.albumArtist,
          songs: album.songs,
          albumArt: _getArt(album.songs),
          albumArtSourcePath: _getSourcePath(album.songs),
          playerService: widget.playerService,
        ),
      ),
    );
  }

  void _openArtist(String artistName, List<Song> songs) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ArtistDetailScreen(
          artistName: artistName,
          songs: songs,
          artistArt: _getArt(songs),
          artistArtSourcePath: _getSourcePath(songs),
          playerService: widget.playerService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = _tintBackground(_backgroundBlend);

    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(begin: AppColors.background, end: bgColor),
      duration: AppConstants.animationSlow,
      curve: Curves.easeOut,
      builder: (context, animatedBg, _) {
        final resolvedBg = animatedBg ?? AppColors.background;
        final prefs = ref.watch(appPreferencesProvider);
        final pageInfoEnabled =
            ref.watch(appleMusicPageInfoEnabledProvider).value ?? true;
        final remoteAlbum = ref
            .watch(
              appleMusicAlbumProvider((widget.albumName, widget.albumArtist)),
            )
            .value;
        final appleMusic = pageInfoEnabled ? remoteAlbum : null;
        final albumNotes = appleMusic?.notes?.trim();
        return Stack(
          children: [
            Scaffold(
              backgroundColor: resolvedBg,
              body: AdaptiveColorProvider(
                backgroundColor: resolvedBg,
                albumDominantColor: _albumColor,
                child: NotificationListener<ScrollNotification>(
                  onNotification: onScrollNotification,
                  child: CustomScrollView(
                    controller: _scrollController,
                    slivers: [
                      DetailHeader(
                        expanded: prefs.detailHeaderArtExpanded,
                        centeredTitle: prefs.detailHeaderCenteredTitle,
                        artBuilder: _buildArtLayer,
                        artColor: _albumColor,
                        title: widget.albumName,
                        subtitle: widget.albumArtist,
                        meta: _metaLine,
                        lossless: _hasLossless,
                        metadataBadge:
                            _completenessLoaded && _completeness.isComplete
                            ? AlbumVerifiedBadge(completeness: _completeness)
                            : null,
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
                            primaryColor: _albumColor,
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
                            child: OfflineDownloadSummaryLabel(
                              songs: widget.songs,
                            ),
                          ),
                        ),
                      ),
                      if (_completenessLoaded && !_completeness.isComplete)
                        SliverToBoxAdapter(
                          child: AlbumCompletenessStatusWidget(
                            completeness: _completeness,
                          ),
                        ),
                      SliverToBoxAdapter(
                        child: DetailDescription(
                          descriptionKey: _descriptionKey,
                        ),
                      ),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: AppConstants.spacingMd),
                      ),
                      if (albumNotes != null && albumNotes.isNotEmpty)
                        _buildSectionTitle(context, l10n.aboutThisAlbum),
                      if (albumNotes != null && albumNotes.isNotEmpty)
                        SliverToBoxAdapter(
                          child: FetchedDescription(
                            text: albumNotes,
                            sheetTitle: l10n.aboutThisAlbum,
                          ),
                        ),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: AppConstants.spacingLg),
                      ),
                      _buildSectionTitle(context, l10n.songs14),
                      SliverPadding(
                        padding: EdgeInsets.only(
                          bottom: AppConstants.navBarHeight + 80,
                        ),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final song = widget.songs[index];
                            return _SongTile(
                              song: song,
                              onTap: () => _playSong(song),
                            );
                          }, childCount: widget.songs.length),
                        ),
                      ),
                      if (_moreAlbums.isNotEmpty &&
                          ref
                              .watch(appPreferencesProvider)
                              .showMoreFromArtist) ...[
                        _buildSectionTitle(
                          context,
                          l10n.moreFrom(widget.albumArtist),
                        ),
                        SliverToBoxAdapter(
                          child: SizedBox(
                            height: 200,
                            child: ListView.separated(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppConstants.spacingLg,
                              ),
                              scrollDirection: Axis.horizontal,
                              itemCount: _moreAlbums.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: AppConstants.spacingMd),
                              itemBuilder: (context, index) {
                                final album = _moreAlbums[index];
                                return _AlbumCard(
                                  albumName: album.albumName,
                                  albumArtist: album.albumArtist,
                                  songCount: album.songs.length,
                                  albumArt: _getArt(album.songs),
                                  albumArtSourcePath: _getSourcePath(
                                    album.songs,
                                  ),
                                  onTap: () => _openAlbum(album),
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                      if (_moreArtists.isNotEmpty &&
                          ref
                              .watch(appPreferencesProvider)
                              .showMoreArtists) ...[
                        const SliverToBoxAdapter(
                          child: SizedBox(height: AppConstants.spacingLg),
                        ),
                        _buildSectionTitle(context, l10n.moreArtists2),
                        SliverToBoxAdapter(
                          child: SizedBox(
                            height: 160,
                            child: ListView.separated(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppConstants.spacingLg,
                              ),
                              scrollDirection: Axis.horizontal,
                              itemCount: _moreArtists.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: AppConstants.spacingMd),
                              itemBuilder: (context, index) {
                                final entry = _moreArtists.entries
                                    .toList()[index];
                                return _ArtistCard(
                                  artistName: entry.key,
                                  songs: entry.value,
                                  onTap: () =>
                                      _openArtist(entry.key, entry.value),
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                      const SliverToBoxAdapter(
                        child: SizedBox(
                          height: AppConstants.navBarHeight + 120,
                        ),
                      ),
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

  List<Song> get _downloadableSongs => widget.songs
      .where((s) => s.remoteServerId != null && s.remoteId != null)
      .toList();

  Future<void> _downloadAlbum() async {
    final songs = _downloadableSongs;
    if (songs.isEmpty) return;
    final serverId = songs.first.remoteServerId!;
    await OfflineDownloadManager.instance.enqueueAlbum(
      serverId: serverId,
      albumName: widget.albumName,
      songs: songs,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showFlickSnackBar(SnackBar(content: Text(l10n.downloadQueued)));
  }

  Future<void> _removeAlbumDownloads() async {
    final songs = _downloadableSongs;
    if (songs.isEmpty) return;
    final confirmed = await FlickDialogs.confirm(
      context,
      title: l10n.removeDownloadConfirmTitle,
      message: l10n.removeDownloadConfirmBody,
      confirmLabel: l10n.removeAlbumDownloads,
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    final serverId = songs.first.remoteServerId!;
    await OfflineDownloadManager.instance.removeOwner(
      OfflineDownloadRepository.albumOwner(serverId, widget.albumName),
    );
    ref.invalidate(songsProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showFlickSnackBar(SnackBar(content: Text(l10n.downloadRemoved)));
  }

  Widget _buildOverlayTopBar(BuildContext context, Color bg) {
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
                          widget.albumName,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: context.adaptiveTextPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                          maxLines: 1,
                        ),
                      ),
                      Text(
                        l10n.songs(widget.albumArtist, widget.songs.length),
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
                if (_downloadableSongs.isNotEmpty)
                  PopupMenuButton<String>(
                    icon: Icon(
                      LucideIcons.ellipsisVertical,
                      color: context.adaptiveTextPrimary,
                      size: 20,
                    ),
                    onSelected: (value) {
                      if (value == 'download') {
                        unawaited(_downloadAlbum());
                      } else if (value == 'remove') {
                        unawaited(_removeAlbumDownloads());
                      }
                    },
                    itemBuilder: (menuContext) => [
                      PopupMenuItem(
                        value: 'download',
                        child: Text(l10n.downloadAlbumForOffline),
                      ),
                      PopupMenuItem(
                        value: 'remove',
                        child: Text(l10n.removeAlbumDownloads),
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

  Widget _buildArtLayer(BuildContext context) {
    final prefs = ref.watch(appPreferencesProvider);
    final animated = prefs.animatedAlbumArt && prefs.animationsEnabled;
    final fallback = Container(
      color: AppColors.surface,
      child: Icon(
        LucideIcons.disc,
        size: 80,
        color: context.adaptiveTextTertiary,
      ),
    );
    if (!animated) {
      return CachedImageWidget(
        imagePath: widget.albumArt,
        audioSourcePath: widget.albumArtSourcePath,
        fit: BoxFit.cover,
        placeholder: fallback,
        errorWidget: fallback,
      );
    }
    return ScrollFadeWrapper(
      scrollController: _scrollController,
      child: AnimatedAlbumArt(
        imagePath: widget.albumArt,
        audioSourcePath: widget.albumArtSourcePath,
        dominantColor: _albumColor,
        placeholder: fallback,
        errorWidget: fallback,
        albumName: widget.albumName,
        artistName: widget.albumArtist,
        representativeSongTitle: widget.songs.isNotEmpty
            ? widget.songs.first.title
            : null,
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppConstants.spacingLg,
          0,
          AppConstants.spacingLg,
          AppConstants.spacingSm,
        ),
        child: Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: context.adaptiveTextSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _SongTile extends StatelessWidget {
  final Song song;
  final VoidCallback onTap;

  const _SongTile({required this.song, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.spacingLg,
            vertical: AppConstants.spacingSm,
          ),
          child: Row(
            children: [
              SongTileThumbnail(song: song, trackNumber: song.trackNumber),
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
              const SizedBox(width: AppConstants.spacingXs),
              SongActionsButton(song: song),
            ],
          ),
        ),
      ),
    );
  }
}

class _AlbumCard extends StatelessWidget {
  final String albumName;
  final String albumArtist;
  final int songCount;
  final String? albumArt;
  final String? albumArtSourcePath;
  final VoidCallback onTap;

  const _AlbumCard({
    required this.albumName,
    required this.albumArtist,
    required this.songCount,
    required this.albumArt,
    required this.albumArtSourcePath,
    required this.onTap,
  });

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
                  child: CachedImageWidget(
                    imagePath: albumArt,
                    audioSourcePath: albumArtSourcePath,
                    fit: BoxFit.cover,
                    placeholder: Center(
                      child: Icon(
                        LucideIcons.disc,
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                    errorWidget: Center(
                      child: Icon(
                        LucideIcons.disc,
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppConstants.spacingSm),
            Text(
              albumName,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.adaptiveTextPrimary,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              l10n.songs2(songCount),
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

class _ArtistCard extends StatelessWidget {
  final String artistName;
  final List<Song> songs;
  final VoidCallback onTap;

  const _ArtistCard({
    required this.artistName,
    required this.songs,
    required this.onTap,
  });

  String? _getArt() {
    for (final song in songs) {
      if (song.albumArt != null && song.albumArt!.isNotEmpty) {
        return song.albumArt;
      }
    }
    return null;
  }

  String? _getSourcePath() {
    for (final song in songs) {
      if (song.albumArt != null && song.albumArt!.isNotEmpty) {
        final fp = song.filePath;
        if (fp != null && fp.isNotEmpty) return fp;
      }
    }
    for (final song in songs) {
      if (song.filePath != null && song.filePath!.isNotEmpty) {
        return song.filePath;
      }
    }
    return null;
  }

  String _getInitials(String name) {
    final words = name.split(' ');
    if (words.length >= 2) {
      return '${words[0][0]}${words[1][0]}'.toUpperCase();
    } else if (name.isNotEmpty) {
      return name[0].toUpperCase();
    }
    return '?';
  }

  @override
  Widget build(BuildContext context) {
    final uniqueAlbums = songs
        .map((s) => s.album ?? l10n.unknown)
        .toSet()
        .length;

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 120,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surfaceLight,
                border: Border.all(
                  color: context.flickOutlineColor(AppColors.surfaceDark),
                  width: 2,
                ),
              ),
              child: ClipOval(
                child: CachedImageWidget(
                  imagePath: _getArt(),
                  audioSourcePath: _getSourcePath(),
                  fit: BoxFit.cover,
                  placeholder: Center(
                    child: Text(
                      _getInitials(artistName),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: context.adaptiveTextSecondary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  errorWidget: Center(
                    child: Text(
                      _getInitials(artistName),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: context.adaptiveTextSecondary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppConstants.spacingSm),
            Text(
              artistName,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.adaptiveTextPrimary,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
            Text(
              l10n.songsAlbums(songs.length, uniqueAlbums),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.adaptiveTextTertiary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
