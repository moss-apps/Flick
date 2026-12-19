import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/rendering/adaptive_rendering_scope.dart';
import 'package:flick/services/diffuse_wallpaper_service.dart';

/// Shows Diffuse's rendered frames once its optional Android service is ready.
class DiffuseWallpaperBackground extends StatelessWidget {
  const DiffuseWallpaperBackground({
    super.key,
    required this.fallback,
    this.maxTextureDimension = _surfaceLimit,
  }) : assert(maxTextureDimension > 0 && maxTextureDimension <= _surfaceLimit);

  // Matches the Android surface size limit.
  static const _surfaceLimit = 1080;

  final Widget fallback;

  /// Longest edge of the native texture in pixels, before Flutter scales it up.
  final int maxTextureDimension;

  @override
  Widget build(BuildContext context) {
    if (!AdaptiveRenderingScope.of(context).fluidMotionEnabled) {
      return fallback;
    }
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.biggest.isFinite || constraints.biggest.isEmpty) {
          return fallback;
        }

        final size = constraints.biggest * pixelRatio;
        final scale = math.min(
          1.0,
          maxTextureDimension / math.max(size.width, size.height),
        );
        final width = math.max(1, (size.width * scale).round());
        final height = math.max(1, (size.height * scale).round());
        return _DiffuseTexture(
          key: ValueKey((width, height)),
          width: width,
          height: height,
          fallback: fallback,
        );
      },
    );
  }
}

class _DiffuseTexture extends StatefulWidget {
  const _DiffuseTexture({
    super.key,
    required this.width,
    required this.height,
    required this.fallback,
  });

  final int width;
  final int height;
  final Widget fallback;

  @override
  State<_DiffuseTexture> createState() => _DiffuseTextureState();
}

class _DiffuseTextureState extends State<_DiffuseTexture>
    with WidgetsBindingObserver {
  static final _listeners = <int, ValueChanged<int?>>{};
  static int _nextRequest = 0;

  late bool _resumed;
  bool _motionAllowed = false;
  bool _fluidMotionEnabled = true;
  int? _request;
  int? _textureId;

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    final lifecycle = binding.lifecycleState;
    _resumed = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    binding.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tickerEnabled = TickerMode.valuesOf(context).enabled;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    _fluidMotionEnabled = AdaptiveRenderingScope.of(context).fluidMotionEnabled;
    _motionAllowed = tickerEnabled && !reduceMotion && _fluidMotionEnabled;
    _syncStream();
  }

  @override
  void didUpdateWidget(covariant _DiffuseTexture oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncStream();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (_resumed == resumed) return;
    setState(() {
      _resumed = resumed;
      _syncStream();
    });
  }

  static Future<void> _handleNativeMessage(MethodCall call) async {
    if (call.method == 'textureChanged') {
      _listeners[call.arguments['request']]?.call(
        call.arguments['textureId'] as int?,
      );
    }
  }

  void _syncStream() {
    if (!_resumed ||
        !_motionAllowed ||
        AppConstants.animationNormal == Duration.zero) {
      _stopStream();
      return;
    }
    if (_request != null) return;

    final request = ++_nextRequest;
    _request = request;
    if (_listeners.isEmpty) {
      DiffuseWallpaperService.channel.setMethodCallHandler(
        _handleNativeMessage,
      );
    }
    _listeners[request] = (textureId) {
      if (_textureId != textureId) {
        setState(() => _textureId = textureId);
      }
    };
    unawaited(
      _send('start', {
        'request': request,
        'width': widget.width,
        'height': widget.height,
      }),
    );
  }

  void _stopStream() {
    final request = _request;
    if (request == null) return;
    _request = null;
    _textureId = null;
    _listeners.remove(request);
    if (_listeners.isEmpty) {
      DiffuseWallpaperService.channel.setMethodCallHandler(null);
    }
    unawaited(_send('stop', {'request': request}));
  }

  Future<void> _send(String method, Map<String, int> arguments) async {
    try {
      await DiffuseWallpaperService.channel.invokeMethod<Object?>(
        method,
        arguments,
      );
    } on PlatformException {
      // Keep showing the local background if the native stream is unavailable.
    } on MissingPluginException {
      // A native texture producer is optional.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopStream();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_fluidMotionEnabled) return widget.fallback;
    final textureId = _textureId;
    if (textureId == null) return widget.fallback;
    return ExcludeSemantics(
      child: IgnorePointer(child: Texture(textureId: textureId)),
    );
  }
}
