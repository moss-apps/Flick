import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Decodes local or remote artwork at the smallest size that still covers its
/// display rectangle, preserving the source aspect ratio.
///
/// The stock `ResizeImage` policies cannot express this: [ResizeImagePolicy.exact]
/// forces the requested box (distorting non-square art), while
/// [ResizeImagePolicy.fit] fits *inside* the box and can undersample the axis
/// that `BoxFit.cover` crops into. This provider uses the decoder's intrinsic
/// size callback to scale by the larger of the two cover ratios.
///
/// Both [maxWidth] and [maxHeight] are physical pixels. When only one is set,
/// the other axis follows the source aspect ratio. Images are never upscaled;
/// decoding larger than the source only wastes memory.
@immutable
class BoundedArtworkImage extends ImageProvider<BoundedArtworkImage> {
  const BoundedArtworkImage({required this.path, this.maxWidth, this.maxHeight})
    : assert(path != ''),
      assert(maxWidth == null || maxWidth > 0),
      assert(maxHeight == null || maxHeight > 0);

  /// A filesystem path or an HTTP(S) URL.
  final String path;

  final int? maxWidth;
  final int? maxHeight;

  bool get _isNetwork => path.startsWith('http');

  @override
  Future<BoundedArtworkImage> obtainKey(ImageConfiguration configuration) {
    return SynchronousFuture<BoundedArtworkImage>(this);
  }

  @override
  ImageStreamCompleter loadImage(
    BoundedArtworkImage key,
    ImageDecoderCallback decode,
  ) {
    return MultiFrameImageStreamCompleter(
      codec: _loadCodec(key, decode),
      scale: 1.0,
      debugLabel: key.path,
    );
  }

  Future<ui.Codec> _loadCodec(
    BoundedArtworkImage key,
    ImageDecoderCallback decode,
  ) async {
    final ui.ImmutableBuffer buffer;
    if (key._isNetwork) {
      // Share the app's network image cache instead of decoding an unbounded
      // NetworkImage; the cache manager already backs ImagePreloader.
      final file = await DefaultCacheManager().getSingleFile(key.path);
      buffer = await ui.ImmutableBuffer.fromUint8List(await file.readAsBytes());
    } else {
      buffer = await ui.ImmutableBuffer.fromFilePath(key.path);
    }
    return decode(
      buffer,
      getTargetSize: (intrinsicWidth, intrinsicHeight) {
        return targetSizeFor(
          intrinsicWidth: intrinsicWidth,
          intrinsicHeight: intrinsicHeight,
          maxWidth: key.maxWidth,
          maxHeight: key.maxHeight,
        );
      },
    );
  }

  /// Cover-aware decode size for an image of [intrinsicWidth] x
  /// [intrinsicHeight] drawn with `BoxFit.cover` into a box capped at
  /// [maxWidth] x [maxHeight].
  @visibleForTesting
  static ui.TargetImageSize targetSizeFor({
    required int intrinsicWidth,
    required int intrinsicHeight,
    int? maxWidth,
    int? maxHeight,
  }) {
    if (intrinsicWidth <= 0 || intrinsicHeight <= 0) {
      return const ui.TargetImageSize();
    }

    double scale;
    if (maxWidth != null && maxHeight != null) {
      scale = math.max(maxWidth / intrinsicWidth, maxHeight / intrinsicHeight);
    } else if (maxWidth != null) {
      scale = maxWidth / intrinsicWidth;
    } else if (maxHeight != null) {
      scale = maxHeight / intrinsicHeight;
    } else {
      return const ui.TargetImageSize();
    }

    if (scale >= 1.0) {
      return const ui.TargetImageSize();
    }
    return ui.TargetImageSize(
      width: math.max(1, (intrinsicWidth * scale).round()),
      height: math.max(1, (intrinsicHeight * scale).round()),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is BoundedArtworkImage &&
        other.path == path &&
        other.maxWidth == maxWidth &&
        other.maxHeight == maxHeight;
  }

  @override
  int get hashCode => Object.hash(path, maxWidth, maxHeight);

  @override
  String toString() {
    return 'BoundedArtworkImage("$path", $maxWidth×$maxHeight)';
  }
}
