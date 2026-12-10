import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/models/song.dart';
import 'package:flick/services/album_art_service.dart';
import 'package:flick/core/utils/dev_log.dart';

// ---------------------------------------------------------------------------
// AmbientBackground
//
// Strategy: decode + blur the album art **once** per song change using
// dart:ui APIs on the main isolate (async — does not block the UI thread).
// The result is cached as a plain [ui.Image] for direct rendering.
//
// This eliminates the per-frame GPU cost of BackdropFilter (sigma=25).
// dart:ui APIs MUST run on the main isolate — they cannot be passed to
// compute() because they require Flutter engine bindings.
//
// A module-level cache avoids re-computation when multiple widgets share
// the same album art (e.g. MainShell + Settings sub-pages). The old image
// is kept visible while the new one decodes so the background never flashes
// black during navigation.
// ---------------------------------------------------------------------------

/// Shared cache so parallel [AmbientBackground] instances don't recompute.
final Map<String, ui.Image> _blurCache = {};

/// Maps a song's input key (albumArt path, or filePath when art is embedded)
/// to the resolved art path that was actually blurred. Lets newly pushed
/// screens seed their first frame synchronously instead of flashing empty
/// while the async resolution runs.
final Map<String, String> _resolvedPathIndex = {};

/// Deduplicates concurrent decode/blur work for the same resolved path.
final Map<String, Future<ui.Image?>> _blurInFlight = {};

/// Blur sigma. Lower sigma on the already-downscaled image (~300px wide)
/// produces the same perceived softness as sigma=25 on a full-res image.
const double _blurSigma = 12.0;

/// Max dimension to decode the source image into (saves memory + decode time).
const int _blurTargetDimension = 300;

/// Key used to remember how a song's art was resolved.
String? _artworkInputKey(Song? song) {
  final art = song?.albumArt;
  if (art != null && art.isNotEmpty) return art;
  return song?.filePath;
}

Future<String?> _resolveArtworkPath(
  String? path,
  String? audioSourcePath,
) async {
  if (path != null && path.isNotEmpty && await File(path).exists()) {
    return path;
  }

  if (audioSourcePath == null || audioSourcePath.isEmpty) {
    return null;
  }

  return AlbumArtService.instance.resolveArtworkPath(
    existingPath: path,
    audioSourcePath: audioSourcePath,
  );
}

/// Decodes [resolvedPath] at [_blurTargetDimension] and applies the shared
/// blur. Returns null when the file is missing. The caller owns the result.
Future<ui.Image?> _decodeAndBlurArtwork(String resolvedPath) async {
  final file = File(resolvedPath);
  if (!await file.exists()) return null;
  final bytes = await file.readAsBytes();

  final codec = await ui.instantiateImageCodec(
    bytes,
    targetWidth: _blurTargetDimension,
    targetHeight: _blurTargetDimension,
  );
  final frame = await codec.getNextFrame();
  codec.dispose();
  final srcImage = frame.image;
  final int imgW = srcImage.width;
  final int imgH = srcImage.height;

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawImage(
    srcImage,
    Offset.zero,
    Paint()
      ..imageFilter = ui.ImageFilter.blur(
        sigmaX: _blurSigma,
        sigmaY: _blurSigma,
        tileMode: TileMode.clamp,
      ),
  );
  final picture = recorder.endRecording();
  srcImage.dispose();

  final blurred = await picture.toImage(imgW, imgH);
  picture.dispose();
  return blurred;
}

Future<ui.Image?> _sharedBlurFor(String resolvedPath) {
  final pending = _blurInFlight[resolvedPath];
  if (pending != null) return pending;

  final future = _decodeAndBlurArtwork(resolvedPath).then((image) {
    if (image != null) _blurCache[resolvedPath] = image;
    return image;
  });
  _blurInFlight[resolvedPath] = future;
  return future.whenComplete(() {
    if (identical(_blurInFlight[resolvedPath], future)) {
      _blurInFlight.remove(resolvedPath);
    }
  });
}

Future<({String path, ui.Image image})?> _resolveAndLoadBlurredArtwork(
  Song? song,
) async {
  final inputKey = _artworkInputKey(song);
  if (inputKey == null) return null;

  final knownPath = _resolvedPathIndex[inputKey];
  if (knownPath != null) {
    final cached = _blurCache[knownPath];
    if (cached != null) return (path: knownPath, image: cached);
  }

  final resolvedPath =
      knownPath ?? await _resolveArtworkPath(song?.albumArt, song?.filePath);
  if (resolvedPath == null) return null;
  _resolvedPathIndex[inputKey] = resolvedPath;

  final cached = _blurCache[resolvedPath];
  if (cached != null) return (path: resolvedPath, image: cached);

  final image = await _sharedBlurFor(resolvedPath);
  if (image == null) return null;
  return (path: resolvedPath, image: image);
}

/// Returns the shared, pre-blurred artwork for [song], decoding it on first
/// use. Cached images are never disposed; callers must not dispose the result.
Future<ui.Image?> loadSharedBlurredArtwork(Song? song) async {
  try {
    final result = await _resolveAndLoadBlurredArtwork(song);
    return result?.image;
  } catch (e) {
    devLog('[AmbientBackground] shared blur failed: $e');
    return null;
  }
}

/// Marks a subtree as already sitting on a shared [AmbientBackground]
/// (the bottom-bar shell). Any [AmbientBackground] under this scope
/// renders nothing, so tab screens don't stack a second instance.
class AmbientBackgroundScope extends InheritedWidget {
  const AmbientBackgroundScope({super.key, required super.child});

  static bool isPresent(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AmbientBackgroundScope>() !=
      null;

  @override
  bool updateShouldNotify(AmbientBackgroundScope oldWidget) => false;
}

class AmbientBackground extends StatefulWidget {
  final Song? song;

  /// Opacity of the pre-blurred artwork itself.
  final double imageOpacity;

  /// Black scrim drawn over the blurred artwork.
  final double scrimOpacity;

  /// Optional left-to-right artwork fade, as fractions of the widget width.
  /// The blur is transparent before start and reaches imageOpacity at end.
  final ({double start, double end})? horizontalFade;

  const AmbientBackground({
    super.key,
    this.song,
    this.imageOpacity = 0.6,
    this.scrimOpacity = 0.3,
    this.horizontalFade,
  });

  @override
  State<AmbientBackground> createState() => _AmbientBackgroundState();
}

class _AmbientBackgroundState extends State<AmbientBackground> {
  ui.Image? _blurredImage;
  String? _currentPath; // resolved path of the image currently shown
  String? _loadingPath; // artwork input key we're currently computing for
  bool _computing = false;

  @override
  void initState() {
    super.initState();
    _syncInitFromCache();
    _updateBlur();
  }

  @override
  void didUpdateWidget(AmbientBackground old) {
    super.didUpdateWidget(old);
    final newPath = widget.song?.albumArt;
    final newSourcePath = widget.song?.filePath;
    if (newPath != old.song?.albumArt || newSourcePath != old.song?.filePath) {
      _syncInitFromCache();
      _updateBlur();
    }
  }

  /// Key used to remember how this song's art was resolved.
  String? get _inputKey => _artworkInputKey(widget.song);

  /// Seeded synchronously so [build] never starts with a null image
  /// when the artwork is already cached.
  void _syncInitFromCache() {
    final key = _inputKey;
    if (key == null) return;
    final resolved = _resolvedPathIndex[key] ?? key;
    final image = _blurCache[resolved];
    if (image != null) {
      _blurredImage = image;
      _currentPath = resolved;
    }
  }

  @override
  void dispose() {
    // Don't dispose cached images — they're shared across instances.
    _blurredImage = null;
    super.dispose();
  }

  Future<void> _updateBlur() async {
    final inputKey = _inputKey;
    if (inputKey == null) {
      if (mounted) {
        setState(() {
          _blurredImage = null;
          _currentPath = null;
          _loadingPath = null;
        });
      }
      return;
    }

    // Debounce: already computing for this exact artwork source.
    if (_computing && _loadingPath == inputKey) return;

    _loadingPath = inputKey;
    _computing = true;

    try {
      final result = await _resolveAndLoadBlurredArtwork(widget.song);
      if (!mounted || inputKey != _loadingPath) return;
      if (result == null) {
        setState(() {
          _blurredImage = null;
          _currentPath = null;
        });
        return;
      }
      setState(() {
        _blurredImage = result.image;
        _currentPath = result.path;
      });
    } catch (e) {
      devLog('[AmbientBackground] blur failed: $e');
    } finally {
      if (inputKey == _loadingPath) _computing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Shared shell background already exists below this subtree.
    if (AmbientBackgroundScope.isPresent(context)) {
      return const SizedBox.shrink();
    }
    if (widget.song?.albumArt == null && widget.song?.filePath == null) {
      return const SizedBox.shrink();
    }

    final image = _blurredImage;
    // No cross-fade from empty: a fresh screen shows the image instantly.
    if (image == null) {
      return const SizedBox.expand();
    }

    final fade = widget.horizontalFade;
    return RepaintBoundary(
      child: AnimatedSwitcher(
        duration: AppConstants.animationSlow,
        child: SizedBox.expand(
          key: ValueKey(_currentPath),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Pre-blurred raster — zero GPU filter cost per frame
              if (fade == null)
                RawImage(
                  image: image,
                  fit: BoxFit.cover,
                  opacity: AlwaysStoppedAnimation(widget.imageOpacity),
                )
              else
                CustomPaint(
                  painter: _HorizontalArtworkFade(
                    image,
                    fade,
                    widget.imageOpacity,
                  ),
                ),
              // Dark scrim for readability
              if (widget.scrimOpacity > 0)
                ColoredBox(
                  color: Colors.black.withValues(alpha: widget.scrimOpacity),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HorizontalArtworkFade extends CustomPainter {
  final ui.Image image;
  final ({double start, double end}) fade;
  final double opacity;

  _HorizontalArtworkFade(this.image, this.fade, this.opacity);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final sourceSize = Size(image.width.toDouble(), image.height.toDouble());
    final fitted = applyBoxFit(BoxFit.cover, sourceSize, size);
    final source = Alignment.center.inscribe(
      fitted.source,
      Offset.zero & sourceSize,
    );
    final start = fade.start * size.width;
    final end = fade.end * size.width;
    final sourceStart = source.left + fade.start * source.width;
    final sourceEnd = source.left + fade.end * source.width;
    final fullBlur = Colors.white.withValues(alpha: opacity);
    // Apply the alpha ramp directly to the texture, avoiding a full-screen
    // ShaderMask layer between the sharp and blurred artwork.
    final strip = ui.Vertices(
      ui.VertexMode.triangleStrip,
      [
        Offset(start, 0),
        Offset(start, size.height),
        Offset(end, 0),
        Offset(end, size.height),
        Offset(size.width, 0),
        Offset(size.width, size.height),
      ],
      textureCoordinates: [
        Offset(sourceStart, source.top),
        Offset(sourceStart, source.bottom),
        Offset(sourceEnd, source.top),
        Offset(sourceEnd, source.bottom),
        source.topRight,
        source.bottomRight,
      ],
      colors: [
        Colors.transparent,
        Colors.transparent,
        fullBlur,
        fullBlur,
        fullBlur,
        fullBlur,
      ],
    );
    final shader = ui.ImageShader(
      image,
      TileMode.clamp,
      TileMode.clamp,
      Matrix4.identity().storage,
      filterQuality: FilterQuality.medium,
    );
    canvas.drawVertices(strip, BlendMode.modulate, Paint()..shader = shader);
    shader.dispose();
  }

  @override
  bool shouldRepaint(_HorizontalArtworkFade oldDelegate) =>
      image != oldDelegate.image ||
      fade != oldDelegate.fade ||
      opacity != oldDelegate.opacity;
}
