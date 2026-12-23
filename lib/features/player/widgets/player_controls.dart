import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flick/widgets/common/flick_snackbar.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/models/song.dart';
import 'package:flick/models/shuffle_mode.dart';
import 'package:flick/models/album_color_mode.dart';
import 'package:flick/models/player_layout_profile.dart';
import 'package:flick/core/utils/duration_format.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/utils/app_haptics.dart';
import 'package:flick/core/utils/responsive.dart';
import 'package:flick/features/player/widgets/adaptive_player_layout.dart';
import 'package:flick/features/player/widgets/album_color_helpers.dart';
import 'package:flick/features/player/widgets/shuffle_mode_sheet.dart';
import 'package:flick/features/player/widgets/loop_mode_sheet.dart';
import 'package:flick/features/player/widgets/network_playback_progress.dart';

import 'package:flick/l10n/l10n.dart';

class PlayerControls extends StatelessWidget {
  final PlayerService playerService;
  final String Function(Duration) formatDuration;
  final Song? currentSong;

  /// Playback clock used for the time labels. Defaults to the engine clock.
  final ValueNotifier<Duration>? positionNotifier;
  final Future<void> Function() onPrevious;
  final Future<void> Function() onNext;
  final double timelineHorizontalPadding;
  final AlbumColorMode albumColorMode;
  final Color? albumColor;
  final bool showTimeLabels;

  /// Tighter metrics for the controls pane of the landscape player.
  final bool compact;

  /// Spreads compact artwork-card controls across the available pane width.
  final bool spreadButtons;

  final PlayerLayoutProfile? layoutProfile;

  const PlayerControls({
    super.key,
    required this.playerService,
    required this.formatDuration,
    required this.currentSong,
    this.positionNotifier,
    required this.onPrevious,
    required this.onNext,
    this.timelineHorizontalPadding = 0,
    this.albumColorMode = AlbumColorMode.off,
    this.albumColor,
    this.showTimeLabels = true,
    this.compact = false,
    this.spreadButtons = false,
    this.layoutProfile,
  });

  @override
  Widget build(BuildContext context) {
    final surfaceBlend = albumColorMode.surfaceBlend;
    final accentBlend = albumColorMode.accentBlend;
    final hasAlbumTint = albumColor != null && surfaceBlend > 0;

    final buttonSurface = hasAlbumTint
        ? albumSurface(albumColor!, surfaceBlend)
        : const Color(0xFF121212);
    final activeAccent = hasAlbumTint
        ? albumAccent(albumColor!, accentBlend)
        : AppColors.accent;
    final profile = layoutProfile ?? const PlayerLayoutProfile();
    final metrics = PlayerLayoutMetrics.maybeOf(context);
    // Adaptive keeps the historical behaviour: spread in the short landscape
    // pane, centred everywhere else. Explicit alignments always win.
    final isAdaptive =
        profile.controlsAlignment == PlayerControlsAlignment.adaptive;
    final effectiveSpread =
        profile.controlsAlignment == PlayerControlsAlignment.spread ||
        (isAdaptive && spreadButtons);
    final maxButtonExtent = metrics?.maxTransportExtent ?? double.infinity;
    final preferredSideSize = math.min(
      (metrics?.sideButtonSize ??
              (compact ? 44.0 : context.responsive<double>(40.0, 44.0, 48.0))) *
          profile.sideButtonScale,
      maxButtonExtent,
    );
    final preferredSideIconSize = metrics == null
        ? (compact ? 18.0 : context.responsive(18.0, 20.0, 22.0)) *
              profile.sideButtonScale
        : preferredSideSize * 0.45;
    final playBase =
        metrics?.playSize ??
        (compact ? 52.0 : context.responsive<double>(58.0, 64.0, 68.0));
    final playIconBase = metrics == null
        ? (compact ? 24.0 : context.responsive(26.0, 28.0, 30.0))
        : playBase * 0.44;
    final preferredPlayScale = math.min(
      profile.playButtonScale,
      maxButtonExtent / playBase,
    );
    final baseGap = compact ? 4.0 : context.responsive(14.0, 18.0, 22.0);
    final gap =
        metrics?.controlsGap(profile) ??
        (layoutProfile == null
            ? baseGap
            : (compact
                  ? profile.controlsSpacing * 0.35
                  : profile.controlsSpacing));
    final sideDecoration = BoxDecoration(
      color: buttonSurface.withValues(alpha: 0.6),
      shape: BoxShape.circle,
    );
    final hitBehavior = HitTestBehavior.opaque;

    Widget sideButton(Widget child, BoxDecoration decoration, double sideSize) {
      final hitSize = math.max(48.0, sideSize);
      return SizedBox.square(
        dimension: hitSize,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding: EdgeInsets.all((hitSize - sideSize) / 2),
              child: DecoratedBox(decoration: decoration),
            ),
            child,
          ],
        ),
      );
    }

    List<Widget> transportButtons(double sideExtent, double playScale) {
      final iconSize = metrics == null
          ? preferredSideIconSize
          : preferredSideIconSize * sideExtent / preferredSideSize;
      return [
        ValueListenableBuilder<ShuffleMode>(
          valueListenable: playerService.shuffleModeNotifier,
          builder: (context, shuffleMode, _) {
            final isActive = shuffleMode.isActive;
            final icon = switch (shuffleMode) {
              ShuffleMode.categories => LucideIcons.layers,
              ShuffleMode.random => LucideIcons.dices,
              _ => LucideIcons.shuffle,
            };
            return GestureDetector(
              behavior: hitBehavior,
              onTap: () {
                AppHaptics.tap();
                playerService.toggleShuffle();
                final next = playerService.shuffleModeNotifier.value;
                ScaffoldMessenger.of(context).showFlickSnackBar(
                  SnackBar(
                    content: Text(l10n.englishForFilipino.shuffle2(next.label)),
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 1),
                  ),
                );
              },
              onLongPress: () {
                AppHaptics.tap();
                ShuffleModeSheet.show(context, playerService);
              },
              child: sideButton(
                Icon(
                  icon,
                  size: iconSize,
                  color: isActive
                      ? activeAccent
                      : Colors.white.withValues(alpha: 0.7),
                ),
                isActive
                    ? BoxDecoration(
                        color: activeAccent.withValues(alpha: 0.25),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: activeAccent.withValues(alpha: 0.6),
                          width: 1.5,
                        ),
                      )
                    : sideDecoration,
                sideExtent,
              ),
            );
          },
        ),
        sideButton(
          IconButton(
            onPressed: () {
              AppHaptics.tap();
              onPrevious();
            },
            iconSize: iconSize,
            padding: EdgeInsets.zero,
            icon: const Icon(LucideIcons.skipBack, color: Colors.white),
          ),
          sideDecoration,
          sideExtent,
        ),
        _PlayPauseButton(
          playerService: playerService,
          albumColorMode: albumColorMode,
          albumColor: albumColor,
          buttonSize: playBase * playScale,
          iconSize: playIconBase * playScale,
        ),
        sideButton(
          IconButton(
            onPressed: () {
              AppHaptics.tap();
              onNext();
            },
            iconSize: iconSize,
            padding: EdgeInsets.zero,
            icon: const Icon(LucideIcons.skipForward, color: Colors.white),
          ),
          sideDecoration,
          sideExtent,
        ),
        ValueListenableBuilder<LoopMode>(
          valueListenable: playerService.loopModeNotifier,
          builder: (context, loopMode, _) {
            final icon = LoopModeSheet.iconFor(loopMode);
            final color = loopMode == LoopMode.off
                ? Colors.white.withValues(alpha: 0.7)
                : activeAccent;
            return GestureDetector(
              behavior: hitBehavior,
              onTap: () {
                AppHaptics.tap();
                playerService.toggleLoopMode();
                final next = playerService.loopModeNotifier.value;
                ScaffoldMessenger.of(context).showFlickSnackBar(
                  SnackBar(
                    content: Text(l10n.englishForFilipino.repeat(next.label)),
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 1),
                  ),
                );
              },
              onLongPress: () {
                AppHaptics.tap();
                LoopModeSheet.show(context, playerService);
              },
              child: sideButton(
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(icon, size: iconSize, color: color),
                    if (loopMode == LoopMode.all)
                      Positioned(
                        bottom: spreadButtons ? 8 : 6,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: activeAccent,
                            shape: BoxShape.circle,
                          ),
                          child: const SizedBox.square(dimension: 4),
                        ),
                      ),
                  ],
                ),
                sideDecoration,
                sideExtent,
              ),
            );
          },
        ),
      ];
    }

    final playHitExtent = math.max(48.0, playBase * preferredPlayScale);
    final desiredWidth = math.max(48.0, preferredSideSize) * 4 + playHitExtent;
    final transportBlock = LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : desiredWidth + gap * 4;
        final rowWidth = effectiveSpread && isAdaptive
            ? math.min(available, math.max(296.0, desiredWidth + gap * 4))
            : available;
        final alignment = switch (profile.controlsAlignment) {
          PlayerControlsAlignment.left => Alignment.centerLeft,
          PlayerControlsAlignment.right => Alignment.centerRight,
          _ => Alignment.center,
        };
        if (rowWidth < 240) {
          return Align(
            alignment: alignment,
            child: Wrap(
              spacing: gap,
              runSpacing: math.min(gap, 8),
              alignment: WrapAlignment.center,
              children: transportButtons(preferredSideSize, preferredPlayScale),
            ),
          );
        }
        final playReserve = metrics == null
            ? 48.0
            : math.min(playHitExtent, rowWidth - 4 * 48);
        final sideExtent = math.min(
          preferredSideSize,
          (rowWidth - playReserve) / 4,
        );
        final sideWidth = math.max(48.0, sideExtent) * 4;
        final playExtent = math.min(playHitExtent, rowWidth - sideWidth);
        final playScale = math.min(preferredPlayScale, playExtent / playBase);
        final fittedGap = ((rowWidth - sideWidth - playExtent) / 4).clamp(
          0.0,
          gap,
        );
        final row = Row(
          spacing: fittedGap,
          mainAxisSize: effectiveSpread ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: effectiveSpread
              ? MainAxisAlignment.spaceBetween
              : MainAxisAlignment.center,
          children: transportButtons(sideExtent, playScale),
        );
        return Align(
          alignment: alignment,
          child: effectiveSpread ? SizedBox(width: rowWidth, child: row) : row,
        );
      },
    );

    return RepaintBoundary(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOut,
            alignment: Alignment.bottomCenter,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              opacity: showTimeLabels ? 1.0 : 0.0,
              child: showTimeLabels
                  ? ValueListenableBuilder<Duration>(
                      valueListenable:
                          positionNotifier ?? playerService.positionNotifier,
                      builder: (context, position, _) {
                        return ValueListenableBuilder<Duration>(
                          valueListenable: playerService.durationNotifier,
                          builder: (context, engineDuration, _) {
                            final duration = engineDuration.inMilliseconds > 0
                                ? engineDuration
                                : currentSong?.duration ?? Duration.zero;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: PlaybackTimeLabels(
                                position: position,
                                duration: duration,
                                formatDuration: formatDuration,
                                horizontalPadding: timelineHorizontalPadding,
                                textScale: profile.timeTextScale,
                                timeMode: profile.timeMode,
                                durationFormatMode:
                                    layoutProfile?.durationFormat,
                                widthFactor: profile.progressWidthScale,
                              ),
                            );
                          },
                        );
                      },
                    )
                  : const SizedBox.shrink(),
            ),
          ),
          NetworkPlaybackProgress(
            playerService: playerService,
            compact: compact,
          ),
          transportBlock,
        ],
      ),
    );
  }
}

class PlaybackTimeLabels extends StatelessWidget {
  final Duration position;
  final Duration duration;
  final String Function(Duration) formatDuration;
  final double horizontalPadding;
  final double textScale;
  final PlayerTimeMode timeMode;
  final PlayerDurationFormatMode? durationFormatMode;
  final double widthFactor;

  const PlaybackTimeLabels({
    super.key,
    required this.position,
    required this.duration,
    required this.formatDuration,
    this.horizontalPadding = 0,
    this.textScale = 1.0,
    this.timeMode = PlayerTimeMode.elapsedTotal,
    this.durationFormatMode,
    this.widthFactor = 1,
  });

  @override
  Widget build(BuildContext context) {
    String fmt(Duration value) => durationFormatMode == null
        ? formatDuration(value)
        : formatDurationWithMode(value, durationFormatMode!);
    final metrics = PlayerLayoutMetrics.maybeOf(context);
    final style = TextStyle(
      fontFamily: 'GoogleSansFlex',
      fontSize: (metrics?.timeSize ?? 12) * textScale,
      color: Colors.white,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    Widget label(String text, Alignment alignment) => Expanded(
      child: FittedBox(
        alignment: alignment,
        fit: BoxFit.scaleDown,
        child: Text(text, style: style),
      ),
    );
    final firstText = fmt(position);
    final secondText = switch (timeMode) {
      PlayerTimeMode.elapsedTotal => fmt(duration),
      PlayerTimeMode.elapsedRemaining =>
        '-${fmt(duration - position < Duration.zero ? Duration.zero : duration - position)}',
    };

    Widget labels(double factor) => FractionallySizedBox(
      widthFactor: factor,
      child: Row(
        spacing: 4,
        children: [
          label(firstText, Alignment.centerLeft),
          label(secondText, Alignment.centerRight),
        ],
      ),
    );
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: metrics == null || widthFactor == 1
          ? labels(widthFactor)
          : LayoutBuilder(
              builder: (context, constraints) {
                // A narrow seek bar should not also shrink accessible time text.
                final painter = TextPainter(
                  textDirection: Directionality.of(context),
                  textScaler: MediaQuery.textScalerOf(context),
                  maxLines: 1,
                );
                double measure(String text) {
                  painter.text = TextSpan(text: text, style: style);
                  painter.layout();
                  return painter.width;
                }

                final needed =
                    2 * math.max(measure(firstText), measure(secondText)) + 4;
                painter.dispose();
                return labels(
                  (needed / constraints.maxWidth).clamp(widthFactor, 1.0),
                );
              },
            ),
    );
  }
}

/// Extracted play/pause button to minimize rebuilds when only play state changes
class _PlayPauseButton extends StatelessWidget {
  final PlayerService playerService;
  final AlbumColorMode albumColorMode;
  final Color? albumColor;

  final double buttonSize;
  final double iconSize;

  const _PlayPauseButton({
    required this.playerService,
    this.albumColorMode = AlbumColorMode.off,
    this.albumColor,
    required this.buttonSize,
    required this.iconSize,
  });

  @override
  Widget build(BuildContext context) {
    final surfaceBlend = albumColorMode.surfaceBlend;
    final accentBlend = albumColorMode.accentBlend;
    final hasAlbumTint = albumColor != null && surfaceBlend > 0;

    final buttonSurface = hasAlbumTint
        ? albumSurface(albumColor!, surfaceBlend)
        : const Color(0xFF121212);
    final glowColor = hasAlbumTint
        ? albumAccent(albumColor!, accentBlend)
        : AppColors.accent;

    return RepaintBoundary(
      child: ValueListenableBuilder<bool>(
        valueListenable: playerService.isPlayingNotifier,
        builder: (context, isPlaying, _) {
          final hitExtent = math.max(48.0, buttonSize);
          final visual = Container(
            width: buttonSize,
            height: buttonSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: buttonSurface.withValues(alpha: 0.6),
              boxShadow: [
                BoxShadow(
                  color: glowColor.withValues(alpha: 0.4),
                  blurRadius: context.responsive(14.0, 18.0, 22.0),
                  offset: Offset(0, context.responsive(5.0, 6.0, 7.0)),
                ),
              ],
            ),
          );
          return SizedBox.square(
            dimension: hitExtent,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Center(child: visual),
                IconButton(
                  onPressed: () {
                    AppHaptics.tap();
                    playerService.togglePlayPause();
                  },
                  iconSize: iconSize,
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    isPlaying ? LucideIcons.pause : LucideIcons.play,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
