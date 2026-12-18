import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:flick/core/utils/adaptive_layout.dart';
import 'package:flick/core/utils/duration_format.dart';
import 'package:flick/features/player/widgets/adaptive_player_layout.dart';
import 'package:flick/features/player/widgets/ambient_background.dart';
import 'package:flick/features/player/widgets/fluid_background.dart';
import 'package:flick/features/player/widgets/landscape_immersive_background.dart';
import 'package:flick/features/player/widgets/landscape_player_layout.dart';
import 'package:flick/features/player/widgets/lyrics_mode_waveform_strip.dart';
import 'package:flick/features/player/widgets/player_action_button_row.dart';
import 'package:flick/features/player/widgets/player_controls.dart';
import 'package:flick/features/player/widgets/song_stage.dart';
import 'package:flick/l10n/english_l10n.dart';
import 'package:flick/models/album_color_mode.dart';
import 'package:flick/models/player_action_button.dart';
import 'package:flick/models/player_layout_profile.dart';
import 'package:flick/models/player_screen_mode.dart';
import 'package:flick/models/song.dart';
import 'package:flick/services/favorites_service.dart';
import 'package:flick/services/lyrics_service.dart';
import 'package:flick/services/player_service.dart';

/// Live, scaled-down rendition of the actual full player.
///
/// Composes the same stage and playback widgets as the full player inside a
/// window-sized canvas, then scales the result to fit the preview tile.
class PlayerLayoutProfilePreview extends StatelessWidget {
  const PlayerLayoutProfilePreview({
    super.key,
    required this.mode,
    required this.orientation,
    required this.profile,
    this.song,
    this.useFluid = false,
    this.blurArtwork = false,
    this.lyricsMode = false,
    this.height = 320,
  });

  final PlayerScreenMode mode;
  final PlayerLayoutOrientation orientation;
  final PlayerLayoutProfile profile;
  final Song? song;
  final bool useFluid;
  final bool blurArtwork;
  final bool lyricsMode;
  final double height;

  MediaQueryData _playerViewport(BuildContext context) {
    final media = MediaQuery.of(context);
    // A sheet or settings toolbar may already have consumed system insets.
    final viewPadding = MediaQueryData.fromView(View.of(context)).viewPadding;
    final padding = EdgeInsets.fromLTRB(
      math.max(viewPadding.left, media.padding.left),
      math.max(viewPadding.top, media.padding.top),
      math.max(viewPadding.right, media.padding.right),
      math.max(viewPadding.bottom, media.padding.bottom),
    );
    final rotate = orientation != PlayerLayoutOrientation.forSize(media.size);
    final playerPadding = rotate
        ? EdgeInsets.fromLTRB(
            padding.bottom,
            padding.left,
            padding.top,
            padding.right,
          )
        : padding;
    return media.copyWith(
      size: rotate ? media.size.flipped : media.size,
      padding: playerPadding,
      viewPadding: playerPadding,
      viewInsets: EdgeInsets.zero,
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewport = profile.usesAdaptiveSizing
        ? _playerViewport(context)
        : null;
    final canvas =
        viewport?.size ??
        (orientation == PlayerLayoutOrientation.landscape
            ? const Size(844, 390)
            : const Size(390, 740));
    if (canvas.isEmpty) return const SizedBox.shrink();
    final player = _PreviewLivePlayer(
      mode: mode,
      orientation: orientation,
      profile: profile,
      song: song,
      useFluid: useFluid,
      blurArtwork: blurArtwork,
      lyricsMode:
          lyricsMode && orientation == PlayerLayoutOrientation.landscape,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : canvas.width;
        final availableHeight = math.min(height, constraints.maxHeight);
        final scale = math.min(
          availableWidth / canvas.width,
          availableHeight / canvas.height,
        );
        return SizedBox(
          width: canvas.width * scale,
          height: canvas.height * scale,
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox.fromSize(
              size: canvas,
              child: viewport == null
                  ? player
                  : MediaQuery(data: viewport, child: player),
            ),
          ),
        );
      },
    );
  }
}

class _PreviewLivePlayer extends StatefulWidget {
  const _PreviewLivePlayer({
    required this.mode,
    required this.orientation,
    required this.profile,
    required this.song,
    required this.useFluid,
    required this.blurArtwork,
    required this.lyricsMode,
  });

  final PlayerScreenMode mode;
  final PlayerLayoutOrientation orientation;
  final PlayerLayoutProfile profile;
  final Song? song;
  final bool useFluid;
  final bool blurArtwork;
  final bool lyricsMode;

  @override
  State<_PreviewLivePlayer> createState() => _PreviewLivePlayerState();
}

class _PreviewLivePlayerState extends State<_PreviewLivePlayer> {
  PlayerService? _playerService;
  FavoritesService? _favoritesService;
  LyricsService? _lyricsService;
  bool _servicesReady = false;

  bool get _artworkCard => widget.mode == PlayerScreenMode.artworkCard;
  PlayerPaneSide get _stageSide => widget.profile.artworkSide;
  bool get _lyricsOnStage =>
      widget.lyricsMode &&
      widget.profile.lyricsPlacement == PlayerLyricsPlacement.albumArt;
  bool get _lyricsInControls =>
      widget.lyricsMode &&
      widget.profile.lyricsPlacement == PlayerLyricsPlacement.songInfo;

  @override
  void initState() {
    super.initState();
    // The live preview uses the real player widgets, which need the app
    // database. Preview builders are also used in isolated widget tests where
    // no database exists, so degrade to a static sketch instead of throwing.
    try {
      _playerService = PlayerService();
      _favoritesService = FavoritesService();
      _lyricsService = LyricsService();
      _servicesReady = true;
    } catch (_) {
      _servicesReady = false;
    }
  }

  final ValueNotifier<Duration> _position = ValueNotifier(Duration.zero);

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  Song get _song {
    final song = widget.song;
    if (song != null) return song;
    return Song(
      id: 'layout_preview',
      title: l10n.layoutPreviewSongTitle,
      artist: 'M83',
      album: "Hurry Up, We're Dreaming",
      duration: Duration(minutes: 2, seconds: 34),
      fileType: 'DSF',
      resolution: 'DSD128',
    );
  }

  Widget _background(Song song, {required bool sideLayout}) {
    if (!_artworkCard && sideLayout) {
      return LandscapeImmersiveBackground(
        song: song,
        stageSide: _stageSide,
        contentPadding: LandscapePlayerLayout.contentPadding,
        lyricsMode: _lyricsOnStage,
        blurArtwork: widget.blurArtwork,
        ambient: widget.useFluid ? const FluidPreviewBackground() : null,
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        if (widget.useFluid)
          const FluidPreviewBackground()
        else
          AmbientBackground(song: song, imageOpacity: 0.9, scrimOpacity: 0.2),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.black54, Colors.transparent, Colors.black87],
              stops: [0.0, 0.45, 1.0],
            ),
          ),
        ),
      ],
    );
  }

  Widget _stage(Song song, SongStagePane pane, {bool? lyricsMode}) {
    return SongStage(
      song: song,
      pane: pane,
      lyricsMode: lyricsMode ?? widget.lyricsMode,
      visualizationMode: false,
      immersiveFullView: false,
      playerScreenMode: widget.mode,
      albumColorMode: AlbumColorMode.off,
      albumColor: null,
      playerService: _playerService!,
      lyricsService: _lyricsService!,
      positionNotifier: _position,
      formatDuration: formatDuration,
      onNavigateToArtistDetail: (_) {},
      onNavigateToAlbumDetail: (_) {},
      buildFileInfoRow: (s, _, _) => const SizedBox.shrink(),
      fileInfoRowVisible: false,
      showWaveform: false,
      layoutProfile: widget.profile,
      onToggleLyrics: () {},
      motionArtEnabled: false,
      active: true,
    );
  }

  Widget _actionRow(Song song, {required bool compact}) {
    return PlayerActionButtonRow(
      song: song,
      lyricsMode: widget.lyricsMode,
      isVisualizationMode: false,
      playerScreenMode: widget.mode,
      albumColor: null,
      albumColorMode: AlbumColorMode.off,
      leftTopAction: PlayerActionButton.none,
      leftAction: PlayerActionButton.none,
      rightTopAction: PlayerActionButton.none,
      rightAction: PlayerActionButton.none,
      playerService: _playerService!,
      favoritesService: _favoritesService!,
      onToggleLyrics: () {},
      onToggleVisualization: (_) {},
      onOpenQueue: (_) {},
      onShowUsbVolumePopup: (_) {},
      compact: compact,
      layoutProfile: widget.profile,
    );
  }

  Widget _waveform(
    Song song, {
    required double horizontalPadding,
    bool showArrow = false,
    bool compactArrow = false,
  }) {
    return LyricsModeWaveformStrip(
      playerService: _playerService!,
      positionNotifier: _position,
      currentSong: song,
      formatDuration: formatDuration,
      horizontalPadding: horizontalPadding,
      onSwipeUp: () {},
      showTimeLabels: false,
      showArrow: showArrow,
      compactArrow: compactArrow,
      progressWidthScale: widget.profile.progressWidthScale,
      timeTextScale: widget.profile.timeTextScale,
      timeMode: widget.profile.timeMode,
      durationFormatMode: widget.profile.durationFormat,
    );
  }

  Widget _timeLabels(Song song, {double horizontalPadding = 0}) {
    return PlaybackTimeLabels(
      position: Duration.zero,
      duration: song.duration,
      formatDuration: formatDuration,
      horizontalPadding: horizontalPadding,
      textScale: widget.profile.timeTextScale,
      timeMode: widget.profile.timeMode,
      durationFormatMode: widget.profile.durationFormat,
      widthFactor: widget.profile.progressWidthScale,
    );
  }

  Widget _controls(Song song, {required bool compact, required bool spread}) {
    return PlayerControls(
      playerService: _playerService!,
      formatDuration: formatDuration,
      currentSong: song,
      positionNotifier: _position,
      onPrevious: () async {},
      onNext: () async {},
      timelineHorizontalPadding: 0,
      albumColorMode: AlbumColorMode.off,
      albumColor: null,
      // The preview owns the timeline so spacing and sample times stay stable.
      showTimeLabels: false,
      compact: compact,
      spreadButtons: spread,
      layoutProfile: widget.profile,
    );
  }

  Widget _previewChrome({required bool compact}) {
    return Padding(
      padding: PlayerLayoutMetrics.chromePadding(compact: compact),
      child: Row(
        children: [
          const SizedBox.square(
            dimension: 48,
            child: Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white),
          ),
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xB8121212),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white12),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text(
                  l10n.nowPlaying,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    fontSize: compact ? 12 : 13,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox.square(
            dimension: 48,
            child: Icon(Icons.more_vert, size: 20, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _adaptivePlayback(
    Song song, {
    required bool compact,
    bool sidePane = false,
  }) {
    if (!_servicesReady) return _fallbackFooter(song);
    return AdaptivePlayerPlayback(
      profile: widget.profile,
      waveform: sidePane && _lyricsInControls
          ? null
          : _waveform(
              song,
              horizontalPadding: 0,
              showArrow: widget.lyricsMode && !_artworkCard,
              compactArrow: compact || sidePane,
            ),
      timeLabels: _timeLabels(song),
      transport: _controls(song, compact: compact, spread: compact && sidePane),
    );
  }

  Widget _adaptiveActions(Song song, {required bool compact}) {
    return AdaptivePlayerActions(
      profile: widget.profile,
      child: _servicesReady
          ? _actionRow(song, compact: compact)
          : _fallbackActions(song),
    );
  }

  Widget _adaptiveStacked(Song song) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = PlayerLayoutMetrics.compactChrome(
          constraints.biggest,
          MediaQuery.textScalerOf(context),
        );
        return AdaptiveStackedPlayer(
          header: _previewChrome(compact: compact),
          stage: widget.lyricsMode
              ? _sampleLyrics()
              : _servicesReady
              ? _stage(song, SongStagePane.full)
              : Center(
                  child: SingleChildScrollView(
                    primary: false,
                    child: _fallbackMetadata(song),
                  ),
                ),
          minimumStageHeight: AdaptiveStackedPlayer.stageMinimum(
            lyrics: widget.lyricsMode,
            artwork: _artworkCard,
          ),
          actions:
              widget.profile.showFileInfo &&
                  (_artworkCard || !widget.lyricsMode)
              ? _adaptiveActions(song, compact: false)
              : null,
          playback: _adaptivePlayback(song, compact: compact),
        );
      },
    );
  }

  Widget _portrait(Song song) {
    return SafeArea(
      minimum: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Expanded(child: _stage(song, SongStagePane.full)),
          if (widget.profile.showFileInfo)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: _actionRow(song, compact: false),
            ),
          SizedBox(height: 10 + widget.profile.progressTopSpacing * 0.5),
          _waveform(song, horizontalPadding: 18),
          SizedBox(height: 10 + widget.profile.timeTopSpacing * 0.5),
          _timeLabels(song, horizontalPadding: 18),
          SizedBox(height: 10 + widget.profile.controlsTopSpacing * 0.5),
          _controls(song, compact: false, spread: false),
          SizedBox(height: 12 + widget.profile.bottomSpacing * 0.5),
        ],
      ),
    );
  }

  Widget _landscape(Song song) {
    final profile = widget.profile;
    return Padding(
      padding: LandscapePlayerLayout.contentPadding,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final adaptive = profile.usesAdaptiveSizing;
          final compact = constraints.maxHeight < AdaptiveLayout.shortHeight;
          final chrome = _previewChrome(
            compact:
                compact ||
                PlayerLayoutMetrics.compactChrome(
                  constraints.biggest,
                  MediaQuery.textScalerOf(context),
                ),
          );
          final layout = LandscapePlayerLayout(
            artworkCard: _artworkCard,
            lyricsMode: _lyricsOnStage,
            stageSide: _stageSide,
            adaptive: adaptive,
            compactHeader: adaptive && compact ? chrome : null,
            contentOffset: _artworkCard || adaptive
                ? profile.textVerticalOffset
                : 0.0,
            actionsTopSpacing: profile.actionsTopSpacing * 0.5,
            playbackTopSpacing: profile.progressTopSpacing * 0.5,
            bottomSpacing: profile.bottomSpacing * 0.5,
            stage: _lyricsOnStage
                ? _sampleLyrics()
                : !_artworkCard
                ? const SizedBox.expand()
                : _servicesReady
                ? _stage(song, SongStagePane.artworkOnly)
                : Center(child: _fallbackArtwork(210)),
            identity: _lyricsInControls
                ? const SizedBox.shrink()
                : _servicesReady
                ? _stage(
                    song,
                    _artworkCard
                        ? SongStagePane.artworkCardDetails
                        : SongStagePane.immersiveIdentity,
                    lyricsMode: _lyricsOnStage,
                  )
                : _fallbackMetadata(song, includeArtwork: false),
            paneLyrics: _lyricsInControls ? _sampleLyrics(compact: true) : null,
            actions: profile.showFileInfo && !_lyricsInControls
                ? (adaptive
                      ? _adaptiveActions(song, compact: true)
                      : (_servicesReady
                            ? _actionRow(song, compact: true)
                            : _fallbackActions(song)))
                : null,
            playback: adaptive
                ? _adaptivePlayback(song, compact: compact, sidePane: true)
                : _servicesReady
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!_lyricsInControls) ...[
                        _waveform(song, horizontalPadding: 2),
                        SizedBox(height: 2 + profile.timeTopSpacing * 0.5),
                      ] else
                        SizedBox(height: 6 + profile.timeTopSpacing * 0.5),
                      _timeLabels(song, horizontalPadding: 2),
                      SizedBox(height: 4 + profile.controlsTopSpacing * 0.5),
                      _controls(song, compact: true, spread: true),
                    ],
                  )
                : _fallbackFooter(song),
          );
          if (!adaptive || compact) return layout;
          return Column(
            children: [
              chrome,
              const SizedBox(height: 4),
              Expanded(child: layout),
            ],
          );
        },
      ),
    );
  }

  Widget _sampleLyrics({bool compact = false}) {
    final lyrics = FractionallySizedBox(
      widthFactor: compact ? 0.9 : 0.84,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.lyrics,
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 16 : 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: compact ? 10 : 16),
          for (final width in const [0.58, 0.86, 0.72, 0.49])
            Padding(
              padding: EdgeInsets.only(bottom: compact ? 9 : 14),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: width,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(
                      alpha: width == 0.86 ? 0.78 : 0.25,
                    ),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: const SizedBox(height: 7),
                ),
              ),
            ),
        ],
      ),
    );
    return widget.profile.usesAdaptiveSizing
        ? Center(child: SingleChildScrollView(primary: false, child: lyrics))
        : lyrics;
  }

  Widget _fallbackArtwork(double size) {
    final profile = widget.profile;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: profile.showFrame
            ? Border.all(color: Colors.white.withValues(alpha: 0.35))
            : null,
      ),
      child: Icon(
        Icons.music_note_rounded,
        size: 26,
        color: Colors.white.withValues(alpha: 0.45),
      ),
    );
  }

  Widget _fallbackMetadata(Song song, {bool includeArtwork = true}) {
    final profile = widget.profile;
    TextAlign align(PlayerTextAlignment value) => switch (value) {
      PlayerTextAlignment.left => TextAlign.left,
      PlayerTextAlignment.center => TextAlign.center,
      PlayerTextAlignment.right => TextAlign.right,
    };
    Widget line(
      String text,
      double size,
      FontWeight weight,
      Color color,
      PlayerTextAlignment alignment,
      double topSpacing,
    ) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(height: topSpacing.clamp(0.0, 24.0) * 0.5),
          Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: align(alignment),
            style: TextStyle(
              fontFamily: 'GoogleSansFlex',
              fontSize: size.clamp(8.0, 34.0),
              fontWeight: weight,
              color: color,
              height: 1.15,
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_artworkCard && includeArtwork)
          Padding(
            padding: EdgeInsets.only(
              top: profile.artworkTopSpacing.clamp(0.0, 24.0) * 0.5,
              bottom: 8,
            ),
            child: Center(
              child: _fallbackArtwork(
                (72 * profile.artworkScale).clamp(36.0, 120.0),
              ),
            ),
          ),
        if (profile.showTitle)
          line(
            song.title,
            18 * profile.titleScale,
            FontWeight.w700,
            Colors.white,
            profile.titleAlignment,
            profile.titleTopSpacing,
          ),
        if (profile.showArtist)
          line(
            song.artist,
            13 * profile.artistScale,
            FontWeight.w500,
            Colors.white.withValues(alpha: 0.74),
            profile.artistAlignment,
            profile.artistTopSpacing,
          ),
        if (profile.showAlbum)
          line(
            song.album ?? '',
            11 * profile.albumScale,
            FontWeight.w500,
            Colors.white.withValues(alpha: 0.5),
            profile.albumAlignment,
            profile.albumTopSpacing,
          ),
      ],
    );
  }

  Widget _fallbackActions(Song song) {
    final profile = widget.profile;
    Widget icon(PlayerActionButton action) {
      if (action == PlayerActionButton.none) return const SizedBox.shrink();
      return Padding(
        padding: EdgeInsets.symmetric(
          horizontal: profile.actionSpacing.clamp(0.0, 24.0) * 0.3,
        ),
        child: Container(
          width: (26 * profile.actionIconScale).clamp(18.0, 38.0),
          height: (26 * profile.actionIconScale).clamp(18.0, 38.0),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(
            action.icon,
            size: (15 * profile.actionIconScale).clamp(10.0, 22.0),
            color: Colors.white.withValues(alpha: 0.9),
          ),
        ),
      );
    }

    final fontSize = (9 * profile.fileBadgeScale).clamp(7.0, 14.0);
    final rate =
        (song.dsdRateLabel.isNotEmpty ? song.dsdRateLabel : song.resolution) ??
        '';
    final showFormat = profile.showFileTypeBadge && song.fileType.isNotEmpty;
    final showRate = profile.showRateBadge && rate.isNotEmpty;
    Widget? info;
    if (showFormat || showRate) {
      final rateText = Text(
        rate,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: 'GoogleSansFlex',
          fontSize: fontSize,
          color: Colors.white.withValues(alpha: 0.7),
        ),
      );
      final formatBadge = Container(
        padding: EdgeInsets.symmetric(
          horizontal: 4 * profile.fileBadgeScale,
          vertical: 2 * profile.fileBadgeScale,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text(
          song.fileType.toUpperCase(),
          maxLines: 1,
          style: TextStyle(
            fontFamily: 'GoogleSansFlex',
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      );
      if (profile.fileInfoArrangement == PlayerFileInfoArrangement.inline) {
        info = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showFormat) formatBadge,
            if (showFormat && showRate) const SizedBox(width: 5),
            if (showRate) Flexible(child: rateText),
          ],
        );
      } else if (profile.fileInfoArrangement ==
          PlayerFileInfoArrangement.stackedFlipped) {
        info = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (showFormat) formatBadge,
            if (showRate && showFormat) const SizedBox(height: 4),
            if (showRate) rateText,
          ],
        );
      } else {
        info = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (showRate) rateText,
            if (showRate && showFormat) const SizedBox(height: 4),
            if (showFormat) formatBadge,
          ],
        );
      }
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [icon(profile.leftTopAction), icon(profile.leftAction)],
        ),
        if (info != null) Flexible(child: info),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [icon(profile.rightTopAction), icon(profile.rightAction)],
        ),
      ],
    );
  }

  Widget _fallbackFooter(Song song) {
    final profile = widget.profile;
    Widget transport(double size, {bool play = false}) {
      return Container(
        width: size,
        height: size,
        decoration: play
            ? const BoxDecoration(color: Colors.white, shape: BoxShape.circle)
            : BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
        child: Icon(
          play ? Icons.play_arrow_rounded : Icons.skip_next_rounded,
          size: size * 0.55,
          color: play ? Colors.black : Colors.white,
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!_lyricsInControls)
          FractionallySizedBox(
            widthFactor: profile.progressWidthScale,
            child: Container(
              height: 3,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(999),
              ),
              child: FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: 0.42,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
          ),
        SizedBox(height: 6 + profile.timeTopSpacing * 0.5),
        _timeLabels(song),
        SizedBox(height: 8 + profile.controlsTopSpacing * 0.5),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            transport(24 * profile.sideButtonScale),
            SizedBox(width: 12 + profile.controlsSpacing * 0.4),
            transport(34 * profile.playButtonScale, play: true),
            SizedBox(width: 12 + profile.controlsSpacing * 0.4),
            transport(24 * profile.sideButtonScale),
          ],
        ),
        SizedBox(height: 8 + profile.bottomSpacing * 0.5),
      ],
    );
  }

  Widget _fallbackPortrait(Song song) {
    return SafeArea(
      minimum: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      child: Column(
        children: [
          Expanded(child: Center(child: _fallbackMetadata(song))),
          if (widget.profile.showFileInfo) _fallbackActions(song),
          const SizedBox(height: 10),
          _fallbackFooter(song),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final song = _song;
    final adaptive = widget.profile.usesAdaptiveSizing;
    final sideLayout = adaptive
        ? PlayerLayoutMetrics.useSideLayout(
            MediaQuery.sizeOf(context),
            MediaQuery.paddingOf(context),
          )
        : widget.orientation == PlayerLayoutOrientation.landscape;
    final content = sideLayout
        ? _landscape(song)
        : adaptive
        ? _adaptiveStacked(song)
        : _servicesReady
        ? _portrait(song)
        : _fallbackPortrait(song);
    return IgnorePointer(
      child: ColoredBox(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _background(song, sideLayout: sideLayout),
            if (_lyricsOnStage) const ColoredBox(color: Color(0x73000000)),
            if (adaptive) SafeArea(child: content) else content,
          ],
        ),
      ),
    );
  }
}

/// Header tile: the shared live preview plus collapse/fullscreen controls.
class PlayerLayoutPreviewTile extends StatefulWidget {
  const PlayerLayoutPreviewTile({
    super.key,
    required this.mode,
    required this.orientation,
    required this.profile,
    this.onTap,
    this.song,
    this.useFluid = false,
    this.blurArtwork = false,
  });

  final PlayerScreenMode mode;
  final PlayerLayoutOrientation orientation;
  final PlayerLayoutProfile profile;
  final Song? song;
  final bool useFluid;
  final bool blurArtwork;

  /// Optional override; by default the tile opens its own fullscreen view.
  final VoidCallback? onTap;

  @override
  State<PlayerLayoutPreviewTile> createState() =>
      _PlayerLayoutPreviewTileState();
}

class _PlayerLayoutPreviewTileState extends State<PlayerLayoutPreviewTile> {
  bool _minimized = false;
  bool _lyricsMode = false;

  void _openFullscreen(BuildContext context) {
    final orientation = widget.orientation;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (routeContext) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            title: Text(
              '${l10n.samplePreview} · ${orientation == PlayerLayoutOrientation.landscape ? l10n.landscape : l10n.portrait}',
              style: const TextStyle(
                fontFamily: 'GoogleSansFlex',
                fontSize: 15,
              ),
            ),
          ),
          body: SafeArea(
            child: Center(
              child: PlayerLayoutProfilePreview(
                mode: widget.mode,
                orientation: orientation,
                profile: widget.profile,
                song: widget.song,
                useFluid: widget.useFluid,
                blurArtwork: widget.blurArtwork,
                lyricsMode: _lyricsMode,
                height: MediaQuery.sizeOf(routeContext).height * 0.82,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final landscape = widget.orientation == PlayerLayoutOrientation.landscape;
    final open = widget.onTap ?? () => _openFullscreen(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 48,
          child: Row(
            children: [
              Icon(
                Icons.live_tv_rounded,
                size: 15,
                color: Colors.white.withValues(alpha: 0.6),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.livePreview,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                ),
              ),
              Tooltip(
                message: landscape ? l10n.landscape : l10n.portrait,
                child: Icon(
                  landscape
                      ? Icons.crop_landscape_rounded
                      : Icons.crop_portrait_rounded,
                  size: 18,
                  color: Colors.white.withValues(alpha: 0.5),
                ),
              ),
              const SizedBox(width: 2),
              if (landscape && !_minimized)
                IconButton(
                  tooltip: l10n.lyricsPreview,
                  onPressed: () => setState(() => _lyricsMode = !_lyricsMode),
                  isSelected: _lyricsMode,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 36,
                    height: 36,
                  ),
                  iconSize: 18,
                  icon: const Icon(Icons.lyrics_outlined),
                  selectedIcon: const Icon(Icons.lyrics_rounded),
                ),
              IconButton(
                key: const Key('player_layout_preview_fullscreen_button'),
                tooltip: l10n.fullscreen,
                onPressed: open,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 36,
                  height: 36,
                ),
                icon: Icon(
                  Icons.open_in_full_rounded,
                  size: 18,
                  color: Colors.white.withValues(alpha: 0.76),
                ),
              ),
              IconButton(
                key: const Key('player_layout_preview_toggle'),
                tooltip: _minimized
                    ? l10n.orbitPreviewShow
                    : l10n.orbitPreviewHide,
                onPressed: () => setState(() => _minimized = !_minimized),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 36,
                  height: 36,
                ),
                icon: Icon(
                  _minimized
                      ? Icons.expand_more_rounded
                      : Icons.expand_less_rounded,
                  size: 20,
                  color: Colors.white.withValues(alpha: 0.76),
                ),
              ),
            ],
          ),
        ),
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 220),
          sizeCurve: Curves.easeInOut,
          crossFadeState: _minimized
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
          firstChild: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: open,
                child: Center(
                  child: PlayerLayoutProfilePreview(
                    mode: widget.mode,
                    orientation: widget.orientation,
                    profile: widget.profile,
                    song: widget.song,
                    useFluid: widget.useFluid,
                    blurArtwork: widget.blurArtwork,
                    lyricsMode: _lyricsMode,
                    height: landscape ? 220 : 320,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  '${l10n.samplePreview} · ${landscape ? l10n.landscape : l10n.portrait}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
              ),
            ],
          ),
          secondChild: const SizedBox(width: double.infinity, height: 0),
        ),
      ],
    );
  }
}
