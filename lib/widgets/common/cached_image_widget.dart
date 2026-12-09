// ignore_for_file: use_build_context_synchronously

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/services/album_art_service.dart';
import 'package:flick/services/artwork_gate.dart';
import 'package:flick/widgets/common/artwork_image_provider.dart';
import 'package:flick/widgets/common/flick_artwork_placeholder.dart';

export 'package:flick/services/artwork_gate.dart';

/// A cached image widget that handles both file and network images with caching,
/// placeholders, and optional thumbnail support.
class CachedImageWidget extends StatefulWidget {
  /// Image path (file path or network URL)
  final String? imagePath;

  /// Audio source path used to lazily resolve embedded artwork on demand.
  final String? audioSourcePath;

  /// BoxFit for the image
  final BoxFit fit;

  /// Placeholder widget to show while loading or on error
  final Widget? placeholder;

  /// Error widget to show if image fails to load
  final Widget? errorWidget;

  /// Optional width constraint
  final double? width;

  /// Optional height constraint
  final double? height;

  /// Whether to use thumbnail (lower resolution) for better performance
  final bool useThumbnail;

  /// Target width for thumbnail (if useThumbnail is true)
  final int? thumbnailWidth;

  /// Target height for thumbnail (if useThumbnail is true)
  final int? thumbnailHeight;

  /// Extra decode headroom for artwork painted through a transform.
  ///
  /// Pass the largest stable scale the image can reach (Ken Burns, orbit focus
  /// scale) so the bitmap stays sharp while the transform animates. Keep this
  /// constant per card; deriving it from an animation value would create a new
  /// decoded image every frame.
  final double decodeScale;

  const CachedImageWidget({
    super.key,
    this.imagePath,
    this.audioSourcePath,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
    this.width,
    this.height,
    this.useThumbnail = false,
    this.thumbnailWidth,
    this.thumbnailHeight,
    this.decodeScale = 1.0,
  });

  /// Default placeholder widget
  static Widget defaultPlaceholder() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.surfaceLight, AppColors.surface],
        ),
      ),
      child: const Center(
        child: FlickArtworkPlaceholder(size: 42, opacity: 0.9),
      ),
    );
  }

  /// Default error widget
  static Widget defaultErrorWidget() {
    return defaultPlaceholder();
  }

  @override
  State<CachedImageWidget> createState() => _CachedImageWidgetState();
}

class _CachedImageWidgetState extends State<CachedImageWidget> {
  // ponytail: cache only confirmed-existing paths to keep fast-scroll stat()
  // O(1). Misses are NOT cached so async extraction can populate the path
  // later — caching false would permanently hide art whose file appears
  // after the first check.
  static final Set<String> _knownExistingPaths = {};

  String? _resolvedImagePath;
  bool _hasPendingResolve = false;
  // ponytail: one recovery attempt per failed path — a decode failure means
  // the cache file is corrupt or was pruned/cleared mid-session, so drop it
  // from _knownExistingPaths and re-extract instead of failing forever.
  final Set<String> _recoveryAttempted = {};

  @override
  void initState() {
    super.initState();
    _resolvedImagePath = _usablePath(widget.imagePath);
    _resolveEmbeddedArtwork();
  }

  @override
  void didUpdateWidget(covariant CachedImageWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imagePath != widget.imagePath ||
        oldWidget.audioSourcePath != widget.audioSourcePath) {
      _resolvedImagePath = _usablePath(widget.imagePath);
      _resolveEmbeddedArtwork();
    }
  }

  @override
  Widget build(BuildContext context) {
    final imagePath = _resolvedImagePath ?? _usablePath(widget.imagePath);
    if (imagePath == null) {
      return SizedBox(
        width: widget.width,
        height: widget.height,
        child: widget.errorWidget ?? CachedImageWidget.defaultErrorWidget(),
      );
    }

    // The real display rectangle may come from the parent (grid cells, orbit
    // cards, the full player) rather than explicit width/height, so read the
    // constraints instead of assuming the caller sized the bitmap.
    return LayoutBuilder(
      builder: (context, constraints) {
        final target = _decodeTarget(constraints);
        return imagePath.startsWith('http')
            ? _buildNetworkImage(imagePath, target)
            : _buildFileImage(imagePath, target);
      },
    );
  }

  Future<void> _resolveEmbeddedArtwork() async {
    final directPath = _usablePath(widget.imagePath);
    // Legacy auto-cache files were lossily re-encoded, so showing them is fine
    // as a fallback but must not short-circuit the lossless re-extraction.
    final needsUpgrade = AlbumArtService.isLegacyArtworkPath(directPath);
    if (directPath != null && !needsUpgrade) {
      if (_resolvedImagePath != directPath && mounted) {
        setState(() {
          _resolvedImagePath = directPath;
        });
      }
      return;
    }

    final audioSourcePath = widget.audioSourcePath;
    if (audioSourcePath == null || audioSourcePath.isEmpty) {
      // Keep a usable legacy cover on screen when the source is unknown; the
      // service is the only place that can replace it.
      if (_resolvedImagePath != null && !needsUpgrade && mounted) {
        setState(() {
          _resolvedImagePath = null;
        });
      } else if (directPath != null && _resolvedImagePath == null && mounted) {
        setState(() {
          _resolvedImagePath = directPath;
        });
      }
      return;
    }

    if (artworkExtractionPaused) {
      _enqueueDeferredResolution(audioSourcePath);
      return;
    }

    final resolvedPath = await AlbumArtService.instance.resolveArtworkPath(
      existingPath: widget.imagePath,
      audioSourcePath: audioSourcePath,
    );

    if (!mounted || audioSourcePath != widget.audioSourcePath) {
      return;
    }

    final usablePath = _usablePath(resolvedPath);
    if (_resolvedImagePath != usablePath) {
      setState(() {
        _resolvedImagePath = usablePath;
      });
    }
  }

  void _enqueueDeferredResolution(String audioSourcePath) {
    if (_hasPendingResolve) return;
    _hasPendingResolve = true;
    enqueueArtworkResolver(() {
      _hasPendingResolve = false;
      if (!mounted || widget.audioSourcePath != audioSourcePath) {
        return;
      }
      _resolveEmbeddedArtwork();
    });
  }

  String? _usablePath(String? path) {
    if (path == null || path.isEmpty) {
      return null;
    }

    if (path.startsWith('http')) {
      return path;
    }

    if (_knownExistingPaths.contains(path)) {
      return path;
    }

    if (File(path).existsSync()) {
      _knownExistingPaths.add(path);
      return path;
    }

    return null;
  }

  /// Physical decode box for the current display rectangle.
  ///
  /// Explicit thumbnail sizes win because callers chose them deliberately;
  /// otherwise the widget's own size or incoming constraints are scaled by the
  /// device pixel ratio and [CachedImageWidget.decodeScale].
  ({int? width, int? height}) _decodeTarget(BoxConstraints constraints) {
    final explicitWidth = widget.useThumbnail ? widget.thumbnailWidth : null;
    final explicitHeight = widget.useThumbnail ? widget.thumbnailHeight : null;
    if (explicitWidth != null && explicitHeight != null) {
      return (width: explicitWidth, height: explicitHeight);
    }

    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0;
    final headroom = widget.decodeScale.isFinite && widget.decodeScale > 0
        ? widget.decodeScale
        : 1.0;

    int? toPixels(double? logical) {
      if (logical == null || !logical.isFinite || logical <= 0) return null;
      return math.max(1, (logical * dpr * headroom).round());
    }

    final layoutWidth =
        widget.width ??
        (constraints.hasBoundedWidth ? constraints.maxWidth : null);
    final layoutHeight =
        widget.height ??
        (constraints.hasBoundedHeight ? constraints.maxHeight : null);

    return (
      width: explicitWidth ?? toPixels(layoutWidth),
      height: explicitHeight ?? toPixels(layoutHeight),
    );
  }

  Widget _buildFileImage(String imagePath, ({int? width, int? height}) target) {
    return Image(
      image: BoundedArtworkImage(
        path: imagePath,
        maxWidth: target.width,
        maxHeight: target.height,
      ),
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded || frame != null) {
          return child;
        }
        return SizedBox(
          width: widget.width,
          height: widget.height,
          child: widget.placeholder ?? CachedImageWidget.defaultPlaceholder(),
        );
      },
      errorBuilder: (context, error, stackTrace) {
        _recoverFailedFile(imagePath);
        return SizedBox(
          width: widget.width,
          height: widget.height,
          child: widget.errorWidget ?? CachedImageWidget.defaultErrorWidget(),
        );
      },
    );
  }

  void _recoverFailedFile(String failedPath) {
    if (failedPath.startsWith('http') ||
        _recoveryAttempted.contains(failedPath)) {
      return;
    }
    _recoveryAttempted.add(failedPath);
    _knownExistingPaths.remove(failedPath);
    // Only the service's own cache files may be deleted. A corrupt custom
    // override is user data and must stay put for the user to replace.
    final deleteCachedFile = AlbumArtService.isManagedArtworkPath(failedPath);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final file = File(failedPath);
      if (deleteCachedFile && file.existsSync()) {
        try {
          file.deleteSync();
        } catch (_) {}
      }
      if (_resolvedImagePath == failedPath) {
        setState(() {
          _resolvedImagePath = null;
        });
      }
      _resolveEmbeddedArtwork();
    });
  }

  Widget _buildNetworkImage(
    String imagePath,
    ({int? width, int? height}) target,
  ) {
    return Image(
      image: BoundedArtworkImage(
        path: imagePath,
        maxWidth: target.width,
        maxHeight: target.height,
      ),
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded || frame != null) {
          return child;
        }
        return SizedBox(
          width: widget.width,
          height: widget.height,
          child: widget.placeholder ?? CachedImageWidget.defaultPlaceholder(),
        );
      },
      errorBuilder: (context, error, stackTrace) {
        return SizedBox(
          width: widget.width,
          height: widget.height,
          child: widget.errorWidget ?? CachedImageWidget.defaultErrorWidget(),
        );
      },
    );
  }
}

/// Helper class for preloading images
class ImagePreloader {
  /// Screen-sized decode target. Precaching never needs more than a full-screen
  /// cover, and bounding it keeps a multi-megapixel original from becoming a
  /// large one-off allocation in the image cache.
  static BoundedArtworkImage _boundedProvider(
    BuildContext context,
    String path,
  ) {
    final size = MediaQuery.maybeSizeOf(context);
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0;
    final side = ((size?.longestSide ?? 1024.0) * dpr * 1.12).round().clamp(
      256,
      4096,
    );
    return BoundedArtworkImage(path: path, maxWidth: side, maxHeight: side);
  }

  static Future<void> preloadFile(
    String filePath,
    BuildContext context, {
    required bool Function() isMounted,
  }) async {
    final file = File(filePath);
    if (!await file.exists()) {
      return;
    }

    // Check if widget is still mounted before using context
    if (!isMounted()) {
      return;
    }

    try {
      if (isMounted()) {
        await precacheImage(_boundedProvider(context, filePath), context);
      }
    } catch (e) {
      // Ignore errors during preloading (context might be invalid)
    }
  }

  static Future<void> preloadNetwork(
    String url,
    BuildContext context, {
    required bool Function() isMounted,
  }) async {
    try {
      if (isMounted()) {
        await precacheImage(_boundedProvider(context, url), context);
      }
    } catch (e) {
      // Ignore errors during preloading (context might be invalid)
    }
  }

  /// Preload multiple images
  ///
  /// [isMounted] callback should return true if the widget is still mounted.
  /// This prevents using BuildContext across async gaps.
  ///
  /// Usage:
  /// ```dart
  /// ImagePreloader.preloadImages(['path1.jpg', 'path2.jpg'], context, isMounted: () => mounted);
  /// ```
  static Future<void> preloadImages(
    List<String> imagePaths,
    BuildContext context, {
    required bool Function() isMounted,
  }) async {
    final futures = imagePaths.map((path) {
      if (path.startsWith('http')) {
        return preloadNetwork(path, context, isMounted: isMounted);
      } else {
        return preloadFile(path, context, isMounted: isMounted);
      }
    });
    await Future.wait(futures);
  }
}
