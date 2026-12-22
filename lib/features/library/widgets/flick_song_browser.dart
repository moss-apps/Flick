import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/adaptive_layout.dart';
import '../../../core/utils/dev_log.dart';
import '../../../l10n/l10n.dart';
import '../../../models/orbit_card_background_style.dart';
import '../../../models/song.dart';
import '../../../models/song_view_mode.dart';
import '../../../providers/providers.dart';
import '../../../services/app_preferences_service.dart';
import '../../../services/player_service.dart';
import '../../../widgets/common/flick_snackbar.dart';
import '../../songs/widgets/orbit_scroll.dart';
import '../../songs/widgets/song_actions_bottom_sheet.dart';
import '../../songs/widgets/song_fast_index_overlay.dart';
import 'flick_song_list_tile.dart';

/// One row/card in [FlickSongBrowser].
///
/// A browser never persists [song]; remote callers construct a display-only
/// [Song] from protocol data and supply [onTap] without a playback callback.
class FlickSongBrowserEntry {
  const FlickSongBrowserEntry({
    required this.song,
    this.subtitle,
    this.trailingText,
    this.leadingIcon,
    this.selectable = false,
    this.selected = false,
    this.allowSwipe = true,
    this.onTap,
    this.onLongPress,
    this.onToggleSelection,
    this.trailing,
  });

  final Song song;
  final String? subtitle;
  final String? trailingText;
  final IconData? leadingIcon;
  final bool selectable;
  final bool selected;
  final bool allowSwipe;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onToggleSelection;
  final Widget? trailing;
}

/// Shared Orbital/List song browser used outside the main Songs tab.
///
/// Honors the persisted [songsViewModeProvider] choice, orbital geometry and
/// swipe preferences from [appPreferencesProvider], fast-index rail, lazy list
/// pagination, adaptive artwork cards and Flick's list/swipe gestures.
class FlickSongBrowser extends ConsumerStatefulWidget {
  const FlickSongBrowser({
    super.key,
    required this.entries,
    this.sortOption = SongSortOption.title,
    this.onPlay,
    this.swipeActionsEnabled = true,
    this.enableSongActions = true,
    this.pathOverflowBottom = 0,
    this.listTopPadding = 4,
    this.listBottomPadding = 24,
  });

  final List<FlickSongBrowserEntry> entries;
  final SongSortOption sortOption;

  /// Play a playable entry. When null, tapping relies on entry callbacks.
  final Future<void> Function(Song song, List<Song> songs, int index)? onPlay;

  final bool swipeActionsEnabled;
  final bool enableSongActions;
  final double pathOverflowBottom;
  final double listTopPadding;
  final double listBottomPadding;

  @override
  ConsumerState<FlickSongBrowser> createState() => _FlickSongBrowserState();
}

class _FlickSongBrowserState extends ConsumerState<FlickSongBrowser> {
  static const int _listItemExtent = 80;

  int _selectedIndex = 0;
  String _selectedFastToken = 'A';
  final ScrollController _listScrollController = ScrollController();
  final OrbitScrollController _orbitScrollController = OrbitScrollController();
  Timer? _fastIndexTimer;
  bool _fastIndexVisible = true;

  @override
  void initState() {
    super.initState();
    _listScrollController.addListener(_onListScroll);
  }

  static bool _isAppend(
    List<FlickSongBrowserEntry> previous,
    List<FlickSongBrowserEntry> next,
  ) {
    if (previous.isEmpty || next.length < previous.length) return false;
    for (var i = 0; i < previous.length; i++) {
      if (previous[i].song.id != next[i].song.id) return false;
    }
    return true;
  }

  @override
  void didUpdateWidget(covariant FlickSongBrowser oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = oldWidget.entries;
    final next = widget.entries;
    final sameItems =
        previous.length == next.length && _isAppend(previous, next);
    final appended = _isAppend(previous, next);
    if (sameItems || appended) {
      if (_selectedIndex >= next.length) {
        _selectedIndex = next.isEmpty ? 0 : next.length - 1;
      }
      return;
    }

    _selectedIndex = 0;
    if (_listScrollController.hasClients) {
      _listScrollController.jumpTo(0);
    }
  }

  @override
  void dispose() {
    _listScrollController.removeListener(_onListScroll);
    _listScrollController.dispose();
    _fastIndexTimer?.cancel();
    super.dispose();
  }

  List<Song> get _songs =>
      widget.entries.map((entry) => entry.song).toList(growable: false);

  @override
  Widget build(BuildContext context) {
    final viewMode = ref.watch(songsViewModeProvider);
    final prefs = ref.watch(appPreferencesProvider);
    final entries = widget.entries;
    final songs = _songs;
    if (entries.isEmpty) return const SizedBox.shrink();

    final selectedIndex = _selectedIndex.clamp(0, entries.length - 1);
    if (selectedIndex != _selectedIndex) {
      _selectedIndex = selectedIndex;
    }
    _selectedFastToken = _tokenForSong(songs[selectedIndex]);

    final landscape = AdaptiveLayout.isWide(MediaQuery.sizeOf(context));
    final safePadding = MediaQuery.paddingOf(context);
    final reserveSideMiniPlayer =
        viewMode != SongViewMode.list &&
        AdaptiveLayout.useCompactLandscapeMiniPlayer(
          MediaQuery.sizeOf(context),
        );
    final orbitSideOverflow = EdgeInsets.only(
      left: safePadding.left,
      right:
          safePadding.right +
          (reserveSideMiniPlayer
              ? AdaptiveLayout.sideMiniPlayerContentInset
              : 0),
    );
    final overlayRailVisible = prefs.fastIndexEnabled && _fastIndexVisible;
    final tokenToIndexMap = _buildFastIndexMap(songs);
    final content = viewMode == SongViewMode.list
        ? _buildListView(entries, prefs.swipeActionsEnabled, overlayRailVisible)
        : _buildOrbitView(
            entries,
            songs,
            prefs,
            orbitSideOverflow,
            landscape: landscape,
          );

    if (tokenToIndexMap.isEmpty) return content;

    final tokens = _fastIndexTokens();
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final railOnLeft =
        viewMode == SongViewMode.orbit &&
        !landscape &&
        prefs.orbitPortraitOnRight;
    final railSideInset = overlayRailVisible ? AppConstants.spacingSm : -40.0;
    const railBottomInset = AppConstants.spacingSm;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        content,
        AnimatedPositioned(
          duration: AppConstants.animationNormal,
          curve: Curves.easeOutCubic,
          left: railOnLeft ? railSideInset : null,
          right: railOnLeft ? null : railSideInset,
          top: AppConstants.spacingSm,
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
    List<FlickSongBrowserEntry> entries,
    List<Song> songs,
    AppPreferences orbit,
    EdgeInsets sideOverflow, {
    required bool landscape,
  }) {
    final selectedIds = <String>{
      for (final entry in entries)
        if (entry.selected) entry.song.id,
    };
    final selectableIds = <String>{
      for (final entry in entries)
        if (entry.selectable) entry.song.id,
    };
    final hasSelectable = selectableIds.isNotEmpty;
    final swipeEnabled =
        widget.swipeActionsEnabled &&
        widget.onPlay != null &&
        entries.every((entry) => entry.allowSwipe);

    return GestureDetector(
      onLongPress: () {
        if (entries.isEmpty || _selectedIndex >= entries.length) return;
        _handleLongPress(entries[_selectedIndex], songs);
      },
      child: OrbitScroll(
        scrollDirection: landscape ? Axis.horizontal : Axis.vertical,
        portraitOnRight: !landscape && orbit.orbitPortraitOnRight,
        controller: _orbitScrollController,
        songs: songs,
        selectedIndex: _selectedIndex,
        swipeActionsEnabled: swipeEnabled,
        isSelectionMode: hasSelectable,
        selectionIndicatorIds: hasSelectable ? selectableIds : null,
        selectedIds: selectedIds,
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
        pathOverflowBottom: widget.pathOverflowBottom,
        paintOverflowTop: MediaQuery.sizeOf(context).width * 2,
        horizontalPaintOverflow: sideOverflow,
        onSelectedIndexChanged: (index) {
          if (!mounted) return;
          _showFastIndexOverlay();
          setState(() {
            _selectedIndex = index;
          });
          _selectedFastToken = _tokenForSong(songs[index]);
        },
        onSongSelected: (index) {
          _activateEntry(entries[index], songs, index);
        },
        onSongSwipedLeft: (index) {
          unawaited(_queueSong(songs[index]));
        },
        onSongSwipedRight: (index) {
          unawaited(_favoriteSong(songs[index]));
        },
      ),
    );
  }

  Widget _buildListView(
    List<FlickSongBrowserEntry> entries,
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
      child: ListView.builder(
        controller: _listScrollController,
        itemExtent: _listItemExtent.toDouble(),
        addAutomaticKeepAlives: false,
        padding: EdgeInsets.fromLTRB(
          AppConstants.spacingLg,
          widget.listTopPadding,
          0,
          widget.listBottomPadding,
        ),
        itemCount: entries.length,
        itemBuilder: (context, index) {
          final entry = entries[index];
          final song = entry.song;
          final canSwipe =
              swipeActionsEnabled && widget.onPlay != null && entry.allowSwipe;
          return Padding(
            key: ValueKey(song.id),
            padding: const EdgeInsets.only(bottom: AppConstants.spacingSm),
            child: FlickQueueSwipeListItem(
              swipeActionsEnabled: canSwipe,
              onQueued: () => _queueSong(song),
              onFavorited: () => _favoriteSong(song),
              child: FlickSongListTile(
                song: song,
                subtitle: entry.subtitle,
                trailingText: entry.trailingText,
                leadingIcon: entry.leadingIcon,
                isSelected: index == _selectedIndex,
                isSelectionMode: false,
                isMultiSelected: entry.selected,
                trailing: entry.trailing,
                onTap: () async {
                  _activateEntry(entry, _songs, index);
                },
                onLongPress: () => _handleLongPress(entry, _songs),
              ),
            ),
          );
        },
      ),
    );
  }

  void _activateEntry(
    FlickSongBrowserEntry entry,
    List<Song> songs,
    int index,
  ) {
    if (_selectedIndex != index) {
      setState(() => _selectedIndex = index);
    }
    _selectedFastToken = _tokenForSong(songs[index]);
    final onTap = entry.onTap;
    if (onTap != null) {
      onTap();
      return;
    }
    final onPlay = widget.onPlay;
    if (onPlay != null) {
      unawaited(onPlay(entry.song, songs, index));
    }
  }

  void _handleLongPress(FlickSongBrowserEntry entry, List<Song> songs) {
    final onLongPress = entry.onLongPress;
    if (onLongPress != null) {
      onLongPress();
      return;
    }
    if (entry.onToggleSelection != null) {
      entry.onToggleSelection!();
      return;
    }
    if (widget.enableSongActions && widget.onPlay != null) {
      SongActionsBottomSheet.show(context, entry.song);
    }
  }

  Future<void> _queueSong(Song song) async {
    final index = await ref.read(playerProvider.notifier).addToQueue(song);
    if (!mounted) return;
    _showSnackBar(
      l10n.englishForFilipino.queued(song.title),
      action: SnackBarAction(
        label: l10n.englishForFilipino.undo,
        onPressed: () =>
            ref.read(playerProvider.notifier).removeFromQueue(index),
      ),
    );
  }

  Future<void> _favoriteSong(Song song) async {
    unawaited(() async {
      try {
        await ref.read(favoritesServiceProvider).addFavorite(song.id);
      } catch (error) {
        devLog('Failed to add favorite for ${song.id}: $error');
        if (mounted) {
          _showSnackBar(
            l10n.englishForFilipino.failedToAddToFavorites(song.title),
          );
        }
        return;
      }
      ref.invalidate(favoritesProvider);
      PlayerService().refreshNotificationState();
    }());
    _showSnackBar(
      l10n.addedToFavorites,
      action: SnackBarAction(
        label: l10n.englishForFilipino.undo,
        onPressed: () => ref
            .read(favoritesServiceProvider)
            .removeFavorite(song.id)
            .then((_) {
              ref.invalidate(favoritesProvider);
              PlayerService().refreshNotificationState();
            }),
      ),
    );
  }

  void _showSnackBar(String message, {SnackBarAction? action}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showFlickSnackBar(
      SnackBar(
        content: Text(message),
        action: action,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Map<String, int> _buildFastIndexMap(List<Song> songs) {
    final map = <String, int>{};
    for (var i = 0; i < songs.length; i++) {
      final token = _tokenForSong(songs[i]);
      map.putIfAbsent(token, () => i);
    }
    return map;
  }

  String _tokenForSong(Song song) {
    String text;
    switch (widget.sortOption) {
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

    final normalized = text.trim();
    if (normalized.isEmpty) return '#';
    final code = normalized.codeUnitAt(0);
    if (code >= 65 && code <= 90) return String.fromCharCode(code);
    if (code >= 48 && code <= 57) return '0-9';
    final upperCode = code >= 97 && code <= 122 ? code - 32 : code;
    if (upperCode >= 65 && upperCode <= 90) {
      return String.fromCharCode(upperCode);
    }
    return '#';
  }

  List<String> _fastIndexTokens() {
    switch (widget.sortOption) {
      case SongSortOption.dateAdded:
      case SongSortOption.year:
      case SongSortOption.genre:
        return [];
      case SongSortOption.fileType:
        return const [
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
    if (tokenToIndexMap.containsKey(token)) return token;
    final start = tokens.indexOf(token);
    if (start == -1) return tokenToIndexMap.keys.first;
    for (var i = start + 1; i < tokens.length; i++) {
      if (tokenToIndexMap.containsKey(tokens[i])) return tokens[i];
    }
    for (var i = start - 1; i >= 0; i--) {
      if (tokenToIndexMap.containsKey(tokens[i])) return tokens[i];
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
      setState(() => _selectedIndex = targetIndex);
    }
    if (viewMode == SongViewMode.list) {
      _jumpInList(targetIndex, animate);
      return;
    }
    _orbitScrollController.jumpToIndex(targetIndex, animate: animate);
  }

  void _jumpInList(int targetIndex, bool animate) {
    if (!_listScrollController.hasClients) return;
    final targetOffset =
        widget.listTopPadding + targetIndex * _listItemExtent.toDouble();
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
        if (mounted) setState(() => _fastIndexVisible = false);
      });
    }
  }

  void _onListScroll() {
    _showFastIndexOverlay();
  }
}
