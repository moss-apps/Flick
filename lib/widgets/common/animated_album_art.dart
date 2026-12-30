import 'package:flutter/material.dart';

import 'package:flick/core/rendering/adaptive_rendering_scope.dart';
import 'package:flick/features/player/widgets/motion_art_widget.dart';
import 'package:flick/widgets/common/cached_image_widget.dart';

/// Apple Music-style hero art: slow Ken Burns pan/zoom with a soft
/// pulsing glow derived from the art's dominant color.
///
/// When [albumName] and [artistName] are supplied (album detail heroes), real
/// Apple Music Motion Art is played instead, falling back to the Ken Burns
/// effect whenever no motion art exists for the album.
class AnimatedAlbumArt extends StatefulWidget {
  final String? imagePath;
  final String? audioSourcePath;
  final Color? dominantColor;
  final Widget? placeholder;
  final Widget? errorWidget;

  /// Album metadata enabling the edition-aware Motion Art lookup.
  final String? albumName;
  final String? artistName;
  final String? representativeSongTitle;

  /// Prefer the portrait motion-art variant (full-bleed backgrounds).
  final bool preferVertical;

  /// When false, keeps the Ken Burns effect even if album metadata is present.
  final bool motionEnabled;

  const AnimatedAlbumArt({
    super.key,
    this.imagePath,
    this.audioSourcePath,
    this.dominantColor,
    this.placeholder,
    this.errorWidget,
    this.albumName,
    this.artistName,
    this.representativeSongTitle,
    this.preferVertical = false,
    this.motionEnabled = true,
  });

  @override
  State<AnimatedAlbumArt> createState() => _AnimatedAlbumArtState();
}

class _AnimatedAlbumArtState extends State<AnimatedAlbumArt>
    with SingleTickerProviderStateMixin {
  // The 18s pan only moves a few pixels per frame. Repainting at display
  // refresh rate wastes full-screen raster work on a motion nobody can see.
  static const Duration _visualFrameInterval = Duration(milliseconds: 66);

  late final AnimationController _controller;
  late final ValueNotifier<double> _visualValue;
  Duration? _lastVisualElapsed;

  @override
  void initState() {
    super.initState();
    _visualValue = ValueNotifier<double>(0.0);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..addListener(_onControllerTick);
  }

  void _onControllerTick() {
    final elapsed = _controller.lastElapsedDuration;
    if (elapsed != null) {
      final last = _lastVisualElapsed;
      if (last != null &&
          elapsed >= last &&
          elapsed - last < _visualFrameInterval) {
        return;
      }
      _lastVisualElapsed = elapsed;
    }
    final value = _controller.value;
    if (_visualValue.value != value) {
      _visualValue.value = value;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final policy = AdaptiveRenderingScope.of(context);
    final animateKenBurns =
        policy.kenBurnsEnabled && !MediaQuery.disableAnimationsOf(context);
    if (animateKenBurns) {
      if (!_controller.isAnimating) {
        _controller.repeat(reverse: true);
      }
    } else {
      if (_controller.isAnimating) {
        _controller.stop();
      }
      if (_controller.value != 0.0) {
        _controller.value = 0.0;
      }
      _lastVisualElapsed = null;
      if (_visualValue.value != 0.0) {
        _visualValue.value = 0.0;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _visualValue.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final policy = AdaptiveRenderingScope.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final image = CachedImageWidget(
      imagePath: widget.imagePath,
      audioSourcePath: widget.audioSourcePath,
      fit: BoxFit.cover,
      placeholder: widget.placeholder,
      errorWidget: widget.errorWidget,
      // Ken Burns tops out at 1.12×; fixed headroom keeps the bitmap sharp
      // through the animation without decoding a new variant per frame.
      decodeScale: 1.12,
    );
    if (!policy.kenBurnsEnabled) {
      return image;
    }
    final kenBurns = RepaintBoundary(
      child: ClipRect(
        child: AnimatedBuilder(
          animation: _visualValue,
          builder: (context, child) {
            final t = Curves.easeInOut.transform(_visualValue.value);
            final glow = widget.dominantColor;
            return Stack(
              fit: StackFit.expand,
              children: [
                Transform.scale(scale: 1.0 + 0.12 * t, child: child),
                if (glow != null)
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          radius: 1.2,
                          colors: [
                            glow.withValues(alpha: 0.0),
                            glow.withValues(alpha: 0.12 + 0.18 * t),
                          ],
                          stops: const [0.55, 1.0],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
          // Keep the decoded artwork in its own layer so a Ken Burns step
          // only re-composites the scale transform instead of rasterizing
          // the image again.
          child: RepaintBoundary(child: image),
        ),
      ),
    );

    final album = widget.albumName?.trim() ?? '';
    final artist = widget.artistName?.trim() ?? '';
    if (album.isEmpty ||
        artist.isEmpty ||
        !widget.motionEnabled ||
        !policy.motionArtEnabled) {
      return kenBurns;
    }

    return MotionArtView(
      title: album,
      album: album,
      artist: artist,
      albumMode: true,
      representativeSongTitle: widget.representativeSongTitle,
      preferVertical: widget.preferVertical,
      enabled: !reduceMotion,
      loadingFallback: image,
      fallback: kenBurns,
    );
  }
}
