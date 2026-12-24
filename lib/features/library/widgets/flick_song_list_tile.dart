import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/adaptive_color_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/flick_outline.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/responsive.dart';
import '../../../l10n/l10n.dart';
import '../../../models/song.dart';
import '../../../widgets/common/cached_image_widget.dart';
import '../../../widgets/common/flick_artwork_placeholder.dart';
import '../../../widgets/common/offline_download_badge.dart';

/// Flick's gradient card row used by the Songs library and shared browsers.
class FlickSongListTile extends StatelessWidget {
  const FlickSongListTile({
    super.key,
    required this.song,
    required this.isSelected,
    required this.isSelectionMode,
    required this.isMultiSelected,
    required this.onTap,
    this.onLongPress,
    this.subtitle,
    this.trailingText,
    this.leadingIcon,
    this.trailing,
  });

  final Song song;
  final bool isSelected;
  final bool isSelectionMode;
  final bool isMultiSelected;
  final Future<void> Function() onTap;
  final VoidCallback? onLongPress;

  /// Overrides the default `artist • FORMAT` metadata line.
  final String? subtitle;

  /// Overrides the default formatted duration, or hides it when empty.
  final String? trailingText;

  /// Replaces artwork with a type icon (for non-track remote entries).
  final IconData? leadingIcon;

  /// Extra trailing controls, such as a remote-root checkbox.
  final Widget? trailing;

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
    final subtitleText =
        subtitle ?? '${song.artist} • ${song.fileType.toUpperCase()}';
    final resolvedTrailingText = trailingText ?? song.formattedDuration;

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
                  child: leadingIcon != null
                      ? ColoredBox(
                          color: AppColors.surface,
                          child: Icon(
                            leadingIcon,
                            size: 22,
                            color: context.adaptiveTextSecondary,
                          ),
                        )
                      : CachedImageWidget(
                          imagePath: song.albumArt,
                          audioSourcePath: song.filePath,
                          fit: BoxFit.cover,
                          useThumbnail: true,
                          thumbnailWidth: 92,
                          thumbnailHeight: 92,
                          placeholder: const ColoredBox(
                            color: AppColors.surface,
                            child: FlickArtworkPlaceholder(
                              size: 22,
                              opacity: 0.9,
                            ),
                          ),
                          errorWidget: const ColoredBox(
                            color: AppColors.surface,
                            child: FlickArtworkPlaceholder(
                              size: 22,
                              opacity: 0.9,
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
                      song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: titleStyle,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitleText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: subtitleStyle,
                    ),
                  ],
                ),
              ),
              OfflineDownloadBadge(
                song: song,
                enabled:
                    leadingIcon == null || leadingIcon == LucideIcons.music2,
              ),
              if (resolvedTrailingText.isNotEmpty) ...[
                const SizedBox(width: AppConstants.spacingSm),
                Text(resolvedTrailingText, style: durationStyle),
              ],
              if (trailing != null) ...[
                const SizedBox(width: AppConstants.spacingXs),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Swipe-to-queue (left) and swipe-to-favorite (right) wrapper for list rows.
class FlickQueueSwipeListItem extends StatefulWidget {
  const FlickQueueSwipeListItem({
    super.key,
    required this.child,
    required this.onQueued,
    required this.onFavorited,
    this.swipeActionsEnabled = false,
  });

  final Widget child;
  final Future<void> Function() onQueued;
  final Future<void> Function() onFavorited;
  final bool swipeActionsEnabled;

  @override
  State<FlickQueueSwipeListItem> createState() =>
      _FlickQueueSwipeListItemState();
}

class _FlickQueueSwipeListItemState extends State<FlickQueueSwipeListItem> {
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
                        const Icon(
                          Icons.queue_music_rounded,
                          color: AppColors.accent,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          context.l10n.addToQueue2,
                          style: const TextStyle(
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
