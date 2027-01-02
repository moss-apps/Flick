import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderProxyBox;
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/utils/responsive.dart';
import 'package:flick/models/album_color_mode.dart';
import 'package:flick/models/immersive_full_view_card_style.dart';
import 'package:flick/models/player_layout_profile.dart';
import 'package:flick/models/player_screen_mode.dart';
import 'package:flick/models/song.dart';
import 'package:flick/providers/providers.dart';
import 'package:flick/services/lyrics_service.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/features/player/widgets/adaptive_player_layout.dart';
import 'package:flick/features/player/widgets/album_art_box.dart';
import 'package:flick/features/player/widgets/artwork_gesture_region.dart';
import 'package:flick/features/player/widgets/bit_perfect_capsule.dart';
import 'package:flick/features/player/widgets/bit_perfect_indicator.dart';
import 'package:flick/features/player/widgets/compact_player_info_layout.dart';
import 'package:flick/features/player/widgets/inline_lyrics_panel.dart';
import 'package:flick/features/player/widgets/landscape_player_layout.dart';
import 'package:flick/features/player/widgets/source_server_capsule.dart';
import 'package:flick/features/player/widgets/lyrics_mode_waveform_strip.dart';
import 'package:flick/features/player/widgets/visualizer_art_box.dart';
import 'package:flick/features/player/widgets/waveform_layer.dart';
import 'package:flick/widgets/common/cached_image_widget.dart';
import 'package:flick/widgets/common/flick_artwork_placeholder.dart';
import 'package:flick/widgets/common/offline_download_badge.dart';

/// Which part of the stage a layout needs.
///
/// The portrait player always uses [full]. The landscape player splits the
/// same stage across two panes so the artwork keeps its square aspect ratio
/// while playback controls stay pinned beside it.
enum SongStagePane {
  full,
  artworkOnly,
  backdropOnly,
  immersiveIdentity,
  artworkCardDetails,
}

/// The sliding portion of the player: album art + title/artist/album +
/// file-info row + waveform. Background, top chrome and [PlayerControls]
/// stay pinned — only this stage translates during a swipe.
///
/// Legacy profiles reserve a hidden file-info slot when the parent pins the
/// row. Adaptive profiles leave the entire row to the measured playback area.
class SongStage extends ConsumerWidget {
  final Song song;
  final bool lyricsMode;
  final bool visualizationMode;
  final bool immersiveFullView;
  final PlayerScreenMode playerScreenMode;
  final AlbumColorMode albumColorMode;
  final Color? albumColor;
  final PlayerService playerService;
  final LyricsService lyricsService;
  final ValueNotifier<Duration> positionNotifier;
  final String Function(Duration) formatDuration;
  final void Function(Song song) onNavigateToArtistDetail;
  final void Function(Song song) onNavigateToAlbumDetail;
  final Widget Function(Song song, bool lyricsMode, PlayerScreenMode mode)
  buildFileInfoRow;

  /// Hides the row but keeps its slot (pinned row renders on top of it).
  final bool fileInfoRowVisible;
  final String visualizerAnimationStyle;
  final String visualizerFrequencyMode;
  final String visualizerMovementMode;
  final double artworkCardArtworkScale;
  final double artworkCardTextScale;
  final double artworkCardVerticalOffset;
  final double artworkCardArtworkOffset;
  final bool artworkCardShowTitle;
  final bool artworkCardShowArtist;
  final bool artworkCardShowAlbum;
  final bool artworkCardShowFileInfo;
  final bool artworkCardShowFrame;
  final double immersiveTextScale;
  final double immersiveVerticalOffset;
  final double immersiveFullViewScale;
  final bool immersiveShowTitle;
  final bool immersiveShowArtist;
  final bool immersiveShowFileInfo;
  final PlayerLayoutProfile? layoutProfile;
  final void Function(bool enabled)? onRotationEnabledChanged;
  final bool cdMode;
  final ValueChanged<bool>? onCdChanged;
  final VoidCallback? onArtworkDoubleTapPrevious;
  final VoidCallback? onArtworkDoubleTapNext;
  final VoidCallback onToggleLyrics;
  final VoidCallback? onArtworkLongPress;
  final bool showWaveform;

  /// Selects the full portrait stage or one pane of the landscape layout.
  final SongStagePane pane;

  /// Gates Motion Art on the album art box (e.g. only the settled carousel
  /// page keeps video running).
  final bool motionArtEnabled;

  /// True only for the carousel page of the currently playing song. Peek
  /// stages render lyrics statically instead of following playback.
  final bool active;

  /// Reports the rendered immersive metadata group's global bounds while
  /// [active]. Used to keep the portrait aperture clear of the metadata.
  final ValueChanged<Rect>? onImmersiveMetadataBoundsChanged;

  const SongStage({
    super.key,
    required this.song,
    required this.lyricsMode,
    required this.visualizationMode,
    required this.immersiveFullView,
    required this.playerScreenMode,
    required this.albumColorMode,
    this.albumColor,
    required this.playerService,
    required this.lyricsService,
    required this.positionNotifier,
    required this.formatDuration,
    required this.onNavigateToArtistDetail,
    required this.onNavigateToAlbumDetail,
    required this.buildFileInfoRow,
    this.fileInfoRowVisible = true,
    this.visualizerAnimationStyle = 'bars',
    this.visualizerFrequencyMode = 'full',
    this.visualizerMovementMode = 'bouncy',
    this.artworkCardArtworkScale = 1.0,
    this.artworkCardTextScale = 1.0,
    this.artworkCardVerticalOffset = 0.0,
    this.artworkCardArtworkOffset = 0.0,
    this.artworkCardShowTitle = true,
    this.artworkCardShowArtist = true,
    this.artworkCardShowAlbum = true,
    this.artworkCardShowFileInfo = true,
    this.artworkCardShowFrame = true,
    this.immersiveTextScale = 1.0,
    this.immersiveVerticalOffset = 0.0,
    this.immersiveFullViewScale = 1.0,
    this.immersiveShowTitle = true,
    this.immersiveShowArtist = true,
    this.immersiveShowFileInfo = true,
    this.layoutProfile,
    this.onRotationEnabledChanged,
    this.cdMode = false,
    this.onCdChanged,
    this.onArtworkDoubleTapPrevious,
    this.onArtworkDoubleTapNext,
    required this.onToggleLyrics,
    this.onArtworkLongPress,
    this.showWaveform = true,
    this.pane = SongStagePane.full,
    this.motionArtEnabled = true,
    this.active = true,
    this.onImmersiveMetadataBoundsChanged,
  });

  TextAlign _textAlign(PlayerTextAlignment alignment) => switch (alignment) {
    PlayerTextAlignment.center => TextAlign.center,
    PlayerTextAlignment.right => TextAlign.right,
    PlayerTextAlignment.left => TextAlign.left,
  };

  Alignment _alignment(PlayerTextAlignment alignment) => switch (alignment) {
    PlayerTextAlignment.center => Alignment.center,
    PlayerTextAlignment.right => Alignment.centerRight,
    PlayerTextAlignment.left => Alignment.centerLeft,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Rebuild the capsule when verification settles, not on every diagnostic tick.
    ref.watch(uac2BitPerfectIndicatorProvider);
    if (pane != SongStagePane.full) {
      return _buildPane(context);
    }
    final showImmersiveFullView =
        immersiveFullView && playerScreenMode == PlayerScreenMode.immersive;
    final showVisualizerOnly = visualizationMode && showImmersiveFullView;

    // Inner switcher: immersive full-view vs default vs lyrics — keep the
    // same subtle slide+fade as before (not the song-to-song swipe).
    return AnimatedSwitcher(
      duration: AppConstants.animationNormal,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (currentChild, previousChildren) {
        return Stack(
          fit: StackFit.expand,
          children: [...previousChildren, ?currentChild],
        );
      },
      transitionBuilder: (Widget child, Animation<double> animation) {
        final isFullView = child.key == const ValueKey('immersive-full-view');
        final slideOffset = isFullView
            ? const Offset(0, 0.12)
            : const Offset(0, 0.03);
        return SlideTransition(
          position: Tween<Offset>(begin: slideOffset, end: Offset.zero).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          ),
          child: FadeTransition(opacity: animation, child: child),
        );
      },
      child: showVisualizerOnly
          ? const KeyedSubtree(
              key: ValueKey('immersive-empty-overlay'),
              child: SizedBox.shrink(),
            )
          : showImmersiveFullView
          ? KeyedSubtree(
              key: const ValueKey('immersive-full-view'),
              child: SafeArea(child: _buildImmersiveFullViewLayout(context)),
            )
          : KeyedSubtree(
              key: const ValueKey('immersive-default-layout'),
              child: Column(
                children: [
                  Expanded(
                    child: playerScreenMode == PlayerScreenMode.artworkCard
                        ? _buildArtworkCardLayout(context)
                        : _buildImmersiveLayout(context),
                  ),
                ],
              ),
            ),
    );
  }

  // ---------------------------------------------------------------------------
  // Landscape panes
  // ---------------------------------------------------------------------------

  Widget _buildPane(BuildContext context) {
    final metrics = PlayerLayoutMetrics.maybeOf(context);
    final profile = layoutProfile;
    switch (pane) {
      case SongStagePane.full:
      case SongStagePane.backdropOnly:
        return const SizedBox.shrink();
      case SongStagePane.artworkOnly:
        if (metrics != null && profile != null) {
          return _buildAdaptiveArtwork(profile, fitToPane: true);
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final topReserve = layoutProfile?.artworkTopSpacing ?? 0;
            final effectiveHeight = math.max(
              0.0,
              constraints.maxHeight - topReserve,
            );
            final extent = math.min(constraints.maxWidth, effectiveHeight);
            if (extent < 80) return const SizedBox.shrink();
            final artworkSize = math
                .max(
                  80.0,
                  extent *
                      0.92 *
                      (layoutProfile?.artworkScale ?? artworkCardArtworkScale),
                )
                .clamp(80.0, extent)
                .toDouble();
            final verticalOffset = (layoutProfile?.artworkVerticalOffset ?? 0)
                .clamp(-80.0, 80.0)
                .toDouble();
            final slack = math.max(
              0.0,
              (constraints.maxHeight - artworkSize - topReserve) / 2,
            );
            final appliedOffset = verticalOffset
                .clamp(-slack, slack)
                .toDouble();
            return Padding(
              padding: EdgeInsets.only(top: topReserve),
              child: Center(
                child: Transform.translate(
                  offset: Offset(0, appliedOffset),
                  child: SizedBox(
                    width: constraints.maxWidth,
                    height: artworkSize,
                    child: _buildArtworkBox(
                      artworkSize,
                      gestureWidth: constraints.maxWidth,
                    ),
                  ),
                ),
              ),
            );
          },
        );
      case SongStagePane.immersiveIdentity:
        if (metrics != null) {
          return _buildImmersiveSongHeader(context, landscape: true);
        }
        final density = LandscapeDetailsScope.of(context);
        final compact = density != LandscapeDetailsDensity.roomy;
        return Center(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 0 : 12,
              vertical: compact ? 0 : 8,
            ),
            child: Transform.translate(
              offset: Offset(
                0,
                (layoutProfile?.textVerticalOffset ?? immersiveVerticalOffset)
                    .clamp(-80.0, 80.0)
                    .toDouble(),
              ),
              child: _buildImmersiveSongHeader(
                context,
                landscape: true,
                density: density,
              ),
            ),
          ),
        );
      case SongStagePane.artworkCardDetails:
        if (metrics != null && profile != null) {
          return _buildGalleryIdentity(
            context,
            profile,
            showAlbumRow: _galleryShowAlbumRow(context, profile),
          );
        }
        final density = LandscapeDetailsScope.of(context);
        return Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 4,
            vertical: density == LandscapeDetailsDensity.tight ? 0 : 4,
          ),
          child: _buildSongIdentity(context, compact: true, landscape: true),
        );
    }
  }

  // ---------------------------------------------------------------------------
  // Immersive
  // ---------------------------------------------------------------------------

  Widget _reportImmersiveMetadata(Widget child) {
    final callback = onImmersiveMetadataBoundsChanged;
    if (!active || callback == null) return child;
    return _MetadataBoundsReporter(onBoundsChanged: callback, child: child);
  }

  Widget _buildImmersiveLayout(BuildContext context) {
    final metrics = PlayerLayoutMetrics.maybeOf(context);
    final layout = lyricsMode
        ? KeyedSubtree(
            key: const ValueKey('immersive-lyrics-layout'),
            child: Column(
              children: [
                SizedBox(
                  height:
                      metrics?.metadataGap ??
                      context.responsive(8.0, 10.0, 12.0),
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal:
                          metrics?.horizontalPadding ??
                          context.responsive(20.0, 28.0, 36.0),
                    ),
                    child: InlineLyricsPanel(
                      song: song,
                      playerService: playerService,
                      lyricsService: lyricsService,
                      albumColor: albumColor,
                      positionNotifier: positionNotifier,
                      active: active,
                    ),
                  ),
                ),
                if (showWaveform) ...[
                  SizedBox(height: context.responsive(10.0, 12.0, 14.0)),
                  LyricsModeWaveformStrip(
                    playerService: playerService,
                    positionNotifier: positionNotifier,
                    currentSong: song,
                    formatDuration: formatDuration,
                    horizontalPadding: context.responsive(18.0, 24.0, 30.0),
                    onSwipeUp: onToggleLyrics,
                    progressWidthScale:
                        layoutProfile?.progressWidthScale ?? 1.0,
                    timeTextScale: layoutProfile?.timeTextScale ?? 1.0,
                    timeMode:
                        layoutProfile?.timeMode ?? PlayerTimeMode.elapsedTotal,
                    durationFormatMode: layoutProfile?.durationFormat,
                  ),
                ],
              ],
            ),
          )
        : metrics != null
        ? KeyedSubtree(
            key: const ValueKey('immersive-default-layout'),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final travel = layoutProfile == null
                    ? PlayerTextPlacement.none
                    : metrics.textPlacement(layoutProfile!);
                final bottom =
                    (metrics.metadataGap +
                            travel.up -
                            travel.bottomInsetReduction)
                        .clamp(0.0, constraints.maxHeight * 0.3);
                return Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      metrics.horizontalPadding,
                      0,
                      metrics.horizontalPadding,
                      bottom,
                    ),
                    child: SingleChildScrollView(
                      primary: false,
                      child: _reportImmersiveMetadata(
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildImmersiveSongHeader(context),
                            if (layoutProfile?.showFileInfo ??
                                immersiveShowFileInfo)
                              _buildImmersiveBitPerfectCapsule(
                                context,
                                metrics,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          )
        : KeyedSubtree(
            key: const ValueKey('immersive-default-layout'),
            child: Column(
              children: [
                const Spacer(flex: 2),
                Transform.translate(
                  offset: Offset(
                    0,
                    layoutProfile?.textVerticalOffset ??
                        immersiveVerticalOffset,
                  ),
                  child: _reportImmersiveMetadata(
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: context.responsive(12.0, 16.0, 20.0),
                          ),
                          child: _buildImmersiveSongHeader(context),
                        ),
                        if (layoutProfile?.showFileInfo ??
                            immersiveShowFileInfo) ...[
                          Builder(
                            builder: (context) {
                              return Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _buildImmersiveBitPerfectCapsule(
                                    context,
                                    null,
                                  ),
                                  SizedBox(
                                    height:
                                        context.responsive(10.0, 12.0, 14.0) +
                                        (layoutProfile?.actionsTopSpacing ?? 0),
                                  ),
                                  Visibility(
                                    visible: fileInfoRowVisible,
                                    maintainSize: true,
                                    maintainAnimation: true,
                                    maintainState: true,
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: context.responsive(
                                          12.0,
                                          16.0,
                                          20.0,
                                        ),
                                      ),
                                      child: buildFileInfoRow(
                                        song,
                                        lyricsMode,
                                        playerScreenMode,
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (showWaveform) ...[
                  SizedBox(height: context.responsive(12.0, 14.0, 16.0)),
                  _buildWaveformOnly(context),
                ],
              ],
            ),
          );

    if (AppConstants.animationNormal == Duration.zero) return layout;

    return AnimatedSwitcher(
      duration: AppConstants.animationNormal,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInOutCubic,
      layoutBuilder: (currentChild, previousChildren) {
        return Stack(
          fit: StackFit.expand,
          children: [
            ...previousChildren,
            ...?currentChild == null ? null : [currentChild],
          ],
        );
      },
      transitionBuilder: (child, animation) {
        final isLyricsChild =
            child.key == const ValueKey('immersive-lyrics-layout');
        final offsetAnimation = Tween<Offset>(
          begin: isLyricsChild ? const Offset(0, -0.04) : const Offset(0, 0.05),
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: offsetAnimation, child: child),
        );
      },
      child: layout,
    );
  }

  Widget _buildImmersiveBitPerfectCapsule(
    BuildContext context,
    PlayerLayoutMetrics? metrics,
  ) {
    final providers = ProviderScope.containerOf(context);
    final diagnostics = providers.read(audioOutputDiagnosticsProvider);
    final prefs = providers.read(appPreferencesProvider);
    if (diagnostics == null ||
        !prefs.replaceAlbumWithBitPerfectCapsule ||
        !BitPerfectIndicator.isVerified(diagnostics)) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(
        metrics == null ? context.responsive(12.0, 16.0, 20.0) : 0,
        metrics?.metadataGap ?? context.responsive(6.0, 8.0, 10.0),
        metrics == null ? context.responsive(12.0, 16.0, 20.0) : 0,
        0,
      ),
      child: BitPerfectCapsule(
        diagnostics: diagnostics,
        horizontalPadding: context.responsive(12.0, 14.0, 16.0),
        verticalPadding: context.responsive(4.0, 5.0, 6.0),
        fontSize: metrics?.timeSize ?? context.responsive(11.0, 12.0, 13.0),
        onTap: () => BitPerfectIndicator.showInfoSheet(
          context,
          song: song,
          diagnostics: diagnostics,
          deviceStatus: providers.read(uac2DeviceStatusProvider),
          playerService: playerService,
        ),
      ),
    );
  }

  Widget _buildImmersiveFullViewLayout(BuildContext context) {
    final metrics = PlayerLayoutMetrics.maybeOf(context);
    final fullViewScale =
        layoutProfile?.immersiveFullViewScale ?? immersiveFullViewScale;
    // The maximized card keeps its own presentation defaults so the regular
    // player's metadata customization cannot reshape it.
    const style = ImmersiveFullViewCardStyle.defaults;
    final showTitle = style.showTitle;
    final showArtist = style.showArtist;
    final showAlbum = style.showAlbum;
    final hasAlbum = song.album != null && song.album!.trim().isNotEmpty;
    final artworkSize = metrics == null
        ? context.responsive(56.0, 60.0, 64.0) * fullViewScale
        : math.min(
            60 * metrics.density * fullViewScale,
            metrics.size.width * 0.27,
          );
    final inset =
        metrics?.horizontalPadding ??
        context.responsive<double>(16.0, 20.0, 24.0);
    final card = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Container(
        padding: EdgeInsets.all(
          (metrics == null
                  ? context.responsive(10.0, 12.0, 14.0)
                  : 12 * metrics.density) *
              fullViewScale,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFF121212).withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: context.flickOutlineColor(
              Colors.white.withValues(alpha: 0.08),
            ),
          ),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18 * fullViewScale),
              child: SizedBox(
                width: artworkSize,
                height: artworkSize,
                child: CachedImageWidget(
                  imagePath: song.albumArt,
                  audioSourcePath: song.filePath,
                  fit: BoxFit.cover,
                  placeholder: Container(
                    color: Colors.white.withValues(alpha: 0.05),
                    child: FlickArtworkPlaceholder(
                      size: artworkSize * 0.44,
                      opacity: 0.92,
                    ),
                  ),
                  errorWidget: Container(
                    color: Colors.white.withValues(alpha: 0.05),
                    child: FlickArtworkPlaceholder(
                      size: artworkSize * 0.44,
                      opacity: 0.92,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: context.responsive(12.0, 14.0, 16.0)),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showTitle && style.titleTopSpacing > 0)
                    SizedBox(height: style.titleTopSpacing),
                  if (showTitle)
                    Text(
                      song.title,
                      textAlign: _textAlign(style.titleAlignment),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'GoogleSansFlex',
                        fontSize: metrics != null
                            ? metrics.titleSize * 0.8 * style.titleScale
                            : context.scaleSize(
                                context.responsive(18.0, 19.0, 21.0) *
                                    style.titleScale,
                              ),
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.12,
                      ),
                    ),
                  if (showArtist)
                    SizedBox(
                      height:
                          (showTitle ? context.responsive(6.0, 7.0, 8.0) : 0) +
                          style.artistTopSpacing,
                    ),
                  if (showArtist)
                    GestureDetector(
                      onTap: () => onNavigateToArtistDetail(song),
                      child: Text(
                        song.artist,
                        textAlign: _textAlign(style.artistAlignment),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'GoogleSansFlex',
                          fontSize: metrics != null
                              ? metrics.artistSize * 0.85 * style.artistScale
                              : context.scaleSize(
                                  context.responsive(13.0, 14.0, 15.0) *
                                      style.artistScale,
                                ),
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.78),
                        ),
                      ),
                    ),
                  if (showAlbum && hasAlbum) ...[
                    SizedBox(
                      height:
                          ((showTitle || showArtist) ? 6.0 : 0) +
                          style.albumTopSpacing,
                    ),
                    GestureDetector(
                      onTap: () => onNavigateToAlbumDetail(song),
                      child: Text(
                        song.album!,
                        textAlign: _textAlign(style.albumAlignment),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'GoogleSansFlex',
                          fontSize: metrics != null
                              ? metrics.albumSize * 0.85 * style.albumScale
                              : context.scaleSize(
                                  context.responsive(11.0, 12.0, 13.0) *
                                      style.albumScale,
                                ),
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.68),
                        ),
                      ),
                    ),
                  ],
                  if (showTitle || showArtist)
                    SourceServerCapsule(
                      song: song,
                      topSpacing:
                          context.responsive(5.0, 6.0, 7.0) * fullViewScale,
                      maxWidth: 220 * fullViewScale,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          inset,
          0,
          inset,
          metrics?.bottomGap ?? context.responsive(20.0, 24.0, 28.0),
        ),
        child: metrics == null
            ? card
            : SingleChildScrollView(primary: false, child: card),
      ),
    );
  }

  Widget _buildImmersiveSongHeader(
    BuildContext context, {
    bool landscape = false,
    LandscapeDetailsDensity density = LandscapeDetailsDensity.roomy,
  }) {
    final metrics = PlayerLayoutMetrics.maybeOf(context);
    final paneCompact = landscape && density != LandscapeDetailsDensity.roomy;
    final titleSize = landscape
        ? switch (density) {
            LandscapeDetailsDensity.roomy => 34.0,
            LandscapeDetailsDensity.compact => 30.0,
            LandscapeDetailsDensity.tight => 24.0,
          }
        : context.responsive(22.0, 24.0, 28.0);
    final artistSize = landscape
        ? switch (density) {
            LandscapeDetailsDensity.roomy => 18.0,
            LandscapeDetailsDensity.compact => 16.0,
            LandscapeDetailsDensity.tight => 14.0,
          }
        : context.responsive(13.0, 14.0, 16.0);
    final titleGap =
        metrics?.metadataGap ??
        (landscape
            ? switch (density) {
                LandscapeDetailsDensity.roomy => 8.0,
                LandscapeDetailsDensity.compact => 6.0,
                LandscapeDetailsDensity.tight => 3.0,
              }
            : context.responsive<double>(10.0, 12.0, 14.0));
    // The compact side pane scales from its own width and height, not the
    // whole window. Let the text widget apply the system text scaler exactly
    // once; responsiveText would pre-multiply it by the full window width.
    final profile = layoutProfile;
    final showTitle = profile?.showTitle ?? immersiveShowTitle;
    final showArtist = profile?.showArtist ?? immersiveShowArtist;
    final showAlbum = profile?.showAlbum ?? false;
    final titleScaleFactor = profile?.titleScale ?? immersiveTextScale;
    final artistScaleFactor = profile?.artistScale ?? immersiveTextScale;
    final albumScaleFactor = profile?.albumScale ?? immersiveTextScale;
    final titleFontSize = metrics != null
        ? metrics.titleSize * titleScaleFactor
        : paneCompact
        ? titleSize * titleScaleFactor
        : profile != null
        ? context.scaleSize(titleSize * titleScaleFactor)
        : context.responsiveText(titleSize * titleScaleFactor);
    final artistFontSize = metrics != null
        ? metrics.artistSize * artistScaleFactor
        : paneCompact
        ? artistSize * artistScaleFactor
        : profile != null
        ? context.scaleSize(artistSize * artistScaleFactor)
        : context.responsiveText(artistSize * artistScaleFactor);
    final albumFontSize = metrics != null
        ? metrics.albumSize * albumScaleFactor
        : paneCompact
        ? 11.0 * albumScaleFactor
        : profile != null
        ? context.scaleSize(11.0 * albumScaleFactor)
        : context.responsiveText(11.0 * albumScaleFactor);
    final hasAlbum = song.album != null && song.album!.trim().isNotEmpty;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: profile != null
                ? CrossAxisAlignment.stretch
                : CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showTitle && (profile?.titleTopSpacing ?? 0) > 0)
                SizedBox(height: profile!.titleTopSpacing),
              if (showTitle)
                Text(
                  song.title,
                  textAlign: profile != null
                      ? _textAlign(profile.titleAlignment)
                      : TextAlign.start,
                  maxLines: density == LandscapeDetailsDensity.tight ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontSize: titleFontSize,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.08,
                  ),
                ),
              if (showArtist)
                SizedBox(
                  height:
                      (showTitle ? titleGap : 0) +
                      (profile?.artistTopSpacing ?? 0),
                ),
              if (showArtist)
                GestureDetector(
                  onTap: () => onNavigateToArtistDetail(song),
                  child: Text(
                    song.artist,
                    textAlign: profile != null
                        ? _textAlign(profile.artistAlignment)
                        : TextAlign.start,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'GoogleSansFlex',
                      fontSize: artistFontSize,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.82),
                    ),
                  ),
                ),
              if (showAlbum && hasAlbum) ...[
                SizedBox(
                  height:
                      ((showTitle || showArtist)
                          ? (metrics?.metadataGap ?? 6.0)
                          : 0) +
                      (profile?.albumTopSpacing ?? 0),
                ),
                GestureDetector(
                  onTap: () => onNavigateToAlbumDetail(song),
                  child: Text(
                    song.album!,
                    textAlign: profile != null
                        ? _textAlign(profile.albumAlignment)
                        : TextAlign.start,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'GoogleSansFlex',
                      fontSize: albumFontSize,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.68),
                    ),
                  ),
                ),
              ],
              if (showTitle || showArtist)
                SourceServerCapsule(
                  song: song,
                  topSpacing:
                      metrics?.metadataGap ??
                      (landscape ? (paneCompact ? 4.0 : 6.0) : titleGap * 0.6),
                  maxWidth: landscape ? 220 : 260,
                ),
              if (metrics == null &&
                  (showTitle || showArtist) &&
                  !(landscape && density == LandscapeDetailsDensity.tight))
                SizedBox(
                  height: landscape ? (paneCompact ? 4.0 : 8.0) : titleGap,
                ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Artwork card
  // ---------------------------------------------------------------------------

  Widget _buildArtworkBox(
    double size, {
    double? cornerRadius,
    double? gestureWidth,
  }) {
    final showFrame = layoutProfile?.showFrame ?? artworkCardShowFrame;
    return visualizationMode
        ? VisualizerArtBox(
            playerService: playerService,
            size: size,
            animationStyle: visualizerAnimationStyle,
            frequencyMode: visualizerFrequencyMode,
            movementMode: visualizerMovementMode,
            albumColor: albumColor,
            showFrame: showFrame,
            cornerRadius: cornerRadius,
          )
        : ArtworkGestureRegion(
            size: size,
            gestureWidth: gestureWidth,
            active: active,
            playerService: playerService,
            builder: (feedbackController) => AlbumArtBox(
              song: song,
              size: size,
              playerService: playerService,
              onRotationEnabledChanged: onRotationEnabledChanged,
              cdMode: cdMode,
              onCdChanged: onCdChanged,
              active: active,
              showFrame: showFrame,
              cornerRadius: cornerRadius,
              onLongPress: active ? onArtworkLongPress : null,
              onDoubleTapPrevious: active ? onArtworkDoubleTapPrevious : null,
              onDoubleTapNext: active ? onArtworkDoubleTapNext : null,
              motionArtEnabled: motionArtEnabled,
              seekFeedbackController: feedbackController,
            ),
          );
  }

  // ---------------------------------------------------------------------------
  // Gallery artwork card (portrait)
  // ---------------------------------------------------------------------------

  double _galleryTitleFontSize(
    BuildContext context,
    PlayerLayoutProfile profile,
  ) =>
      (PlayerLayoutMetrics.maybeOf(context)?.titleSize ??
          context.scaleSize(context.responsive(24.0, 26.0, 28.0))) *
      profile.titleScale;

  double _galleryArtistFontSize(
    BuildContext context,
    PlayerLayoutProfile profile,
  ) =>
      (PlayerLayoutMetrics.maybeOf(context)?.artistSize ??
          context.scaleSize(context.responsive(17.0, 18.0, 19.0))) *
      profile.artistScale;

  double _galleryAlbumFontSize(
    BuildContext context,
    PlayerLayoutProfile profile,
  ) =>
      (PlayerLayoutMetrics.maybeOf(context)?.albumSize ??
          context.scaleSize(context.responsive(14.0, 15.0, 16.0))) *
      profile.albumScale;

  double _galleryArtworkGap(BuildContext context) =>
      context.responsive(16.0, 20.0, 22.0);

  double _galleryTitleArtistGap(BuildContext context) =>
      PlayerLayoutMetrics.maybeOf(context)?.metadataGap ??
      context.responsive(8.0, 10.0, 12.0);

  double _galleryArtistAlbumGap(BuildContext context) =>
      PlayerLayoutMetrics.maybeOf(context)?.metadataGap ??
      context.responsive(6.0, 8.0, 10.0);

  double _galleryCapsuleFontSize(
    BuildContext context,
    PlayerLayoutProfile profile,
  ) =>
      (PlayerLayoutMetrics.maybeOf(context)?.timeSize ??
          context.scaleSize(context.responsive(12.0, 13.0, 14.0))) *
      profile.albumScale;

  double _galleryCapsuleHorizontalPadding(BuildContext context) =>
      context.responsive(9.0, 10.0, 11.0);

  double _galleryCapsuleVerticalPadding(BuildContext context) =>
      context.responsive(3.0, 4.0, 4.5);

  TextStyle _galleryTitleStyle(
    BuildContext context,
    PlayerLayoutProfile profile,
  ) => TextStyle(
    fontFamily: 'GoogleSansFlex',
    fontSize: _galleryTitleFontSize(context, profile),
    fontWeight: FontWeight.w700,
    color: Colors.white,
    height: 1.08,
    letterSpacing: -0.3,
  );

  TextStyle _galleryArtistStyle(
    BuildContext context,
    PlayerLayoutProfile profile,
  ) => TextStyle(
    fontFamily: 'GoogleSansFlex',
    fontSize: _galleryArtistFontSize(context, profile),
    fontWeight: FontWeight.w500,
    color: Colors.white.withValues(alpha: 0.82),
    height: 1.25,
  );

  TextStyle _galleryAlbumStyle(
    BuildContext context,
    PlayerLayoutProfile profile,
  ) => TextStyle(
    fontFamily: 'GoogleSansFlex',
    fontSize: _galleryAlbumFontSize(context, profile),
    fontWeight: FontWeight.w400,
    color: Colors.white.withValues(alpha: 0.66),
    height: 1.3,
  );

  bool _galleryShowAlbumRow(BuildContext context, PlayerLayoutProfile profile) {
    final diagnostics = ProviderScope.containerOf(
      context,
    ).read(audioOutputDiagnosticsProvider);
    final appPrefs = ProviderScope.containerOf(
      context,
    ).read(appPreferencesProvider);
    final hasAlbum = song.album != null && song.album!.trim().isNotEmpty;
    final showCapsule =
        appPrefs.replaceAlbumWithBitPerfectCapsule &&
        BitPerfectIndicator.isVerified(diagnostics);
    return profile.showAlbum && (hasAlbum || showCapsule);
  }

  double _measureGalleryTextHeight(
    BuildContext context,
    String text,
    TextStyle style,
    int maxLines,
    double width,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: maxLines,
      ellipsis: '…',
    )..layout(maxWidth: math.max(1.0, width));
    final height = painter.height;
    painter.dispose();
    return height;
  }

  double _measureGalleryMetadataHeight(
    BuildContext context,
    PlayerLayoutProfile profile,
    double width, {
    required bool showAlbumRow,
  }) {
    final showTitle = profile.showTitle;
    final showArtist = profile.showArtist;
    final hasAlbum = song.album != null && song.album!.trim().isNotEmpty;
    var height = 0.0;

    if (showTitle) {
      if (profile.titleTopSpacing > 0) height += profile.titleTopSpacing;
      height += _measureGalleryTextHeight(
        context,
        song.title,
        _galleryTitleStyle(context, profile),
        2,
        width,
      );
    }
    if (showArtist) {
      height +=
          (showTitle ? _galleryTitleArtistGap(context) : 0) +
          profile.artistTopSpacing;
      height += _measureGalleryTextHeight(
        context,
        song.artist,
        _galleryArtistStyle(context, profile),
        1,
        width,
      );
    }
    if (showAlbumRow) {
      height +=
          ((showTitle || showArtist) ? _galleryArtistAlbumGap(context) : 0) +
          profile.albumTopSpacing;
      final diagnostics = ProviderScope.containerOf(
        context,
      ).read(audioOutputDiagnosticsProvider);
      final appPrefs = ProviderScope.containerOf(
        context,
      ).read(appPreferencesProvider);
      final albumStyle = _galleryAlbumStyle(context, profile);
      final albumTextHeight = hasAlbum
          ? _measureGalleryTextHeight(
              context,
              song.album!,
              albumStyle,
              1,
              width,
            )
          : 0.0;
      if (appPrefs.replaceAlbumWithBitPerfectCapsule &&
          BitPerfectIndicator.isVerified(diagnostics)) {
        final capsuleSize = _galleryCapsuleFontSize(context, profile);
        final capsuleHeight =
            capsuleSize + 4 + (2 * _galleryCapsuleVerticalPadding(context)) + 2;
        height += math.max(albumTextHeight, capsuleHeight);
      } else {
        height += albumTextHeight;
      }
    }
    return height;
  }

  Widget _buildGalleryIdentity(
    BuildContext context,
    PlayerLayoutProfile profile, {
    required bool showAlbumRow,
  }) {
    final diagnostics = ProviderScope.containerOf(
      context,
    ).read(audioOutputDiagnosticsProvider);
    final appPrefs = ProviderScope.containerOf(
      context,
    ).read(appPreferencesProvider);
    final isBitPerfectVerified = BitPerfectIndicator.isVerified(diagnostics);
    final hasAlbum = song.album != null && song.album!.trim().isNotEmpty;
    final showTitle = profile.showTitle;
    final showArtist = profile.showArtist;
    final titleStyle = _galleryTitleStyle(context, profile);
    final artistStyle = _galleryArtistStyle(context, profile);
    final albumStyle = _galleryAlbumStyle(context, profile);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showTitle && profile.titleTopSpacing > 0)
          SizedBox(height: profile.titleTopSpacing),
        if (showTitle)
          Text(
            song.title,
            textAlign: _textAlign(profile.titleAlignment),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: titleStyle,
          ),
        if (showArtist)
          SizedBox(
            height:
                (showTitle ? _galleryTitleArtistGap(context) : 0) +
                profile.artistTopSpacing,
          ),
        if (showArtist)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onNavigateToArtistDetail(song),
            child: Text(
              song.artist,
              textAlign: _textAlign(profile.artistAlignment),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: artistStyle,
            ),
          ),
        if (showAlbumRow) ...[
          SizedBox(
            height:
                ((showTitle || showArtist)
                    ? _galleryArtistAlbumGap(context)
                    : 0) +
                profile.albumTopSpacing,
          ),
          if (diagnostics != null &&
              appPrefs.replaceAlbumWithBitPerfectCapsule &&
              isBitPerfectVerified)
            Stack(
              alignment: _alignment(profile.albumAlignment),
              children: [
                if (hasAlbum)
                  AnimatedOpacity(
                    opacity: isBitPerfectVerified ? 0.0 : 1.0,
                    duration: const Duration(milliseconds: 400),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onNavigateToAlbumDetail(song),
                      child: Text(
                        song.album!,
                        textAlign: _textAlign(profile.albumAlignment),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: albumStyle,
                      ),
                    ),
                  ),
                BitPerfectCapsule(
                  diagnostics: diagnostics,
                  horizontalPadding: _galleryCapsuleHorizontalPadding(context),
                  verticalPadding: _galleryCapsuleVerticalPadding(context),
                  fontSize: _galleryCapsuleFontSize(context, profile),
                  onTap: () {
                    final deviceStatus = ProviderScope.containerOf(
                      context,
                    ).read(uac2DeviceStatusProvider);
                    BitPerfectIndicator.showInfoSheet(
                      context,
                      song: song,
                      diagnostics: diagnostics,
                      deviceStatus: deviceStatus,
                      playerService: playerService,
                    );
                  },
                ),
              ],
            )
          else if (hasAlbum)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onNavigateToAlbumDetail(song),
              child: Text(
                song.album!,
                textAlign: _textAlign(profile.albumAlignment),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: albumStyle,
              ),
            ),
        ],
        if (showTitle || showArtist)
          SourceServerCapsule(
            song: song,
            topSpacing:
                PlayerLayoutMetrics.maybeOf(context)?.metadataGap ??
                context.responsive(8.0, 9.0, 10.0),
            maxWidth: 260,
          ),
      ],
    );
  }

  Widget _buildAdaptiveArtwork(
    PlayerLayoutProfile profile, {
    bool fitToPane = false,
    bool aboveMetadata = false,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final top = math.min(
          profile.artworkTopSpacing,
          constraints.maxHeight * 0.2,
        );
        final height = constraints.maxHeight - top;
        final available = math.min(constraints.maxWidth, height);
        final preferred = fitToPane
            ? available * 0.92
            : math.min(440.0, constraints.maxWidth * 0.88);
        final extent = math.min(available, preferred * profile.artworkScale);
        if (extent <= 0) return const SizedBox.shrink();
        final slack = height - extent;
        final alignment = slack == 0
            ? 0.0
            : (aboveMetadata ? 0.7 : 0.0) +
                  2 * profile.artworkVerticalOffset / slack;
        return Padding(
          padding: EdgeInsets.only(top: top),
          child: Align(
            alignment: Alignment(0, alignment.clamp(-1.0, 1.0)),
            child: SizedBox(
              width: constraints.maxWidth,
              height: extent,
              child: _buildArtworkBox(
                extent,
                cornerRadius: fitToPane
                    ? null
                    : (extent * 0.045).clamp(10.0, 14.0),
                gestureWidth: constraints.maxWidth,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAdaptiveGallery(
    BuildContext context,
    PlayerLayoutProfile profile,
    PlayerLayoutMetrics metrics,
  ) {
    final showAlbumRow = _galleryShowAlbumRow(context, profile);
    final hasMetadata = profile.showTitle || profile.showArtist || showAlbumRow;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (hasMetadata && constraints.maxHeight < 200) {
          return _buildCompactArtworkCard(profile);
        }
        final travel = metrics.textPlacement(profile);
        final offsetLimit = math.min(48.0, constraints.maxHeight * 0.15);
        final up = math.min(travel.up, offsetLimit);
        final bottom = math.max(
          0.0,
          metrics.metadataGap + up - travel.bottomInsetReduction,
        );
        return PlayerLayoutBands(
          body: hasMetadata
              ? LayoutBuilder(
                  builder: (context, bodyConstraints) {
                    // Positive text travel adds height below the stage. Keep
                    // the artwork at its original size and position so only
                    // the metadata moves.
                    final artHeight = math.min(
                      bodyConstraints.maxHeight,
                      math.max(64.0, bodyConstraints.maxHeight - travel.down),
                    );
                    return Align(
                      alignment: Alignment.topCenter,
                      child: SizedBox(
                        width: bodyConstraints.maxWidth,
                        height: artHeight,
                        child: _buildAdaptiveArtwork(
                          profile,
                          aboveMetadata: hasMetadata,
                        ),
                      ),
                    );
                  },
                )
              : _buildAdaptiveArtwork(profile, aboveMetadata: hasMetadata),
          minimumBodyHeight: 64,
          footer: hasMetadata
              ? Padding(
                  padding: EdgeInsets.only(
                    top: metrics.artworkGap,
                    bottom: bottom,
                  ),
                  child: Center(
                    child: SizedBox(
                      width: math.min(440.0, constraints.maxWidth * 0.88),
                      child: _buildGalleryIdentity(
                        context,
                        profile,
                        showAlbumRow: showAlbumRow,
                      ),
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        );
      },
    );
  }

  Widget _buildGalleryArtworkCard(
    BuildContext context,
    PlayerLayoutProfile profile,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final showAlbumRow = _galleryShowAlbumRow(context, profile);
        final hasMeta = profile.showTitle || profile.showArtist || showAlbumRow;

        final topReserve = math.min(
          math.max(0.0, profile.artworkTopSpacing),
          constraints.maxHeight * 0.15,
        );
        final bottomReserve = math.min(
          math.max(0.0, profile.actionsTopSpacing),
          constraints.maxHeight * 0.15,
        );
        final usableHeight = constraints.maxHeight - topReserve - bottomReserve;
        if (constraints.maxHeight < 220 || usableHeight <= 0) {
          return _buildCompactArtworkCard(profile);
        }

        final gap = hasMeta ? _galleryArtworkGap(context) : 0.0;
        final maxGalleryWidth = math.min(
          constraints.maxWidth,
          context.responsive(360.0, 400.0, 440.0),
        );
        final maxOutward = usableHeight * 0.18;
        final artOffset = profile.artworkVerticalOffset
            .clamp(-maxOutward, math.max(0.0, gap * 0.5))
            .toDouble();
        final textOffset = profile.textVerticalOffset
            .clamp(-math.max(0.0, gap * 0.5), maxOutward)
            .toDouble();
        final topRoom = math.max(0.0, -artOffset);
        final bottomRoom = math.max(0.0, textOffset);

        var artSize =
            math.min(maxGalleryWidth, usableHeight) * profile.artworkScale;
        for (var i = 0; i < 3; i++) {
          final metaHeight = hasMeta
              ? _measureGalleryMetadataHeight(
                  context,
                  profile,
                  math.max(1.0, artSize),
                  showAlbumRow: showAlbumRow,
                )
              : 0.0;
          final fit = math.max(
            0.0,
            usableHeight - topRoom - bottomRoom - gap - metaHeight,
          );
          final maxWidth = math.min(constraints.maxWidth, fit);
          artSize = (math.min(maxGalleryWidth, fit) * profile.artworkScale)
              .clamp(0.0, maxWidth)
              .toDouble();
        }

        if (artSize < 96.0) {
          return _buildCompactArtworkCard(profile);
        }

        final cornerRadius = (artSize * 0.045).clamp(10.0, 14.0).toDouble();
        final contentWidth = math.max(artSize, constraints.maxWidth);
        final content = SizedBox(
          width: contentWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Transform.translate(
                offset: Offset(0, artOffset),
                child: SizedBox(
                  width: contentWidth,
                  height: artSize,
                  child: _buildArtworkBox(
                    artSize,
                    cornerRadius: cornerRadius,
                    gestureWidth: contentWidth,
                  ),
                ),
              ),
              if (hasMeta) ...[
                SizedBox(height: gap),
                Transform.translate(
                  offset: Offset(0, textOffset),
                  child: SizedBox(
                    width: artSize,
                    child: _buildGalleryIdentity(
                      context,
                      profile,
                      showAlbumRow: showAlbumRow,
                    ),
                  ),
                ),
              ],
            ],
          ),
        );

        final alignment = hasMeta ? Alignment.bottomCenter : Alignment.center;
        return Padding(
          padding: EdgeInsets.only(top: topReserve, bottom: bottomReserve),
          child: Align(
            alignment: alignment,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: alignment,
              child: Padding(
                padding: EdgeInsets.only(top: topRoom, bottom: bottomRoom),
                child: content,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCompactArtworkCard(PlayerLayoutProfile profile) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final metrics = PlayerLayoutMetrics.maybeOf(context);
        final actionsGap = metrics == null
            ? math.min(profile.actionsTopSpacing, constraints.maxHeight * 0.2)
            : 0.0;
        final height = constraints.maxHeight - actionsGap;
        if (height <= 0) return const SizedBox.shrink();
        final topGap = math.min(profile.artworkTopSpacing, height * 0.4);
        final size = math.min(
          (metrics == null
                  ? (MediaQuery.sizeOf(context).height * 0.24).clamp(
                      88.0,
                      132.0,
                    )
                  : (constraints.maxWidth * 0.33).clamp(64.0, 132.0)) *
              profile.artworkScale,
          math.min(constraints.maxWidth * 0.4, height - topGap),
        );
        final slack = (height - size - topGap) / 2;
        final artOffset = profile.artworkVerticalOffset.clamp(-slack, slack);
        final travel = metrics == null
            ? PlayerTextPlacement.none
            : metrics.textPlacement(profile);
        final textOffset =
            travel.down - math.min(travel.up, height * 0.15).toDouble();
        return Padding(
          padding: EdgeInsets.only(bottom: actionsGap),
          child: Row(
            children: [
              Padding(
                padding: EdgeInsets.only(top: topGap),
                child: Transform.translate(
                  offset: Offset(0, artOffset),
                  child: SizedBox.square(
                    dimension: size,
                    child: _buildArtworkBox(size),
                  ),
                ),
              ),
              SizedBox(
                width:
                    metrics?.artworkGap ?? context.responsive(12.0, 16.0, 20.0),
              ),
              Expanded(
                child: ClipRect(
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: math.max(0.0, textOffset),
                      bottom: math.max(0.0, -textOffset),
                    ),
                    child: SingleChildScrollView(
                      primary: false,
                      child: metrics == null
                          ? _buildSongIdentity(
                              context,
                              compact: true,
                              veryCompact: true,
                            )
                          : _buildGalleryIdentity(
                              context,
                              profile,
                              showAlbumRow: _galleryShowAlbumRow(
                                context,
                                profile,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildArtworkCardLayout(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final profile = layoutProfile;
        final metrics = PlayerLayoutMetrics.maybeOf(context);
        final isShortHeight = constraints.maxHeight < 620;
        final isVeryShortHeight = constraints.maxHeight < 400;
        final horizontalPadding =
            metrics?.horizontalPadding ??
            (constraints.maxWidth < 360
                ? 16.0
                : context.responsive<double>(20.0, 28.0, 36.0));
        final topPadding = metrics == null
            ? (isVeryShortHeight ? 6.0 : context.responsive(10.0, 12.0, 16.0))
            : 0.0;
        final maxArtworkSize = context.responsive(360.0, 400.0, 440.0);
        final baseArtworkSize = math
            .min(
              (constraints.maxWidth - (horizontalPadding * 2)) * 0.88,
              isVeryShortHeight
                  ? constraints.maxHeight * 0.38
                  : isShortHeight
                  ? constraints.maxHeight * 0.44
                  : constraints.maxHeight * 0.52,
            )
            .clamp(isVeryShortHeight ? 160.0 : 180.0, maxArtworkSize)
            .toDouble();
        final artworkSize = math.min(
          constraints.maxWidth,
          math.max(
            isVeryShortHeight ? 140.0 : 160.0,
            baseArtworkSize * artworkCardArtworkScale,
          ),
        );
        final artworkSpacing = isVeryShortHeight
            ? 12.0
            : isShortHeight
            ? 16.0
            : context.responsive(22.0, 26.0, 30.0);
        final identitySpacing =
            (isVeryShortHeight
                ? 8.0
                : isShortHeight
                ? 12.0
                : context.responsive(18.0, 20.0, 22.0)) +
            (layoutProfile?.actionsTopSpacing ?? 0);
        final lyricsSpacing =
            metrics?.metadataGap ??
            (isVeryShortHeight
                ? 12.0
                : context.responsive<double>(16.0, 18.0, 20.0));
        final playbackSpacing = isVeryShortHeight
            ? 10.0
            : context.responsive(14.0, 16.0, 18.0);
        return Padding(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            topPadding,
            horizontalPadding,
            0,
          ),
          child: Column(
            children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: AppConstants.animationNormal,
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInOutCubic,
                  layoutBuilder: (currentChild, previousChildren) {
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        ...previousChildren,
                        ...?currentChild == null ? null : [currentChild],
                      ],
                    );
                  },
                  transitionBuilder: (child, animation) {
                    final isLyrics =
                        child.key == const ValueKey('artwork-lyrics');
                    final slide =
                        Tween<Offset>(
                          begin: isLyrics
                              ? const Offset(0, -0.06)
                              : const Offset(0, 0.06),
                          end: Offset.zero,
                        ).animate(
                          CurvedAnimation(
                            parent: animation,
                            curve: Curves.easeOutCubic,
                          ),
                        );
                    return FadeTransition(
                      opacity: CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutCubic,
                      ),
                      child: SlideTransition(position: slide, child: child),
                    );
                  },
                  child: lyricsMode
                      ? Padding(
                          key: const ValueKey('artwork-lyrics'),
                          padding: EdgeInsets.only(bottom: lyricsSpacing),
                          child: InlineLyricsPanel(
                            song: song,
                            playerService: playerService,
                            lyricsService: lyricsService,
                            albumColor: albumColor,
                            positionNotifier: positionNotifier,
                            active: active,
                          ),
                        )
                      : KeyedSubtree(
                          key: const ValueKey('artwork-default'),
                          child: profile != null
                              ? metrics != null
                                    ? _buildAdaptiveGallery(
                                        context,
                                        profile,
                                        metrics,
                                      )
                                    : _buildGalleryArtworkCard(context, profile)
                              : isVeryShortHeight
                              ? Center(
                                  child: CompactPlayerInfoLayout(
                                    song: song,
                                    onNavigateToArtistDetail:
                                        onNavigateToArtistDetail,
                                  ),
                                )
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Flexible(
                                      flex: 7,
                                      child: Center(
                                        child: Transform.translate(
                                          offset: Offset(
                                            0,
                                            artworkCardArtworkOffset,
                                          ),
                                          child: LayoutBuilder(
                                            builder: (context, constraints) {
                                              final width =
                                                  constraints.maxWidth;
                                              return OverflowBox(
                                                minWidth: width,
                                                maxWidth: width,
                                                maxHeight: artworkSize,
                                                child: _buildArtworkBox(
                                                  artworkSize,
                                                  gestureWidth: width,
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: artworkSpacing),
                                    Transform.translate(
                                      offset: Offset(
                                        0,
                                        artworkCardVerticalOffset,
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 0.0,
                                        ),
                                        child: _buildSongIdentity(context),
                                      ),
                                    ),
                                    SizedBox(height: identitySpacing),
                                  ],
                                ),
                        ),
                ),
              ),
              if (metrics == null &&
                  (layoutProfile?.showFileInfo ?? artworkCardShowFileInfo))
                Visibility(
                  visible: fileInfoRowVisible,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: buildFileInfoRow(song, lyricsMode, playerScreenMode),
                ),
              if (showWaveform) ...[
                if (metrics == null &&
                    (layoutProfile?.showFileInfo ?? artworkCardShowFileInfo))
                  SizedBox(height: playbackSpacing),
                _buildWaveformOnly(context),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildSongIdentity(
    BuildContext context, {
    bool compact = false,
    bool veryCompact = false,
    bool landscape = false,
  }) {
    final landscapeDensity = landscape
        ? LandscapeDetailsScope.of(context)
        : null;
    final profile = layoutProfile;
    final landscapeCompact =
        landscape && landscapeDensity != LandscapeDetailsDensity.roomy;
    final separateRows =
        profile != null &&
        (profile.artistAlignment != PlayerTextAlignment.left ||
            profile.albumAlignment != PlayerTextAlignment.left ||
            profile.albumTopSpacing != 0);
    if (landscapeDensity == LandscapeDetailsDensity.tight && !separateRows) {
      return _buildTightLandscapeIdentity(context);
    }

    Widget alignAlbum(Widget child) => profile == null
        ? child
        : Align(alignment: _alignment(profile.albumAlignment), child: child);
    final showTitle = profile?.showTitle ?? artworkCardShowTitle;
    final showArtist = profile?.showArtist ?? artworkCardShowArtist;
    final showAlbum = profile?.showAlbum ?? artworkCardShowAlbum;
    final titleScaleFactor = profile?.titleScale ?? artworkCardTextScale;
    final artistScaleFactor = profile?.artistScale ?? artworkCardTextScale;
    final albumScaleFactor = profile?.albumScale ?? artworkCardTextScale;

    final titleSize =
        (landscape
            ? (landscapeCompact ? 20.0 : 28.0)
            : veryCompact
            ? context.responsive(20.0, 22.0, 25.0)
            : compact
            ? context.responsive(22.0, 25.0, 28.0)
            : context.responsive(25.0, 27.0, 30.0)) *
        titleScaleFactor;
    final artistSize =
        (landscape
            ? (landscapeCompact ? 13.0 : 16.0)
            : veryCompact
            ? context.responsive(13.0, 14.0, 15.0)
            : compact
            ? context.responsive(14.0, 15.0, 16.0)
            : context.responsive(15.0, 16.0, 17.0)) *
        artistScaleFactor;
    final titleToArtistSpacing = landscape
        ? (landscapeCompact ? 4.0 : 10.0)
        : veryCompact
        ? 6.0
        : context.responsive(8.0, 10.0, 12.0);
    final artistToAlbumSpacing = landscape
        ? (landscapeCompact ? 6.0 : 12.0)
        : veryCompact
        ? 8.0
        : compact
        ? 10.0
        : context.responsive(12.0, 14.0, 16.0);
    final albumHorizontalPadding = landscape
        ? (landscapeCompact ? 10.0 : 16.0)
        : veryCompact
        ? 10.0
        : context.responsive(12.0, 14.0, 16.0);
    final albumVerticalPadding = landscape
        ? (landscapeCompact ? 3.0 : 6.0)
        : veryCompact
        ? 5.0
        : context.responsive(6.0, 7.0, 8.0);
    final albumFontSize =
        (landscape
            ? (landscapeCompact ? 11.0 : 13.0)
            : veryCompact
            ? context.responsive(10.0, 11.0, 12.0)
            : context.responsive(11.0, 12.0, 13.0)) *
        albumScaleFactor;

    final diagnostics = ProviderScope.containerOf(
      context,
    ).read(audioOutputDiagnosticsProvider);
    final appPrefs = ProviderScope.containerOf(
      context,
    ).read(appPreferencesProvider);
    final isBitPerfectVerified = BitPerfectIndicator.isVerified(diagnostics);
    final showBitPerfectCapsule =
        appPrefs.replaceAlbumWithBitPerfectCapsule &&
        diagnostics != null &&
        isBitPerfectVerified;
    final hasAlbum = song.album != null && song.album!.trim().isNotEmpty;
    // Landscape text is driven by the pane's height, not the window width.
    // Flutter still applies the platform text scaler once on top of this.
    final effectiveTitleSize = landscape
        ? titleSize
        : profile != null
        ? context.scaleSize(titleSize)
        : context.responsiveText(titleSize);
    final effectiveArtistSize = landscape
        ? artistSize
        : profile != null
        ? context.scaleSize(artistSize)
        : context.responsiveText(artistSize);
    final effectiveAlbumSize = landscape
        ? albumFontSize
        : profile != null
        ? context.scaleSize(albumFontSize)
        : context.responsiveText(albumFontSize);

    return Column(
      crossAxisAlignment: profile != null
          ? CrossAxisAlignment.stretch
          : landscape
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        if (showTitle && (profile?.titleTopSpacing ?? 0) > 0)
          SizedBox(height: profile!.titleTopSpacing),
        if (showTitle)
          Text(
            song.title,
            textAlign: profile != null
                ? _textAlign(profile.titleAlignment)
                : landscape
                ? TextAlign.start
                : TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'GoogleSansFlex',
              fontSize: effectiveTitleSize,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              height: 1.08,
            ),
          ),
        if (showArtist)
          SizedBox(
            height:
                (showTitle ? titleToArtistSpacing : 0) +
                (profile?.artistTopSpacing ?? 0),
          ),
        if (showArtist)
          GestureDetector(
            onTap: () => onNavigateToArtistDetail(song),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: landscape
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    song.artist,
                    textAlign: profile != null
                        ? _textAlign(profile.artistAlignment)
                        : landscape
                        ? TextAlign.start
                        : TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'GoogleSansFlex',
                      fontSize: effectiveArtistSize,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.78),
                    ),
                  ),
                ),
                const SizedBox(width: 5),
                OfflineDownloadBadge(
                  song: song,
                  iconSize: 12,
                  onDarkBackground: true,
                ),
              ],
            ),
          ),
        if (showAlbum &&
            (profile != null || showTitle || showArtist) &&
            (hasAlbum || showBitPerfectCapsule)) ...[
          SizedBox(
            height:
                ((showTitle || showArtist) ? artistToAlbumSpacing : 0) +
                (profile?.albumTopSpacing ?? 0),
          ),
          if (diagnostics != null &&
              appPrefs.replaceAlbumWithBitPerfectCapsule &&
              isBitPerfectVerified)
            alignAlbum(
              Stack(
                alignment: profile != null
                    ? _alignment(profile.albumAlignment)
                    : landscape
                    ? Alignment.centerLeft
                    : Alignment.center,
                children: [
                  if (hasAlbum)
                    AnimatedOpacity(
                      opacity: isBitPerfectVerified ? 0.0 : 1.0,
                      duration: const Duration(milliseconds: 400),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: albumHorizontalPadding,
                          vertical: albumVerticalPadding,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: context.flickOutlineColor(
                              Colors.white.withValues(alpha: 0.1),
                            ),
                          ),
                        ),
                        child: GestureDetector(
                          onTap: () => onNavigateToAlbumDetail(song),
                          child: Text(
                            song.album!,
                            textAlign: profile != null
                                ? _textAlign(profile.albumAlignment)
                                : landscape
                                ? TextAlign.start
                                : TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'GoogleSansFlex',
                              fontSize: effectiveAlbumSize,
                              color: Colors.white.withValues(alpha: 0.68),
                            ),
                          ),
                        ),
                      ),
                    ),
                  BitPerfectCapsule(
                    diagnostics: diagnostics,
                    horizontalPadding: albumHorizontalPadding,
                    verticalPadding: albumVerticalPadding,
                    fontSize: effectiveAlbumSize,
                    onTap: () {
                      final deviceStatus = ProviderScope.containerOf(
                        context,
                      ).read(uac2DeviceStatusProvider);
                      BitPerfectIndicator.showInfoSheet(
                        context,
                        song: song,
                        diagnostics: diagnostics,
                        deviceStatus: deviceStatus,
                        playerService: playerService,
                      );
                    },
                  ),
                ],
              ),
            )
          else if (hasAlbum)
            alignAlbum(
              GestureDetector(
                onTap: () => onNavigateToAlbumDetail(song),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: albumHorizontalPadding,
                    vertical: albumVerticalPadding,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: context.flickOutlineColor(
                        Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                  ),
                  child: Text(
                    song.album!,
                    textAlign: profile != null
                        ? _textAlign(profile.albumAlignment)
                        : landscape
                        ? TextAlign.start
                        : TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'GoogleSansFlex',
                      fontSize: effectiveAlbumSize,
                      color: Colors.white.withValues(alpha: 0.68),
                    ),
                  ),
                ),
              ),
            ),
          if (showTitle || showArtist)
            SourceServerCapsule(
              song: song,
              topSpacing: veryCompact
                  ? 6.0
                  : context.responsive(8.0, 9.0, 10.0),
              maxWidth: landscape ? 220 : 260,
            ),
        ],
      ],
    );
  }

  /// One-line title with the artist and album sharing a single secondary row.
  /// Used when the landscape artwork card has too little height for separate
  /// subtitle rows.
  Widget _buildTightLandscapeIdentity(BuildContext context) {
    final diagnostics = ProviderScope.containerOf(
      context,
    ).read(audioOutputDiagnosticsProvider);
    final appPrefs = ProviderScope.containerOf(
      context,
    ).read(appPreferencesProvider);
    final isBitPerfectVerified = BitPerfectIndicator.isVerified(diagnostics);
    final showBitPerfectCapsule =
        appPrefs.replaceAlbumWithBitPerfectCapsule &&
        diagnostics != null &&
        isBitPerfectVerified;
    final hasAlbum = song.album != null && song.album!.trim().isNotEmpty;
    final profile = layoutProfile;
    final showTitle = profile?.showTitle ?? artworkCardShowTitle;
    final showArtist = profile?.showArtist ?? artworkCardShowArtist;
    final showAlbum = profile?.showAlbum ?? artworkCardShowAlbum;
    final titleScaleFactor = profile?.titleScale ?? artworkCardTextScale;
    final artistScaleFactor = profile?.artistScale ?? artworkCardTextScale;
    final albumScaleFactor = profile?.albumScale ?? artworkCardTextScale;
    final showAlbumSlot =
        showAlbum &&
        (profile != null || showTitle || showArtist) &&
        (hasAlbum || showBitPerfectCapsule);
    final showSecondaryRow = showArtist || showAlbumSlot;
    final albumFontSize = 10.5 * albumScaleFactor;

    return Column(
      crossAxisAlignment: profile != null
          ? CrossAxisAlignment.stretch
          : CrossAxisAlignment.start,
      children: [
        if (showTitle && (profile?.titleTopSpacing ?? 0) > 0)
          SizedBox(height: profile!.titleTopSpacing),
        if (showTitle)
          Text(
            song.title,
            textAlign: profile != null
                ? _textAlign(profile.titleAlignment)
                : TextAlign.start,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'GoogleSansFlex',
              fontSize: 20.0 * titleScaleFactor,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              height: 1.05,
            ),
          ),
        if (showSecondaryRow) ...[
          SizedBox(
            height: (showTitle ? 3 : 0) + (profile?.artistTopSpacing ?? 0),
          ),
          Row(
            children: [
              if (showArtist)
                Flexible(
                  child: GestureDetector(
                    onTap: () => onNavigateToArtistDetail(song),
                    child: Text(
                      song.artist,
                      textAlign: profile != null
                          ? _textAlign(profile.artistAlignment)
                          : TextAlign.start,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'GoogleSansFlex',
                        fontSize: 13.0 * artistScaleFactor,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.78),
                      ),
                    ),
                  ),
                ),
              if (showArtist) ...[
                const SizedBox(width: 5),
                OfflineDownloadBadge(
                  song: song,
                  iconSize: 12,
                  onDarkBackground: true,
                ),
              ],
              if (showArtist && showAlbumSlot) const SizedBox(width: 8),
              if (showAlbumSlot)
                Flexible(
                  child: showBitPerfectCapsule
                      ? BitPerfectCapsule(
                          diagnostics: diagnostics,
                          horizontalPadding: 9,
                          verticalPadding: 2,
                          fontSize: albumFontSize,
                          onTap: () {
                            final deviceStatus = ProviderScope.containerOf(
                              context,
                            ).read(uac2DeviceStatusProvider);
                            BitPerfectIndicator.showInfoSheet(
                              context,
                              song: song,
                              diagnostics: diagnostics,
                              deviceStatus: deviceStatus,
                              playerService: playerService,
                            );
                          },
                        )
                      : GestureDetector(
                          onTap: () => onNavigateToAlbumDetail(song),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: context.flickOutlineColor(
                                  Colors.white.withValues(alpha: 0.1),
                                ),
                              ),
                            ),
                            child: Text(
                              song.album ?? '',
                              textAlign: profile != null
                                  ? _textAlign(profile.albumAlignment)
                                  : TextAlign.start,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'GoogleSansFlex',
                                fontSize: albumFontSize,
                                color: Colors.white.withValues(alpha: 0.68),
                              ),
                            ),
                          ),
                        ),
                ),
            ],
          ),
        ],
        if (showTitle || showArtist)
          SourceServerCapsule(song: song, topSpacing: 4, maxWidth: 220),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Waveform only (no controls)
  // ---------------------------------------------------------------------------

  Widget _buildWaveformOnly(BuildContext context) {
    final immersivePlaybackPadding =
        playerScreenMode == PlayerScreenMode.immersive
        ? context.responsive(18.0, 24.0, 30.0)
        : 0.0;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: immersivePlaybackPadding),
      child: Align(
        alignment: Alignment.center,
        child: FractionallySizedBox(
          widthFactor: (layoutProfile?.progressWidthScale ?? 1.0).clamp(
            0.35,
            1.0,
          ),
          child: WaveformLayer(
            playerService: playerService,
            positionNotifier: positionNotifier,
            currentSong: song,
          ),
        ),
      ),
    );
  }
}

class _MetadataBoundsReporter extends SingleChildRenderObjectWidget {
  const _MetadataBoundsReporter({required this.onBoundsChanged, super.child});

  final ValueChanged<Rect> onBoundsChanged;

  @override
  _RenderMetadataBoundsReporter createRenderObject(BuildContext context) {
    return _RenderMetadataBoundsReporter(onBoundsChanged);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderMetadataBoundsReporter renderObject,
  ) {
    renderObject.updateCallback(onBoundsChanged);
  }
}

class _RenderMetadataBoundsReporter extends RenderProxyBox {
  _RenderMetadataBoundsReporter(this.onBoundsChanged);

  ValueChanged<Rect> onBoundsChanged;
  bool _reportScheduled = false;
  Rect? _lastBounds;

  void updateCallback(ValueChanged<Rect> callback) {
    onBoundsChanged = callback;
    if (attached && hasSize) {
      _scheduleReport();
    }
  }

  @override
  void performLayout() {
    super.performLayout();
    if (hasSize) {
      _scheduleReport();
    }
  }

  void _scheduleReport() {
    if (_reportScheduled) return;
    _reportScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _reportScheduled = false;
      if (!attached || !hasSize) return;
      final bounds = localToGlobal(Offset.zero) & size;
      if (_lastBounds == bounds) return;
      _lastBounds = bounds;
      onBoundsChanged(bounds);
    });
  }
}
