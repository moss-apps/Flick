import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:flick/features/player/widgets/album_color_helpers.dart';
import 'package:flick/features/player/widgets/ambient_background.dart';
import 'package:flick/features/player/widgets/landscape_player_layout.dart';
import 'package:flick/models/player_layout_profile.dart';
import 'package:flick/models/song.dart';
import 'package:flick/widgets/common/animated_album_art.dart';
import 'package:flick/widgets/common/cached_image_widget.dart';
import 'package:flick/widgets/common/flick_artwork_placeholder.dart';

/// Edge-to-edge landscape backdrop with a sharp, pane-centered cover.
///
/// The cover fills its own rectangle before the curve is clipped; neither
/// moving the curve nor swapping sides changes the image's orientation.
class LandscapeImmersiveBackground extends StatelessWidget {
  /// Breathing room between the sharp cover and the controls pane.
  static const artworkToControlsGap = 40.0;

  /// Key used by the full player's stage gesture for expanding the cover.
  static const artworkTapKey = ValueKey('landscape-immersive-artwork-tap');

  const LandscapeImmersiveBackground({
    super.key,
    required this.song,
    required this.stageSide,
    required this.contentPadding,
    required this.lyricsMode,
    this.albumColor,
    this.backgroundBlend = 0,
    this.animatedArtwork = false,
    this.blurArtwork = false,
    this.ambient,
    this.onArtworkTap,
  });

  final Song song;
  final PlayerPaneSide stageSide;
  final EdgeInsets contentPadding;
  final bool lyricsMode;
  final Color? albumColor;
  final double backgroundBlend;
  final bool animatedArtwork;
  final bool blurArtwork;

  /// Tapping the visible cover expands it into the immersive full view.
  final VoidCallback? onArtworkTap;

  /// Optional renderer for the area behind the cover, e.g. Fluid.
  final Widget? ambient;

  Widget _buildCover(Color surface) {
    final placeholder = ColoredBox(
      color: surface,
      child: const Center(
        child: FlickArtworkPlaceholder(size: 88, opacity: 0.36),
      ),
    );
    final hasArtwork = song.albumArt != null || song.filePath != null;
    if (animatedArtwork && hasArtwork) {
      return AnimatedAlbumArt(
        imagePath: song.albumArt,
        audioSourcePath: song.filePath,
        dominantColor: albumColor,
        placeholder: placeholder,
        errorWidget: placeholder,
        albumName: song.album,
        artistName:
            (song.albumArtist != null && song.albumArtist!.trim().isNotEmpty)
            ? song.albumArtist
            : song.artist,
        representativeSongTitle: song.title,
        preferVertical: true,
        motionEnabled: true,
      );
    }
    return CachedImageWidget(
      imagePath: song.albumArt,
      audioSourcePath: song.filePath,
      fit: BoxFit.cover,
      placeholder: placeholder,
      errorWidget: placeholder,
    );
  }

  @override
  Widget build(BuildContext context) {
    final onLeft = stageSide == PlayerPaneSide.left;
    final stageEdge = onLeft ? Alignment.centerLeft : Alignment.centerRight;
    final controlsEdge = onLeft ? Alignment.centerRight : Alignment.centerLeft;
    const shadow = Color(0xFF101419);
    final light = albumColor != null && backgroundBlend > 0
        ? albumSurface(albumColor!, (backgroundBlend * 1.55).clamp(0.0, 0.39))
        : const Color(0xFF29343A);
    final ambientLayer =
        ambient ??
        (blurArtwork
            ? AmbientBackground(song: song, imageOpacity: 0.72, scrimOpacity: 0)
            : null);

    return LayoutBuilder(
      builder: (context, constraints) {
        final controlsStart = LandscapePlayerLayout.controlsStartFromStageEdge(
          constraints.maxWidth,
          padding: contentPadding,
          stageSide: stageSide,
          lyricsMode: lyricsMode,
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(onLeft ? 0.16 : -0.16, -0.24),
                  radius: 0.84,
                  colors: [light, Color.lerp(shadow, light, 0.42)!, shadow],
                  stops: const [0, 0.54, 1],
                ),
              ),
            ),
            ?ambientLayer,
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: stageEdge,
                  end: controlsEdge,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(
                      alpha: ambientLayer == null ? 0.20 : 0.64,
                    ),
                    Colors.black.withValues(
                      alpha: ambientLayer == null ? 0.34 : 0.73,
                    ),
                  ],
                  stops: const [0, 0.43, 1],
                ),
              ),
            ),
            if (!lyricsMode)
              Positioned(
                left: onLeft ? 0 : null,
                right: onLeft ? null : 0,
                top: 0,
                bottom: 0,
                width: math.max(0, controlsStart - artworkToControlsGap),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipPath(
                      clipper: _ArtworkClipper(stageSide),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onArtworkTap,
                        child: _buildCover(Color.lerp(shadow, light, 0.48)!),
                      ),
                    ),
                    IgnorePointer(
                      child: CustomPaint(
                        foregroundPainter: _ArtworkRimPainter(stageSide),
                      ),
                    ),
                  ],
                ),
              ),
            // The art can be pure white; keep system bars and the tall
            // landscape header readable right up to the edge of the window.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xA8000000),
                    Color(0x8F000000),
                    Colors.transparent,
                    Colors.transparent,
                    Color(0x64000000),
                  ],
                  stops: [0, 0.10, 0.25, 0.86, 1],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Full-screen flight used when the sharp landscape cover is tapped.
///
/// The cover grows from its resting pane rectangle to the window while the
/// clip's sweep straightens into a plain rectangle. Collapsing runs the same
/// route in reverse so both gestures share one visual language.
class LandscapeArtworkFlight extends StatelessWidget {
  const LandscapeArtworkFlight({
    super.key,
    required this.song,
    required this.stageSide,
    required this.from,
    required this.to,
    required this.expanding,
    required this.onCompleted,
    this.albumColor,
    this.backgroundBlend = 0,
    this.decodeWidth,
    this.decodeHeight,
    this.duration = const Duration(milliseconds: 320),
  });

  final Song song;
  final PlayerPaneSide stageSide;
  final Rect from;
  final Rect to;
  final bool expanding;
  final VoidCallback onCompleted;
  final Color? albumColor;
  final double backgroundBlend;

  /// Fixed physical decode box for the whole flight.
  ///
  /// Decoding from the animated display rect would request a new bitmap every
  /// frame; keeping the box fixed lets one image follow the whole flight.
  final int? decodeWidth;
  final int? decodeHeight;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final light = albumColor != null && backgroundBlend > 0
        ? albumSurface(albumColor!, (backgroundBlend * 1.55).clamp(0.0, 0.39))
        : const Color(0xFF29343A);
    final surface = Color.lerp(const Color(0xFF101419), light, 0.48)!;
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
          final rect = Rect.lerp(from, to, progress)!;
          final curve = expanding ? 1 - progress : progress;
          final scrimOpacity = (1 - progress).clamp(0.0, 1.0);
          return Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fromRect(
                rect: rect,
                child: ClipPath(
                  clipper: _FlightArtworkClipper(stageSide, curve),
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
                      if (scrimOpacity > 0)
                        IgnorePointer(
                          child: Opacity(
                            opacity: scrimOpacity,
                            child: const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xA8000000),
                                    Color(0x8F000000),
                                    Colors.transparent,
                                    Colors.transparent,
                                    Color(0x64000000),
                                  ],
                                  stops: [0, 0.10, 0.25, 0.86, 1],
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

class _FlightArtworkClipper extends CustomClipper<Path> {
  const _FlightArtworkClipper(this.side, this.curve);

  final PlayerPaneSide side;
  final double curve;

  @override
  Path getClip(Size size) {
    final outside = side == PlayerPaneSide.left ? 0.0 : size.width;
    return _artworkCurve(size, side, curve: curve)
      ..lineTo(outside, size.height)
      ..lineTo(outside, 0)
      ..close();
  }

  @override
  bool shouldReclip(_FlightArtworkClipper oldClipper) =>
      oldClipper.side != side || oldClipper.curve != curve;
}

Path _artworkCurve(Size size, PlayerPaneSide side, {double curve = 1.0}) {
  final width = size.width;
  final height = size.height;
  double x(double fraction) {
    // `curve == 1` is the resting sweep; `curve == 0` opens the clip into the
    // full rectangle so the cover can expand edge to edge in one motion.
    final distance = 1 - (1 - fraction) * curve;
    return width * (side == PlayerPaneSide.left ? distance : 1 - distance);
  }

  // A single cubic keeps the sweep curvature-continuous. Two joined cubics
  // left a visible tangent kink around the middle of the curve.
  return Path()
    ..moveTo(x(0.78), 0)
    ..cubicTo(x(1.21), height * 0.28, x(0.97), height * 0.86, x(0.42), height);
}

class _ArtworkClipper extends CustomClipper<Path> {
  const _ArtworkClipper(this.side);

  final PlayerPaneSide side;

  @override
  Path getClip(Size size) {
    final outside = side == PlayerPaneSide.left ? 0.0 : size.width;
    return _artworkCurve(size, side)
      ..lineTo(outside, size.height)
      ..lineTo(outside, 0)
      ..close();
  }

  @override
  bool shouldReclip(_ArtworkClipper oldClipper) => oldClipper.side != side;
}

class _ArtworkRimPainter extends CustomPainter {
  const _ArtworkRimPainter(this.side);

  final PlayerPaneSide side;

  @override
  void paint(Canvas canvas, Size size) {
    final highlight = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color(0x22FFFFFF),
        Color(0xA0F2FAFF),
        Color(0x38F2FAFF),
        Color(0x16FFFFFF),
      ],
      stops: [0, 0.29, 0.65, 1],
    ).createShader(Offset.zero & size);
    canvas.drawPath(
      _artworkCurve(size, side),
      Paint()
        ..shader = highlight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.15,
    );
  }

  @override
  bool shouldRepaint(_ArtworkRimPainter oldDelegate) =>
      oldDelegate.side != side;
}
