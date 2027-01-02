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
  String? _resolvedImagePath;
  ArtworkResolverHandle? _deferredHandle;
  int _resolveGeneration = 0;
  String? _artworkIdentity;
  // Whether this Image element has painted a real frame. While true, keep the
  // current frame visible across a same-song artwork refresh so a decode never
  // replaces a usable cover with the placeholder.
  bool _hasRenderedImage = false;
  // Retry each failed file once for the current artwork input.
  final Set<String> _recoveryAttempted = {};
  String? _pinnedArtworkPath;
  int _recoveryNonce = 0;

  @override
  void initState() {
    super.initState();
    _artworkIdentity = _identityOf(widget);
    _resolvedImagePath = _initialImagePath(widget);
    _pinDisplayedArtwork(_resolvedImagePath);
    _resolveEmbeddedArtwork();
  }

  @override
  void didUpdateWidget(covariant CachedImageWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newIdentity = _identityOf(widget);
    final identityChanged = newIdentity != _artworkIdentity;
    if (identityChanged) {
      _recoveryNonce = 0;
      _hasRenderedImage = false;
      _artworkIdentity = newIdentity;
    }
    if (identityChanged ||
        oldWidget.imagePath != widget.imagePath ||
        oldWidget.audioSourcePath != widget.audioSourcePath) {
      _cancelDeferredResolution();
      _resolveGeneration++;
      _recoveryAttempted.clear();
      _resolvedImagePath = _initialImagePath(widget);
      _pinDisplayedArtwork(_resolvedImagePath);
      _resolveEmbeddedArtwork();
    }
  }

  @override
  void dispose() {
    _resolveGeneration++;
    _cancelDeferredResolution();
    _pinDisplayedArtwork(null);
    super.dispose();
  }

  void _pinDisplayedArtwork(String? path) {
    final next = AlbumArtService.isManagedArtworkPath(path) ? path : null;
    if (next == _pinnedArtworkPath) return;
    AlbumArtService.instance.untrackArtworkDisplay(_pinnedArtworkPath);
    _pinnedArtworkPath = next;
    AlbumArtService.instance.trackArtworkDisplay(next);
  }

  String? _identityOf(CachedImageWidget widget) {
    final source = widget.audioSourcePath;
    if (source != null && source.isNotEmpty) return source;
    return widget.imagePath;
  }

  String? _initialImagePath(CachedImageWidget widget) {
    final direct = _usablePath(widget.imagePath);
    final isManaged = AlbumArtService.isManagedArtworkPath(direct);
    final isNetworkMarker = AlbumArtService.isNetworkCoverPath(direct);
    if (direct != null && !isManaged && !isNetworkMarker) {
      return direct;
    }
    final source = widget.audioSourcePath;
    if (source != null && source.isNotEmpty) {
      final recent = AlbumArtService.instance.peekRecentlyResolvedPath(
        source,
        existingPath: widget.imagePath,
      );
      if (recent != null &&
          (!AlbumArtService.isManagedArtworkPath(recent) ||
              File(recent).existsSync())) {
        return recent;
      }
    }
    if (isManaged && direct != null && !File(direct).existsSync()) {
      return null;
    }
    if (isNetworkMarker) return null;
    return direct;
  }

  @override
  Widget build(BuildContext context) {
    final imagePath = _resolvedImagePath;
    if (imagePath == null) {
      _hasRenderedImage = false;
      return SizedBox(
        width: widget.width,
        height: widget.height,
        child: widget.errorWidget ?? CachedImageWidget.defaultErrorWidget(),
      );
    }

    final path = imagePath;
    // The real display rectangle may come from the parent (grid cells, orbit
    // cards, the full player) rather than explicit width/height, so read the
    // constraints instead of assuming the caller sized the bitmap.
    return LayoutBuilder(
      builder: (context, constraints) {
        final target = _decodeTarget(constraints);
        return path.startsWith('http')
            ? _buildNetworkImage(path, target)
            : _buildFileImage(path, target);
      },
    );
  }

  Future<void> _resolveEmbeddedArtwork() async {
    final source = _usablePath(widget.audioSourcePath);
    final directPath = _usablePath(widget.imagePath);
    final isManaged = AlbumArtService.isManagedArtworkPath(directPath);
    if (directPath != null &&
        !isManaged &&
        !AlbumArtService.isNetworkCoverPath(directPath)) {
      return;
    }
    if (source == null && (!isManaged || _resolvedImagePath != null)) {
      return;
    }

    final generation = _resolveGeneration;
    final service = AlbumArtService.instance;
    final cacheGeneration = service.cacheGeneration;
    if (artworkExtractionPaused) {
      _deferredHandle ??= enqueueArtworkResolver(() {
        _deferredHandle = null;
        if (mounted &&
            generation == _resolveGeneration &&
            cacheGeneration == service.cacheGeneration) {
          unawaited(_resolveEmbeddedArtwork());
        }
      });
      return;
    }

    final String? resolvedPath;
    try {
      resolvedPath = source == null
          ? await service.resolveManagedArtworkPath(directPath!)
          : await service.resolveArtworkPath(
              existingPath: widget.imagePath,
              audioSourcePath: source,
              useValidationCache: true,
              expectedCacheGeneration: cacheGeneration,
            );
    } catch (_) {
      return;
    }

    if (!mounted ||
        generation != _resolveGeneration ||
        cacheGeneration != service.cacheGeneration) {
      return;
    }

    final usablePath = _usablePath(resolvedPath);
    if (_resolvedImagePath != usablePath) {
      setState(() {
        _resolvedImagePath = usablePath;
      });
    }
    _pinDisplayedArtwork(usablePath);
  }

  void _cancelDeferredResolution() {
    _deferredHandle?.cancel();
    _deferredHandle = null;
  }

  String? _usablePath(String? path) {
    if (path == null || path.isEmpty) return null;
    return path;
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

  Widget _buildImageFrame(
    Widget child,
    int? frame,
    bool wasSynchronouslyLoaded,
  ) {
    if (wasSynchronouslyLoaded || frame != null) {
      _hasRenderedImage = true;
      return child;
    }
    if (_hasRenderedImage) return child;
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: widget.placeholder ?? CachedImageWidget.defaultPlaceholder(),
    );
  }

  ValueKey<Object?> _imageKey() {
    return ValueKey<Object?>(
      _recoveryNonce == 0
          ? _artworkIdentity
          : '$_artworkIdentity#$_recoveryNonce',
    );
  }

  Widget _buildFileImage(String imagePath, ({int? width, int? height}) target) {
    final provider = BoundedArtworkImage(
      path: imagePath,
      maxWidth: target.width,
      maxHeight: target.height,
    );
    return Image(
      key: _imageKey(),
      image: provider,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      gaplessPlayback: true,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) =>
          _buildImageFrame(child, frame, wasSynchronouslyLoaded),
      errorBuilder: (context, error, stackTrace) {
        _hasRenderedImage = false;
        _recoverFailedFile(provider);
        return SizedBox(
          width: widget.width,
          height: widget.height,
          child: widget.errorWidget ?? CachedImageWidget.defaultErrorWidget(),
        );
      },
    );
  }

  void _recoverFailedFile(BoundedArtworkImage provider) {
    final failedPath = provider.path;
    if (_resolvedImagePath != failedPath ||
        !AlbumArtService.isManagedArtworkPath(failedPath) ||
        !_recoveryAttempted.add(failedPath)) {
      return;
    }
    final service = AlbumArtService.instance;
    final generation = _resolveGeneration;
    final cacheGeneration = service.cacheGeneration;
    bool isCurrent() =>
        mounted &&
        generation == _resolveGeneration &&
        _resolvedImagePath == failedPath &&
        cacheGeneration == service.cacheGeneration;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!isCurrent()) return;
      final source = _usablePath(widget.audioSourcePath);
      final recovered = source == null
          ? await service.resolveManagedArtworkPath(failedPath, repair: true)
          : await service.recoverManagedArtworkAfterDecodeFailure(
              failedPath: failedPath,
              audioSourcePath: source,
              existingPath: failedPath,
            );
      if (!isCurrent()) return;
      if (recovered == failedPath) await provider.evict();
      if (!isCurrent()) return;
      setState(() {
        _recoveryNonce++;
        _resolvedImagePath = recovered;
      });
      _pinDisplayedArtwork(recovered);
    });
  }

  Widget _buildNetworkImage(
    String imagePath,
    ({int? width, int? height}) target,
  ) {
    return Image(
      key: _imageKey(),
      image: BoundedArtworkImage(
        path: imagePath,
        maxWidth: target.width,
        maxHeight: target.height,
      ),
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      gaplessPlayback: true,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) =>
          _buildImageFrame(child, frame, wasSynchronouslyLoaded),
      errorBuilder: (context, error, stackTrace) {
        _hasRenderedImage = false;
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
