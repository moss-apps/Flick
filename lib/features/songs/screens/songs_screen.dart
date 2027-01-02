import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flick/widgets/common/flick_dialog.dart';
import 'package:flick/widgets/common/flick_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/utils/adaptive_layout.dart';
import 'package:flick/core/utils/album_grid_layout.dart';
import 'package:flick/core/utils/app_haptics.dart';
import 'package:flick/core/utils/responsive.dart';
import 'package:flick/core/utils/navigation_helper.dart';
import 'package:flick/core/utils/string_sort_utils.dart';
import 'package:flick/models/song.dart';
import 'package:flick/models/song_view_mode.dart';
import 'package:flick/features/songs/widgets/orbit_scroll.dart';
import 'package:flick/features/songs/widgets/song_fast_index_overlay.dart';
import 'package:flick/features/songs/widgets/song_grid_tile.dart';
import 'package:flick/features/songs/widgets/song_actions_bottom_sheet.dart';
import 'package:flick/features/songs/widgets/sort_filter_bottom_sheet.dart';
import 'package:flick/features/onboarding/tutorial_targets.dart';
import 'package:flick/features/library/widgets/library_source_selector.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/features/albums/screens/album_detail_screen.dart';
import 'package:flick/features/settings/screens/casting_settings_screen.dart';
import 'package:flick/providers/providers.dart';
import 'package:flick/services/app_preferences_service.dart';
import 'package:flick/services/music_folder_service.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/models/nav_bar_config.dart';
import 'package:flick/models/orbit_card_background_style.dart';
import 'package:flick/widgets/common/glass_search_bar.dart';
import 'package:flick/widgets/common/cached_image_widget.dart';
import 'package:flick/widgets/common/flick_artwork_placeholder.dart';
import 'package:flick/widgets/common/offline_download_badge.dart';
import 'package:flick/widgets/common/album_grid_columns_sheet.dart';
import 'package:flick/widgets/common/glass_bottom_sheet.dart';
import 'package:flick/widgets/common/surface_icon_button.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flick/core/utils/dev_log.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/widgets/common/library_heading.dart';
import 'package:flick/widgets/common/music_folder_import_panel.dart';

enum _AlbumGridSortOption { name, artist, tracks, year }

enum _AlbumOverflowAction { viewMode, gridColumns, albumOptions, sortFilter }

/// Main songs screen with orbital scrolling.
class SongsScreen extends ConsumerStatefulWidget {
  /// Callback when navigation to a different tab is requested from full player
  final ValueChanged<int>? onNavigationRequested;

  /// Height of the shell's bottom overlay that the orbit ribbon may paint
  /// through. Kept separate from the card stage so the cards stay clear of the
  /// mini player and navigation bar.
  final double pathOverflowBottom;

  const SongsScreen({
    super.key,
    this.onNavigationRequested,
    this.pathOverflowBottom = 0,
  });

  @override
  ConsumerState<SongsScreen> createState() => _SongsScreenState();
}

class _SongsScreenState extends ConsumerState<SongsScreen> {
  static const double _listItemExtent = 80;

  int _selectedIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _listScrollController = ScrollController();
  final ScrollController _gridScrollController = ScrollController();
  final ScrollController _albumGridScrollController = ScrollController();
  final OrbitScrollController _orbitScrollController = OrbitScrollController();
  String _searchQuery = '';
  List<Song> _cachedSongs = [];
  List<Song> _cachedDisplaySongs = [];
  String _selectedFastToken = 'A';
  late final ProviderSubscription<Song?> _currentSongSubscription;
  bool _alignedCurrentSongAfterLoad = false;
  Timer? _fastIndexTimer;
  bool _fastIndexVisible = true;
  int _visibleAlbumCount = AlbumGridLayout.defaultPageSize;
  int _totalAlbumCount = 0;
  String _albumPaginationSignature = '';
  int? _albumPaginationColumns;
  bool _wasInAlbumMode = false;
  bool _selectionMode = false;
  final Set<String> _selectedIds = {};
  _AlbumGridSortOption _albumSortOption = _AlbumGridSortOption.name;
  bool _albumIsListView = false;
  final Map<int, Offset> _albumGridPointers = {};
  double? _albumGridPinchStartDistance;
  int? _albumGridPinchStartColumns;
  int? _albumGridPinchColumns;
  double _albumGridAvailableWidth = 0;
  final Map<int, Offset> _songGridPointers = {};
  double? _songGridPinchStartDistance;
  int? _songGridPinchStartColumns;
  int? _songGridPinchColumns;
  double _songGridAvailableWidth = 0;
  int _songGridColumns = 3;
  double _songGridTileHeight = 0;

  @override
  void initState() {
    super.initState();
    _currentSongSubscription = ref.listenManual<Song?>(currentSongProvider, (
      previous,
      next,
    ) {
      _syncInterfaceToCurrentSong(next);
    });
    _listScrollController.addListener(_onListScroll);
    _gridScrollController.addListener(_onGridScroll);
    _albumGridScrollController.addListener(_onAlbumGridScroll);
    _loadAlbumSortOption();
    _loadAlbumViewMode();
  }

  @override
  void dispose() {
    _currentSongSubscription.close();
    _listScrollController.removeListener(_onListScroll);
    _gridScrollController.removeListener(_onGridScroll);
    _albumGridScrollController.removeListener(_onAlbumGridScroll);
    _listScrollController.dispose();
    _gridScrollController.dispose();
    _albumGridScrollController.dispose();
    _searchController.dispose();
    _fastIndexTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final songsAsync = ref.watch(songsProvider);
    final viewMode = ref.watch(songsViewModeProvider);
    final navBarVisible = ref.watch(navBarVisibleProvider);
    final reserveSideMiniPlayer =
        viewMode == SongViewMode.orbit &&
        songsAsync.value?.sortOption != SongSortOption.album &&
        AdaptiveLayout.useCompactLandscapeMiniPlayer(
          MediaQuery.sizeOf(context),
        );
    final safePadding = MediaQuery.paddingOf(context);
    final orbitSideOverflow = EdgeInsets.only(
      left: safePadding.left,
      right:
          safePadding.right +
          (reserveSideMiniPlayer
              ? AdaptiveLayout.sideMiniPlayerContentInset
              : 0),
    );
    final appPrefs = ref.watch(appPreferencesProvider);
    final navBarConfig = ref.watch(navBarConfigProvider);
    final searchInNavBar = navBarConfig.orderedButtons.contains(
      NavBarButton.search,
    );

    final header = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Header with sort option
        AnimatedSwitcher(
          duration: AppConstants.animationNormal,
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) =>
              FadeTransition(opacity: animation, child: child),
          child: _selectionMode
              ? KeyedSubtree(
                  key: const ValueKey('selection_header'),
                  child: _buildSelectionHeader(),
                )
              : KeyedSubtree(
                  key: const ValueKey('normal_header'),
                  child: _buildHeader(songsAsync),
                ),
        ),

        if (!_selectionMode)
          const Padding(
            padding: EdgeInsets.only(bottom: AppConstants.spacingSm),
            child: LibrarySourceSelector(),
          ),

        // Search Bar (hidden when Search tab is in the nav bar)
        if (!searchInNavBar) ...[
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.spacingLg,
            ),
            child: TutorialTargetAnchor(
              target: TutorialTarget.songsSearchBar,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.surfaceLight.withValues(alpha: 0.75),
                      AppColors.surface.withValues(alpha: 0.85),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(AppConstants.radiusXl),
                  border: Border.all(
                    color: context.flickOutlineColor(AppColors.glassBorder),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 16,
                      spreadRadius: 1,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: GlassSearchBar(
                  controller: _searchController,
                  hintText: l10n.searchSongsArtists,
                  showBackground: false,
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value.toLowerCase();
                      _selectedIndex = 0;
                      _lastSyncedSong = null;
                    });
                    if (value.trim().isNotEmpty) {
                      ref
                          .read(tutorialProvider.notifier)
                          .onAction(TutorialAction.searchUsed);
                    }
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spacingMd),
        ],
      ],
    );

    final content = songsAsync.when(
      loading: () => _buildLoadingState(),
      error: (error, stack) => _buildErrorState(error),
      data: (songsState) {
        final isAlbumMode = songsState.sortOption == SongSortOption.album;
        final allSongs = songsState.sortedSongs;
        var songs = allSongs;
        if (_cachedSongs != songsState.songs) {
          _cachedSongs = songsState.songs;
          _lastSyncedSong = null;
        }

        if (_searchQuery.isNotEmpty) {
          songs = songs.where((song) {
            return song.title.toLowerCase().contains(_searchQuery) ||
                song.artist.toLowerCase().contains(_searchQuery);
          }).toList();
        }
        _cachedDisplaySongs = songs;

        if (!isAlbumMode) {
          _wasInAlbumMode = false;
        }

        if (songs.isEmpty && _searchQuery.isEmpty) {
          if (songsState.songs.isNotEmpty) {
            return _ContentStateWidget(
              icon: LucideIcons.listFilter,
              title: l10n.noMatchesFound,
              subtitle: l10n.allResultsAreHiddenByActive,
              action: TextButton(
                onPressed: () => ref
                    .read(songsProvider.notifier)
                    .setFileTypeFilter(SongFileTypeFilter.all),
                child: Text(l10n.clearFilters),
              ),
            );
          }
          return _buildEmptyState();
        }

        if (songs.isEmpty && _searchQuery.isNotEmpty) {
          return _buildNoSearchResultsState();
        }

        if (isAlbumMode) {
          if (!_wasInAlbumMode) {
            _wasInAlbumMode = true;
            _visibleAlbumCount = _getAlbumPageSize();
            _albumPaginationSignature = '';
          }
          final albumGroups = songsState.albumGroups;
          if (_searchQuery.isNotEmpty) {
            final filteredGroups = <AlbumGroup>[];
            for (final group in albumGroups) {
              final filtered = group.songs.where((song) {
                return song.title.toLowerCase().contains(_searchQuery) ||
                    song.artist.toLowerCase().contains(_searchQuery);
              }).toList();
              if (filtered.isNotEmpty) {
                filteredGroups.add(
                  AlbumGroup(
                    key: group.key,
                    albumName: group.albumName,
                    albumArtist: group.albumArtist,
                    songs: filtered,
                    releaseYear: group.releaseYear,
                  ),
                );
              }
            }
            if (filteredGroups.isEmpty) {
              return _buildNoSearchResultsState();
            }
            return TutorialTargetAnchor(
              target: TutorialTarget.songLibrary,
              child: _buildAlbumGridView(filteredGroups),
            );
          }
          if (albumGroups.isEmpty) {
            return _buildEmptyState();
          }
          return TutorialTargetAnchor(
            target: TutorialTarget.songLibrary,
            child: _buildAlbumGridView(albumGroups),
          );
        }

        _alignCurrentSongAfterSongsLoad(songs);

        if (_selectedIndex >= songs.length) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() => _selectedIndex = 0);
            }
          });
        }

        _syncSelectedTokenForIndex(songs, _selectedIndex);

        final tokenToIndexMap = _buildFastIndexMap(songs);

        return TutorialTargetAnchor(
          target: TutorialTarget.songLibrary,
          child: _buildSongsView(
            songs,
            viewMode,
            tokenToIndexMap,
            navBarVisible,
            appPrefs,
            orbitSideOverflow,
          ),
        );
      },
    );

    return ClipRect(
      clipper: _SongsTabClipper(
        top: safePadding.top,
        bottomOverflow: widget.pathOverflowBottom,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.only(
                right: reserveSideMiniPlayer
                    ? AdaptiveLayout.sideMiniPlayerContentInset
                    : 0,
              ),
              child: _SongsHeaderOverlay(header: header, content: content),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSongsView(
    List<Song> songs,
    SongViewMode viewMode,
    Map<String, int> tokenToIndexMap,
    bool isBottomBarVisible,
    AppPreferences prefs,
    EdgeInsets orbitSideOverflow,
  ) {
    final landscape = AdaptiveLayout.isWide(MediaQuery.sizeOf(context));
    final overlayRailVisible = prefs.fastIndexEnabled && _fastIndexVisible;
    final content = switch (viewMode) {
      SongViewMode.list => _buildListView(
        songs,
        prefs.swipeActionsEnabled,
        overlayRailVisible,
      ),
      SongViewMode.grid => _buildGridView(songs, prefs, overlayRailVisible),
      SongViewMode.orbit => _buildOrbitView(
        songs,
        prefs,
        orbitSideOverflow,
        landscape: landscape,
      ),
    };

    if (tokenToIndexMap.isEmpty) {
      return content;
    }

    final songsAsync = ref.read(songsProvider);
    final sortOption =
        songsAsync.value?.sortOption ?? SongSortOption.albumArtist;

    // Get appropriate tokens based on sort option
    List<String> tokens = _getFastIndexTokens(sortOption);

    // For date sorting, generate tokens from actual years in the data
    if (sortOption == SongSortOption.dateAdded) {
      final years = tokenToIndexMap.keys.toList()
        ..sort((a, b) => b.compareTo(a));
      tokens = years;
    }

    // If tokens list is empty or we need to use actual data, use the keys from the map
    if (tokens.isEmpty || sortOption == SongSortOption.fileType) {
      tokens = tokenToIndexMap.keys.toList()..sort();
    }

    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final railOnLeft =
        viewMode == SongViewMode.orbit &&
        !landscape &&
        prefs.orbitPortraitOnRight;
    final railSideInset = overlayRailVisible ? AppConstants.spacingSm : -40.0;
    final railTopInset = AppConstants.spacingSm;
    final railBottomInset =
        (viewMode == SongViewMode.list || viewMode == SongViewMode.grid) &&
            isBottomBarVisible
        ? AppConstants.navBarHeight + 90 + AppConstants.spacingSm
        : AppConstants.spacingSm;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        content,
        AnimatedPositioned(
          duration: AppConstants.animationNormal,
          curve: Curves.easeOutCubic,
          left: railOnLeft ? railSideInset : null,
          right: railOnLeft ? null : railSideInset,
          top: railTopInset,
          bottom: railBottomInset - keyboardInset,
          child: IgnorePointer(
            ignoring: !overlayRailVisible,
            child: AnimatedOpacity(
              duration: AppConstants.animationNormal,
              opacity: overlayRailVisible ? 1.0 : 0.0,
              child: SongFastIndexOverlay(
                railOnLeft: railOnLeft,
                tokenToIndex: tokenToIndexMap,
                selectedToken: _selectedFastToken,
                tokens: tokens,
                onSelect: (token, animate) {
                  _resetFastIndexTimer();
                  _onFastIndexSelected(
                    songs: songs,
                    tokenToIndexMap: tokenToIndexMap,
                    token: token,
                    animate: animate,
                    viewMode: viewMode,
                    tokens: tokens,
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOrbitView(
    List<Song> songs,
    AppPreferences orbit,
    EdgeInsets sideOverflow, {
    required bool landscape,
  }) {
    return GestureDetector(
      onLongPress: () {
        if (_selectionMode) return;
        if (songs.isNotEmpty && _selectedIndex < songs.length) {
          SongActionsBottomSheet.show(
            context,
            songs[_selectedIndex],
            onSelect: () => _enterSelectionMode(songs[_selectedIndex].id),
          );
        }
      },
      child: OrbitScroll(
        scrollDirection: landscape ? Axis.horizontal : Axis.vertical,
        portraitOnRight: !landscape && orbit.orbitPortraitOnRight,
        controller: _orbitScrollController,
        songs: songs,
        selectedIndex: _selectedIndex.clamp(0, songs.length - 1).toInt(),
        swipeActionsEnabled: orbit.swipeActionsEnabled && !_selectionMode,
        isSelectionMode: _selectionMode,
        selectedIds: _selectedIds,
        radiusRatio: landscape
            ? orbit.orbitLandscapeRadiusRatio
            : orbit.orbitRadiusRatio,
        centerOffsetRatio: orbit.orbitCenterOffsetRatio,
        centerYRatio: landscape
            ? orbit.orbitLandscapeCenterYRatio
            : orbit.orbitCenterYRatio,
        itemSpacing: landscape
            ? orbit.orbitLandscapeItemSpacing
            : orbit.orbitItemSpacing,
        selectedScale: landscape
            ? orbit.orbitLandscapeSelectedScale
            : orbit.orbitSelectedScale,
        depth: landscape ? orbit.orbitLandscapeDepth : orbit.orbitDepth,
        visibleItems: landscape
            ? orbit.orbitLandscapeVisibleItems
            : orbit.orbitVisibleItems,
        cardArtSize: orbit.orbitCardArtSize,
        cardWidthRatio: landscape
            ? orbit.orbitLandscapeCardWidthRatio
            : orbit.orbitCardWidthRatio,
        artResolutionMultiplier: orbit.orbitArtResolutionMultiplier,
        showPath: orbit.orbitShowPath,
        showGlow: orbit.orbitShowGlow,
        cardBackgroundStyle: OrbitCardBackgroundStyleX.fromStorageValue(
          orbit.orbitCardBackgroundStyle,
        ),
        // The shell overlays the mini player and navigation bar on the stage.
        // The ribbon may continue through that reserved strip; the card stage
        // stays above it.
        pathOverflowBottom: widget.pathOverflowBottom,
        paintOverflowTop: MediaQuery.sizeOf(context).width * 2,
        horizontalPaintOverflow: sideOverflow,
        onSelectedIndexChanged: (index) {
          if (!mounted) return;
          _showFastIndexOverlay();
          setState(() {
            _selectedIndex = index;
          });
          _syncSelectedTokenForIndex(songs, index);
        },
        onSongSelected: (index) async {
          if (_selectionMode) {
            _toggleSelection(songs[index].id);
            return;
          }
          await _playSongAndOpenPlayer(songs: songs, index: index);
        },
        onSongSwipedLeft: (index) async {
          await _queueSong(songs[index]);
        },
        onSongSwipedRight: (index) async {
          await _favoriteSong(songs[index]);
        },
      ),
    );
  }

  Widget _buildListView(
    List<Song> songs,
    bool swipeActionsEnabled,
    bool overlayRailVisible,
  ) {
    final rightPadding = overlayRailVisible
        ? AppConstants.spacingXl + 30
        : AppConstants.spacingXl;
    return AnimatedPadding(
      duration: AppConstants.animationNormal,
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(right: rightPadding),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final totalItemHeight = songs.length * _listItemExtent;
          final needsScroll = totalItemHeight > constraints.maxHeight;
          final bottomPadding = needsScroll
              ? AppConstants.navBarHeight + 120
              : AppConstants.navBarHeight + AppConstants.spacingLg;
          return ListView.builder(
            controller: _listScrollController,
            itemExtent: _listItemExtent,
            addAutomaticKeepAlives: false,
            padding: EdgeInsets.fromLTRB(
              AppConstants.spacingLg,
              0,
              0,
              bottomPadding,
            ),
            itemCount: songs.length,
            itemBuilder: (context, index) {
              if (index >= songs.length) return const SizedBox.shrink();
              final song = songs[index];
              final isSelected = index == _selectedIndex;
              final isMultiSelected = _selectedIds.contains(song.id);

              return Padding(
                key: ValueKey(song.id),
                padding: const EdgeInsets.only(bottom: AppConstants.spacingSm),
                child: _QueueSwipeListItem(
                  swipeActionsEnabled: swipeActionsEnabled && !_selectionMode,
                  onQueued: () async {
                    await _queueSong(song);
                  },
                  onFavorited: () async {
                    await _favoriteSong(song);
                  },
                  child: _SongListTile(
                    song: song,
                    isSelected: isSelected,
                    isSelectionMode: _selectionMode,
                    isMultiSelected: isMultiSelected,
                    onTap: () async {
                      if (_selectionMode) {
                        _toggleSelection(song.id);
                        return;
                      }
                      setState(() {
                        _selectedIndex = index;
                      });
                      _syncSelectedTokenForIndex(songs, index);
                      await _playSongAndOpenPlayer(songs: songs, index: index);
                    },
                    onLongPress: () {
                      if (_selectionMode) {
                        _toggleSelection(song.id);
                      } else {
                        SongActionsBottomSheet.show(
                          context,
                          song,
                          onSelect: () => _enterSelectionMode(song.id),
                        );
                      }
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildGridView(
    List<Song> songs,
    AppPreferences prefs,
    bool overlayRailVisible,
  ) {
    final rightGutter = overlayRailVisible
        ? AppConstants.spacingXl + 30 - AppConstants.spacingLg
        : 0.0;
    return AnimatedPadding(
      duration: AppConstants.animationNormal,
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(right: max(0, rightGutter)),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final availableWidth = constraints.maxWidth;
          _songGridAvailableWidth = availableWidth;
          final columns =
              _songGridPinchColumns ??
              AlbumGridLayout.resolveColumns(
                prefs.songGridColumns,
                availableWidth,
              );
          final spacing = AlbumGridLayout.crossAxisSpacing(columns);
          final cardWidth = AlbumGridLayout.cardWidth(
            availableWidth: availableWidth,
            columns: columns,
          );
          final textSectionHeight = AlbumGridLayout.textSectionHeight(context);
          final tileHeight = cardWidth + textSectionHeight;
          final rowExtent = tileHeight + AppConstants.spacingLg;
          _songGridColumns = columns;
          _songGridTileHeight = tileHeight;

          final rowCount = songs.isEmpty
              ? 0
              : (songs.length + columns - 1) ~/ columns;
          final needsScroll = rowCount * rowExtent > constraints.maxHeight;
          final bottomPadding = needsScroll
              ? AppConstants.navBarHeight + 120
              : AppConstants.navBarHeight + AppConstants.spacingLg;

          return RawGestureDetector(
            behavior: HitTestBehavior.translucent,
            gestures: {
              _PinchGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<_PinchGestureRecognizer>(
                    () => _PinchGestureRecognizer(),
                    (instance) {
                      instance.onPointerDown = _onSongGridPointerDown;
                      instance.onPointerMove = _onSongGridPointerMove;
                      instance.onPointerUp = _onSongGridPointerEnd;
                    },
                  ),
            },
            child: GridView.builder(
              controller: _gridScrollController,
              addAutomaticKeepAlives: false,
              padding: EdgeInsets.fromLTRB(
                AppConstants.spacingLg,
                0,
                AppConstants.spacingLg,
                bottomPadding,
              ),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                mainAxisExtent: tileHeight,
                crossAxisSpacing: spacing,
                mainAxisSpacing: AppConstants.spacingLg,
              ),
              itemCount: songs.length,
              itemBuilder: (context, index) {
                if (index >= songs.length) return const SizedBox.shrink();
                final song = songs[index];
                final isSelected = index == _selectedIndex;
                final isMultiSelected = _selectedIds.contains(song.id);
                return FlickSongGridTile(
                  key: ValueKey(song.id),
                  song: song,
                  cardWidth: cardWidth,
                  isSelected: isSelected,
                  isSelectionMode: _selectionMode,
                  isMultiSelected: isMultiSelected,
                  onTap: () async {
                    if (_selectionMode) {
                      _toggleSelection(song.id);
                      return;
                    }
                    setState(() {
                      _selectedIndex = index;
                    });
                    _syncSelectedTokenForIndex(songs, index);
                    await _playSongAndOpenPlayer(songs: songs, index: index);
                  },
                  onLongPress: () {
                    if (_selectionMode) {
                      _toggleSelection(song.id);
                    } else {
                      SongActionsBottomSheet.show(
                        context,
                        song,
                        onSelect: () => _enterSelectionMode(song.id),
                      );
                    }
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }

  List<AlbumGroup> _sortedAlbumGroups(List<AlbumGroup> albums) {
    final sorted = List<AlbumGroup>.from(albums);
    switch (_albumSortOption) {
      case _AlbumGridSortOption.name:
        sorted.sort((a, b) => compareCaseInsensitive(a.albumName, b.albumName));
      case _AlbumGridSortOption.artist:
        sorted.sort((a, b) {
          final c = compareCaseInsensitive(a.albumArtist, b.albumArtist);
          return c != 0 ? c : compareCaseInsensitive(a.albumName, b.albumName);
        });
      case _AlbumGridSortOption.tracks:
        sorted.sort((a, b) {
          final c = b.songs.length.compareTo(a.songs.length);
          return c != 0 ? c : compareCaseInsensitive(a.albumName, b.albumName);
        });
      case _AlbumGridSortOption.year:
        sorted.sort(AlbumGroup.compareByReleaseYear);
    }
    return sorted;
  }

  Widget _buildAlbumGridView(List<AlbumGroup> albums) {
    final sortedAlbums = _sortedAlbumGroups(albums);
    final appPreferences = ref.watch(appPreferencesProvider);

    if (_albumIsListView) {
      _syncAlbumPagination(sortedAlbums);
      return _buildAlbumListView(sortedAlbums);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        _albumGridAvailableWidth = availableWidth;
        final columns =
            _albumGridPinchColumns ??
            AlbumGridLayout.resolveColumns(
              appPreferences.albumGridColumns,
              availableWidth,
            );
        _syncAlbumPagination(sortedAlbums, columns: columns);

        final pageSize = _effectiveAlbumPageSize(columns);
        final visibleCount = min(_visibleAlbumCount, sortedAlbums.length);
        final visibleAlbums = sortedAlbums
            .take(visibleCount)
            .toList(growable: false);
        final hasMore = visibleCount < sortedAlbums.length;
        final spacing = AlbumGridLayout.crossAxisSpacing(columns);
        final itemWidth = AlbumGridLayout.cardWidth(
          availableWidth: availableWidth,
          columns: columns,
        );

        // Measure the metadata block instead of assuming a fixed height, so
        // larger system font scales get a taller tile rather than clipped text.
        final textSectionHeight = AlbumGridLayout.textSectionHeight(context);
        final tileHeight = itemWidth + textSectionHeight;

        return RawGestureDetector(
          behavior: HitTestBehavior.translucent,
          gestures: {
            _PinchGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<_PinchGestureRecognizer>(
                  () => _PinchGestureRecognizer(),
                  (instance) {
                    instance.onPointerDown = _onAlbumGridPointerDown;
                    instance.onPointerMove = _onAlbumGridPointerMove;
                    instance.onPointerUp = _onAlbumGridPointerEnd;
                  },
                ),
          },
          child: CustomScrollView(
            controller: _albumGridScrollController,
            slivers: [
              SliverToBoxAdapter(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  transitionBuilder: (child, animation) {
                    return FadeTransition(opacity: animation, child: child);
                  },
                  child: KeyedSubtree(
                    key: ValueKey('album_grid_$columns'),
                    child: GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(
                        AppConstants.spacingLg,
                        0,
                        AppConstants.spacingLg,
                        AppConstants.spacingLg,
                      ),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisExtent: tileHeight,
                        crossAxisSpacing: spacing,
                        mainAxisSpacing: AppConstants.spacingLg,
                      ),
                      itemCount: visibleAlbums.length,
                      itemBuilder: (context, index) {
                        final album = visibleAlbums[index];
                        return RepaintBoundary(
                          child: _AlbumCard(
                            album: album,
                            stretchArtwork: appPreferences.albumsStretchArtwork,
                            onTap: () => _openAlbumDetail(album),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: hasMore || visibleCount > pageSize
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppConstants.spacingLg,
                          0,
                          AppConstants.spacingLg,
                          AppConstants.navBarHeight + 120,
                        ),
                        child: _AlbumLoadMoreIndicator(
                          visibleCount: visibleCount,
                          totalCount: sortedAlbums.length,
                          isComplete: !hasMore && visibleCount > pageSize,
                          onLoadMore: hasMore ? _loadMoreAlbums : null,
                        ),
                      )
                    : const SizedBox(
                        height:
                            AppConstants.navBarHeight + AppConstants.spacingLg,
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAlbumListView(List<AlbumGroup> albums) {
    final pageSize = _getAlbumPageSize();
    final visibleCount = min(_visibleAlbumCount, albums.length);
    final visibleAlbums = albums.take(visibleCount).toList(growable: false);
    final hasMore = visibleCount < albums.length;

    return ListView.builder(
      controller: _albumGridScrollController,
      padding: const EdgeInsets.fromLTRB(
        AppConstants.spacingLg,
        0,
        AppConstants.spacingLg,
        AppConstants.navBarHeight + 120,
      ),
      itemCount: visibleAlbums.length + 1,
      itemBuilder: (context, index) {
        if (index == visibleAlbums.length) {
          if (!(hasMore || visibleCount > pageSize)) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: const EdgeInsets.only(top: AppConstants.spacingSm),
            child: _AlbumLoadMoreIndicator(
              visibleCount: visibleCount,
              totalCount: albums.length,
              isComplete: !hasMore && visibleCount > pageSize,
              onLoadMore: hasMore ? _loadMoreAlbums : null,
            ),
          );
        }
        final album = visibleAlbums[index];
        return Padding(
          key: ValueKey(album.key),
          padding: const EdgeInsets.only(bottom: AppConstants.spacingSm),
          child: _AlbumListTile(
            album: album,
            stretchArtwork: ref
                .watch(appPreferencesProvider)
                .albumsStretchArtwork,
            onTap: () => _openAlbumDetail(album),
          ),
        );
      },
    );
  }

  void _openAlbumDetail(AlbumGroup album) {
    final artPath = _findAlbumArt(album.songs);
    final sourcePath = album.songs
        .firstWhere(
          (s) => s.albumArt != null && s.albumArt!.isNotEmpty,
          orElse: () => album.songs.first,
        )
        .filePath;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AlbumDetailScreen(
          albumName: album.albumName,
          albumArtist: album.albumArtist,
          songs: album.songs,
          albumArt: artPath,
          albumArtSourcePath: sourcePath,
          playerService: PlayerService(),
        ),
      ),
    );
  }

  String? _findAlbumArt(List<Song> songs) {
    for (final song in songs) {
      if (song.albumArt != null && song.albumArt!.isNotEmpty) {
        return song.albumArt;
      }
    }
    return null;
  }

  int _getAlbumPageSize() {
    return ref
        .read(appPreferencesProvider)
        .folderGridPageSize
        .clamp(AlbumGridLayout.minPageSize, AlbumGridLayout.maxPageSize)
        .toInt();
  }

  int _effectiveAlbumPageSize(int? columns) {
    final basePageSize = _getAlbumPageSize();
    if (columns == null) return basePageSize;
    return AlbumGridLayout.effectivePageSize(basePageSize, columns);
  }

  void _syncAlbumPagination(List<AlbumGroup> albums, {int? columns}) {
    final totalSongCount = albums.fold<int>(
      0,
      (sum, album) => sum + album.songs.length,
    );
    final signature =
        '$_searchQuery|${albums.length}|$totalSongCount|${albums.isNotEmpty ? albums.first.key : ''}|${albums.isNotEmpty ? albums.last.key : ''}';

    final pageSize = _effectiveAlbumPageSize(columns);
    final columnsChanged = _albumPaginationColumns != columns;
    _totalAlbumCount = albums.length;
    _albumPaginationColumns = columns;

    if (_albumPaginationSignature != signature) {
      _albumPaginationSignature = signature;
      _visibleAlbumCount = min(pageSize, albums.length);

      if (_albumGridScrollController.hasClients) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_albumGridScrollController.hasClients) return;
          _albumGridScrollController.jumpTo(0);
        });
      }
      return;
    }

    if (columnsChanged && columns != null && _visibleAlbumCount > 0) {
      _visibleAlbumCount = min(
        AlbumGridLayout.roundUpToRow(_visibleAlbumCount, columns),
        albums.length,
      );
    }

    if (_visibleAlbumCount > albums.length) {
      _visibleAlbumCount = albums.length;
    } else if (_visibleAlbumCount == 0 && albums.isNotEmpty) {
      _visibleAlbumCount = min(pageSize, albums.length);
    }
  }

  Map<String, int> _buildFastIndexMap(List<Song> songs) {
    final songsAsync = ref.read(songsProvider);
    final sortOption =
        songsAsync.value?.sortOption ?? SongSortOption.albumArtist;

    final map = <String, int>{};
    for (var i = 0; i < songs.length; i++) {
      final token = _tokenForSong(songs[i], sortOption);
      map.putIfAbsent(token, () => i);
    }
    return map;
  }

  String _tokenForSong(Song song, SongSortOption sortOption) {
    String text;

    switch (sortOption) {
      case SongSortOption.albumArtist:
        final albumArtist = song.albumArtist?.trim();
        text = albumArtist != null && albumArtist.isNotEmpty
            ? albumArtist
            : song.artist;
      case SongSortOption.artist:
        text = song.artist;
      case SongSortOption.title:
        text = song.title;
      case SongSortOption.dateAdded:
        // For date sorting, group by year
        final year = song.dateAdded?.year;
        if (year == null) return '#';
        return year.toString();
      case SongSortOption.fileType:
        return song.fileType.toUpperCase();
      case SongSortOption.album:
        text = song.album ?? l10n.unknownAlbum;
      case SongSortOption.year:
        final year = song.year;
        if (year == null || year == 0) return '#';
        return year.toString();
      case SongSortOption.genre:
        text = song.genre ?? '';
    }

    return _extractToken(text);
  }

  String _extractToken(String text) {
    final normalized = text.trim();
    if (normalized.isEmpty) return '#';

    final code = normalized.codeUnitAt(0);
    if (_isAsciiUpper(code)) {
      return String.fromCharCode(code);
    }

    if (_isDigit(code)) {
      return '0-9';
    }

    final upperCode = code >= 97 && code <= 122 ? code - 32 : code;
    if (_isAsciiUpper(upperCode)) {
      return String.fromCharCode(upperCode);
    }

    return '#';
  }

  bool _isAsciiUpper(int codeUnit) => codeUnit >= 65 && codeUnit <= 90;
  bool _isDigit(int codeUnit) => codeUnit >= 48 && codeUnit <= 57;

  List<String> _getFastIndexTokens(SongSortOption sortOption) {
    switch (sortOption) {
      case SongSortOption.dateAdded:
        return [];
      case SongSortOption.year:
        return [];
      case SongSortOption.genre:
        return [];
      case SongSortOption.fileType:
        return [
          'FLAC',
          'MP3',
          'WAV',
          'AAC',
          'M4A',
          'ALAC',
          'AIFF',
          'AIF',
          'OGG',
          'OGA',
          'OGX',
          'OPUS',
          'DSF',
          'DFF',
          'WV',
          '#',
        ];
      default:
        return SongFastIndexOverlay.defaultTokens;
    }
  }

  String _nearestIndexedToken(
    String token,
    Map<String, int> tokenToIndexMap,
    List<String> tokens,
  ) {
    if (tokenToIndexMap.containsKey(token)) {
      return token;
    }

    final start = tokens.indexOf(token);
    if (start == -1) return tokenToIndexMap.keys.first;

    for (var i = start + 1; i < tokens.length; i++) {
      final candidate = tokens[i];
      if (tokenToIndexMap.containsKey(candidate)) {
        return candidate;
      }
    }

    for (var i = start - 1; i >= 0; i--) {
      final candidate = tokens[i];
      if (tokenToIndexMap.containsKey(candidate)) {
        return candidate;
      }
    }

    return tokenToIndexMap.keys.first;
  }

  void _onFastIndexSelected({
    required List<Song> songs,
    required Map<String, int> tokenToIndexMap,
    required String token,
    required bool animate,
    required SongViewMode viewMode,
    required List<String> tokens,
  }) {
    if (songs.isEmpty || tokenToIndexMap.isEmpty) return;

    final resolvedToken = _nearestIndexedToken(token, tokenToIndexMap, tokens);
    final targetIndex = tokenToIndexMap[resolvedToken];
    if (targetIndex == null) return;

    _selectedFastToken = resolvedToken;

    if (mounted && targetIndex != _selectedIndex) {
      setState(() {
        _selectedIndex = targetIndex;
      });
    }

    if (viewMode == SongViewMode.list) {
      _jumpInList(targetIndex, animate);
      return;
    }
    if (viewMode == SongViewMode.grid) {
      _jumpInGrid(targetIndex, animate);
      return;
    }

    _orbitScrollController.jumpToIndex(targetIndex, animate: animate);
  }

  void _jumpInList(int targetIndex, bool animate) {
    if (!_listScrollController.hasClients) return;

    final targetOffset = targetIndex * _listItemExtent;
    final clampedOffset = targetOffset.clamp(
      0.0,
      _listScrollController.position.maxScrollExtent,
    );

    if (animate && AppConstants.animationNormal != Duration.zero) {
      _listScrollController.animateTo(
        clampedOffset,
        duration: AppConstants.animationNormal,
        curve: Curves.easeOutCubic,
      );
    } else {
      _listScrollController.jumpTo(clampedOffset);
    }
  }

  void _jumpInGrid(int targetIndex, bool animate) {
    if (!_gridScrollController.hasClients) return;
    final columns = _songGridColumns.clamp(
      AlbumGridLayout.minColumns,
      AlbumGridLayout.maxColumns,
    );
    final row = targetIndex ~/ columns;
    final extent = _songGridTileHeight + AppConstants.spacingLg;
    final targetOffset = row * extent;
    final clampedOffset = targetOffset.clamp(
      0.0,
      _gridScrollController.position.maxScrollExtent,
    );
    if (animate && AppConstants.animationNormal != Duration.zero) {
      _gridScrollController.animateTo(
        clampedOffset,
        duration: AppConstants.animationNormal,
        curve: Curves.easeOutCubic,
      );
    } else {
      _gridScrollController.jumpTo(clampedOffset);
    }
  }

  List<Song> _visibleSongsFromCache() {
    return _cachedDisplaySongs;
  }

  Song? _lastSyncedSong;

  void _syncInterfaceToCurrentSong(Song? song, {bool animate = true}) {
    if (!mounted || song == null || _cachedDisplaySongs.isEmpty) {
      return;
    }

    if (_lastSyncedSong != null && _lastSyncedSong!.id == song.id) {
      return;
    }
    _lastSyncedSong = song;

    final visibleSongs = _visibleSongsFromCache();
    final targetIndex = visibleSongs.indexWhere((candidate) {
      return candidate.id == song.id;
    });
    if (targetIndex == -1) return;

    _syncSelectedTokenForIndex(visibleSongs, targetIndex);

    if (targetIndex != _selectedIndex) {
      setState(() {
        _selectedIndex = targetIndex;
      });
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final viewMode = ref.read(songsViewModeProvider);
      if (viewMode == SongViewMode.list) {
        _jumpInList(targetIndex, animate);
        return;
      }
      if (viewMode == SongViewMode.grid) {
        _jumpInGrid(targetIndex, animate);
        return;
      }

      _orbitScrollController.jumpToIndex(targetIndex, animate: animate);
    });
  }

  void _alignCurrentSongAfterSongsLoad(List<Song> visibleSongs) {
    if (_alignedCurrentSongAfterLoad || visibleSongs.isEmpty) {
      return;
    }

    final currentSong = ref.read(currentSongProvider);
    if (currentSong == null) return;

    final targetIndex = visibleSongs.indexWhere(
      (song) => song.id == currentSong.id,
    );
    if (targetIndex == -1) return;

    _alignedCurrentSongAfterLoad = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncInterfaceToCurrentSong(currentSong, animate: false);
    });
  }

  void _syncSelectedTokenForIndex(List<Song> songs, int index) {
    if (songs.isEmpty || index < 0 || index >= songs.length) {
      return;
    }
    final songsAsync = ref.read(songsProvider);
    final sortOption =
        songsAsync.value?.sortOption ?? SongSortOption.albumArtist;
    _selectedFastToken = _tokenForSong(songs[index], sortOption);
  }

  void _showFastIndexOverlay() {
    if (!mounted) return;
    if (!_fastIndexVisible) {
      setState(() => _fastIndexVisible = true);
    }
    _resetFastIndexTimer();
  }

  void _resetFastIndexTimer() {
    final timeout = ref.read(appPreferencesProvider).fastIndexTimeoutSeconds;
    _fastIndexTimer?.cancel();
    if (timeout > 0) {
      _fastIndexTimer = Timer(Duration(seconds: timeout), () {
        if (mounted) {
          setState(() => _fastIndexVisible = false);
        }
      });
    }
  }

  void _onListScroll() {
    _showFastIndexOverlay();
  }

  void _onGridScroll() {
    _showFastIndexOverlay();
  }

  void _onAlbumGridScroll() {}

  void _onAlbumGridPointerDown(PointerDownEvent event) {
    _albumGridPointers[event.pointer] = event.position;
    _syncAlbumGridPinch();
  }

  void _onAlbumGridPointerMove(PointerMoveEvent event) {
    if (!_albumGridPointers.containsKey(event.pointer)) return;
    _albumGridPointers[event.pointer] = event.position;
    _syncAlbumGridPinch();
  }

  void _onAlbumGridPointerEnd(PointerEvent event) {
    _albumGridPointers.remove(event.pointer);
    if (_albumGridPointers.length < 2) {
      _albumGridPinchStartDistance = null;
      _commitAlbumGridPinch();
    }
  }

  void _syncAlbumGridPinch() {
    if (_albumGridPointers.length != 2) return;
    final positions = _albumGridPointers.values.toList();
    final distance = (positions[0] - positions[1]).distance;
    if (distance <= 0) return;

    if (_albumGridPinchStartDistance == null) {
      _albumGridPinchStartDistance = distance;
      final configured = ref.read(appPreferencesProvider).albumGridColumns;
      _albumGridPinchStartColumns = AlbumGridLayout.resolveColumns(
        configured,
        _albumGridAvailableWidth,
      );
      return;
    }

    final startColumns = _albumGridPinchStartColumns;
    if (startColumns == null) return;
    final ratio = distance / _albumGridPinchStartDistance!;
    final newColumns = (startColumns / ratio).round().clamp(
      AlbumGridLayout.minColumns,
      AlbumGridLayout.maxColumns,
    );
    final currentColumns = _albumGridPinchColumns ?? startColumns;
    if (newColumns == currentColumns) return;

    setState(() {
      _albumGridPinchColumns = newColumns == startColumns ? null : newColumns;
    });
  }

  void _commitAlbumGridPinch() {
    final startColumns = _albumGridPinchStartColumns;
    final pinchColumns = _albumGridPinchColumns;
    _albumGridPinchStartColumns = null;
    _albumGridPinchStartDistance = null;
    if (pinchColumns != null) {
      setState(() => _albumGridPinchColumns = null);
    }
    if (startColumns == null ||
        pinchColumns == null ||
        pinchColumns == startColumns) {
      return;
    }
    unawaited(
      ref
          .read(appPreferencesProvider.notifier)
          .setAlbumGridColumns(pinchColumns),
    );
  }

  void _onSongGridPointerDown(PointerDownEvent event) {
    _songGridPointers[event.pointer] = event.position;
    _syncSongGridPinch();
  }

  void _onSongGridPointerMove(PointerMoveEvent event) {
    if (!_songGridPointers.containsKey(event.pointer)) return;
    _songGridPointers[event.pointer] = event.position;
    _syncSongGridPinch();
  }

  void _onSongGridPointerEnd(PointerEvent event) {
    _songGridPointers.remove(event.pointer);
    if (_songGridPointers.length < 2) {
      _songGridPinchStartDistance = null;
      _commitSongGridPinch();
    }
  }

  void _syncSongGridPinch() {
    if (_songGridPointers.length != 2) return;
    final positions = _songGridPointers.values.toList();
    final distance = (positions[0] - positions[1]).distance;
    if (distance <= 0) return;

    if (_songGridPinchStartDistance == null) {
      _songGridPinchStartDistance = distance;
      final configured = ref.read(appPreferencesProvider).songGridColumns;
      _songGridPinchStartColumns = AlbumGridLayout.resolveColumns(
        configured,
        _songGridAvailableWidth,
      );
      return;
    }

    final startColumns = _songGridPinchStartColumns;
    if (startColumns == null) return;
    final ratio = distance / _songGridPinchStartDistance!;
    final newColumns = (startColumns / ratio).round().clamp(
      AlbumGridLayout.minColumns,
      AlbumGridLayout.maxColumns,
    );
    final currentColumns = _songGridPinchColumns ?? startColumns;
    if (newColumns == currentColumns) return;

    setState(() {
      _songGridPinchColumns = newColumns == startColumns ? null : newColumns;
    });
  }

  void _commitSongGridPinch() {
    final startColumns = _songGridPinchStartColumns;
    final pinchColumns = _songGridPinchColumns;
    _songGridPinchStartColumns = null;
    _songGridPinchStartDistance = null;
    if (pinchColumns != null) {
      setState(() => _songGridPinchColumns = null);
    }
    if (startColumns == null ||
        pinchColumns == null ||
        pinchColumns == startColumns) {
      return;
    }
    unawaited(
      ref
          .read(appPreferencesProvider.notifier)
          .setSongGridColumns(pinchColumns),
    );
  }

  Future<void> _showSongGridColumnsPicker() async {
    final selected = await showSongGridColumnsSheet(
      context: context,
      selectedColumns: ref.read(appPreferencesProvider).songGridColumns,
    );
    if (selected == null || !mounted) return;
    await ref
        .read(appPreferencesProvider.notifier)
        .setSongGridColumns(selected);
  }

  Future<void> _loadAlbumSortOption() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString('songs_album_sort_option');
    if (!mounted) return;
    final option = _AlbumGridSortOption.values.firstWhere(
      (v) => v.name == value,
      orElse: () => _AlbumGridSortOption.name,
    );
    if (option != _albumSortOption) {
      setState(() => _albumSortOption = option);
    }
  }

  Future<void> _setAlbumSortOption(_AlbumGridSortOption option) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('songs_album_sort_option', option.name);
    if (mounted) {
      setState(() => _albumSortOption = option);
    }
  }

  Future<void> _loadAlbumViewMode() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getBool('songs_album_view_mode_list') ?? false;
    if (!mounted) return;
    if (value != _albumIsListView) {
      setState(() => _albumIsListView = value);
    }
  }

  Future<void> _setAlbumViewMode(bool isList) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('songs_album_view_mode_list', isList);
    if (mounted) {
      setState(() {
        _albumIsListView = isList;
        _albumPaginationSignature = '';
      });
    }
  }

  void _loadMoreAlbums() {
    if (!mounted || _visibleAlbumCount >= _totalAlbumCount) {
      return;
    }

    setState(() {
      _visibleAlbumCount = min(
        _visibleAlbumCount + _effectiveAlbumPageSize(_albumPaginationColumns),
        _totalAlbumCount,
      );
    });
  }

  Future<void> _playSongAndOpenPlayer({
    required List<Song> songs,
    required int index,
  }) async {
    // Play just the selected song — no playlist context so the queue stays empty
    final songToPlay = songs[index];
    await ref.read(playerProvider.notifier).play(songToPlay, playlist: songs);

    if (!mounted) return;

    // Navigate to full player screen using helper to prevent duplicates
    final result = await NavigationHelper.navigateToFullPlayer(
      context,
      heroTag: 'song_art_${songToPlay.id}',
    );

    // If a navigation index was returned and it's not Songs (1), notify parent to switch tabs
    if (result != null && result != 1 && widget.onNavigationRequested != null) {
      widget.onNavigationRequested!(result);
    }
  }

  Future<void> _queueSong(Song song) async {
    final index = await ref.read(playerProvider.notifier).addToQueue(song);
    if (!mounted) return;
    _showSongActionSnackBar(
      l10n.englishForFilipino.queued(song.title),
      onUndo: () => ref.read(playerProvider.notifier).removeFromQueue(index),
    );
  }

  Future<void> _favoriteSong(Song song) async {
    unawaited(() async {
      try {
        await ref.read(favoritesServiceProvider).addFavorite(song.id);
      } catch (error, stackTrace) {
        devLog('Failed to add favorite for ${song.id}: $error');
        debugPrintStack(stackTrace: stackTrace);
        if (!mounted) return;
        _showSongActionSnackBar(
          l10n.englishForFilipino.failedToAddToFavorites(song.title),
        );
        return;
      }

      ref.invalidate(favoritesProvider);
      PlayerService().refreshNotificationState();
    }());
    _showSongActionSnackBar(
      l10n.addedToFavorites,
      onUndo: () =>
          ref.read(favoritesServiceProvider).removeFavorite(song.id).then((_) {
            ref.invalidate(favoritesProvider);
            PlayerService().refreshNotificationState();
          }),
    );
  }

  void _enterSelectionMode(String? songId) {
    setState(() {
      _selectionMode = true;
      if (songId != null) _selectedIds.add(songId);
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _selectionMode = false;
      _selectedIds.clear();
    });
  }

  void _toggleSelection(String songId) {
    setState(() {
      if (_selectedIds.contains(songId)) {
        _selectedIds.remove(songId);
        if (_selectedIds.isEmpty) _selectionMode = false;
      } else {
        _selectedIds.add(songId);
      }
    });
  }

  void _selectAll(List<Song> songs) {
    setState(() {
      _selectedIds.addAll(songs.map((s) => s.id));
    });
  }

  Future<void> _queueSelected() async {
    final toQueue = _cachedDisplaySongs
        .where((s) => _selectedIds.contains(s.id))
        .toList();
    for (final song in toQueue) {
      await ref.read(playerProvider.notifier).addToQueue(song);
    }
    if (mounted) {
      _showSongActionSnackBar(
        l10n.englishForFilipino.queuedSongs3(toQueue.length),
      );
      _exitSelectionMode();
    }
  }

  Future<void> _favoriteSelected() async {
    final toFavorite = _cachedDisplaySongs
        .where((s) => _selectedIds.contains(s.id))
        .toList();
    for (final song in toFavorite) {
      try {
        await ref.read(favoritesServiceProvider).addFavorite(song.id);
      } catch (_) {}
    }
    ref.invalidate(favoritesProvider);
    PlayerService().refreshNotificationState();
    if (mounted) {
      _showSongActionSnackBar(
        l10n.englishForFilipino.addedToFavorites,
        onUndo: () async {
          for (final song in toFavorite) {
            await ref.read(favoritesServiceProvider).removeFavorite(song.id);
          }
          ref.invalidate(favoritesProvider);
          PlayerService().refreshNotificationState();
        },
      );
      _exitSelectionMode();
    }
  }

  List<Song> _selectedSongs() {
    final ids = _selectedIds;
    return _cachedDisplaySongs.where((s) => ids.contains(s.id)).toList();
  }

  Future<void> _addSelectedToPlaylist() async {
    final songs = _selectedSongs();
    if (songs.isEmpty || !mounted) return;

    final l10n = context.l10n.englishForFilipino;
    await showModalBottomSheet<void>(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => AppBottomSheetSurface(
        maxHeightRatio: 0.72,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _sheetDragHandle(),
            const SizedBox(height: AppConstants.spacingMd),
            Row(
              children: [
                Icon(
                  LucideIcons.listMusic,
                  color: sheetContext.adaptiveTextSecondary,
                  size: 20,
                ),
                const SizedBox(width: AppConstants.spacingSm),
                Expanded(
                  child: Text(
                    l10n.addSongsToPlaylist(songs.length),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'GoogleSansFlex',
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: sheetContext.adaptiveTextPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spacingSm),
            Flexible(
              fit: FlexFit.loose,
              child: Consumer(
                builder: (context, ref, _) {
                  final playlistsAsync = ref.watch(playlistsProvider);
                  return playlistsAsync.when(
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(AppConstants.spacingXl),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    error: (error, _) => Padding(
                      padding: const EdgeInsets.all(AppConstants.spacingXl),
                      child: Text(l10n.errorLoadingPlaylists2(error)),
                    ),
                    data: (state) => ListView(
                      shrinkWrap: true,
                      children: [
                        _selectionSheetTile(
                          icon: LucideIcons.plus,
                          label: l10n.createNewPlaylist,
                          onTap: () {
                            Navigator.pop(context);
                            _createPlaylistWithSelected();
                          },
                        ),
                        const Divider(
                          height: 1,
                          color: AppColors.glassBorderStrong,
                        ),
                        const SizedBox(height: AppConstants.spacingSm),
                        ...state.playlists.map(
                          (playlist) => _selectionSheetTile(
                            icon: LucideIcons.listMusic,
                            label: playlist.name,
                            onTap: () {
                              Navigator.pop(context);
                              _addSongsToPlaylist(
                                playlist.id,
                                playlist.name,
                                songs,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addSongsToPlaylist(
    String playlistId,
    String playlistName,
    List<Song> songs,
  ) async {
    final notifier = ref.read(playlistsProvider.notifier);
    for (final song in songs) {
      await notifier.addSongToPlaylist(playlistId, song.id);
    }
    if (!mounted) return;
    _showSongActionSnackBar(
      l10n.englishForFilipino.addedSongsTo2(songs.length, playlistName),
    );
    _exitSelectionMode();
  }

  Future<void> _createPlaylistWithSelected() async {
    final songs = _selectedSongs();
    if (songs.isEmpty || !mounted) return;

    final l10n = context.l10n.englishForFilipino;
    final name = await FlickDialogs.input(
      context,
      title: l10n.createPlaylist,
      hintText: l10n.playlistName,
      confirmLabel: l10n.create,
      cancelLabel: l10n.cancel,
    );
    if (name == null || name.isEmpty || !mounted) return;

    final playlist = await ref
        .read(playlistsProvider.notifier)
        .createPlaylist(name);

    if (playlist == null) {
      if (!mounted) return;
      _showSongActionSnackBar(
        l10n.englishForFilipino.aPlaylistWithThisNameAlready,
      );
      return;
    }

    for (final song in songs) {
      await ref
          .read(playlistsProvider.notifier)
          .addSongToPlaylist(playlist.id, song.id);
    }

    if (mounted) {
      _showSongActionSnackBar(
        l10n.englishForFilipino.createdAndAddedSongs(name, songs.length),
      );
      _exitSelectionMode();
    }
  }

  Future<void> _showMoreActions() async {
    final allSelected =
        _selectedIds.length == _cachedDisplaySongs.length &&
        _cachedDisplaySongs.isNotEmpty;
    if (!mounted) return;

    final l10n = context.l10n.englishForFilipino;
    await showModalBottomSheet<void>(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => AppBottomSheetSurface(
        maxHeightRatio: 0.6,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _sheetDragHandle(),
            const SizedBox(height: AppConstants.spacingMd),
            Row(
              children: [
                Icon(
                  LucideIcons.ellipsisVertical,
                  color: sheetContext.adaptiveTextSecondary,
                  size: 20,
                ),
                const SizedBox(width: AppConstants.spacingSm),
                Text(
                  l10n.moreActions,
                  style: TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: sheetContext.adaptiveTextPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spacingSm),
            Flexible(
              fit: FlexFit.loose,
              child: ListView(
                shrinkWrap: true,
                children: [
                  _selectionSheetTile(
                    icon: allSelected ? LucideIcons.x : LucideIcons.checkCheck,
                    label: allSelected ? l10n.deselectAll : l10n.selectAll2,
                    onTap: () {
                      Navigator.pop(sheetContext);
                      if (allSelected) {
                        _exitSelectionMode();
                      } else {
                        _selectAll(_cachedDisplaySongs);
                      }
                    },
                  ),
                  _selectionSheetTile(
                    icon: LucideIcons.circlePlus,
                    label: l10n.createPlaylistFromSelected,
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _createPlaylistWithSelected();
                    },
                  ),
                  _selectionSheetTile(
                    icon: LucideIcons.trash2,
                    label: l10n.deleteSelected,
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _deleteSelected();
                    },
                    destructive: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteSelected() async {
    final songs = _selectedSongs();
    if (songs.isEmpty || !mounted) return;

    final l10n = context.l10n.englishForFilipino;
    final canDeleteFiles = songs.any(
      (s) => s.filePath != null && s.filePath!.isNotEmpty && !s.isExternal,
    );

    if (!mounted) return;

    final action = await showFlickDialog<String>(
      context: context,
      barrierLabel: l10n.deleteSongs2,
      builder: (dialogContext) => FlickDialog(
        title: l10n.deleteSongs(songs.length),
        icon: Icons.warning_amber_rounded,
        destructive: true,
        content: Text(
          canDeleteFiles
              ? l10n.removeTheDatabaseEntriesOrDelete
              : l10n.removeTheseSongsFromYourLibrary,
          style: TextStyle(color: AppColors.textSecondary, height: 1.45),
        ),
        actions: [
          FlickDialogButton(
            label: l10n.cancel,
            onPressed: () => Navigator.pop(dialogContext, null),
          ),
          FlickDialogButton(
            label: l10n.removeFromLibrary,
            onPressed: () => Navigator.pop(dialogContext, 'remove'),
          ),
          if (canDeleteFiles)
            FlickDialogButton(
              label: l10n.deleteFiles,
              style: FlickDialogButtonStyle.destructive,
              onPressed: () => Navigator.pop(dialogContext, 'files'),
            ),
        ],
      ),
    );
    if (action == null || !mounted) return;
    _deleteSelectedSongs(songs, deleteFiles: action == 'files');
  }

  Future<void> _deleteSelectedSongs(
    List<Song> songs, {
    required bool deleteFiles,
  }) async {
    final repository = ref.read(songRepositoryProvider);
    final rootContext = context;
    if (!mounted) return;

    showDialog<void>(
      context: rootContext,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: Center(child: CircularProgressIndicator()),
      ),
    );

    for (final song in songs) {
      final songId = int.tryParse(song.id);
      if (songId == null) continue;
      try {
        await repository.deleteSong(songId);
      } catch (_) {}
      if (deleteFiles &&
          song.filePath != null &&
          song.filePath!.isNotEmpty &&
          !song.isExternal) {
        var deleted = false;
        try {
          deleted = await MusicFolderService.deleteDocument(
            folderTreeUri: song.folderUri ?? song.filePath!,
            filePath: song.filePath!,
          );
        } catch (_) {}
        if (!deleted) {
          try {
            final file = File(song.filePath!);
            if (await file.exists()) {
              await file.delete();
              deleted = true;
            }
          } catch (_) {}
        }
        if (deleted) {
          try {
            await MusicFolderService.removeFromMediaStore(song.filePath!);
          } catch (_) {}
        }
      }
    }

    ref.invalidate(songsProvider);
    if (rootContext.mounted) {
      Navigator.of(rootContext, rootNavigator: true).pop();
    }
    if (mounted) {
      _exitSelectionMode();
      _showSongActionSnackBar(
        deleteFiles
            ? l10n.englishForFilipino.deletedSongs(songs.length)
            : l10n.englishForFilipino.removedSongsFromLibrary(songs.length),
      );
    }
  }

  Widget _sheetDragHandle() {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: AppColors.glassBorderStrong,
          borderRadius: BorderRadius.circular(AppConstants.radiusSm),
        ),
      ),
    );
  }

  Widget _selectionSheetTile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool destructive = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: destructive
                      ? Colors.redAccent.withValues(alpha: 0.16)
                      : AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: destructive
                      ? Colors.redAccent
                      : context.adaptiveTextSecondary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: destructive
                        ? Colors.redAccent
                        : context.adaptiveTextPrimary,
                  ),
                ),
              ),
              Icon(
                LucideIcons.chevronRight,
                size: 16,
                color: context.adaptiveTextTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSongActionSnackBar(String message, {VoidCallback? onUndo}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      messenger.showFlickSnackBar(
        SnackBar(
          content: Text(message),
          action: onUndo == null
              ? null
              : SnackBarAction(
                  label: l10n.englishForFilipino.undo,
                  onPressed: onUndo,
                ),
          duration: const Duration(seconds: 2),
        ),
      );
    });
  }

  Widget _buildLoadingState() {
    return Center(
      child: CircularProgressIndicator(color: context.adaptiveTextSecondary),
    );
  }

  Widget _buildErrorState(Object error) {
    return _ContentStateWidget(
      icon: LucideIcons.circleX,
      title: l10n.errorLoadingSongs,
      subtitle: error.toString(),
      action: TextButton(
        onPressed: () => ref.invalidate(songsProvider),
        child: Text(l10n.retry),
      ),
    );
  }

  Widget _buildEmptyState() {
    return _ContentStateWidget(
      icon: LucideIcons.music4,
      title: l10n.noMusicYet,
      subtitle: l10n.englishForFilipino.musicImportPrivacy,
      action: FilledButton(
        onPressed: () => showMusicFolderImport(context),
        style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
        child: Text(l10n.englishForFilipino.musicImportChooseFolder),
      ),
    );
  }

  Widget _buildNoSearchResultsState() {
    return _ContentStateWidget(
      icon: LucideIcons.searchX,
      title: l10n.noMatchesFound,
      subtitle: l10n.tryAdjustingYourSearchQuery,
    );
  }

  Widget _buildHeader(AsyncValue<SongsState> songsAsync) {
    final songsViewMode = ref.watch(songsViewModeProvider);
    final songCount = songsAsync.value?.songs.length ?? 0;
    final currentSort =
        songsAsync.value?.sortOption ?? SongSortOption.albumArtist;
    final currentFilter =
        songsAsync.value?.fileTypeFilter ?? SongFileTypeFilter.all;
    final isAlbumMode = currentSort == SongSortOption.album;
    final buttonGap = context.isCompact
        ? AppConstants.spacingXxs
        : AppConstants.spacingSm;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingLg,
        vertical: AppConstants.spacingMd,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LibraryHeading(
                  section: LibrarySection.songs,
                  defaultLabel: l10n.yourLibrary,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: context.adaptiveTextPrimary,
                  ),
                ),
                const SizedBox(height: AppConstants.spacingXxs),
                Text(
                  l10n.songs2(songCount),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.adaptiveTextSecondary,
                  ),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isAlbumMode) ...[
                _buildCastButton(),
                SizedBox(width: buttonGap),
                _buildHeaderIconButton(
                  context: context,
                  icon: LucideIcons.shuffle,
                  onTap: () => _shufflePlayFromLibrary(songsAsync),
                ),
                SizedBox(width: buttonGap),
                TutorialTargetAnchor(
                  target: TutorialTarget.songsSortButton,
                  child: _buildOverflowMenu(
                    context,
                    currentSort,
                    currentFilter,
                  ),
                ),
              ] else ...[
                _buildHeaderIconButton(
                  context: context,
                  icon: LucideIcons.checkCheck,
                  onTap: () => _enterSelectionMode(null),
                ),
                SizedBox(width: buttonGap),
                _buildHeaderIconButton(
                  context: context,
                  icon: LucideIcons.shuffle,
                  onTap: () => _shufflePlayFromLibrary(songsAsync),
                ),
                if (songsViewMode == SongViewMode.grid) ...[
                  SizedBox(width: buttonGap),
                  Tooltip(
                    message: l10n.englishForFilipino.gridColumns,
                    child: _buildHeaderIconButton(
                      context: context,
                      icon: LucideIcons.columns3,
                      onTap: () => unawaited(_showSongGridColumnsPicker()),
                    ),
                  ),
                ],
                SizedBox(width: buttonGap),
                TutorialTargetAnchor(
                  target: TutorialTarget.songsSortButton,
                  child: _buildHeaderIconButton(
                    context: context,
                    icon: Icons.sort_rounded,
                    onTap: () => _showSortFilterSheet(
                      context,
                      currentSort,
                      currentFilter,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCastButton() {
    final isCasting = ref.watch(isCastingProvider);
    return Tooltip(
      message: isCasting ? l10n.castingTapToManage : l10n.cast,
      child: _buildHeaderIconButton(
        context: context,
        icon: LucideIcons.cast,
        iconColor: isCasting ? AppColors.accent : null,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const CastingSettingsScreen(),
          ),
        ),
      ),
    );
  }

  Widget _buildOverflowMenu(
    BuildContext context,
    SongSortOption currentSort,
    SongFileTypeFilter currentFilter,
  ) {
    final l10n = context.l10n.englishForFilipino;
    return SurfaceIconButton(
      child: PopupMenuButton<_AlbumOverflowAction>(
        icon: Icon(
          LucideIcons.ellipsisVertical,
          color: context.adaptiveTextPrimary,
          size: context.responsiveIcon(AppConstants.iconSizeMd),
        ),
        color: AppColors.surface,
        tooltip: l10n.moreActions,
        onSelected: (action) {
          switch (action) {
            case _AlbumOverflowAction.viewMode:
              _setAlbumViewMode(!_albumIsListView);
            case _AlbumOverflowAction.gridColumns:
              unawaited(_showAlbumGridColumnsPicker());
            case _AlbumOverflowAction.albumOptions:
              _showAlbumFilterPopup(context, currentFilter);
            case _AlbumOverflowAction.sortFilter:
              _showSortFilterSheet(context, currentSort, currentFilter);
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem(
            value: _AlbumOverflowAction.viewMode,
            child: _overflowMenuRow(
              icon: _albumIsListView
                  ? LucideIcons.layoutGrid
                  : LucideIcons.list,
              label: _albumIsListView ? l10n.viewAsGrid : l10n.viewAsList,
            ),
          ),
          if (!_albumIsListView)
            PopupMenuItem(
              value: _AlbumOverflowAction.gridColumns,
              child: _overflowMenuRow(
                icon: LucideIcons.layoutGrid,
                label: l10n.gridColumns,
              ),
            ),
          PopupMenuItem(
            value: _AlbumOverflowAction.albumOptions,
            child: _overflowMenuRow(
              icon: LucideIcons.listFilter,
              label: l10n.albumOptions,
            ),
          ),
          PopupMenuItem(
            value: _AlbumOverflowAction.sortFilter,
            child: _overflowMenuRow(
              icon: Icons.sort_rounded,
              label: l10n.sortFilter,
            ),
          ),
        ],
      ),
    );
  }

  Widget _overflowMenuRow({required IconData icon, required String label}) {
    return Row(
      children: [
        Icon(icon, size: 18, color: context.adaptiveTextSecondary),
        const SizedBox(width: 12),
        Text(label),
      ],
    );
  }

  Widget _buildSelectionHeader() {
    final count = _selectedIds.length;
    final l10n = context.l10n.englishForFilipino;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingSm,
        vertical: AppConstants.spacingMd,
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(LucideIcons.x),
            color: context.adaptiveTextPrimary,
            onPressed: _exitSelectionMode,
          ),
          Expanded(
            child: Text(
              l10n.selected(count),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: context.adaptiveTextPrimary,
              ),
            ),
          ),
          IconButton(
            icon: Icon(
              LucideIcons.listPlus,
              color: AppColors.accent.withValues(alpha: 0.8),
            ),
            onPressed: count > 0 ? () => _queueSelected() : null,
            tooltip: l10n.addToQueue2,
          ),
          IconButton(
            icon: Icon(
              LucideIcons.heart,
              color: Colors.red.withValues(alpha: 0.8),
            ),
            onPressed: count > 0 ? () => _favoriteSelected() : null,
            tooltip: l10n.addToFavorites,
          ),
          IconButton(
            icon: Icon(
              LucideIcons.listMusic,
              color: AppColors.accent.withValues(alpha: 0.8),
            ),
            onPressed: count > 0 ? _addSelectedToPlaylist : null,
            tooltip: l10n.addToPlaylist,
          ),
          IconButton(
            icon: Icon(
              LucideIcons.ellipsisVertical,
              color: context.adaptiveTextPrimary,
            ),
            onPressed: count > 0 ? _showMoreActions : null,
            tooltip: l10n.moreActions,
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderIconButton({
    required BuildContext context,
    required IconData icon,
    required VoidCallback onTap,
    Color? iconColor,
  }) {
    return SurfaceIconButton.icon(
      icon: icon,
      onPressed: onTap,
      iconColor: iconColor,
      compact: context.isCompact,
    );
  }

  Future<void> _showAlbumGridColumnsPicker() async {
    final selected = await showAlbumGridColumnsSheet(
      context: context,
      selectedColumns: ref.read(appPreferencesProvider).albumGridColumns,
    );
    if (selected == null || !mounted) return;
    await ref
        .read(appPreferencesProvider.notifier)
        .setAlbumGridColumns(selected);
  }

  void _showAlbumFilterPopup(
    BuildContext context,
    SongFileTypeFilter currentFilter,
  ) {
    showModalBottomSheet(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (sheetContext) {
        return _AlbumFilterSheet(
          currentSort: _albumSortOption,
          currentFilter: currentFilter,
          albumGridPageSize: _getAlbumPageSize(),
          onSortChanged: (option) {
            _setAlbumSortOption(option);
            setState(() {
              _visibleAlbumCount = min(_getAlbumPageSize(), _totalAlbumCount);
              _albumPaginationSignature = '';
            });
          },
          onFilterChanged: (filter) {
            ref.read(songsProvider.notifier).setFileTypeFilter(filter);
            setState(() {
              _selectedIndex = 0;
              _lastSyncedSong = null;
            });
          },
          onPageSizeChanged: (value) {
            ref
                .read(appPreferencesProvider.notifier)
                .setFolderGridPageSize(value);
            setState(() {
              _visibleAlbumCount = min(value, _totalAlbumCount);
              _albumPaginationSignature = '';
            });
          },
        );
      },
    );
  }

  void _showSortFilterSheet(
    BuildContext context,
    SongSortOption currentSort,
    SongFileTypeFilter currentFilter,
  ) {
    SortFilterBottomSheet.show(
      context,
      currentSort: currentSort,
      currentFilter: currentFilter,
      onSortChanged: (option) {
        ref.read(songsProvider.notifier).setSortOption(option);
        setState(() {
          _selectedIndex = 0;
          _lastSyncedSong = null;
        });
      },
      onFilterChanged: (filter) {
        ref.read(songsProvider.notifier).setFileTypeFilter(filter);
        setState(() {
          _selectedIndex = 0;
          _lastSyncedSong = null;
        });
      },
    );
    ref.read(tutorialProvider.notifier).onAction(TutorialAction.sortOpened);
  }

  Future<void> _shufflePlayFromLibrary(
    AsyncValue<SongsState> songsAsync,
  ) async {
    final sourceSongs = songsAsync.value?.songs ?? const <Song>[];
    if (sourceSongs.isEmpty) return;

    final shuffledPlaylist = List<Song>.from(sourceSongs)..shuffle(Random());
    final randomSong = shuffledPlaylist.first;

    await ref
        .read(playerProvider.notifier)
        .play(randomSong, playlist: shuffledPlaylist);

    if (!mounted) return;

    final result = await NavigationHelper.navigateToFullPlayer(
      context,
      heroTag: 'song_art_${randomSong.id}',
    );

    if (result != null && result != 1 && widget.onNavigationRequested != null) {
      widget.onNavigationRequested!(result);
    }
  }
}

class _QueueSwipeListItem extends StatefulWidget {
  final Widget child;
  final Future<void> Function() onQueued;
  final Future<void> Function() onFavorited;
  final bool swipeActionsEnabled;

  const _QueueSwipeListItem({
    required this.child,
    required this.onQueued,
    required this.onFavorited,
    this.swipeActionsEnabled = false,
  });

  @override
  State<_QueueSwipeListItem> createState() => _QueueSwipeListItemState();
}

class _SongListTile extends StatelessWidget {
  final Song song;
  final bool isSelected;
  final bool isSelectionMode;
  final bool isMultiSelected;
  final Future<void> Function() onTap;
  final VoidCallback onLongPress;

  const _SongListTile({
    required this.song,
    required this.isSelected,
    required this.isSelectionMode,
    required this.isMultiSelected,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.bodyLarge?.copyWith(
      color: context.adaptiveTextPrimary,
      fontWeight: FontWeight.w600,
    );
    final subtitleStyle = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: context.adaptiveTextSecondary);
    final durationStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: context.adaptiveTextTertiary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        onTap: () async {
          AppHaptics.tap();
          await onTap();
        },
        onLongPress: onLongPress,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.spacingMd,
            vertical: AppConstants.spacingSm,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: (isSelected || isMultiSelected)
                  ? [
                      AppColors.surfaceLight.withValues(alpha: 0.9),
                      AppColors.surface.withValues(alpha: 0.95),
                    ]
                  : [
                      AppColors.surfaceLight.withValues(alpha: 0.65),
                      AppColors.surface.withValues(alpha: 0.78),
                    ],
            ),
            border: Border.all(
              color: (isSelected || isMultiSelected)
                  ? AppColors.accent.withValues(alpha: 0.45)
                  : context.flickOutlineColor(AppColors.glassBorder),
            ),
          ),
          child: Row(
            children: [
              if (isSelectionMode) ...[
                Icon(
                  isMultiSelected ? LucideIcons.check : LucideIcons.circle,
                  color: isMultiSelected
                      ? AppColors.accent
                      : context.adaptiveTextTertiary,
                  size: context.responsiveIcon(AppConstants.iconSizeMd),
                ),
                const SizedBox(width: AppConstants.spacingMd),
              ],
              ClipRRect(
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                child: SizedBox(
                  width: 46,
                  height: 46,
                  child: CachedImageWidget(
                    imagePath: song.albumArt,
                    audioSourcePath: song.filePath,
                    fit: BoxFit.cover,
                    useThumbnail: true,
                    thumbnailWidth: 92,
                    thumbnailHeight: 92,
                    placeholder: const ColoredBox(
                      color: AppColors.surface,
                      child: FlickArtworkPlaceholder(size: 22, opacity: 0.9),
                    ),
                    errorWidget: const ColoredBox(
                      color: AppColors.surface,
                      child: FlickArtworkPlaceholder(size: 22, opacity: 0.9),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: titleStyle,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${song.artist} • ${song.fileType.toUpperCase()}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: subtitleStyle,
                    ),
                  ],
                ),
              ),
              OfflineDownloadBadge(song: song),
              const SizedBox(width: AppConstants.spacingSm),
              Text(song.formattedDuration, style: durationStyle),
            ],
          ),
        ),
      ),
    );
  }
}

class _QueueSwipeListItemState extends State<_QueueSwipeListItem> {
  double _dragDx = 0;
  bool _queuedFlash = false;
  bool _favoriteFlash = false;

  @override
  Widget build(BuildContext context) {
    if (!widget.swipeActionsEnabled) return widget.child;

    final queueRevealProgress = (-_dragDx / 120).clamp(0.0, 1.0);
    final favoriteRevealProgress = (_dragDx / 120).clamp(0.0, 1.0);

    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppConstants.radiusLg),
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Colors.redAccent.withValues(
                    alpha: 0.14 + (favoriteRevealProgress * 0.14),
                  ),
                  AppColors.surface,
                  AppColors.accent.withValues(
                    alpha: 0.14 + (queueRevealProgress * 0.14),
                  ),
                ],
              ),
              border: Border.all(
                color: Color.lerp(
                  AppColors.accent.withValues(
                    alpha: 0.18 + (queueRevealProgress * 0.24),
                  ),
                  Colors.redAccent.withValues(
                    alpha: 0.18 + (favoriteRevealProgress * 0.24),
                  ),
                  favoriteRevealProgress,
                )!,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.spacingLg,
              ),
              child: Row(
                children: [
                  Opacity(
                    opacity: favoriteRevealProgress,
                    child: const Icon(
                      Icons.favorite_rounded,
                      color: Colors.redAccent,
                      size: 22,
                    ),
                  ),
                  const Spacer(),
                  Opacity(
                    opacity: queueRevealProgress,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.queue_music_rounded,
                          color: AppColors.accent,
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Text(
                          l10n.addToQueue2,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        GestureDetector(
          onHorizontalDragUpdate: (details) {
            final nextDx = (_dragDx + details.delta.dx).clamp(-132.0, 132.0);
            if (nextDx != _dragDx) {
              setState(() {
                _dragDx = nextDx;
              });
            }
          },
          onHorizontalDragEnd: (details) async {
            final shouldFavorite =
                _dragDx >= 84 ||
                (details.primaryVelocity != null &&
                    details.primaryVelocity! > 400);
            final shouldQueue =
                _dragDx <= -84 ||
                (details.primaryVelocity != null &&
                    details.primaryVelocity! < -400);
            if (shouldFavorite) {
              setState(() {
                _dragDx = 0;
                _favoriteFlash = true;
              });
              await widget.onFavorited();
              if (!mounted) return;
              await Future<void>.delayed(const Duration(milliseconds: 180));
              if (!mounted) return;
              setState(() {
                _favoriteFlash = false;
              });
              return;
            }
            if (shouldQueue) {
              setState(() {
                _dragDx = 0;
                _queuedFlash = true;
              });
              await widget.onQueued();
              if (!mounted) return;
              await Future<void>.delayed(const Duration(milliseconds: 180));
              if (!mounted) return;
              setState(() {
                _queuedFlash = false;
              });
              return;
            }
            setState(() {
              _dragDx = 0;
            });
          },
          onHorizontalDragCancel: () {
            if (_dragDx != 0) {
              setState(() {
                _dragDx = 0;
              });
            }
          },
          behavior: HitTestBehavior.translucent,
          child: AnimatedSlide(
            duration: AppConstants.animationFast,
            curve: Curves.easeOutCubic,
            offset: Offset(_dragDx / 360, 0),
            child: AnimatedScale(
              duration: AppConstants.animationFast,
              scale: (_queuedFlash || _favoriteFlash) ? 0.985 : 1,
              child: AnimatedContainer(
                duration: AppConstants.animationFast,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                  boxShadow: (_queuedFlash || _favoriteFlash)
                      ? [
                          BoxShadow(
                            color:
                                (_favoriteFlash
                                        ? Colors.redAccent
                                        : AppColors.accent)
                                    .withValues(alpha: 0.22),
                            blurRadius: 18,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),
                child: widget.child,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AlbumCard extends StatefulWidget {
  final AlbumGroup album;
  final bool stretchArtwork;
  final VoidCallback onTap;

  const _AlbumCard({
    required this.album,
    required this.stretchArtwork,
    required this.onTap,
  });

  @override
  State<_AlbumCard> createState() => _AlbumCardState();
}

class _AlbumCardState extends State<_AlbumCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _tiltAnimation;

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
    _tiltAnimation = Tween<double>(
      begin: 0.0,
      end: 0.02,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final devicePixelRatio = MediaQuery.of(context).devicePixelRatio;
    Song? artSong;
    for (final s in widget.album.songs) {
      if (s.albumArt != null && s.albumArt!.isNotEmpty) {
        artSong = s;
        break;
      }
    }
    final artPath = artSong?.albumArt;
    final sourcePath = artSong?.filePath ?? widget.album.songs.first.filePath;

    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        widget.onTap();
      },
      onTapCancel: () => _controller.reverse(),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.diagonal3Values(
              _scaleAnimation.value,
              _scaleAnimation.value,
              1.0,
            )..rotateZ(_tiltAnimation.value),
            child: child,
          );
        },
        child: RepaintBoundary(
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
            child: InkWell(
              onTap: widget.onTap,
              borderRadius: BorderRadius.circular(AppConstants.radiusLg),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final artworkTargetWidth =
                      (constraints.maxWidth * devicePixelRatio).round();

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AspectRatio(
                        aspectRatio: 1,
                        child: _buildAlbumArtwork(
                          context,
                          artPath: artPath,
                          sourcePath: sourcePath,
                          artworkTargetWidth: artworkTargetWidth,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppConstants.spacingSm,
                          AppConstants.spacingMd,
                          AppConstants.spacingSm,
                          AppConstants.spacingSm,
                        ),
                        child: _buildAlbumMetadata(context),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAlbumArtwork(
    BuildContext context, {
    required String? artPath,
    required String? sourcePath,
    required int artworkTargetWidth,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.all(Radius.circular(AppConstants.radiusLg)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.all(Radius.circular(AppConstants.radiusLg)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CachedImageWidget(
              imagePath: artPath,
              audioSourcePath: sourcePath,
              fit: BoxFit.cover,
              useThumbnail: true,
              thumbnailWidth: artworkTargetWidth,
              thumbnailHeight: widget.stretchArtwork
                  ? artworkTargetWidth
                  : null,
              placeholder: _buildPlaceholder(context),
              errorWidget: _buildPlaceholder(context),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.1),
                      Colors.black.withValues(alpha: 0.45),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: AppConstants.spacingSm,
              bottom: AppConstants.spacingSm,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spacingSm,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: context.flickOutlineColor(
                      Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                ),
                child: Text(
                  l10n.tracks6(widget.album.songs.length),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlbumMetadata(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.album.albumName,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: context.adaptiveTextPrimary,
            fontWeight: FontWeight.w600,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: AlbumGridLayout.lineGap),
        Text(
          widget.album.albumArtist,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: context.adaptiveTextSecondary),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildPlaceholder(BuildContext context) {
    return Center(
      child: Icon(
        LucideIcons.disc,
        size: context.responsiveIcon(AppConstants.containerSizeSm),
        color: context.adaptiveTextTertiary.withValues(alpha: 0.5),
      ),
    );
  }
}

class _AlbumListTile extends StatelessWidget {
  final AlbumGroup album;
  final bool stretchArtwork;
  final VoidCallback onTap;

  const _AlbumListTile({
    required this.album,
    required this.stretchArtwork,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Song? artSong;
    for (final s in album.songs) {
      if (s.albumArt != null && s.albumArt!.isNotEmpty) {
        artSong = s;
        break;
      }
    }
    final artPath = artSong?.albumArt;
    final sourcePath = artSong?.filePath ?? album.songs.first.filePath;
    final trackCount = album.songs.length;
    final albumYear = album.releaseYear;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        onTap: () {
          AppHaptics.tap();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.spacingMd,
            vertical: AppConstants.spacingSm,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.surfaceLight.withValues(alpha: 0.65),
                AppColors.surface.withValues(alpha: 0.78),
              ],
            ),
            border: Border.all(
              color: context.flickOutlineColor(AppColors.glassBorder),
            ),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: CachedImageWidget(
                    imagePath: artPath,
                    audioSourcePath: sourcePath,
                    fit: BoxFit.cover,
                    useThumbnail: true,
                    thumbnailWidth: 104,
                    thumbnailHeight: stretchArtwork ? 104 : null,
                    placeholder: const ColoredBox(
                      color: AppColors.surface,
                      child: Icon(
                        LucideIcons.disc,
                        color: AppColors.textTertiary,
                        size: 20,
                      ),
                    ),
                    errorWidget: const ColoredBox(
                      color: AppColors.surface,
                      child: Icon(
                        LucideIcons.disc,
                        color: AppColors.textTertiary,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      album.albumName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: context.adaptiveTextPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.tracks7(trackCount, album.albumArtist),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppConstants.spacingSm),
              if (albumYear != null)
                Padding(
                  padding: const EdgeInsets.only(right: AppConstants.spacingSm),
                  child: Text(
                    albumYear.toString(),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.adaptiveTextSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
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
    );
  }
}

class _AlbumFilterSheet extends StatefulWidget {
  final _AlbumGridSortOption currentSort;
  final SongFileTypeFilter currentFilter;
  final int albumGridPageSize;
  final ValueChanged<_AlbumGridSortOption> onSortChanged;
  final ValueChanged<SongFileTypeFilter> onFilterChanged;
  final ValueChanged<int> onPageSizeChanged;

  const _AlbumFilterSheet({
    required this.currentSort,
    required this.currentFilter,
    required this.albumGridPageSize,
    required this.onSortChanged,
    required this.onFilterChanged,
    required this.onPageSizeChanged,
  });

  @override
  State<_AlbumFilterSheet> createState() => _AlbumFilterSheetState();
}

class _AlbumFilterSheetState extends State<_AlbumFilterSheet> {
  late _AlbumGridSortOption _selectedSort;
  late SongFileTypeFilter _selectedFilter;
  late double _pageSize;

  static const double _minPageSize = 1;
  static const double _maxPageSize = 30;

  @override
  void initState() {
    super.initState();
    _selectedSort = widget.currentSort;
    _selectedFilter = widget.currentFilter;
    _pageSize = widget.albumGridPageSize.toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n.englishForFilipino;
    return AppBottomSheetSurface(
      maxHeightRatio: 0.7,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: AppConstants.spacingMd),
                decoration: BoxDecoration(
                  color: AppColors.textTertiary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              l10n.sortBy,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: context.adaptiveTextTertiary,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: AppConstants.spacingSm),
            ..._AlbumGridSortOption.values.map(
              (option) => _buildAlbumSortTile(context, option, l10n),
            ),
            const SizedBox(height: AppConstants.spacingMd),
            const Divider(color: AppColors.glassBorder, height: 1),
            const SizedBox(height: AppConstants.spacingMd),
            Text(
              l10n.filterByFormat,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: context.adaptiveTextTertiary,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: AppConstants.spacingSm),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: SongFileTypeFilter.values.map((filter) {
                final isSelected = _selectedFilter == filter;
                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedFilter = filter);
                    widget.onFilterChanged(filter);
                  },
                  child: AnimatedContainer(
                    duration: AppConstants.animationFast,
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.accent.withValues(alpha: 0.5)
                            : context.flickOutlineColor(AppColors.glassBorder),
                        width: 1,
                      ),
                      color: isSelected
                          ? AppColors.accent.withValues(alpha: 0.12)
                          : Colors.transparent,
                    ),
                    child: Text(
                      filter.displayNameFor(l10n),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.normal,
                        color: isSelected
                            ? AppColors.accent
                            : context.adaptiveTextPrimary,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: AppConstants.spacingLg),
            const Divider(color: AppColors.glassBorder, height: 1),
            const SizedBox(height: AppConstants.spacingMd),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.albumLimit,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: context.adaptiveTextTertiary,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.albumsShownPerPage,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.adaptiveTextTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.glassBackgroundStrong,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${_pageSize.round()}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: context.adaptiveTextSecondary,
                    ),
                  ),
                ),
              ],
            ),
            SliderTheme(
              data: SliderThemeData(
                activeTrackColor: AppColors.textPrimary.withValues(alpha: 0.9),
                inactiveTrackColor: AppColors.glassBackgroundStrong,
                thumbColor: AppColors.textPrimary,
                overlayColor: AppColors.textPrimary.withValues(alpha: 0.15),
                trackHeight: 4,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
              ),
              child: Slider(
                value: _pageSize,
                min: _minPageSize,
                max: _maxPageSize,
                divisions: (_maxPageSize - _minPageSize).round(),
                onChanged: (value) {
                  setState(() => _pageSize = value);
                  widget.onPageSizeChanged(value.round());
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlbumSortTile(
    BuildContext context,
    _AlbumGridSortOption option,
    AppLocalizations l10n,
  ) {
    final isSelected = _selectedSort == option;
    final icon = _albumSortIcon(option);
    final label = _albumSortLabel(option, l10n);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          setState(() => _selectedSort = option);
          widget.onSortChanged(option);
        },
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

  IconData _albumSortIcon(_AlbumGridSortOption option) {
    switch (option) {
      case _AlbumGridSortOption.name:
        return LucideIcons.disc;
      case _AlbumGridSortOption.artist:
        return LucideIcons.mic;
      case _AlbumGridSortOption.tracks:
        return LucideIcons.hash;
      case _AlbumGridSortOption.year:
        return LucideIcons.calendar;
    }
  }

  String _albumSortLabel(_AlbumGridSortOption option, AppLocalizations l10n) {
    switch (option) {
      case _AlbumGridSortOption.name:
        return l10n.albumName;
      case _AlbumGridSortOption.artist:
        return l10n.albumArtist;
      case _AlbumGridSortOption.tracks:
        return l10n.trackCount;
      case _AlbumGridSortOption.year:
        return l10n.releaseYear;
    }
  }
}

class _AlbumLoadMoreIndicator extends StatelessWidget {
  final int visibleCount;
  final int totalCount;
  final bool isComplete;
  final VoidCallback? onLoadMore;

  const _AlbumLoadMoreIndicator({
    required this.visibleCount,
    required this.totalCount,
    this.isComplete = false,
    this.onLoadMore,
  });

  @override
  Widget build(BuildContext context) {
    final label = isComplete
        ? l10n.showingAllAlbums(totalCount)
        : l10n.showingOfAlbums(visibleCount, totalCount);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingMd,
        vertical: AppConstants.spacingMd,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.surfaceLight.withValues(alpha: 0.7),
            AppColors.surface.withValues(alpha: 0.9),
          ],
        ),
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(
          color: context.flickOutlineColor(AppColors.glassBorder),
        ),
      ),
      child: Row(
        children: [
          if (!isComplete) ...[
            Icon(
              LucideIcons.chevronsDown,
              size: 18,
              color: context.adaptiveTextSecondary,
            ),
            const SizedBox(width: AppConstants.spacingSm),
          ],
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.adaptiveTextSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (isComplete || onLoadMore == null)
            Text(
              isComplete ? l10n.done : l10n.scrollForMore,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.adaptiveTextTertiary,
              ),
            )
          else
            TextButton(
              onPressed: onLoadMore,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.accent,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spacingSm,
                ),
                minimumSize: const Size(0, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                l10n.showMore,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }
}

class _ContentStateWidget extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  const _ContentStateWidget({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: context.responsiveIcon(AppConstants.containerSizeLg),
              color: context.adaptiveTextTertiary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppConstants.spacingLg),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: context.adaptiveTextSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppConstants.spacingSm),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.adaptiveTextTertiary,
              ),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[
              const SizedBox(height: AppConstants.spacingLg),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

class _PinchGestureRecognizer extends OneSequenceGestureRecognizer {
  _PinchGestureRecognizer();

  void Function(PointerDownEvent event)? onPointerDown;
  void Function(PointerMoveEvent event)? onPointerMove;
  void Function(PointerEvent event)? onPointerUp;

  final Map<int, Offset> _pointers = {};
  bool _pinchAccepted = false;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    startTrackingPointer(event.pointer);
    _pointers[event.pointer] = event.position;
    onPointerDown?.call(event);

    if (_pointers.length >= 2 && !_pinchAccepted) {
      _pinchAccepted = true;
      resolve(GestureDisposition.accepted);
    }
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent) {
      _pointers[event.pointer] = event.position;
      onPointerMove?.call(event);
    }
    if (event is PointerUpEvent || event is PointerCancelEvent) {
      _pointers.remove(event.pointer);
      onPointerUp?.call(event);
      stopTrackingPointer(event.pointer);
      if (_pointers.isEmpty) {
        _pinchAccepted = false;
      }
    }
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _pinchAccepted = false;
  }

  @override
  String get debugDescription => '_PinchGestureRecognizer';
}

enum _SongsLayoutSlot { content, header }

/// Lays the library content below the header while painting the content first.
/// That lets the orbit paint up behind the header, with the header on top.
class _SongsHeaderOverlay extends StatelessWidget {
  const _SongsHeaderOverlay({required this.header, required this.content});

  final Widget header;
  final Widget content;

  @override
  Widget build(BuildContext context) {
    return CustomMultiChildLayout(
      delegate: _SongsHeaderOverlayDelegate(),
      children: [
        LayoutId(id: _SongsLayoutSlot.content, child: content),
        LayoutId(id: _SongsLayoutSlot.header, child: header),
      ],
    );
  }
}

class _SongsHeaderOverlayDelegate extends MultiChildLayoutDelegate {
  @override
  void performLayout(Size size) {
    final headerSize = layoutChild(
      _SongsLayoutSlot.header,
      BoxConstraints(minWidth: size.width, maxWidth: size.width),
    );
    positionChild(_SongsLayoutSlot.header, Offset.zero);

    final contentHeight = max(0.0, size.height - headerSize.height);
    layoutChild(
      _SongsLayoutSlot.content,
      BoxConstraints.tightFor(width: size.width, height: contentHeight),
    );
    positionChild(_SongsLayoutSlot.content, Offset(0, headerSize.height));
  }

  @override
  bool shouldRelayout(covariant _SongsHeaderOverlayDelegate oldDelegate) =>
      false;
}

/// Clips orbit overflow to the Songs page. The top inset keeps paint out of
/// the status bar; the bottom allowance preserves the ribbon's continuation
/// behind the shell's mini player and navigation bars.
class _SongsTabClipper extends CustomClipper<Rect> {
  const _SongsTabClipper({required this.top, required this.bottomOverflow});

  final double top;
  final double bottomOverflow;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(0, top, size.width, size.height + max(0.0, bottomOverflow));

  @override
  bool shouldReclip(covariant _SongsTabClipper oldClipper) =>
      top != oldClipper.top || bottomOverflow != oldClipper.bottomOverflow;
}
