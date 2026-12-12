import 'package:flutter/material.dart';
import 'package:flick/features/player/widgets/album_color_helpers.dart';
import 'package:flick/features/player/widgets/diffuse_wallpaper_background.dart';
import 'package:flick/models/song.dart';
import 'package:flick/widgets/common/cached_image_widget.dart';
import 'package:flick/widgets/common/flick_artwork_placeholder.dart';

/// Fitted portrait artwork above the bowed edge of the Fluid background.
class PortraitApertureBackground extends StatelessWidget {
  const PortraitApertureBackground({
    super.key,
    required this.song,
    required this.albumColor,
    required this.backgroundBlend,
  });

  static const double _curveSideFraction = 0.50;
  static const double _curveCenterFraction = 0.58;
  static const int _fluidTextureDimension = 420;

  static const Key artworkPanelKey = ValueKey('portrait-aperture-artwork');
  static const Key lowerPanelKey = ValueKey('portrait-aperture-lower-panel');

  final Song song;
  final Color? albumColor;
  final double backgroundBlend;

  @override
  Widget build(BuildContext context) {
    final hasAlbumTint = albumColor != null && backgroundBlend > 0;
    final base = hasAlbumTint
        ? albumSurface(albumColor!, backgroundBlend)
        : const Color(0xFF141518);
    final scrimBase = hasAlbumTint
        ? albumSurface(albumColor!, backgroundBlend * 0.5)
        : const Color(0xFF07080A);

    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          if (!size.isFinite || size.isEmpty) {
            return const SizedBox.shrink();
          }
          final lowerPanelTop = size.height * _curveSideFraction;
          final artworkHeight = size.height * _curveCenterFraction;
          final curveDepth = artworkHeight - lowerPanelTop;
          return Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                top: lowerPanelTop,
                left: 0,
                right: 0,
                bottom: 0,
                child: KeyedSubtree(
                  key: lowerPanelKey,
                  child: _buildLowerPanel(base, scrimBase),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: artworkHeight,
                child: ClipPath(
                  key: artworkPanelKey,
                  clipper: _ApertureClipper(curveDepth),
                  child: _buildArtworkPanel(base),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildArtworkPanel(Color base) {
    const placeholder = Center(
      child: FlickArtworkPlaceholder(size: 96, opacity: 0.35),
    );
    final hasArtwork = song.albumArt != null || song.filePath != null;
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(base, Colors.white, 0.06)!,
                base,
                Color.lerp(base, Colors.black, 0.22)!,
              ],
              stops: const [0.0, 0.62, 1.0],
            ),
          ),
        ),
        if (hasArtwork)
          CachedImageWidget(
            imagePath: song.albumArt,
            audioSourcePath: song.filePath,
            fit: BoxFit.cover,
            placeholder: placeholder,
            errorWidget: placeholder,
          )
        else
          placeholder,
        // Protects the top chrome from bright covers without dimming the
        // artwork's focal area.
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.34),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.28],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLowerPanel(Color base, Color scrimBase) {
    return Stack(
      fit: StackFit.expand,
      children: [
        DiffuseWallpaperBackground(
          maxTextureDimension: _fluidTextureDimension,
          fallback: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  base,
                  Color.lerp(base, Colors.black, 0.22)!,
                  Color.lerp(base, Colors.black, 0.46)!,
                ],
                stops: const [0.0, 0.55, 1.0],
              ),
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                scrimBase.withValues(alpha: 0.3),
                scrimBase.withValues(alpha: 0.62),
                scrimBase.withValues(alpha: 0.9),
              ],
              stops: const [0.0, 0.55, 1.0],
            ),
          ),
        ),
      ],
    );
  }
}

Path _apertureEdge(Size size, double depth) {
  final sides = size.height - depth;
  return Path()
    ..moveTo(0, sides)
    ..quadraticBezierTo(size.width / 2, size.height + depth, size.width, sides);
}

class _ApertureClipper extends CustomClipper<Path> {
  const _ApertureClipper(this.depth);

  final double depth;

  @override
  Path getClip(Size size) {
    return _apertureEdge(size, depth)
      ..lineTo(size.width, 0)
      ..lineTo(0, 0)
      ..close();
  }

  @override
  bool shouldReclip(_ApertureClipper oldClipper) => depth != oldClipper.depth;
}
