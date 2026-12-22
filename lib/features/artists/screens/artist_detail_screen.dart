import 'package:flutter/material.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flick/widgets/common/flick_snackbar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/utils/dev_log.dart';
import 'package:flick/core/utils/navigation_helper.dart';
import 'package:flick/core/utils/string_sort_utils.dart';
import 'package:flick/data/repositories/artist_repository.dart';
import 'package:flick/data/repositories/recently_played_repository.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/features/albums/screens/album_detail_screen.dart';
import 'package:flick/models/playback_context.dart';
import 'package:flick/models/song.dart';
import 'package:flick/providers/apple_music_provider.dart';
import 'package:flick/services/apple_music/apple_music_metadata_service.dart';
import 'package:flick/services/artist_artwork_service.dart';
import 'package:flick/services/apple_music/apple_music_models.dart';
import 'package:flick/services/color_extraction_service.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/widgets/common/cached_image_widget.dart';
import 'package:flick/widgets/common/fetched_description.dart';
import 'package:flick/widgets/common/flick_artwork_placeholder.dart';
import 'package:flick/widgets/common/animated_album_art.dart';
import 'package:flick/widgets/common/scroll_fade_wrapper.dart';
import 'package:flick/widgets/common/song_tile_thumbnail.dart';
import 'package:flick/widgets/common/detail_header.dart';
import 'package:flick/widgets/common/detail_description.dart';
import 'package:flick/widgets/common/flick_dialog.dart';
import 'package:flick/providers/detail_description_provider.dart';
import 'package:flick/features/player/widgets/add_to_playlist_sheet.dart';
import 'package:flick/features/player/widgets/sleep_timer_bottom_sheet.dart';
import 'package:flick/features/songs/widgets/song_actions_button.dart';
import 'package:flick/providers/favorites_provider.dart';
import 'package:flick/providers/app_preferences_provider.dart';
import 'package:flick/l10n/l10n.dart';

/// Artist detail screen showing songs, albums, and most played tracks.
class ArtistDetailScreen extends ConsumerStatefulWidget {
  final String artistName;
  final List<Song> songs;
  final String? artistArt;
  final String? artistArtSourcePath;
  final PlayerService playerService;

  const ArtistDetailScreen({
    super.key,
    required this.artistName,
    required this.songs,
    required this.artistArt,
    required this.artistArtSourcePath,
    required this.playerService,
  });

  @override
  ConsumerState<ArtistDetailScreen> createState() => _ArtistDetailScreenState();
}

class _ArtistDetailScreenState extends ConsumerState<ArtistDetailScreen>
    with ArtworkExtractionScrollGate {
  static const Color _darkBase = Color(0xFF121212);
  static const double _backgroundBlend = 0.22;

  final SongRepository _songRepository = SongRepository();
  final RecentlyPlayedRepository _recentlyPlayedRepository =
      RecentlyPlayedRepository();
  final ArtistRepository _artistRepository = ArtistRepository();
  final ColorExtractionService _colorService = ColorExtractionService();

  final ScrollController _scrollController = ScrollController();
  bool _showAppBarActions = false;

  List<Song> _mostPlayedSongs = [];
  List<AlbumGroup> _artistAlbums = [];
  bool _isLoadingExtras = true;
  String? _artistArt;
  String? _artistArtSourcePath;
  Color? _artistColor;

  @override
  void initState() {
    super.initState();
    _artistArt = widget.artistArt;
    _artistArtSourcePath = widget.artistArtSourcePath;
    _scrollController.addListener(_onScroll);
    _buildAlbumGroups();
    _loadExtras();
    _resolveAndSaveArtistArt();
    _extractArtistColor();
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

  Future<void> _loadExtras() async {
    final mostPlayed = await _recentlyPlayedRepository
        .getMostPlayedSongsByArtist(widget.artistName, limit: 5);

    final detailSource = widget.songs.isEmpty
        ? 'local'
        : (widget.songs.first.remoteServerId != null
              ? 'server:${widget.songs.first.remoteServerId}'
              : 'local');
    String sourceOf(Song song) =>
        song.remoteServerId != null ? 'server:${song.remoteServerId}' : 'local';
    final allAlbums = (await _songRepository.getAlbumGroups())
        .where(
          (a) =>
              a.songs.isNotEmpty &&
              sourceOf(a.songs.first) == detailSource,
        )
        .toList();
    final normalizedArtist = widget.artistName.toLowerCase();
    final artistAlbums = allAlbums
        .where(
          (a) =>
              a.albumArtist.toLowerCase() == normalizedArtist ||
              a.songs.any(
                (song) => song.resolvedArtists.any(
                  (name) => name.toLowerCase() == normalizedArtist,
                ),
              ),
        )
        .toList();

    if (mounted) {
      setState(() {
        _mostPlayedSongs = mostPlayed;
        _artistAlbums = artistAlbums;
        _isLoadingExtras = false;
      });
    }
  }

  Future<void> _resolveAndSaveArtistArt() async {
    final resolved = await ArtistArtworkService.instance.resolveForArtist(
      artistName: widget.artistName,
      songs: widget.songs,
    );
    if (!mounted) return;

    if (resolved != null && resolved.isNotEmpty) {
      if (resolved != _artistArt) {
        setState(() {
          _artistArt = resolved;
          // The embedded portrait is not any song's album cover, so do not
          // match it to a song for the hero transition.
          _artistArtSourcePath = null;
        });
        _extractArtistColor();
      }
      return;
    }

    // Keep the album cover passed by the artists list. Only fetch an online
    // portrait when the artist has no local artwork at all.
    if (_artistArt != null && _artistArt!.isNotEmpty) return;
    await _applyAppleMusicArtistArt();
  }

  Future<bool> _pageInfoEnabled() async {
    final cached = ref.read(appleMusicPageInfoEnabledProvider).value;
    if (cached != null) return cached;
    return ref.read(appleMusicSettingsProvider).pageInfoEnabled();
  }

  /// Last-resort artist image: the Apple Music page image, downloaded once and
  /// saved to the artist repository so it stays offline afterwards.
  Future<void> _applyAppleMusicArtistArt() async {
    if (_artistArt != null && _artistArt!.isNotEmpty) return;
    if (!await _pageInfoEnabled() || !mounted) return;

    final data = await ref.read(
      appleMusicArtistProvider(widget.artistName).future,
    );
    final imageUrl = data?.info?.imageUrl;
    if (!await _pageInfoEnabled() || !mounted) return;
    if (imageUrl == null || imageUrl.isEmpty) return;

    final bytes = await ref
        .read(appleMusicMetadataServiceProvider)
        .fetchArtworkBytes(imageUrl);
    // The toggle may have been switched off while the portrait was in flight.
    if (!await _pageInfoEnabled() || !mounted || bytes == null) return;

    try {
      final support = await getApplicationSupportDirectory();
      final dir = Directory('${support.path}/artist_art');
      await dir.create(recursive: true);
      final name = widget.artistName.hashCode.toRadixString(16);
      final file = File('${dir.path}/$name.jpg');
      await file.writeAsBytes(bytes);
      if (!await _pageInfoEnabled() || !mounted) return;
      setState(() {
        _artistArt = file.path;
        _artistArtSourcePath = null;
      });
      await _artistRepository.setArt(
        widget.artistName,
        file.path,
        source: ArtistArtSource.appleMusic,
        checkedAt: DateTime.now(),
      );
    } catch (error) {
      devLog('Apple Music artist art fallback failed: $error');
    }
  }

  /// The song whose artwork is the hero image, if it is library album art.
  /// A custom artist image saved in the repository matches no song, so those
  /// pages keep the plain Ken Burns treatment instead of a mismatched album.
  Song? _artistHeroSong() {
    final art = _artistArt;
    if (art != null && art.isNotEmpty) {
      for (final song in widget.songs) {
        if (song.albumArt == art) return song;
      }
    }
    final source = _artistArtSourcePath;
    if (source != null && source.isNotEmpty) {
      for (final song in widget.songs) {
        if (song.filePath == source) return song;
      }
    }
    return null;
  }

  Future<void> _extractArtistColor() async {
    final source = _artistArt;
    if (source == null || source.isEmpty) return;
    final color = await _colorService.extractDominantColor(source);
    if (!mounted || color == null) return;
    setState(() => _artistColor = color);
  }

  Color _tintBackground(double blend) {
    if (_artistColor == null) return AppColors.background;
    return Color.lerp(_darkBase, _artistColor!, blend)!;
  }

  late final List<MapEntry<String, List<Song>>> _albumGroups;

  void _buildAlbumGroups() {
    final groups = <String, List<Song>>{};
    for (final song in widget.songs) {
      final album = song.album ?? l10n.unknownAlbum;
      groups.putIfAbsent(album, () => []).add(song);
    }
    for (final entry in groups.entries) {
      entry.value.sort(_compareAlbumSongs);
    }
    _albumGroups = groups.entries.toList();
  }

  static int _compareAlbumSongs(Song a, Song b) {
    final discA = (a.discNumber != null && a.discNumber! > 0)
        ? a.discNumber!
        : 1;
    final discB = (b.discNumber != null && b.discNumber! > 0)
        ? b.discNumber!
        : 1;
    final discCompare = discA.compareTo(discB);
    if (discCompare != 0) return discCompare;

    final trackA = (a.trackNumber != null && a.trackNumber! > 0)
        ? a.trackNumber
        : null;
    final trackB = (b.trackNumber != null && b.trackNumber! > 0)
        ? b.trackNumber
        : null;
    final hasTrackA = trackA != null;
    final hasTrackB = trackB != null;
    if (hasTrackA && hasTrackB) {
      final trackCompare = trackA.compareTo(trackB);
      if (trackCompare != 0) return trackCompare;
    } else if (hasTrackA != hasTrackB) {
      return hasTrackA ? -1 : 1;
    }

    return compareCaseInsensitive(a.title, b.title);
  }

  String? _getArt(List<Song> songs) {
    for (final song in songs) {
      if (song.albumArt != null && song.albumArt!.isNotEmpty) {
        return song.albumArt;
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

  PlaybackContext get _artistContext => PlaybackContext(
    source: PlaybackSource.artist,
    sourceId: widget.artistName,
    sourceName: widget.artistName,
  );

  void _playSong(Song song, {List<Song>? playlist}) {
    widget.playerService.play(
      song,
      playlist: playlist ?? widget.songs,
      context: _artistContext,
    );
    NavigationHelper.navigateToFullPlayer(
      context,
      heroTag: 'artist_song_${song.id}',
    );
  }

  void _playAll() {
    if (widget.songs.isEmpty) return;
    widget.playerService.play(
      widget.songs.first,
      playlist: widget.songs,
      context: _artistContext,
    );
    NavigationHelper.navigateToFullPlayer(context, heroTag: 'artist_play_all');
  }

  void _shuffleAll() {
    if (widget.songs.isEmpty) return;
    final shuffled = List<Song>.from(widget.songs)..shuffle();
    widget.playerService.play(
      shuffled.first,
      playlist: shuffled,
      context: _artistContext,
    );
    NavigationHelper.navigateToFullPlayer(context, heroTag: 'artist_shuffle');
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
    final favIds = ref.read(favoritesProvider).value?.favoriteIds ?? const <String>{};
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

  String get _descriptionKey => 'artist|${widget.artistName.toLowerCase()}';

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
        ? ref.read(appleMusicArtistProvider(widget.artistName)).value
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
        if (pageInfoEnabled && appleMusic != null)
          DetailMoreSheetItem(
            icon: LucideIcons.externalLink,
            label: l10n.englishForFilipino.openInAppleMusic,
            onTap: () => _openAppleMusic(_artistAppleMusicUri(appleMusic)),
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

  Uri _artistAppleMusicUri(AppleMusicArtistData data) {
    final url = data.artist.url;
    if (url != null && url.isNotEmpty) return Uri.parse(url);
    return _appleMusicSearchUri(widget.artistName);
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
        .read(appleMusicArtistProvider(widget.artistName).notifier)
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

  Future<void> _openSimilarArtist(String name) async {
    final artists = await _songRepository.getSongsByArtist();
    List<Song>? matches;
    String resolvedName = name;
    for (final entry in artists.entries) {
      if (entry.key.toLowerCase() == name.toLowerCase()) {
        matches = entry.value;
        resolvedName = entry.key;
        break;
      }
    }
    if (!mounted) return;
    final songs = matches;
    if (songs != null && songs.isNotEmpty) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ArtistDetailScreen(
            artistName: resolvedName,
            songs: songs,
            artistArt: _getArt(songs),
            artistArtSourcePath: _getSourcePath(songs),
            playerService: widget.playerService,
          ),
        ),
      );
      return;
    }
    await _openAppleMusic(_appleMusicSearchUri(name));
  }

  int? get _artistYear {
    int? earliest;
    for (final song in widget.songs) {
      if (song.year != null && song.year! > 0) {
        if (earliest == null || song.year! < earliest) {
          earliest = song.year;
        }
      }
    }
    return earliest;
  }

  String? get _artistGenre {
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
      ?_artistGenre,
      if (_artistYear != null) '${_artistYear!}',
      _formattedTotalDuration,
    ].join(' · ');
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
      final remoteArtist = ref
          .watch(appleMusicArtistProvider(widget.artistName))
          .value;
      final appleMusic = pageInfoEnabled ? remoteArtist : null;
      final appleBio = appleMusic?.info?.biography?.trim();
      final similarArtists =
          appleMusic?.info?.similarArtists ??
          const <AppleMusicSimilarArtist>[];
      final topSongs =
          appleMusic?.topSongs ?? const <AppleMusicTopSong>[];
        return Stack(
          children: [
            Scaffold(
              backgroundColor: resolvedBg,
              body: AdaptiveColorProvider(
                backgroundColor: resolvedBg,
                albumDominantColor: _artistColor,
                child: NotificationListener<ScrollNotification>(
                  onNotification: onScrollNotification,
                  child: CustomScrollView(
                    controller: _scrollController,
                    slivers: [
                      DetailHeader(
                        expanded: prefs.detailHeaderArtExpanded,
                        centeredTitle: prefs.detailHeaderCenteredTitle,
                        artBuilder: _buildArtLayer,
                        artColor: _artistColor,
                        title: widget.artistName,
                        subtitle:
                            l10n.albumsSongs(_albumGroups.length, widget.songs.length),
                        meta: _metaLine,
                        lossless: _hasLossless,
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
                            primaryColor: _artistColor,
                           ),
                         ),
                       ),
                       SliverToBoxAdapter(
                         child:
                             DetailDescription(descriptionKey: _descriptionKey),
                        ),
                        const SliverToBoxAdapter(
                          child: SizedBox(height: AppConstants.spacingMd),
                        ),
                        if (appleBio != null && appleBio.isNotEmpty)
                          _buildSectionTitle(context, l10n.aboutThem),
                       if (appleBio != null && appleBio.isNotEmpty)
                         SliverToBoxAdapter(
                           child: FetchedDescription(
                             text: appleBio,
                             sheetTitle: l10n.aboutThem,
                           ),
                         ),
                       const SliverToBoxAdapter(
                         child: SizedBox(height: AppConstants.spacingLg),
                       ),
                       if (_artistAlbums.length > 1)
                         _buildSectionTitle(context, l10n.albums),
                      if (_artistAlbums.length > 1)
                        SliverToBoxAdapter(
                          child: SizedBox(
                            height: 200,
                            child: ListView.separated(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppConstants.spacingLg,
                              ),
                              scrollDirection: Axis.horizontal,
                              itemCount: _artistAlbums.length,
                              separatorBuilder: (_, __) => const SizedBox(
                                width: AppConstants.spacingMd,
                              ),
                              itemBuilder: (context, index) {
                                final album = _artistAlbums[index];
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
                      if (_artistAlbums.length > 1)
                        const SliverToBoxAdapter(
                          child: SizedBox(height: AppConstants.spacingLg),
                        ),
                      if (!_isLoadingExtras && _mostPlayedSongs.isNotEmpty)
                        _buildSectionTitle(context, l10n.mostPlayed),
                      if (!_isLoadingExtras && _mostPlayedSongs.isNotEmpty)
                        SliverToBoxAdapter(
                          child: SizedBox(
                            height: 72,
                            child: ListView.separated(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppConstants.spacingLg,
                              ),
                              scrollDirection: Axis.horizontal,
                              itemCount: _mostPlayedSongs.length,
                              separatorBuilder: (_, __) => const SizedBox(
                                width: AppConstants.spacingMd,
                              ),
                              itemBuilder: (context, index) {
                                final song = _mostPlayedSongs[index];
                                return _MostPlayedCard(
                                  song: song,
                                  onTap: () => _playSong(song),
                                );
                              },
                            ),
                          ),
                        ),
                      if (!_isLoadingExtras && _mostPlayedSongs.isNotEmpty)
                        const SliverToBoxAdapter(
                          child: SizedBox(height: AppConstants.spacingLg),
                        ),
                      if (similarArtists.isNotEmpty)
                        _buildSectionTitle(context, l10n.similarArtists),
                      if (similarArtists.isNotEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppConstants.spacingLg,
                            ),
                            child: Wrap(
                              spacing: AppConstants.spacingXs,
                              runSpacing: AppConstants.spacingXs,
                              children: [
                                for (final artist in similarArtists)
                                  _SimilarArtistChip(
                                    name: artist.name,
                                    onTap: () =>
                                        _openSimilarArtist(artist.name),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      if (similarArtists.isNotEmpty)
                        const SliverToBoxAdapter(
                          child: SizedBox(height: AppConstants.spacingLg),
                        ),
                      if (topSongs.isNotEmpty)
                        _buildSectionTitle(context, l10n.topSongs),
                      if (topSongs.isNotEmpty)
                        SliverToBoxAdapter(
                          child: SizedBox(
                            height: 72,
                            child: ListView.separated(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppConstants.spacingLg,
                              ),
                              scrollDirection: Axis.horizontal,
                              itemCount: topSongs.length,
                              separatorBuilder: (_, __) => const SizedBox(
                                width: AppConstants.spacingMd,
                              ),
                              itemBuilder: (context, index) {
                                final song = topSongs[index];
                                return _AppleTopSongCard(
                                  rank: index + 1,
                                  song: song,
                                  onTap: () => _openAppleMusic(
                                    _appleMusicSearchUri(
                                      '${song.artistName} ${song.trackName}',
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      if (topSongs.isNotEmpty)
                        const SliverToBoxAdapter(
                          child: SizedBox(height: AppConstants.spacingLg),
                        ),
                      _buildSectionTitle(context, l10n.songs14),
                      SliverPadding(
                        padding: EdgeInsets.only(
                          bottom: AppConstants.navBarHeight + 120,
                        ),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final albumEntry = _albumGroups[index];
                            return _AlbumSection(
                              albumName: albumEntry.key,
                              songs: albumEntry.value,
                              onSongTap: _playSong,
                            );
                          }, childCount: _albumGroups.length),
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
                          widget.artistName,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                color: context.adaptiveTextPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                          maxLines: 1,
                        ),
                      ),
                      Text(
                        l10n.albumsSongs(_albumGroups.length, widget.songs.length),
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(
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
        LucideIcons.user,
        size: 80,
        color: context.adaptiveTextTertiary,
      ),
    );
    if (!animated) {
      return CachedImageWidget(
        imagePath: _artistArt,
        audioSourcePath: _artistArtSourcePath,
        fit: BoxFit.cover,
        placeholder: fallback,
        errorWidget: fallback,
      );
    }
    final heroSong = _artistHeroSong();
    return ScrollFadeWrapper(
      scrollController: _scrollController,
      child: AnimatedAlbumArt(
        imagePath: _artistArt,
        audioSourcePath: _artistArtSourcePath,
        dominantColor: _artistColor,
        placeholder: fallback,
        errorWidget: fallback,
        albumName: heroSong?.album,
        artistName: heroSong?.albumArtist ?? heroSong?.artist,
        representativeSongTitle: heroSong?.title,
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

class _AlbumCard extends StatefulWidget {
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
  State<_AlbumCard> createState() => _AlbumCardState();
}

class _AlbumCardState extends State<_AlbumCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: AppConstants.animationFast,
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: GestureDetector(
        onTapDown: (_) => _controller.forward(),
        onTapUp: (_) => _controller.reverse(),
        onTapCancel: () => _controller.reverse(),
        onTap: widget.onTap,
        child: SizedBox(
          width: 140,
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
                      imagePath: widget.albumArt,
                      audioSourcePath: widget.albumArtSourcePath,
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
                widget.albumName,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.adaptiveTextPrimary,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                l10n.songs3(widget.songCount),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.adaptiveTextTertiary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MostPlayedCard extends StatefulWidget {
  final Song song;
  final VoidCallback onTap;

  const _MostPlayedCard({required this.song, required this.onTap});

  @override
  State<_MostPlayedCard> createState() => _MostPlayedCardState();
}

class _MostPlayedCardState extends State<_MostPlayedCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: AppConstants.animationFast,
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: GestureDetector(
        onTapDown: (_) => _controller.forward(),
        onTapUp: (_) => _controller.reverse(),
        onTapCancel: () => _controller.reverse(),
        onTap: widget.onTap,
        child: Container(
          width: 240,
          padding: const EdgeInsets.all(AppConstants.spacingSm),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.glassBackground,
                  borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                  child: CachedImageWidget(
                    imagePath: widget.song.albumArt,
                    audioSourcePath: widget.song.filePath,
                    fit: BoxFit.cover,
                    placeholder: const FlickArtworkPlaceholder(size: 22, opacity: 0.9),
                    errorWidget: const FlickArtworkPlaceholder(size: 22, opacity: 0.9),
                  ),
                ),
              ),
              const SizedBox(width: AppConstants.spacingSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      widget.song.title,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.adaptiveTextPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.song.album ?? '',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(
                LucideIcons.play,
                color: context.adaptiveTextSecondary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AlbumSection extends StatelessWidget {
  final String albumName;
  final List<Song> songs;
  final void Function(Song song, {List<Song>? playlist}) onSongTap;

  const _AlbumSection({
    required this.albumName,
    required this.songs,
    required this.onSongTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.spacingLg,
            vertical: AppConstants.spacingSm,
          ),
          child: Row(
            children: [
              Icon(
                LucideIcons.disc,
                size: 16,
                color: context.adaptiveTextTertiary,
              ),
              const SizedBox(width: 8),
              Text(
                albumName,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: context.adaptiveTextSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        ...songs.map(
          (song) => _SongTile(
            song: song,
            onTap: () => onSongTap(song, playlist: songs),
          ),
        ),
        const SizedBox(height: AppConstants.spacingMd),
      ],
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
                      song.album ?? '',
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

class _SimilarArtistChip extends StatelessWidget {
  final String name;
  final VoidCallback onTap;

  const _SimilarArtistChip({required this.name, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.spacingMd,
            vertical: AppConstants.spacingXs,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
            border: Border.all(
              color: context.flickOutlineColor(AppColors.glassBorder),
            ),
          ),
          child: Text(
            name,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: context.adaptiveTextPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _AppleTopSongCard extends StatelessWidget {
  final int rank;
  final AppleMusicTopSong song;
  final VoidCallback onTap;

  const _AppleTopSongCard({
    required this.rank,
    required this.song,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        child: Container(
          width: 240,
          padding: const EdgeInsets.all(AppConstants.spacingSm),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 24,
                child: Text(
                  '$rank',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: context.adaptiveTextTertiary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppConstants.spacingSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      song.trackName,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.adaptiveTextPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      song.collectionName ?? song.artistName,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(
                LucideIcons.music,
                color: context.adaptiveTextSecondary,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
