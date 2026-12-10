import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:flick/core/utils/duration_format.dart';
import 'package:flick/features/player/widgets/ambient_background.dart';
import 'package:flick/features/player/widgets/fluid_background.dart';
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
/// This is not a schematic: it composes the same [SongStage], quick-action
/// row, waveform strip and [PlayerControls] that [FullPlayerScreen] uses,
/// with the profile applied, so what is shown here is the real layout.
class PlayerLayoutProfilePreview extends StatelessWidget {
  const PlayerLayoutProfilePreview({
    super.key,
    required this.mode,
    required this.orientation,
    required this.profile,
    this.song,
    this.useFluid = false,
    this.height = 320,
  });

  final PlayerScreenMode mode;
  final PlayerLayoutOrientation orientation;
  final PlayerLayoutProfile profile;
  final Song? song;
  final bool useFluid;
  final double height;

  @override
  Widget build(BuildContext context) {
    final canvas = orientation == PlayerLayoutOrientation.landscape
        ? const Size(844, 390)
        : const Size(390, 740);
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : canvas.width;
        final availableHeight = height.isFinite
            ? math.min(height, canvas.height)
            : canvas.height;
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
              child: _PreviewLivePlayer(
                mode: mode,
                orientation: orientation,
                profile: profile,
                song: song,
                useFluid: useFluid,
              ),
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
  });

  final PlayerScreenMode mode;
  final PlayerLayoutOrientation orientation;
  final PlayerLayoutProfile profile;
  final Song? song;
  final bool useFluid;

  @override
  State<_PreviewLivePlayer> createState() => _PreviewLivePlayerState();
}

class _PreviewLivePlayerState extends State<_PreviewLivePlayer> {
  PlayerService? _playerService;
  FavoritesService? _favoritesService;
  LyricsService? _lyricsService;
  bool _servicesReady = false;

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

  Widget _background(Song song) {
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

  Widget _stage(Song song, SongStagePane pane) {
    return SongStage(
      song: song,
      pane: pane,
      lyricsMode: false,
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
      layoutProfile: widget.profile,
      onToggleLyrics: () {},
      motionArtEnabled: false,
      active: true,
    );
  }

  Widget _actionRow(Song song, {required bool compact}) {
    return PlayerActionButtonRow(
      song: song,
      lyricsMode: false,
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

  Widget _waveform(Song song, {required double horizontalPadding}) {
    return LyricsModeWaveformStrip(
      playerService: _playerService!,
      positionNotifier: _position,
      currentSong: song,
      formatDuration: formatDuration,
      horizontalPadding: horizontalPadding,
      onSwipeUp: () {},
      showTimeLabels: false,
      showArrow: false,
      progressWidthScale: widget.profile.progressWidthScale,
      timeTextScale: widget.profile.timeTextScale,
      timeMode: widget.profile.timeMode,
      durationFormatMode: widget.profile.durationFormat,
    );
  }

  Widget _timeLabels(Song song) {
    return PlaybackTimeLabels(
      position: Duration.zero,
      duration: song.duration,
      formatDuration: formatDuration,
      horizontalPadding: 0,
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
      showTimeLabels: !spread,
      compact: compact,
      spreadButtons: spread,
      layoutProfile: widget.profile,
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
          _timeLabels(song),
          SizedBox(height: 10 + widget.profile.controlsTopSpacing * 0.5),
          _controls(song, compact: false, spread: false),
          SizedBox(height: 12 + widget.profile.bottomSpacing * 0.5),
        ],
      ),
    );
  }

  Widget _landscape(Song song) {
    final artwork = widget.mode == PlayerScreenMode.artworkCard;
    return SafeArea(
      minimum: const EdgeInsets.all(6),
      child: LandscapePlayerLayout(
        artworkCard: artwork,
        contentOffset: artwork ? widget.profile.textVerticalOffset : 0.0,
        actionsTopSpacing: widget.profile.actionsTopSpacing * 0.5,
        playbackTopSpacing: widget.profile.progressTopSpacing * 0.5,
        bottomSpacing: widget.profile.bottomSpacing * 0.5,
        stage: _stage(
          song,
          artwork ? SongStagePane.artworkOnly : SongStagePane.backdropOnly,
        ),
        identity: _stage(
          song,
          artwork
              ? SongStagePane.artworkCardDetails
              : SongStagePane.immersiveIdentity,
        ),
        actions: widget.profile.showFileInfo
            ? _actionRow(song, compact: true)
            : null,
        playback: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _waveform(song, horizontalPadding: 2),
            SizedBox(height: 2 + widget.profile.timeTopSpacing * 0.5),
            _timeLabels(song),
            SizedBox(
              height:
                  4 +
                  widget.profile.controlsTopSpacing * 0.5 +
                  widget.profile.timeTopSpacing * 0.5,
            ),
            _controls(song, compact: true, spread: true),
          ],
        ),
      ),
    );
  }

  Widget _fallbackMetadata(Song song) {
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

    final artwork = widget.mode == PlayerScreenMode.artworkCard;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (artwork)
          Padding(
            padding: EdgeInsets.only(
              top: profile.artworkTopSpacing.clamp(0.0, 24.0) * 0.5,
              bottom: 8,
            ),
            child: Center(
              child: Container(
                width: (72 * profile.artworkScale).clamp(36.0, 120.0),
                height: (72 * profile.artworkScale).clamp(36.0, 120.0),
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

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [icon(profile.leftTopAction), icon(profile.leftAction)],
        ),
        if (profile.showFileTypeBadge || profile.showRateBadge)
          Flexible(
            child: Text(
              [
                if (profile.showFileTypeBadge) song.fileType.toUpperCase(),
                if (profile.showRateBadge)
                  song.dsdRateLabel.isNotEmpty
                      ? song.dsdRateLabel
                      : (song.resolution ?? ''),
              ].where((value) => value.isNotEmpty).join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'GoogleSansFlex',
                fontSize: (9 * profile.fileBadgeScale).clamp(7.0, 14.0),
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
          ),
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
        FractionallySizedBox(
          widthFactor: profile.progressWidthScale,
          child: PlaybackTimeLabels(
            position: Duration.zero,
            duration: song.duration,
            formatDuration: formatDuration,
            horizontalPadding: 0,
            textScale: profile.timeTextScale,
            timeMode: profile.timeMode,
            durationFormatMode: profile.durationFormat,
          ),
        ),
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

  Widget _fallbackLandscape(Song song) {
    return SafeArea(
      minimum: const EdgeInsets.all(10),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(child: _fallbackMetadata(song)),
            ),
          ),
          Expanded(
            flex: 3,
            child: Column(
              children: [
                Expanded(child: Center(child: _fallbackMetadata(song))),
                if (widget.profile.showFileInfo) _fallbackActions(song),
                const SizedBox(height: 10),
                _fallbackFooter(song),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final song = _song;
    final fallback = !_servicesReady;
    return IgnorePointer(
      child: ColoredBox(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _background(song),
            if (fallback)
              widget.orientation == PlayerLayoutOrientation.landscape
                  ? _fallbackLandscape(song)
                  : _fallbackPortrait(song)
            else
              widget.orientation == PlayerLayoutOrientation.landscape
                  ? _landscape(song)
                  : _portrait(song),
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
  });

  final PlayerScreenMode mode;
  final PlayerLayoutOrientation orientation;
  final PlayerLayoutProfile profile;
  final Song? song;
  final bool useFluid;

  /// Optional override; by default the tile opens its own fullscreen view.
  final VoidCallback? onTap;

  @override
  State<PlayerLayoutPreviewTile> createState() =>
      _PlayerLayoutPreviewTileState();
}

class _PlayerLayoutPreviewTileState extends State<PlayerLayoutPreviewTile> {
  bool _minimized = false;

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
          height: 36,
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
                  size: 16,
                  color: Colors.white.withValues(alpha: 0.5),
                ),
              ),
              const SizedBox(width: 2),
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
                  size: 16,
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
                onTap: open,
                child: Center(
                  child: PlayerLayoutProfilePreview(
                    mode: widget.mode,
                    orientation: widget.orientation,
                    profile: widget.profile,
                    song: widget.song,
                    useFluid: widget.useFluid,
                    height: landscape ? 220 : 320,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${l10n.samplePreview} · ${landscape ? l10n.landscape : l10n.portrait}',
                        style: TextStyle(
                          fontFamily: 'GoogleSansFlex',
                          fontSize: 11,
                          color: Colors.white.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                    Flexible(
                      child: TextButton.icon(
                        onPressed: open,
                        icon: const Icon(Icons.open_in_full_rounded, size: 14),
                        label: Text(
                          l10n.fullscreen,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white.withValues(alpha: 0.86),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: const Size(0, 32),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          textStyle: const TextStyle(
                            fontFamily: 'GoogleSansFlex',
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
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
