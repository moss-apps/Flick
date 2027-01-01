import 'package:flutter/material.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/utils/responsive.dart';
import 'package:flick/core/utils/navigation_helper.dart';
import 'package:flick/core/utils/string_sort_utils.dart';
import 'package:flick/models/song.dart';
import 'package:flick/features/library/widgets/library_source_selector.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/features/artists/screens/artist_detail_screen.dart';
import 'package:flick/features/player/widgets/ambient_background.dart';
import 'package:flick/providers/artist_separation_provider.dart';
import 'package:flick/providers/providers.dart';
import 'package:flick/services/artist_artwork_service.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/widgets/common/cached_image_widget.dart';
import 'package:flick/widgets/common/surface_icon_button.dart';
import 'package:flick/widgets/common/glass_search_bar.dart';
import 'package:flick/widgets/common/glass_bottom_sheet.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/widgets/common/library_heading.dart';

enum ArtistSortOption { name, songs, albums }

class ArtistsScreen extends ConsumerStatefulWidget {
  const ArtistsScreen({super.key});

  @override
  ConsumerState<ArtistsScreen> createState() => _ArtistsScreenState();
}

class _ArtistsScreenState extends ConsumerState<ArtistsScreen> {
  final SongRepository _songRepository = SongRepository();
  final PlayerService _playerService = PlayerService();
  final TextEditingController _searchController = TextEditingController();

  Map<String, List<Song>> _artists = {};
  List<MapEntry<String, List<Song>>> _sortedArtists = [];
  String _searchQuery = '';
  bool _isLoading = true;
  ArtistSortOption _sortOption = ArtistSortOption.name;
  int _loadGeneration = 0;
  int _artistArtRevision = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSortOption();
      _loadArtists();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSortOption() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString('artists_sort_option');
    if (!mounted) return;
    final option = ArtistSortOption.values.firstWhere(
      (v) => v.name == value,
      orElse: () => ArtistSortOption.name,
    );
    if (option != _sortOption) {
      setState(() => _sortOption = option);
    }
  }

  Future<void> _setSortOption(ArtistSortOption option) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('artists_sort_option', option.name);
    if (mounted) {
      setState(() {
        _sortOption = option;
        _applySorting();
      });
    }
  }

  Future<void> _loadArtists() async {
    final generation = ++_loadGeneration;
    final source = ref.read(librarySourceProvider);
    final groups = await _songRepository.getArtistGroups(source: source);
    final artists = <String, List<Song>>{
      for (final group in groups) group.key: group.songs,
    };
    if (!mounted || generation != _loadGeneration) return;
    setState(() {
      _artists = artists;
      _sortedArtists = artists.entries.toList();
      _applySorting();
      _isLoading = false;
    });
  }

  void _applySorting() {
    switch (_sortOption) {
      case ArtistSortOption.name:
        _sortedArtists.sort(
          (a, b) => compareCaseInsensitive(_displayName(a.key), _displayName(b.key)),
        );
      case ArtistSortOption.songs:
        _sortedArtists.sort(
          (a, b) => b.value.length.compareTo(a.value.length),
        );
      case ArtistSortOption.albums:
        _sortedArtists.sort((a, b) {
          final aAlbums =
              a.value.map((s) => s.album ?? l10n.unknown).toSet().length;
          final bAlbums =
              b.value.map((s) => s.album ?? l10n.unknown).toSet().length;
          return bAlbums.compareTo(aAlbums);
        });
    }
  }

  List<MapEntry<String, List<Song>>> get _filteredArtists {
    if (_searchQuery.isEmpty) return _sortedArtists;
    return _sortedArtists
        .where((e) => _displayName(e.key).toLowerCase().contains(_searchQuery))
        .toList();
  }

  String _displayName(String key) {
    final idx = key.indexOf('|');
    return idx < 0 ? key : key.substring(idx + 1);
  }

  int get _totalSongs =>
      _artists.values.fold(0, (count, songs) => count + songs.length);

  int get _totalAlbums => _artists.values
      .expand((songs) => songs.map((s) => s.album ?? l10n.unknown))
      .toSet()
      .length;

  String? _getArtistArt(List<Song> songs) {
    for (final song in songs) {
      if (song.albumArt != null && song.albumArt!.isNotEmpty) {
        return song.albumArt;
      }
    }
    return null;
  }

  String? _getArtworkSourcePath(List<Song> songs) {
    for (final song in songs) {
      final filePath = song.filePath;
      if (filePath != null && filePath.isNotEmpty) {
        return filePath;
      }
    }
    return null;
  }

  String _getArtistInitials(String name) {
    final words = name.split(' ');
    if (words.length >= 2) {
      return '${words[0][0]}${words[1][0]}'.toUpperCase();
    } else if (name.isNotEmpty) {
      return name[0].toUpperCase();
    }
    return '?';
  }

  void _showSortSheet() {
    showModalBottomSheet(
      useRootNavigator: true,
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _ArtistSortSheet(
        currentOption: _sortOption,
        onSelected: (option) {
          _setSortOption(option);
          Navigator.of(context).pop();
        },
      ),
    );
  }

  Future<void> _openArtistDetail(String artistName, List<Song> songs) async {
    await NavigationHelper.pushFade(
      context,
      (_) => ArtistDetailScreen(
        artistName: artistName,
        songs: songs,
        artistArt: _getArtistArt(songs),
        artistArtSourcePath: _getArtworkSourcePath(songs),
        playerService: _playerService,
      ),
    );
    if (!mounted) return;
    // Detail may have saved a newly found portrait; let tiles re-read it.
    setState(() => _artistArtRevision++);
    _loadArtists();
  }

  @override
  Widget build(BuildContext context) {
    final currentSong = ref.watch(currentSongProvider);

    // Post-scan artwork/metadata writes land after the initial load; reload so
    // covers appear without needing a scroll to rebuild each tile.
    ref.listen(libraryChangeRevisionProvider, (previous, next) {
      if (next.hasValue) _loadArtists();
    });
    ref.listen(librarySourceProvider, (previous, next) {
      if (previous != next) {
        setState(() => _isLoading = true);
        _loadArtists();
      }
    });
    // Separator, custom-separator, and exception changes take effect from the
    // stored credits without a rescan; rebuild the grouped list in place.
    ref.listen(artistSeparationSettingsProvider, (previous, next) {
      if (previous != next) _loadArtists();
    });

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          Positioned.fill(
            child: AmbientBackground(song: currentSong),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildArtistsSectionHeader(_filteredArtists.length),
                      Expanded(
                        child: _isLoading
                            ? _buildLoadingState()
                            : _artists.isEmpty
                            ? _buildEmptyState()
                            : _buildArtistsList(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.spacingLg,
        AppConstants.spacingMd,
        AppConstants.spacingLg,
        AppConstants.spacingSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (Navigator.of(context).canPop()) ...[
                SurfaceIconButton.icon(
                  icon: LucideIcons.chevronLeft,
                  onPressed: () => Navigator.of(context).pop(),
                  iconColor: context.adaptiveTextPrimary,
                ),
                const SizedBox(width: AppConstants.spacingMd),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LibraryHeading(
                      section: LibrarySection.artists,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: context.adaptiveTextPrimary,
                          ),
                    ),
                    Text(
                      l10n.artists2(_artists.length),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              SurfaceIconButton.icon(
                icon: Icons.sort_rounded,
                onPressed: _showSortSheet,
                iconColor: context.adaptiveTextPrimary,
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingMd),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.surfaceLight.withValues(alpha: 0.75),
                  AppColors.surface.withValues(alpha: 0.85),
                ],
              ),
              borderRadius: BorderRadius.circular(AppConstants.radiusXl),
              border: Border.all(
                color: context.flickOutlineColor(AppColors.glassBorder),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: GlassSearchBar(
              controller: _searchController,
              hintText: l10n.searchArtists,
              showBackground: false,
              onChanged: (value) {
                setState(() => _searchQuery = value.toLowerCase());
              },
            ),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          if (!ref.watch(appPreferencesProvider).glanceCardHidden)
            GestureDetector(
              onTap: () {
                ref
                    .read(appPreferencesProvider.notifier)
                    .setGlanceCardMinimized(
                      !ref.read(appPreferencesProvider).glanceCardMinimized,
                    );
              },
              child: AnimatedCrossFade(
                firstChild: _buildGlanceCard(context, expanded: true),
                secondChild: _buildGlanceCard(context, expanded: false),
                crossFadeState: ref
                        .watch(appPreferencesProvider)
                        .glanceCardMinimized
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                duration: AppConstants.animationNormal,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildGlanceCard(BuildContext context, {required bool expanded}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(
        expanded ? AppConstants.spacingLg : AppConstants.spacingMd,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppConstants.radiusXl),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.surfaceLight.withValues(alpha: 0.86),
            AppColors.surface.withValues(alpha: 0.96),
          ],
        ),
        border: Border.all(
          color: context.flickOutlineColor(AppColors.glassBorder),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: expanded
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      l10n.yourLibraryAtAGlance,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: context.adaptiveTextPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Icon(
                      LucideIcons.chevronUp,
                      color: context.adaptiveTextSecondary,
                      size: 20,
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.spacingXs),
                Text(
                  l10n.browseYourArtistsExploreTheirDiscographies,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.adaptiveTextSecondary,
                  ),
                ),
                const SizedBox(height: AppConstants.spacingMd),
                Wrap(
                  spacing: AppConstants.spacingSm,
                  runSpacing: AppConstants.spacingSm,
                  children: [
                    _buildInfoChip(
                      context,
                      icon: LucideIcons.mic,
                      label: l10n.artists2(_artists.length),
                    ),
                    _buildInfoChip(
                      context,
                      icon: LucideIcons.music4,
                      label: l10n.songs4(_totalSongs),
                    ),
                    _buildInfoChip(
                      context,
                      icon: LucideIcons.disc3,
                      label: l10n.albums3(_totalAlbums),
                    ),
                  ],
                ),
              ],
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.yourLibraryAtAGlance,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: context.adaptiveTextPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Icon(
                  LucideIcons.chevronDown,
                  color: context.adaptiveTextSecondary,
                  size: 20,
                ),
              ],
            ),
    );
  }

  Widget _buildInfoChip(
    BuildContext context, {
    required IconData icon,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingMd,
        vertical: AppConstants.spacingSm,
      ),
      decoration: BoxDecoration(
        color: AppColors.glassBackgroundStrong,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: context.flickOutlineColor(AppColors.glassBorder),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.accent),
          const SizedBox(width: AppConstants.spacingXs),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.adaptiveTextPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: CircularProgressIndicator(color: context.adaptiveTextSecondary),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            LucideIcons.users,
            size: context.responsiveIcon(AppConstants.containerSizeLg),
            color: context.adaptiveTextTertiary.withValues(alpha: 0.5),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          Text(
            l10n.noArtistsFound,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: context.adaptiveTextSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppConstants.spacingSm),
          Text(
            l10n.addMusicWithArtistTagsTo,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: context.adaptiveTextTertiary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArtistsSectionHeader(int count) {
    final title = _searchQuery.isNotEmpty
        ? l10n.results(count)
        : l10n.allArtists;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.spacingLg,
        0,
        AppConstants.spacingLg,
        AppConstants.spacingXs,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppConstants.spacingSm,
        runSpacing: AppConstants.spacingXs,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: context.adaptiveTextSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const LibrarySourceChip(),
        ],
      ),
    );
  }

  Widget _buildArtistsList() {
    final filtered = _filteredArtists;
    if (filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              LucideIcons.searchX,
              size: context.responsiveIcon(48),
              color: context.adaptiveTextTertiary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppConstants.spacingMd),
            Text(
              l10n.noArtistsMatch(_searchQuery),
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: context.adaptiveTextSecondary,
              ),
            ),
          ],
        ),
      );
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (_) => true,
      child: ListView.builder(
        padding: EdgeInsets.only(bottom: AppConstants.navBarHeight + 120),
        itemCount: filtered.length,
        itemBuilder: (context, index) {
          final entry = filtered[index];
          return _ArtistCard(
            artistName: _displayName(entry.key),
            songs: entry.value,
            artistArt: _getArtistArt(entry.value),
            artistArtSourcePath: _getArtworkSourcePath(entry.value),
            artRevision: _artistArtRevision,
            initials: _getArtistInitials(_displayName(entry.key)),
            onTap: () =>
                _openArtistDetail(_displayName(entry.key), entry.value),
          );
        },
      ),
    );
  }
}

class _ArtistCard extends StatefulWidget {
  final String artistName;
  final List<Song> songs;
  final String? artistArt;
  final String? artistArtSourcePath;
  final int artRevision;
  final String initials;
  final VoidCallback onTap;

  const _ArtistCard({
    required this.artistName,
    required this.songs,
    required this.artistArt,
    required this.artistArtSourcePath,
    required this.artRevision,
    required this.initials,
    required this.onTap,
  });

  @override
  State<_ArtistCard> createState() => _ArtistCardState();
}

class _ArtistCardState extends State<_ArtistCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  String? _artistArt;
  String? _artistArtSourcePath;
  int _resolveGeneration = 0;

  @override
  void initState() {
    super.initState();
    _artistArt = widget.artistArt;
    _artistArtSourcePath = widget.artistArtSourcePath;
    _controller = AnimationController(
      duration: AppConstants.animationFast,
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.97,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _resolveArtistArt();
  }

  @override
  void didUpdateWidget(covariant _ArtistCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.artistName == widget.artistName &&
        oldWidget.artRevision == widget.artRevision) {
      return;
    }
    _artistArt = widget.artistArt;
    _artistArtSourcePath = widget.artistArtSourcePath;
    _resolveArtistArt();
  }

  Future<void> _resolveArtistArt() async {
    final generation = ++_resolveGeneration;
    final artistName = widget.artistName;
    final art = await ArtistArtworkService.instance.resolveForArtist(
      artistName: artistName,
      songs: widget.songs,
      thorough: false,
    );
    if (!mounted ||
        generation != _resolveGeneration ||
        artistName != widget.artistName ||
        art == null ||
        art == _artistArt) {
      return;
    }
    setState(() {
      _artistArt = art;
      _artistArtSourcePath = null;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uniqueAlbums =
        widget.songs.map((s) => s.album ?? l10n.unknown).toSet().length;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingLg,
        vertical: AppConstants.spacingXs,
      ),
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          child: InkWell(
            onTapDown: (_) => _controller.forward(),
            onTapUp: (_) => _controller.reverse(),
            onTapCancel: () => _controller.reverse(),
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.spacingMd),
              child: Row(
                children: [
                  Container(
                    width: context.scaleSize(56),
                    height: context.scaleSize(56),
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
                        imagePath: _artistArt,
                        audioSourcePath: _artistArtSourcePath,
                        fit: BoxFit.cover,
                        placeholder: _buildInitials(context),
                        errorWidget: _buildInitials(context),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppConstants.spacingMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.artistName,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: context.adaptiveTextPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.songsU2022Albums(widget.songs.length, uniqueAlbums),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: context.adaptiveTextTertiary,
                              ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    LucideIcons.chevronRight,
                    color: context.adaptiveTextTertiary,
                    size: context.responsiveIcon(AppConstants.iconSizeMd),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInitials(BuildContext context) {
    return Center(
      child: Text(
        widget.initials,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          color: context.adaptiveTextSecondary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _ArtistSortSheet extends ConsumerWidget {
  final ArtistSortOption currentOption;
  final ValueChanged<ArtistSortOption> onSelected;

  const _ArtistSortSheet({
    required this.currentOption,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(appPreferencesProvider);
    return Container(
      decoration: AppBottomSheetSurface.decorationFor(context),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.7,
      ),
      child: SingleChildScrollView(
        // Surface reaches the bottom edge; content clears the system
        // gesture/navigation inset.
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHandle(),
            const SizedBox(height: 16),
            _buildSectionHeader(context, l10n.sortBy),
            const SizedBox(height: 8),
            ...ArtistSortOption.values.map(
              (option) => _buildSortTile(context, option),
            ),
            const SizedBox(height: 16),
            _buildSectionHeader(context, 'DISPLAY'),
            const SizedBox(height: 8),
            _buildToggleTile(
              context,
              icon: LucideIcons.disc3,
              label: l10n.moreFromArtist,
              subtitle: l10n.showRelatedAlbumsOnAlbumPages,
              value: prefs.showMoreFromArtist,
              onChanged: ref
                  .read(appPreferencesProvider.notifier)
                  .setShowMoreFromArtist,
            ),
            _buildToggleTile(
              context,
              icon: LucideIcons.users,
              label: l10n.moreArtists,
              subtitle: l10n.showOtherArtistsOnAlbumPages,
              value: prefs.showMoreArtists,
              onChanged: ref
                  .read(appPreferencesProvider.notifier)
                  .setShowMoreArtists,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHandle() {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        margin: const EdgeInsets.only(top: 8),
        decoration: BoxDecoration(
          color: AppColors.textTertiary,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: context.adaptiveTextTertiary,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildSortTile(BuildContext context, ArtistSortOption option) {
    final isSelected = currentOption == option;
    final icon = _iconFor(option);
    final label = _labelFor(option);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => onSelected(option),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: isSelected
                ? AppColors.accent.withValues(alpha: 0.12)
                : Colors.transparent,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: isSelected
                    ? AppColors.accent
                    : context.adaptiveTextSecondary,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: isSelected
                        ? FontWeight.w600
                        : FontWeight.normal,
                    color: isSelected
                        ? AppColors.accent
                        : context.adaptiveTextPrimary,
                  ),
                ),
              ),
              if (isSelected)
                const Icon(
                  Icons.check_rounded,
                  size: 20,
                  color: AppColors.accent,
                ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _iconFor(ArtistSortOption option) {
    switch (option) {
      case ArtistSortOption.name:
        return LucideIcons.type;
      case ArtistSortOption.songs:
        return LucideIcons.music4;
      case ArtistSortOption.albums:
        return LucideIcons.disc3;
    }
  }

  String _labelFor(ArtistSortOption option) {
    switch (option) {
      case ArtistSortOption.name:
        return l10n.artistName;
      case ArtistSortOption.songs:
        return l10n.songCount;
      case ArtistSortOption.albums:
        return l10n.albumCount;
    }
  }

  Widget _buildToggleTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Icon(icon, size: 20, color: context.adaptiveTextSecondary),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 15,
                        color: context.adaptiveTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: value,
                activeThumbColor: AppColors.accent,
                onChanged: onChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
