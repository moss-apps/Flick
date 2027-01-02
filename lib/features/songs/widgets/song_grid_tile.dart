import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/adaptive_color_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/flick_outline.dart';
import '../../../core/utils/album_grid_layout.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../models/song.dart';
import '../../../widgets/common/cached_image_widget.dart';
import '../../../widgets/common/flick_artwork_placeholder.dart';
import '../../../widgets/common/offline_download_badge.dart';

/// Square-artwork tile used by the individual-song grid.
///
/// The tile fills exactly [cardWidth] horizontally and relies on the grid's
/// measured [AlbumGridLayout.textSectionHeight] for its vertical extent.
class FlickSongGridTile extends StatelessWidget {
  const FlickSongGridTile({
    super.key,
    required this.song,
    required this.cardWidth,
    required this.isSelected,
    required this.isSelectionMode,
    required this.isMultiSelected,
    required this.onTap,
    this.onLongPress,
    this.subtitle,
    this.leadingIcon,
    this.trailing,
  });

  final Song song;
  final double cardWidth;
  final bool isSelected;
  final bool isSelectionMode;
  final bool isMultiSelected;
  final Future<void> Function() onTap;
  final VoidCallback? onLongPress;

  /// Overrides the default artist line (for remote/browser entries).
  final String? subtitle;

  /// Replaces artwork with a type icon (for non-track remote entries).
  final IconData? leadingIcon;

  /// Extra control overlaid on the artwork, such as a remote-root checkbox.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleSmall?.copyWith(
      color: context.adaptiveTextPrimary,
      fontWeight: FontWeight.w600,
    );
    final subtitleStyle = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: context.adaptiveTextSecondary);
    final highlighted = isSelected || isMultiSelected;
    final subtitleText = subtitle ?? song.artist;
    final devicePixelRatio = MediaQuery.of(context).devicePixelRatio;
    final artworkTargetWidth = (cardWidth * devicePixelRatio).round();
    final showSelectionBadge = isSelectionMode || isMultiSelected;

    return RepaintBoundary(
      child: Semantics(
        button: true,
        selected: highlighted,
        label: '${song.title}, $subtitleText',
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
            onTap: () async {
              AppHaptics.tap();
              await onTap();
            },
            onLongPress: onLongPress,
            child: AnimatedContainer(
              duration: AppConstants.animationFast,
              decoration: BoxDecoration(
                color: highlighted
                    ? AppColors.surfaceLight.withValues(alpha: 0.32)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(AppConstants.radiusLg),
              ),
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                border: Border.all(
                  color: highlighted
                      ? AppColors.accent.withValues(alpha: 0.38)
                      : Colors.transparent,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AspectRatio(
                    aspectRatio: 1,
                    child: _SongGridArtwork(
                      song: song,
                      artworkTargetWidth: artworkTargetWidth,
                      leadingIcon: leadingIcon,
                      highlighted: highlighted,
                      showSelectionBadge: showSelectionBadge,
                      isMultiSelected: isMultiSelected,
                      trailing: trailing,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppConstants.spacingSm,
                      AppConstants.spacingMd,
                      AppConstants.spacingSm,
                      AppConstants.spacingSm,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          song.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: titleStyle,
                        ),
                        const SizedBox(height: AlbumGridLayout.lineGap),
                        Text(
                          subtitleText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: subtitleStyle,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SongGridArtwork extends StatelessWidget {
  const _SongGridArtwork({
    required this.song,
    required this.artworkTargetWidth,
    required this.leadingIcon,
    required this.highlighted,
    required this.showSelectionBadge,
    required this.isMultiSelected,
    required this.trailing,
  });

  final Song song;
  final int artworkTargetWidth;
  final IconData? leadingIcon;
  final bool highlighted;
  final bool showSelectionBadge;
  final bool isMultiSelected;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppConstants.radiusLg);
    final fallback = ColoredBox(
      color: AppColors.surface,
      child: FlickArtworkPlaceholder(
        size: (artworkTargetWidth / MediaQuery.devicePixelRatioOf(context))
            .clamp(18.0, 40.0),
        opacity: 0.9,
      ),
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.16),
                blurRadius: 14,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: leadingIcon != null
                ? ColoredBox(
                    color: AppColors.surface,
                    child: Icon(
                      leadingIcon,
                      size: 28,
                      color: context.adaptiveTextSecondary,
                    ),
                  )
                : CachedImageWidget(
                    imagePath: song.albumArt,
                    audioSourcePath: song.filePath,
                    fit: BoxFit.cover,
                    useThumbnail: true,
                    thumbnailWidth: artworkTargetWidth,
                    thumbnailHeight: artworkTargetWidth,
                    placeholder: fallback,
                    errorWidget: fallback,
                  ),
          ),
        ),
        if (highlighted)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.72),
                    width: 1.6,
                  ),
                ),
              ),
            ),
          ),
        if (leadingIcon == null || leadingIcon == LucideIcons.music2)
          Positioned(
            left: AppConstants.spacingXs,
            bottom: AppConstants.spacingXs,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.42),
                  shape: BoxShape.circle,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: OfflineDownloadBadge(
                    song: song,
                    iconSize: 13,
                    onDarkBackground: true,
                  ),
                ),
              ),
            ),
          ),
        if (showSelectionBadge)
          Positioned(
            top: AppConstants.spacingXs,
            right: AppConstants.spacingXs,
            child: IgnorePointer(
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: isMultiSelected
                      ? AppColors.accent
                      : Colors.black.withValues(alpha: 0.4),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isMultiSelected
                        ? AppColors.accent
                        : context.flickOutlineColor(Colors.white70),
                    width: 1.4,
                  ),
                ),
                child: isMultiSelected
                    ? const Icon(
                        LucideIcons.check,
                        size: 14,
                        color: Colors.white,
                      )
                    : null,
              ),
            ),
          ),
        if (trailing != null)
          Positioned(
            right: AppConstants.spacingXs,
            bottom: AppConstants.spacingXs,
            child: Material(
              color: Colors.black.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              child: trailing!,
            ),
          ),
      ],
    );
  }
}
