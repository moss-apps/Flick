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
  static const double _artworkCurveDepthFactor =
      _curveCenterFraction - _curveSideFraction;
  static const int _fluidTextureDimension = 420;

  static const Key artworkPanelKey = ValueKey('portrait-aperture-artwork');
  static const Key lowerPanelKey = ValueKey('portrait-aperture-lower-panel');

  /// Window-relative rectangle occupied by the aperture artwork panel.
  static Rect artworkRectFor(Size window) {
    return Rect.fromLTWH(
      0,
      0,
      window.width,
      window.height * _curveCenterFraction,
    );
  }

  /// Depth of the bowed lower edge at rest.
  static double artworkCurveDepthFor(Size window) {
    return window.height * _artworkCurveDepthFactor;
  }

  /// Whether [position] lands on the visible artwork rather than the Fluid
  /// field exposed by the curve's cut corners.
  static bool isArtworkTap(Size window, Offset position) {
    final rect = artworkRectFor(window);
    if (!rect.contains(position)) return false;
    return _apertureClipPath(
      rect.size,
      artworkCurveDepthFor(window),
    ).contains(position - rect.topLeft);
  }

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

Path _apertureClipPath(Size size, double depth) {
  return _apertureEdge(size, depth)
    ..lineTo(size.width, 0)
    ..lineTo(0, 0)
    ..close();
}

class _ApertureClipper extends CustomClipper<Path> {
  const _ApertureClipper(this.depth);

  final double depth;

  @override
  Path getClip(Size size) => _apertureClipPath(size, depth);

  @override
  bool shouldReclip(_ApertureClipper oldClipper) => depth != oldClipper.depth;
}

/// Full-screen flight for the portrait aperture artwork.
///
/// Expanding grows the clipped cover from the aperture to the window while the
/// bowed edge straightens. Collapsing runs the same route in reverse.
class PortraitArtworkFlight extends StatelessWidget {
  const PortraitArtworkFlight({
    super.key,
    required this.song,
    required this.from,
    required this.to,
    required this.curveDepth,
    required this.expanding,
    required this.onCompleted,
    this.albumColor,
    this.backgroundBlend = 0,
    this.decodeWidth,
    this.decodeHeight,
    this.duration = const Duration(milliseconds: 320),
  });

  final Song song;
  final Rect from;
  final Rect to;

  /// Depth of the bowed edge when the flight is at the aperture size.
  final double curveDepth;
  final bool expanding;
  final VoidCallback onCompleted;
  final Color? albumColor;
  final double backgroundBlend;

  /// Fixed physical decode box for the whole flight.
  final int? decodeWidth;
  final int? decodeHeight;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final hasAlbumTint = albumColor != null && backgroundBlend > 0;
    final light = hasAlbumTint
        ? albumSurface(albumColor!, (backgroundBlend * 1.55).clamp(0.0, 0.39))
        : const Color(0xFF29343A);
    final surface = Color.lerp(const Color(0xFF101419), light, 0.48)!;
    final gradientBase = hasAlbumTint
        ? albumSurface(albumColor!, backgroundBlend)
        : const Color(0xFF121212);
    final placeholder = ColoredBox(
      color: surface,
      child: const Center(
        child: FlickArtworkPlaceholder(size: 88, opacity: 0.36),
      ),
    );

    return AbsorbPointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: 1),
        duration: duration,
        curve: expanding ? Curves.easeOutCubic : Curves.easeInCubic,
        onEnd: onCompleted,
        builder: (context, progress, _) {
          final full = expanding ? progress : 1 - progress;
          final rect = Rect.lerp(from, to, progress)!;
          final depth = curveDepth * (1 - full);
          return Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fromRect(
                rect: rect,
                child: ClipPath(
                  clipper: _PortraitFlightClipper(depth),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CachedImageWidget(
                        imagePath: song.albumArt,
                        audioSourcePath: song.filePath,
                        fit: BoxFit.cover,
                        useThumbnail:
                            decodeWidth != null && decodeHeight != null,
                        thumbnailWidth: decodeWidth,
                        thumbnailHeight: decodeHeight,
                        placeholder: placeholder,
                        errorWidget: placeholder,
                      ),
                      IgnorePointer(
                        child: Opacity(
                          opacity: (1 - full).clamp(0.0, 1.0),
                          child: const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0x57000000), Colors.transparent],
                                stops: [0.0, 0.28],
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (full > 0)
                        IgnorePointer(
                          child: Opacity(
                            opacity: full.clamp(0.0, 1.0),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    gradientBase.withValues(alpha: 0.3),
                                    gradientBase.withValues(alpha: 0.25),
                                    gradientBase.withValues(alpha: 0.2),
                                    gradientBase.withValues(alpha: 0.15),
                                    gradientBase.withValues(alpha: 0.08),
                                    Colors.transparent,
                                  ],
                                  stops: const [0.0, 0.2, 0.4, 0.6, 0.8, 1.0],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PortraitFlightClipper extends CustomClipper<Path> {
  const _PortraitFlightClipper(this.depth);

  final double depth;

  @override
  Path getClip(Size size) => _apertureClipPath(size, depth);

  @override
  bool shouldReclip(_PortraitFlightClipper oldClipper) =>
      depth != oldClipper.depth;
}
