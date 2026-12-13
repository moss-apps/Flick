import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flick/features/onboarding/tutorial_targets.dart';
import 'package:flick/widgets/common/flick_snackbar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/utils/responsive.dart';
import 'package:flick/models/song.dart';
import 'package:flick/models/album_color_mode.dart';
import 'package:flick/models/player_screen_mode.dart';
import 'package:flick/models/player_action_button.dart';
import 'package:flick/models/player_layout_profile.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/services/favorites_service.dart';
import 'package:flick/services/uac2_preferences_service.dart';
import 'package:flick/providers/rating_provider.dart';
import 'package:flick/providers/providers.dart';
import 'package:flick/features/player/widgets/album_color_helpers.dart';
import 'package:flick/features/player/widgets/bit_perfect_indicator.dart';
import 'package:flick/features/player/widgets/experimental_dsd.dart';
import 'package:flick/features/player/widgets/rating_button.dart';
import 'package:flick/features/player/widgets/sleep_timer_bottom_sheet.dart';
import 'package:flick/features/player/widgets/volume_bottom_sheet.dart';
import 'package:flick/features/player/widgets/share/share_bottom_sheet.dart';
import 'package:flick/features/settings/screens/equalizer_screen.dart';
import 'package:flick/features/settings/screens/casting_settings_screen.dart';
import 'package:flick/l10n/l10n.dart';

class PlayerActionButtonRow extends ConsumerStatefulWidget {
  final Song song;
  final bool lyricsMode;
  final bool isVisualizationMode;
  final PlayerScreenMode playerScreenMode;
  final Color? albumColor;
  final AlbumColorMode albumColorMode;
  final PlayerActionButton leftTopAction;
  final PlayerActionButton leftAction;
  final PlayerActionButton rightTopAction;
  final PlayerActionButton rightAction;
  final PlayerService playerService;
  final FavoritesService favoritesService;
  final VoidCallback onToggleLyrics;
  final void Function(bool) onToggleVisualization;
  final bool visualizerUnavailable;
  final void Function(BuildContext) onOpenQueue;
  final void Function(BuildContext) onShowUsbVolumePopup;

  /// Horizontal, tighter arrangement used by the landscape player pane.
  final bool compact;

  final PlayerLayoutProfile? layoutProfile;

  const PlayerActionButtonRow({
    super.key,
    required this.song,
    required this.lyricsMode,
    required this.isVisualizationMode,
    required this.playerScreenMode,
    required this.albumColor,
    required this.albumColorMode,
    required this.leftTopAction,
    required this.leftAction,
    required this.rightTopAction,
    required this.rightAction,
    required this.playerService,
    required this.favoritesService,
    required this.onToggleLyrics,
    required this.onToggleVisualization,
    this.visualizerUnavailable = false,
    required this.onOpenQueue,
    required this.onShowUsbVolumePopup,
    this.compact = false,
    this.layoutProfile,
  });

  @override
  ConsumerState<PlayerActionButtonRow> createState() =>
      _PlayerActionButtonRowState();
}

class _PlayerActionButtonRowState extends ConsumerState<PlayerActionButtonRow> {
  @override
  Widget build(BuildContext context) {
    final song = widget.song;
    final lyricsMode = widget.lyricsMode;
    final playerScreenMode = widget.playerScreenMode;
    final albumColor = widget.albumColor;
    final albumColorMode = widget.albumColorMode;
    final profile = widget.layoutProfile;
    final leftTopAction = profile?.leftTopAction ?? widget.leftTopAction;
    final leftAction = profile?.leftAction ?? widget.leftAction;
    final rightTopAction = profile?.rightTopAction ?? widget.rightTopAction;
    final rightAction = profile?.rightAction ?? widget.rightAction;
    final immersiveActions = playerScreenMode == PlayerScreenMode.immersive;
    final baseActionIconSize = widget.compact
        ? 18.0
        : context.responsive(18.0, 20.0, 22.0);
    final actionIconSize = baseActionIconSize;
    final basePadding = widget.compact
        ? 15.0
        : immersiveActions
        ? context.responsive(8.0, 9.0, 10.0)
        : context.responsive(6.0, 7.0, 8.0);
    final actionPadding = EdgeInsets.all(basePadding);
    final actionRadius = immersiveActions ? 12.0 : 10.0;
    // The icon slider scales the whole visual button, not just the glyph.
    // The wrapper keeps an invisible 48dp tap zone when it shrinks.
    final actionScale = profile?.actionIconScale ?? 1.0;

    final accentBlend = albumColorMode.accentBlend;
    final surfaceBlend = albumColorMode.surfaceBlend;
    final hasAlbumTint = albumColor != null && accentBlend > 0;

    final inactiveBg = hasAlbumTint
        ? albumSurface(albumColor, surfaceBlend).withValues(alpha: 0.15)
        : Colors.white.withValues(alpha: 0.15);
    final inactiveBorder = hasAlbumTint
        ? albumSurface(albumColor, surfaceBlend).withValues(alpha: 0.08)
        : Colors.white.withValues(alpha: 0.08);

    final badgeScale = profile?.fileBadgeScale ?? 1.0;
    final rate = song.isDsd && song.dsdRateLabel.isNotEmpty
        ? song.dsdRateLabel
        : song.resolution;
    final badges = [
      if (profile?.showFileTypeBadge ?? true)
        _buildPlayerBadge(context, song.fileType.toUpperCase()),
      if ((profile?.showRateBadge ?? true) && rate != null)
        Text(
          rate,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'GoogleSansFlex',
            fontSize:
                (widget.compact ? 9.0 : context.responsive(9.0, 10.0, 11.0)) *
                badgeScale,
            color: Colors.white.withValues(alpha: 0.7),
          ),
        ),
      if (song.isExperimentalDsd)
        ExperimentalDsdBadge(
          fontSize:
              (widget.compact ? 9.0 : context.responsive(9.0, 10.0, 11.0)) *
              badgeScale,
          onTap: () {
            showExperimentalDsdDialog(
              context,
              rateLabel: song.dsdRateLabel,
              confirmPlayback: false,
            );
          },
        ),
      if (profile?.showQualityBadge ?? true)
        BitPerfectIndicator(
          song: song,
          playerService: widget.playerService,
          badgeScale: badgeScale,
          onTap: () {
            final diagnostics = ref.read(audioOutputDiagnosticsProvider);
            final deviceStatus = ref.read(uac2DeviceStatusProvider);
            BitPerfectIndicator.showInfoSheet(
              context,
              song: song,
              diagnostics: diagnostics,
              deviceStatus: deviceStatus,
              playerService: widget.playerService,
            );
          },
        ),
    ];
    final fileInfo = Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: widget.compact ? 4 : context.responsive(5.0, 6.0, 7.0),
      runSpacing: 2,
      children: badges,
    );
    final left = [
      leftTopAction,
      leftAction,
    ].where((action) => action != PlayerActionButton.none).length;
    final right = [
      rightTopAction,
      rightAction,
    ].where((action) => action != PlayerActionButton.none).length;
    final visualActionExtent =
        (actionIconSize + actionPadding.horizontal) * actionScale;
    final actionWidth = math.max(48.0, visualActionExtent);
    final double preferredGap =
        profile?.actionSpacing ??
        (widget.compact ? 6.0 : context.responsive<double>(6.0, 7.0, 8.0));

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final horizontal =
            widget.compact && width >= actionWidth * (left + right);
        final gapCount = math.max(0, left - 1) + math.max(0, right - 1);
        final spacing = horizontal && gapCount > 0
            ? math.min(
                preferredGap,
                (width - actionWidth * (left + right)) / gapCount,
              )
            : preferredGap;
        Widget side(PlayerActionButton top, PlayerActionButton bottom) =>
            _buildSideButtons(
              topAction: top,
              bottomAction: bottom,
              context: context,
              song: song,
              actionPadding: actionPadding,
              actionRadius: actionRadius,
              actionIconSize: actionIconSize,
              inactiveBg: inactiveBg,
              inactiveBorder: inactiveBorder,
              albumColor: albumColor,
              accentBlend: accentBlend,
              hasAlbumTint: hasAlbumTint,
              immersiveActions: immersiveActions,
              lyricsMode: lyricsMode,
              compact: horizontal,
              spacing: spacing,
            );
        final leftButtons = side(leftTopAction, leftAction);
        final rightButtons = side(rightTopAction, rightAction);
        final sideWidth = horizontal
            ? actionWidth * (left + right) + spacing * gapCount
            : actionWidth * ((left > 0 ? 1 : 0) + (right > 0 ? 1 : 0));
        final badgeRoom = MediaQuery.textScalerOf(
          context,
        ).scale(32.0 * badgeScale * badges.length);
        if (badges.isNotEmpty && width - sideWidth < badgeRoom) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [leftButtons, rightButtons],
              ),
              const SizedBox(height: 4),
              fileInfo,
            ],
          );
        }
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            leftButtons,
            if (badges.isNotEmpty) Flexible(child: fileInfo),
            rightButtons,
          ],
        );
      },
    );
  }

  Widget _buildPlayerBadge(BuildContext context, String label) {
    final badgeScale = widget.layoutProfile?.fileBadgeScale ?? 1.0;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal:
            (widget.compact ? 3.0 : context.responsive(4.0, 5.0, 6.0)) *
            badgeScale,
        vertical: 2 * badgeScale,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: 'GoogleSansFlex',
          fontSize:
              (widget.compact ? 9.0 : context.responsive(9.0, 10.0, 11.0)) *
              badgeScale,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildSideButtons({
    required PlayerActionButton topAction,
    required PlayerActionButton bottomAction,
    required BuildContext context,
    required Song song,
    required EdgeInsets actionPadding,
    required double actionRadius,
    required double actionIconSize,
    required Color inactiveBg,
    required Color inactiveBorder,
    required Color? albumColor,
    required double accentBlend,
    required bool hasAlbumTint,
    required bool immersiveActions,
    required bool lyricsMode,
    required bool compact,
    required double spacing,
  }) {
    final buttons = <Widget>[];
    final actionScale = widget.layoutProfile?.actionIconScale ?? 1.0;
    final layoutExtent = math.max(
      48.0,
      (actionIconSize + actionPadding.horizontal) * actionScale,
    );
    for (final action in [topAction, bottomAction]) {
      if (action == PlayerActionButton.none) continue;
      if (buttons.isNotEmpty) {
        buttons.add(
          compact ? SizedBox(width: spacing) : SizedBox(height: spacing),
        );
      }
      final button = _buildActionButton(
        context: context,
        song: song,
        action: action,
        actionPadding: actionPadding,
        actionRadius: actionRadius,
        actionIconSize: actionIconSize,
        inactiveBg: inactiveBg,
        inactiveBorder: inactiveBorder,
        albumColor: albumColor,
        accentBlend: accentBlend,
        hasAlbumTint: hasAlbumTint,
        immersiveActions: immersiveActions,
        lyricsMode: lyricsMode,
      );
      buttons.add(
        widget.layoutProfile == null
            ? button
            : SizedBox.square(
                dimension: layoutExtent,
                child: Center(
                  child: Transform.scale(
                    scale: actionScale,
                    transformHitTests: false,
                    child: button,
                  ),
                ),
              ),
      );
    }
    if (buttons.isEmpty) return const SizedBox.shrink();
    if (compact) {
      return Row(mainAxisSize: MainAxisSize.min, children: buttons);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: buttons,
    );
  }

  Widget _buildActionButton({
    required BuildContext context,
    required Song song,
    required PlayerActionButton action,
    required EdgeInsets actionPadding,
    required double actionRadius,
    required double actionIconSize,
    required Color inactiveBg,
    required Color inactiveBorder,
    required Color? albumColor,
    required double accentBlend,
    required bool hasAlbumTint,
    required bool immersiveActions,
    required bool lyricsMode,
  }) {
    switch (action) {
      // ponytail: none is filtered out by _buildSideButtons; unreachable here.
      case PlayerActionButton.none:
        return const SizedBox.shrink();
      case PlayerActionButton.lyrics:
        return TutorialTargetAnchor(
          target: TutorialTarget.playerLyrics,
          child: _buildLyricsButton(
            context: context,
            actionPadding: actionPadding,
            actionRadius: actionRadius,
            actionIconSize: actionIconSize,
            inactiveBg: inactiveBg,
            inactiveBorder: inactiveBorder,
            albumColor: albumColor,
            accentBlend: accentBlend,
            hasAlbumTint: hasAlbumTint,
            lyricsMode: lyricsMode,
          ),
        );
      case PlayerActionButton.favorites:
        if (song.isExternal) {
          return SizedBox(
            width: actionIconSize + actionPadding.horizontal,
            height: actionIconSize + actionPadding.vertical,
          );
        }
        return _buildFavoritesButton(
          song: song,
          actionPadding: actionPadding,
          actionRadius: actionRadius,
          actionIconSize: actionIconSize,
          inactiveBg: inactiveBg,
          albumColor: albumColor,
          accentBlend: accentBlend,
          hasAlbumTint: hasAlbumTint,
        );
      case PlayerActionButton.visualizer:
        return _buildVisualizerButton(
          context: context,
          actionPadding: actionPadding,
          actionRadius: actionRadius,
          actionIconSize: actionIconSize,
          inactiveBg: inactiveBg,
          inactiveBorder: inactiveBorder,
          albumColor: albumColor,
          accentBlend: accentBlend,
          hasAlbumTint: hasAlbumTint,
        );
      case PlayerActionButton.ratings:
        if (song.isExternal) {
          return SizedBox(
            width: actionIconSize + actionPadding.horizontal,
            height: actionIconSize + actionPadding.vertical,
          );
        }
        return _buildRatingsButton(
          song: song,
          actionPadding: actionPadding,
          actionRadius: actionRadius,
          actionIconSize: actionIconSize,
          inactiveBg: inactiveBg,
          inactiveBorder: inactiveBorder,
          albumColor: albumColor,
          accentBlend: accentBlend,
        );
      case PlayerActionButton.queue:
        return TutorialTargetAnchor(
          target: TutorialTarget.playerQueue,
          child: _buildQueueButton(
            context: context,
            actionPadding: actionPadding,
            actionRadius: actionRadius,
            actionIconSize: actionIconSize,
            inactiveBg: inactiveBg,
            inactiveBorder: inactiveBorder,
            albumColor: albumColor,
            accentBlend: accentBlend,
            hasAlbumTint: hasAlbumTint,
          ),
        );
      case PlayerActionButton.sleepTimer:
        return _buildSleepTimerButton(
          context: context,
          actionPadding: actionPadding,
          actionRadius: actionRadius,
          actionIconSize: actionIconSize,
          inactiveBg: inactiveBg,
          inactiveBorder: inactiveBorder,
        );
      case PlayerActionButton.share:
        return _buildShareButton(
          song: song,
          actionPadding: actionPadding,
          actionRadius: actionRadius,
          actionIconSize: actionIconSize,
          inactiveBg: inactiveBg,
          inactiveBorder: inactiveBorder,
        );
      case PlayerActionButton.usbVolume:
        return _buildUsbVolumeButton(
          actionPadding: actionPadding,
          actionRadius: actionRadius,
          actionIconSize: actionIconSize,
          inactiveBg: inactiveBg,
          inactiveBorder: inactiveBorder,
        );
      case PlayerActionButton.equalizer:
        return _buildEqualizerButton(
          context: context,
          actionPadding: actionPadding,
          actionRadius: actionRadius,
          actionIconSize: actionIconSize,
          inactiveBg: inactiveBg,
          inactiveBorder: inactiveBorder,
        );
      case PlayerActionButton.volume:
        return _buildVolumeButton(
          context: context,
          actionPadding: actionPadding,
          actionRadius: actionRadius,
          actionIconSize: actionIconSize,
          inactiveBg: inactiveBg,
          inactiveBorder: inactiveBorder,
        );
      case PlayerActionButton.cast:
        return _buildCastButton(
          context: context,
          actionPadding: actionPadding,
          actionRadius: actionRadius,
          actionIconSize: actionIconSize,
          inactiveBg: inactiveBg,
          inactiveBorder: inactiveBorder,
        );
    }
  }

  Widget _buildLyricsButton({
    required BuildContext context,
    required EdgeInsets actionPadding,
    required double actionRadius,
    required double actionIconSize,
    required Color inactiveBg,
    required Color inactiveBorder,
    required Color? albumColor,
    required double accentBlend,
    required bool hasAlbumTint,
    required bool lyricsMode,
  }) {
    final lyricsActiveBg = hasAlbumTint
        ? albumAccent(albumColor!, accentBlend).withValues(alpha: 0.28)
        : AppColors.accent.withValues(alpha: 0.28);
    final lyricsActiveBorder = hasAlbumTint
        ? albumAccent(albumColor!, accentBlend).withValues(alpha: 0.45)
        : AppColors.accent.withValues(alpha: 0.45);
    final lyricsActiveColor = hasAlbumTint
        ? albumAccent(albumColor!, accentBlend)
        : AppColors.accent;

    return Tooltip(
      message: lyricsMode ? l10n.hideLyrics : l10n.showLyrics,
      child: GestureDetector(
        onTap: () {
          widget.onToggleLyrics();
          if (!lyricsMode) {
            ref
                .read(tutorialProvider.notifier)
                .onAction(TutorialAction.lyricsOpened);
          }
        },
        child: Container(
          padding: actionPadding,
          decoration: widget.compact
              ? null
              : BoxDecoration(
                  color: lyricsMode ? lyricsActiveBg : inactiveBg,
                  borderRadius: BorderRadius.circular(actionRadius),
                  border: Border.all(
                    color: lyricsMode ? lyricsActiveBorder : inactiveBorder,
                  ),
                ),
          child: Icon(
            lyricsMode
                ? Icons.keyboard_arrow_down_rounded
                : LucideIcons.fileText,
            color: widget.compact && lyricsMode
                ? lyricsActiveColor
                : Colors.white.withValues(alpha: 0.96),
            size: actionIconSize,
          ),
        ),
      ),
    );
  }

  Widget _buildFavoritesButton({
    required Song song,
    required EdgeInsets actionPadding,
    required double actionRadius,
    required double actionIconSize,
    required Color inactiveBg,
    required Color? albumColor,
    required double accentBlend,
    required bool hasAlbumTint,
  }) {
    return FutureBuilder<bool>(
      future: widget.favoritesService.isFavorite(song.id),
      builder: (context, snapshot) {
        final isFavorite = snapshot.data ?? false;
        return GestureDetector(
          onTap: () async {
            final newState = await widget.favoritesService.toggleFavorite(
              song.id,
            );
            setState(() {});
            widget.playerService.refreshNotificationState();
            if (context.mounted) {
              ScaffoldMessenger.of(context).showFlickSnackBar(
                SnackBar(
                  content: Text(
                    newState
                        ? l10n.addedToFavorites
                        : l10n.removedFromFavorites3,
                  ),
                  duration: const Duration(seconds: 1),
                ),
              );
            }
          },
          child: Container(
            padding: actionPadding,
            decoration: widget.compact
                ? null
                : BoxDecoration(
                    color: isFavorite
                        ? (hasAlbumTint
                              ? albumAccent(
                                  albumColor!,
                                  accentBlend,
                                ).withValues(alpha: 0.25)
                              : Colors.red.withValues(alpha: 0.25))
                        : inactiveBg,
                    borderRadius: BorderRadius.circular(actionRadius),
                  ),
            child: Icon(
              isFavorite ? Icons.favorite : Icons.favorite_border,
              color: isFavorite
                  ? (hasAlbumTint
                        ? albumAccent(albumColor!, accentBlend)
                        : Colors.red)
                  : Colors.white.withValues(alpha: 0.9),
              size: actionIconSize,
            ),
          ),
        );
      },
    );
  }

  Widget _buildVisualizerButton({
    required BuildContext context,
    required EdgeInsets actionPadding,
    required double actionRadius,
    required double actionIconSize,
    required Color inactiveBg,
    required Color inactiveBorder,
    required Color? albumColor,
    required double accentBlend,
    required bool hasAlbumTint,
  }) {
    final isVisMode = widget.isVisualizationMode;
    final visActiveBg = hasAlbumTint
        ? albumAccent(albumColor!, accentBlend).withValues(alpha: 0.28)
        : AppColors.accent.withValues(alpha: 0.28);
    final visActiveBorder = hasAlbumTint
        ? albumAccent(albumColor!, accentBlend).withValues(alpha: 0.45)
        : AppColors.accent.withValues(alpha: 0.45);
    final visActiveColor = hasAlbumTint
        ? albumAccent(albumColor!, accentBlend)
        : AppColors.accent;

    return Tooltip(
      message: isVisMode ? l10n.hideVisualizer : l10n.showVisualizer,
      child: GestureDetector(
        onTap: () => widget.onToggleVisualization(!isVisMode),
        child: Container(
          padding: actionPadding,
          decoration: widget.compact
              ? null
              : BoxDecoration(
                  color: isVisMode ? visActiveBg : inactiveBg,
                  borderRadius: BorderRadius.circular(actionRadius),
                  border: Border.all(
                    color: isVisMode ? visActiveBorder : inactiveBorder,
                  ),
                ),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Icon(
                Icons.graphic_eq_rounded,
                color: widget.compact && isVisMode
                    ? visActiveColor
                    : Colors.white.withValues(alpha: 0.96),
                size: actionIconSize,
              ),
              if (widget.visualizerUnavailable)
                Positioned(
                  right: -4,
                  bottom: -4,
                  child: Container(
                    padding: const EdgeInsets.all(1.5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.lock_rounded,
                      size: actionIconSize * 0.45,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRatingsButton({
    required Song song,
    required EdgeInsets actionPadding,
    required double actionRadius,
    required double actionIconSize,
    required Color inactiveBg,
    required Color inactiveBorder,
    required Color? albumColor,
    required double accentBlend,
  }) {
    final ratings = ref.watch(ratingProvider);
    final currentRating = ratings[song.id] ?? 0;

    return RatingButton(
      currentRating: currentRating,
      onRatingChanged: (rating) {
        if (rating == 0) {
          ref.read(ratingProvider.notifier).removeRating(song.id);
        } else {
          ref.read(ratingProvider.notifier).setRating(song.id, rating);
        }
        setState(() {});
      },
      iconSize: actionIconSize,
      padding: actionPadding,
      borderRadius: actionRadius,
      albumColor: albumColor,
      accentBlend: accentBlend,
      inactiveBg: inactiveBg,
      inactiveBorder: inactiveBorder,
      flat: widget.compact,
    );
  }

  Widget _buildQueueButton({
    required BuildContext context,
    required EdgeInsets actionPadding,
    required double actionRadius,
    required double actionIconSize,
    required Color inactiveBg,
    required Color inactiveBorder,
    required Color? albumColor,
    required double accentBlend,
    required bool hasAlbumTint,
  }) {
    return Tooltip(
      message: l10n.englishForFilipino.queue,
      child: GestureDetector(
        onTap: () => widget.onOpenQueue(context),
        child: Container(
          padding: actionPadding,
          decoration: widget.compact
              ? null
              : BoxDecoration(
                  color: inactiveBg,
                  borderRadius: BorderRadius.circular(actionRadius),
                  border: Border.all(color: inactiveBorder),
                ),
          child: Icon(
            LucideIcons.listMusic,
            color: Colors.white.withValues(alpha: 0.96),
            size: actionIconSize,
          ),
        ),
      ),
    );
  }

  Widget _buildSleepTimerButton({
    required BuildContext context,
    required EdgeInsets actionPadding,
    required double actionRadius,
    required double actionIconSize,
    required Color inactiveBg,
    required Color inactiveBorder,
  }) {
    return Tooltip(
      message: l10n.sleepTimer,
      child: GestureDetector(
        onTap: () => SleepTimerBottomSheet.show(context, widget.playerService),
        child: Container(
          padding: actionPadding,
          decoration: widget.compact
              ? null
              : BoxDecoration(
                  color: inactiveBg,
                  borderRadius: BorderRadius.circular(actionRadius),
                  border: Border.all(color: inactiveBorder),
                ),
          child: Icon(
            LucideIcons.moonStar,
            color: Colors.white.withValues(alpha: 0.96),
            size: actionIconSize,
          ),
        ),
      ),
    );
  }

  Widget _buildShareButton({
    required Song song,
    required EdgeInsets actionPadding,
    required double actionRadius,
    required double actionIconSize,
    required Color inactiveBg,
    required Color inactiveBorder,
  }) {
    return Tooltip(
      message: l10n.share,
      child: GestureDetector(
        onTap: () {
          showModalBottomSheet(
            useRootNavigator: true,
            context: context,
            backgroundColor: Colors.transparent,
            isScrollControlled: true,
            builder: (_) => ShareBottomSheet(song: song),
          );
        },
        child: Container(
          padding: actionPadding,
          decoration: widget.compact
              ? null
              : BoxDecoration(
                  color: inactiveBg,
                  borderRadius: BorderRadius.circular(actionRadius),
                  border: Border.all(color: inactiveBorder),
                ),
          child: Icon(
            LucideIcons.share2,
            color: Colors.white.withValues(alpha: 0.96),
            size: actionIconSize,
          ),
        ),
      ),
    );
  }

  Widget _buildUsbVolumeButton({
    required EdgeInsets actionPadding,
    required double actionRadius,
    required double actionIconSize,
    required Color inactiveBg,
    required Color inactiveBorder,
  }) {
    final enginePref = ref.watch(audioEnginePreferenceProvider);
    final isIsochronous = enginePref.when(
      data: (e) => e == AudioEnginePreference.isochronousUsb,
      loading: () => false,
      error: (_, _) => false,
    );

    if (!isIsochronous) {
      return SizedBox(
        width: actionIconSize + actionPadding.horizontal,
        height: actionIconSize + actionPadding.vertical,
      );
    }

    return Tooltip(
      message: l10n.usbVolume,
      child: Builder(
        builder: (buttonContext) => GestureDetector(
          onTap: () => widget.onShowUsbVolumePopup(buttonContext),
          child: Container(
            padding: actionPadding,
            decoration: widget.compact
                ? null
                : BoxDecoration(
                    color: inactiveBg,
                    borderRadius: BorderRadius.circular(actionRadius),
                    border: Border.all(color: inactiveBorder),
                  ),
            child: Icon(
              LucideIcons.volume2,
              color: Colors.white.withValues(alpha: 0.96),
              size: actionIconSize,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEqualizerButton({
    required BuildContext context,
    required EdgeInsets actionPadding,
    required double actionRadius,
    required double actionIconSize,
    required Color inactiveBg,
    required Color inactiveBorder,
  }) {
    return Tooltip(
      message: l10n.equalizer,
      child: GestureDetector(
        onTap: () {
          Navigator.of(context).push(
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) =>
                  const EqualizerScreen(),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                    if (AppConstants.animationNormal == Duration.zero) {
                      return child;
                    }
                    final curvedAnimation = CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    );
                    return SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0.12, 0.0),
                        end: Offset.zero,
                      ).animate(curvedAnimation),
                      child: FadeTransition(
                        opacity: curvedAnimation,
                        child: child,
                      ),
                    );
                  },
              transitionDuration: AppConstants.animationNormal,
            ),
          );
        },
        child: Container(
          padding: actionPadding,
          decoration: widget.compact
              ? null
              : BoxDecoration(
                  color: inactiveBg,
                  borderRadius: BorderRadius.circular(actionRadius),
                  border: Border.all(color: inactiveBorder),
                ),
          child: Icon(
            LucideIcons.slidersHorizontal,
            color: Colors.white.withValues(alpha: 0.96),
            size: actionIconSize,
          ),
        ),
      ),
    );
  }

  Widget _buildVolumeButton({
    required BuildContext context,
    required EdgeInsets actionPadding,
    required double actionRadius,
    required double actionIconSize,
    required Color inactiveBg,
    required Color inactiveBorder,
  }) {
    return Tooltip(
      message: l10n.volume,
      child: GestureDetector(
        onTap: () => VolumeBottomSheet.show(context, widget.playerService),
        child: Container(
          padding: actionPadding,
          decoration: widget.compact
              ? null
              : BoxDecoration(
                  color: inactiveBg,
                  borderRadius: BorderRadius.circular(actionRadius),
                  border: Border.all(color: inactiveBorder),
                ),
          child: Icon(
            LucideIcons.volume,
            color: Colors.white.withValues(alpha: 0.96),
            size: actionIconSize,
          ),
        ),
      ),
    );
  }

  Widget _buildCastButton({
    required BuildContext context,
    required EdgeInsets actionPadding,
    required double actionRadius,
    required double actionIconSize,
    required Color inactiveBg,
    required Color inactiveBorder,
  }) {
    final isCasting = ref.watch(isCastingProvider);
    return Tooltip(
      message: isCasting ? l10n.castingTapToManage : l10n.cast,
      child: GestureDetector(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const CastingSettingsScreen()),
        ),
        child: Container(
          padding: actionPadding,
          decoration: widget.compact
              ? null
              : BoxDecoration(
                  color: isCasting
                      ? AppColors.accent.withValues(alpha: 0.28)
                      : inactiveBg,
                  borderRadius: BorderRadius.circular(actionRadius),
                  border: Border.all(
                    color: isCasting
                        ? AppColors.accent.withValues(alpha: 0.45)
                        : inactiveBorder,
                  ),
                ),
          child: Icon(
            LucideIcons.cast,
            color: isCasting
                ? AppColors.accent
                : Colors.white.withValues(alpha: 0.96),
            size: actionIconSize,
          ),
        ),
      ),
    );
  }
}
