import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/rendering/adaptive_rendering_scope.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/features/player/widgets/ambient_background.dart';
import 'package:flick/models/song.dart';

/// Slow, album-colour-driven motion for the Now Playing layouts.
///
/// The heavy lifting is a tiny fragment shader. Prefer the blurred-artwork
/// variant when the current song has art and its shader loaded; otherwise use
/// the procedural palette shader, and finally [AmbientBackground] so the
/// player never shows a blank background.
class FluidBackground extends StatefulWidget {
  const FluidBackground({
    super.key,
    required this.song,
    required this.albumColor,
    required this.backgroundBlend,
    required this.isPlaying,
  });

  final Song song;
  final Color? albumColor;
  final double backgroundBlend;
  final bool isPlaying;

  @override
  State<FluidBackground> createState() => _FluidBackgroundState();
}

class _FluidBackgroundState extends State<FluidBackground>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const _paletteShaderAsset = 'shaders/fluid_background.frag';
  static const _artShaderAsset = 'shaders/fluid_art_background.frag';
  static const _targetFrameSeconds = 1 / 30;
  static const _artCrossfadeDuration = Duration(milliseconds: 900);

  ui.FragmentShader? _shader;
  ui.FragmentShader? _artShader;
  bool _paletteShaderFailed = false;
  bool _artShaderFailed = false;

  ui.Image? _artImage;
  ui.Image? _previousArtImage;
  late final AnimationController _artCrossfade;
  int _artRequest = 0;

  late final Ticker _ticker;
  final ValueNotifier<double> _time = ValueNotifier<double>(0);

  Duration _elapsedBase = Duration.zero;
  Duration _lastTick = Duration.zero;
  double _lastPaintedSeconds = -1;

  bool _appResumed = true;
  bool _tickerMode = true;
  bool _reduceMotion = false;
  bool _animationsEnabled = true;
  bool _fluidMotionEnabled = true;

  late _FluidPalette _paletteFrom;
  late _FluidPalette _paletteTo;
  double _paletteStart = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _appResumed = lifecycle == null || lifecycle == AppLifecycleState.resumed;

    final palette = _paletteFor(widget.albumColor, widget.backgroundBlend);
    _paletteFrom = palette;
    _paletteTo = palette;

    _artCrossfade = AnimationController(
      vsync: this,
      duration: _artCrossfadeDuration,
      value: 1,
    );
    _ticker = createTicker(_onTick);
    _loadShaders();
    _loadArtwork();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerMode = TickerMode.valuesOf(context).enabled;
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _animationsEnabled = AppConstants.animationNormal != Duration.zero;
    _fluidMotionEnabled = AdaptiveRenderingScope.of(context).fluidMotionEnabled;
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant FluidBackground oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.song.albumArt != widget.song.albumArt ||
        oldWidget.song.filePath != widget.song.filePath) {
      _loadArtwork();
    }

    if (oldWidget.albumColor != widget.albumColor ||
        oldWidget.backgroundBlend != widget.backgroundBlend) {
      _paletteFrom = _currentPalette(_time.value);
      _paletteTo = _paletteFor(widget.albumColor, widget.backgroundBlend);
      _paletteStart = _time.value;
    }

    _animationsEnabled = AppConstants.animationNormal != Duration.zero;
    _syncTicker();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appResumed = state == AppLifecycleState.resumed;
    _syncTicker();
  }

  Future<void> _loadShaders() async {
    await Future.wait<void>([_loadPaletteShader(), _loadArtShader()]);
  }

  Future<void> _loadPaletteShader() async {
    try {
      final program = await ui.FragmentProgram.fromAsset(_paletteShaderAsset);
      if (!mounted) return;
      setState(() {
        _shader = program.fragmentShader();
      });
      _syncTicker();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _paletteShaderFailed = true;
      });
    }
  }

  Future<void> _loadArtShader() async {
    try {
      final program = await ui.FragmentProgram.fromAsset(_artShaderAsset);
      if (!mounted) return;
      setState(() {
        _artShader = program.fragmentShader();
      });
      _syncTicker();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _artShaderFailed = true;
      });
    }
  }

  Future<void> _loadArtwork() async {
    final request = ++_artRequest;
    final image = await loadSharedBlurredArtwork(widget.song);
    if (!mounted || request != _artRequest) return;

    if (identical(image, _artImage)) return;

    final hadArtwork = _artImage != null;
    setState(() {
      _previousArtImage = hadArtwork ? _artImage : null;
      _artImage = image;
    });

    if (!hadArtwork || image == null || !_animationsEnabled || _reduceMotion) {
      _previousArtImage = null;
      _artCrossfade.value = 1;
    } else {
      _artCrossfade.forward(from: 0);
    }

    _syncTicker();
  }

  bool get _hasRenderableShader =>
      (_artShader != null && _artImage != null) || _shader != null;

  bool get _motionAllowed =>
      _hasRenderableShader &&
      widget.isPlaying &&
      _appResumed &&
      _tickerMode &&
      _animationsEnabled &&
      _fluidMotionEnabled &&
      !_reduceMotion;

  void _syncTicker() {
    if (!mounted) return;

    if (_motionAllowed) {
      if (!_ticker.isActive) {
        _lastTick = Duration.zero;
        _ticker.start();
      }
      return;
    }

    if (_ticker.isActive) {
      _elapsedBase += _lastTick;
      _lastTick = Duration.zero;
      _ticker.stop();
    }
  }

  void _onTick(Duration elapsed) {
    _lastTick = elapsed;
    final total = _elapsedBase + elapsed;
    final seconds = total.inMicroseconds / Duration.microsecondsPerSecond;

    if (seconds - _lastPaintedSeconds < _targetFrameSeconds) return;
    _lastPaintedSeconds = seconds;
    _time.value = seconds;
  }

  _FluidPalette _currentPalette(double seconds) {
    final progress = ((seconds - _paletteStart) / 0.9).clamp(0.0, 1.0);
    if (progress >= 1) return _paletteTo;
    return _FluidPalette.lerp(
      _paletteFrom,
      _paletteTo,
      Curves.easeInOutCubic.transform(progress),
    );
  }

  _FluidPalette _paletteFor(Color? albumColor, double blend) {
    final tint = albumColor ?? const Color(0xFF9A9AA2);
    final base = Color.lerp(
      const Color(0xFF07080A),
      tint,
      (blend * 0.28 + 0.015).clamp(0.0, 0.12),
    )!;
    final mid = Color.lerp(
      const Color(0xFF101216),
      tint,
      (0.08 + blend * 0.9).clamp(0.0, 0.38),
    )!;
    final glow = Color.lerp(tint, Colors.white, 0.12)!;

    return _FluidPalette(base: base, mid: mid, glow: glow);
  }

  @override
  Widget build(BuildContext context) {
    final fallback = AmbientBackground(song: widget.song);

    if (!_animationsEnabled || _reduceMotion || !_fluidMotionEnabled) {
      return fallback;
    }

    final artShader = _artShader;
    final artImage = _artImage;
    final paletteShader = _shader;

    Widget? fluid;
    String? fluidKey;

    if (artShader != null && artImage != null) {
      fluid = RepaintBoundary(
        child: ExcludeSemantics(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _FluidArtPainter(
                shader: artShader,
                time: _time,
                artCrossfade: _artCrossfade,
                devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
                paletteFrom: _paletteFrom,
                paletteTo: _paletteTo,
                paletteStart: _paletteStart,
                intensity: (0.55 + widget.backgroundBlend * 1.2).clamp(
                  0.55,
                  0.9,
                ),
                artImage: artImage,
                previousArtImage: _previousArtImage,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );
      fluidKey = 'fluid-art';
    } else if (paletteShader != null) {
      fluid = RepaintBoundary(
        child: ExcludeSemantics(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _FluidPainter(
                shader: paletteShader,
                time: _time,
                devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
                paletteFrom: _paletteFrom,
                paletteTo: _paletteTo,
                paletteStart: _paletteStart,
                intensity: (0.55 + widget.backgroundBlend * 1.2).clamp(
                  0.55,
                  0.9,
                ),
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );
      fluidKey = 'fluid-shader';
    }

    if (fluid == null) {
      if (_paletteShaderFailed && _artShaderFailed) {
        return fallback;
      }
      return AnimatedSwitcher(
        duration: AppConstants.animationSlow,
        child: KeyedSubtree(
          key: const ValueKey<String>('fluid-ambient'),
          child: fallback,
        ),
      );
    }

    return AnimatedSwitcher(
      duration: AppConstants.animationSlow,
      child: KeyedSubtree(key: ValueKey<String>(fluidKey!), child: fluid),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _artCrossfade.dispose();
    _ticker.dispose();
    _time.dispose();
    _shader?.dispose();
    _artShader?.dispose();
    super.dispose();
  }
}

@immutable
class _FluidPalette {
  const _FluidPalette({
    required this.base,
    required this.mid,
    required this.glow,
  });

  final Color base;
  final Color mid;
  final Color glow;

  static _FluidPalette lerp(_FluidPalette a, _FluidPalette b, double t) {
    return _FluidPalette(
      base: Color.lerp(a.base, b.base, t)!,
      mid: Color.lerp(a.mid, b.mid, t)!,
      glow: Color.lerp(a.glow, b.glow, t)!,
    );
  }
}

class _FluidPainter extends CustomPainter {
  _FluidPainter({
    required this.shader,
    required this.time,
    required this.devicePixelRatio,
    required this.paletteFrom,
    required this.paletteTo,
    required this.paletteStart,
    required this.intensity,
  }) : super(repaint: time);

  final ui.FragmentShader shader;
  final ValueListenable<double> time;
  final double devicePixelRatio;
  final _FluidPalette paletteFrom;
  final _FluidPalette paletteTo;
  final double paletteStart;
  final double intensity;

  final Paint _paint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final seconds = time.value;
    final progress = ((seconds - paletteStart) / 0.9).clamp(0.0, 1.0);
    final palette = progress >= 1
        ? paletteTo
        : _FluidPalette.lerp(
            paletteFrom,
            paletteTo,
            Curves.easeInOutCubic.transform(progress),
          );

    final width = size.width * devicePixelRatio;
    final height = size.height * devicePixelRatio;

    shader.setFloat(0, width);
    shader.setFloat(1, height);
    shader.setFloat(2, seconds);
    shader.setFloat(3, palette.base.r);
    shader.setFloat(4, palette.base.g);
    shader.setFloat(5, palette.base.b);
    shader.setFloat(6, palette.mid.r);
    shader.setFloat(7, palette.mid.g);
    shader.setFloat(8, palette.mid.b);
    shader.setFloat(9, palette.glow.r);
    shader.setFloat(10, palette.glow.g);
    shader.setFloat(11, palette.glow.b);
    shader.setFloat(12, intensity);
    shader.setFloat(13, 0);

    _paint.shader = shader;
    canvas.drawRect(Offset.zero & size, _paint);
  }

  @override
  bool shouldRepaint(covariant _FluidPainter oldDelegate) {
    return oldDelegate.shader != shader ||
        oldDelegate.time != time ||
        oldDelegate.devicePixelRatio != devicePixelRatio ||
        oldDelegate.paletteFrom != paletteFrom ||
        oldDelegate.paletteTo != paletteTo ||
        oldDelegate.paletteStart != paletteStart ||
        oldDelegate.intensity != intensity;
  }
}

class _FluidArtPainter extends CustomPainter {
  _FluidArtPainter({
    required this.shader,
    required this.time,
    required this.artCrossfade,
    required this.devicePixelRatio,
    required this.paletteFrom,
    required this.paletteTo,
    required this.paletteStart,
    required this.intensity,
    required this.artImage,
    required this.previousArtImage,
  }) : super(repaint: Listenable.merge([time, artCrossfade]));

  final ui.FragmentShader shader;
  final ValueListenable<double> time;
  final Animation<double> artCrossfade;
  final double devicePixelRatio;
  final _FluidPalette paletteFrom;
  final _FluidPalette paletteTo;
  final double paletteStart;
  final double intensity;
  final ui.Image artImage;
  final ui.Image? previousArtImage;

  final Paint _paint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final seconds = time.value;
    final progress = ((seconds - paletteStart) / 0.9).clamp(0.0, 1.0);
    final palette = progress >= 1
        ? paletteTo
        : _FluidPalette.lerp(
            paletteFrom,
            paletteTo,
            Curves.easeInOutCubic.transform(progress),
          );

    final previous = previousArtImage;
    final artMix = previous == null
        ? 0.0
        : Curves.easeInOutCubic.transform(artCrossfade.value);

    final width = size.width * devicePixelRatio;
    final height = size.height * devicePixelRatio;

    shader.setFloat(0, width);
    shader.setFloat(1, height);
    shader.setFloat(2, seconds);
    shader.setFloat(3, palette.base.r);
    shader.setFloat(4, palette.base.g);
    shader.setFloat(5, palette.base.b);
    shader.setFloat(6, palette.mid.r);
    shader.setFloat(7, palette.mid.g);
    shader.setFloat(8, palette.mid.b);
    shader.setFloat(9, intensity);
    shader.setFloat(10, 0.45);
    shader.setFloat(11, artMix);

    shader.setImageSampler(0, previous ?? artImage);
    shader.setImageSampler(1, artImage);

    _paint.shader = shader;
    canvas.drawRect(Offset.zero & size, _paint);
  }

  @override
  bool shouldRepaint(covariant _FluidArtPainter oldDelegate) {
    return oldDelegate.shader != shader ||
        oldDelegate.time != time ||
        oldDelegate.artCrossfade != artCrossfade ||
        oldDelegate.devicePixelRatio != devicePixelRatio ||
        oldDelegate.paletteFrom != paletteFrom ||
        oldDelegate.paletteTo != paletteTo ||
        oldDelegate.paletteStart != paletteStart ||
        oldDelegate.intensity != intensity ||
        oldDelegate.artImage != artImage ||
        oldDelegate.previousArtImage != previousArtImage;
  }
}

/// Static approximation of the fluid background used by layout previews.
///
/// It deliberately avoids loading the shader so the settings sheet stays
/// cheap and can show the look before the effect is enabled.
class FluidPreviewBackground extends StatelessWidget {
  const FluidPreviewBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accent;

    return ExcludeSemantics(
      child: IgnorePointer(
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.4, -0.55),
                  radius: 1.4,
                  colors: [
                    accent.withValues(alpha: 0.14),
                    accent.withValues(alpha: 0.04),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.7, 0.8),
                  radius: 1.1,
                  colors: [
                    const Color(0xFF4A4A55).withValues(alpha: 0.10),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            const CustomPaint(painter: _FluidRibPainter()),
          ],
        ),
      ),
    );
  }
}

class _FluidRibPainter extends CustomPainter {
  const _FluidRibPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..strokeWidth = 0.8;
    final step = size.width / 18;

    for (var x = step / 2; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _FluidRibPainter oldDelegate) => false;
}
