import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/features/player/widgets/album_color_helpers.dart';
import 'package:flick/features/player/widgets/diffuse_wallpaper_background.dart';
import 'package:flick/models/song.dart';
import 'package:flick/widgets/common/animated_album_art.dart';
import 'package:flick/widgets/common/cached_image_widget.dart';
import 'package:flick/widgets/common/flick_artwork_placeholder.dart';

/// Resolved geometry of the portrait aperture artwork and Fluid field.
class PortraitApertureGeometry {
  const PortraitApertureGeometry._({
    required this.windowSize,
    required this.artworkHeight,
    required this.lowerPanelTop,
    required this.curveDepth,
  });

  static const double preferredArtworkFraction = 0.58;
  static const double sideFraction = 0.50;
  static const double metadataClearance = 16.0;

  /// Resolves the aperture geometry for [window].
  ///
  /// The artwork keeps its preferred 58% height when there is room. When the
  /// rendered metadata starts too close to the preferred boundary, the deepest
  /// curve point is raised to leave [metadataClearance] before the metadata.
  factory PortraitApertureGeometry.resolve(Size window, {double? metadataTop}) {
    final preferredHeight = window.height * preferredArtworkFraction;
    var artworkHeight = preferredHeight;
    if (metadataTop != null && metadataTop.isFinite) {
      final available = metadataTop - metadataClearance;
      if (available < artworkHeight) {
        artworkHeight = available.clamp(0.0, preferredHeight);
      }
    }
    return PortraitApertureGeometry.fromArtworkHeight(window, artworkHeight);
  }

  /// Builds geometry for an already-resolved [artworkHeight].
  ///
  /// The lower panel stays at its original top while the artwork is at least
  /// half the window height, so capsule/metadata transitions do not resize the
  /// native diffuse texture. The curve simply becomes shallower from the
  /// bottom up to the new artwork boundary.
  factory PortraitApertureGeometry.fromArtworkHeight(
    Size window,
    double artworkHeight,
  ) {
    final preferredHeight = window.height * preferredArtworkFraction;
    final height = artworkHeight.clamp(0.0, preferredHeight);
    final sideTop = window.height * sideFraction;
    final lowerPanelTop = math.min(sideTop, height);
    return PortraitApertureGeometry._(
      windowSize: window,
      artworkHeight: height,
      lowerPanelTop: lowerPanelTop,
      curveDepth: height - lowerPanelTop,
    );
  }

  final Size windowSize;
  final double artworkHeight;
  final double lowerPanelTop;
  final double curveDepth;

  /// Window-relative rectangle occupied by the aperture artwork panel.
  Rect get artworkRect => Rect.fromLTWH(0, 0, windowSize.width, artworkHeight);

  /// Whether [position] lands on the visible artwork rather than the Fluid
  /// field exposed by the curve's cut corners.
  bool containsArtwork(Offset position) {
    final rect = artworkRect;
    if (!rect.contains(position)) return false;
    return _apertureClipPath(
      rect.size,
      curveDepth,
    ).contains(position - rect.topLeft);
  }
}

/// Fitted portrait artwork above the bowed edge of the Fluid background.
class PortraitApertureBackground extends StatefulWidget {
  const PortraitApertureBackground({
    super.key,
    required this.song,
    required this.albumColor,
    required this.backgroundBlend,
    this.animatedArtwork = false,
    this.metadataTop,
  });

  static const int _fluidTextureDimension = 420;

  static const Key artworkPanelKey = ValueKey('portrait-aperture-artwork');
  static const Key lowerPanelKey = ValueKey('portrait-aperture-lower-panel');

  /// Resolves the aperture geometry for [window] and optional [metadataTop].
  static PortraitApertureGeometry geometryFor(
    Size window, {
    double? metadataTop,
  }) {
    return PortraitApertureGeometry.resolve(window, metadataTop: metadataTop);
  }

  /// Window-relative rectangle occupied by the aperture artwork panel.
  static Rect artworkRectFor(Size window, {double? metadataTop}) {
    return geometryFor(window, metadataTop: metadataTop).artworkRect;
  }

  /// Depth of the bowed lower edge at rest.
  static double artworkCurveDepthFor(Size window, {double? metadataTop}) {
    return geometryFor(window, metadataTop: metadataTop).curveDepth;
  }

  /// Whether [position] lands on the visible artwork rather than the Fluid
  /// field exposed by the curve's cut corners.
  static bool isArtworkTap(
    Size window,
    Offset position, {
    double? metadataTop,
  }) {
    return geometryFor(
      window,
      metadataTop: metadataTop,
    ).containsArtwork(position);
  }

  final Song song;
  final Color? albumColor;
  final double backgroundBlend;

  /// Enables the animated cover inside the aperture when artwork is available.
  final bool animatedArtwork;

  /// Window-relative top of the rendered immersive metadata group, when known.
  final double? metadataTop;

  @override
  State<PortraitApertureBackground> createState() =>
      _PortraitApertureBackgroundState();
}

class _PortraitApertureBackgroundState
    extends State<PortraitApertureBackground> {
  bool _animateResolvedGeometry = false;

  @override
  void didUpdateWidget(covariant PortraitApertureBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.metadataTop != widget.metadataTop) {
      // The first resolved measurement snaps so the initial frame cannot show
      // the preferred-height artwork overlapping metadata. Later changes (e.g.
      // the Bit-Perfect capsule appearing or disappearing) animate smoothly.
      _animateResolvedGeometry = oldWidget.metadataTop != null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasAlbumTint =
        widget.albumColor != null && widget.backgroundBlend > 0;
    final base = hasAlbumTint
        ? albumSurface(widget.albumColor!, widget.backgroundBlend)
        : const Color(0xFF141518);
    final scrimBase = hasAlbumTint
        ? albumSurface(widget.albumColor!, widget.backgroundBlend * 0.5)
        : const Color(0xFF07080A);

    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          if (!size.isFinite || size.isEmpty) {
            return const SizedBox.shrink();
          }
          final target = PortraitApertureGeometry.resolve(
            size,
            metadataTop: widget.metadataTop,
          );
          final duration =
              _animateResolvedGeometry &&
                  AppConstants.animationNormal > Duration.zero
              ? AppConstants.animationNormal
              : Duration.zero;
          return TweenAnimationBuilder<double>(
            tween: Tween<double>(
              begin: target.artworkHeight,
              end: target.artworkHeight,
            ),
            duration: duration,
            curve: Curves.easeOutCubic,
            builder: (context, artworkHeight, _) {
              final geometry = PortraitApertureGeometry.fromArtworkHeight(
                size,
                artworkHeight,
              );
              return Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    top: geometry.lowerPanelTop,
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: KeyedSubtree(
                      key: PortraitApertureBackground.lowerPanelKey,
                      child: _buildLowerPanel(base, scrimBase),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: geometry.artworkHeight,
                    child: ClipPath(
                      key: PortraitApertureBackground.artworkPanelKey,
                      clipper: _ApertureClipper(geometry.curveDepth),
                      child: _buildArtworkPanel(base),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildArtworkPanel(Color base) {
    const placeholder = Center(
      child: FlickArtworkPlaceholder(size: 96, opacity: 0.35),
    );
    final song = widget.song;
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
        if (widget.animatedArtwork && hasArtwork)
          AnimatedAlbumArt(
            imagePath: song.albumArt,
            audioSourcePath: song.filePath,
            dominantColor: widget.albumColor,
            placeholder: placeholder,
            errorWidget: placeholder,
            albumName: song.album,
            artistName:
                (song.albumArtist != null &&
                    song.albumArtist!.trim().isNotEmpty)
                ? song.albumArtist
                : song.artist,
            representativeSongTitle: song.title,
            preferVertical: true,
            motionEnabled: true,
          )
        else if (hasArtwork)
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
          maxTextureDimension:
              PortraitApertureBackground._fluidTextureDimension,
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
