import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flick/core/rendering/adaptive_rendering_scope.dart';
import 'package:flick/services/lyrics_service.dart';
import 'package:flick/services/player_service.dart';

/// Renders a single lyric line as karaoke-style text based on playback
/// position.
///
/// [KaraokeEffect.sweep] sweeps a soft highlight through each word's timing
/// window; [KaraokeEffect.wordByWord] smoothly illuminates each whole word as
/// it is sung. Real enhanced-LRC word timings drive the highlight; plain
/// synced lines fall back to a single whole-line window split into tokens.
///
/// The widget extrapolates between engine position ticks with a frame ticker
/// and eases small timing corrections, so the highlight advances smoothly
/// without jumping backward when position updates arrive irregularly. Text
/// layout is cached and animation frames repaint without rebuilding widgets.
class KaraokeLyricLine extends StatefulWidget {
  final PlayerService playerService;
  final LyricsService lyricsService;
  final LyricsData lyrics;
  final int lineIndex;
  final TextAlign textAlign;
  final TextStyle style;
  final Color sungColor;
  final Color unsungColor;
  final KaraokeEffect effect;
  final int? maxLines;

  /// Position source to sweep against. Defaults to the player's own position;
  /// carousel peek stages pass a static source so their sweep stays put.
  final ValueNotifier<Duration>? positionNotifier;

  /// False for peek stages: no ticker, no sweep.
  final bool active;

  const KaraokeLyricLine({
    super.key,
    required this.playerService,
    required this.lyricsService,
    required this.lyrics,
    required this.lineIndex,
    required this.textAlign,
    required this.style,
    required this.sungColor,
    required this.unsungColor,
    this.effect = KaraokeEffect.sweep,
    this.maxLines = 2,
    this.positionNotifier,
    this.active = true,
  });

  @override
  State<KaraokeLyricLine> createState() => _KaraokeLyricLineState();
}

class _KaraokeLyricLineState extends State<KaraokeLyricLine>
    with SingleTickerProviderStateMixin {
  static const Duration _seekSnapThreshold = Duration(milliseconds: 600);
  static const double _correctionFactor = 0.14;

  late List<LyricsWord> _segments;
  Duration _visualPosition = Duration.zero;
  Duration _reportedPosition = Duration.zero;
  Duration _reportedAtElapsed = Duration.zero;
  Duration _lastFrameElapsed = Duration.zero;
  bool _isPlaying = false;
  bool _motionAllowed = true;
  Ticker? _ticker;
  final ValueNotifier<int> _repaint = ValueNotifier<int>(0);

  _KaraokeLayout? _layout;
  double? _layoutWidth;
  TextStyle? _layoutStyle;
  TextScaler? _layoutScaler;
  TextDirection? _layoutDirection;
  TextAlign? _layoutAlign;
  int? _layoutMaxLines;
  List<LyricsWord>? _layoutSegments;
  String? _layoutText;
  Color? _layoutSungColor;
  Color? _layoutUnsungColor;

  ValueNotifier<Duration> get _positionNotifier =>
      widget.positionNotifier ?? widget.playerService.positionNotifier;

  @override
  void initState() {
    super.initState();
    _visualPosition = _positionNotifier.value;
    _reportedPosition = _visualPosition;
    _isPlaying = widget.playerService.isPlayingNotifier.value;
    _positionNotifier.addListener(_onPositionTick);
    widget.playerService.isPlayingNotifier.addListener(_onPlayingChanged);
    _resolveSegments();
    _updateTicker();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motionAllowed = AdaptiveRenderingScope.of(context).karaokeMotionEnabled;
    _updateTicker();
  }

  @override
  void didUpdateWidget(covariant KaraokeLyricLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldNotifier =
        oldWidget.positionNotifier ?? oldWidget.playerService.positionNotifier;
    if (!identical(oldNotifier, _positionNotifier)) {
      oldNotifier.removeListener(_onPositionTick);
      _positionNotifier.addListener(_onPositionTick);
      _reportedPosition = _positionNotifier.value;
      _visualPosition = _reportedPosition;
      _reportedAtElapsed = _lastFrameElapsed;
    }
    if (!identical(oldWidget.lyrics, widget.lyrics) ||
        oldWidget.lineIndex != widget.lineIndex) {
      _reportedPosition = _positionNotifier.value;
      _visualPosition = _reportedPosition;
      _reportedAtElapsed = _lastFrameElapsed;
      _resolveSegments();
    } else if (oldWidget.effect != widget.effect) {
      _resolveSegments();
    }
    _updateTicker();
  }

  void _resolveSegments() {
    final resolved = widget.lyricsService.resolveWords(
      widget.lyrics,
      widget.lineIndex,
    );
    final split = <LyricsWord>[
      for (final word in resolved) ...LyricsService.splitKaraokeWord(word),
    ];
    _segments = widget.effect == KaraokeEffect.wordByWord
        ? LyricsService.groupKaraokeWords(split)
        : split;
  }

  void _onPositionTick() {
    if (!mounted) return;
    final position = _positionNotifier.value;
    _reportedPosition = position;
    if (!_isPlaying || _ticker == null || !widget.active || !_motionAllowed) {
      _visualPosition = position;
      _notifyRepaint();
    } else {
      // The frame ticker extrapolates from the previous report; keep only
      // the latest report timestamp so the next frame can ease small drift.
      _reportedAtElapsed = _lastFrameElapsed;
    }
  }

  void _onPlayingChanged() {
    final playing = widget.playerService.isPlayingNotifier.value;
    if (playing == _isPlaying) return;
    if (playing) {
      _isPlaying = true;
      _reportedPosition = _positionNotifier.value;
      _visualPosition = _reportedPosition;
      _reportedAtElapsed = Duration.zero;
      _lastFrameElapsed = Duration.zero;
      _updateTicker();
    } else {
      // Freeze extrapolation at the current predicted position so pausing
      // does not jump the highlight.
      _isPlaying = false;
      _updateTicker();
    }
    _notifyRepaint();
  }

  void _updateTicker() {
    final shouldRun =
        widget.active &&
        _motionAllowed &&
        _isPlaying &&
        _segments.isNotEmpty &&
        mounted;
    if (shouldRun && _ticker == null) {
      _lastFrameElapsed = Duration.zero;
      _reportedPosition = _positionNotifier.value;
      _visualPosition = _reportedPosition;
      _reportedAtElapsed = Duration.zero;
      _ticker = createTicker(_onFrame)..start();
    } else if (!shouldRun && _ticker != null) {
      _ticker!.dispose();
      _ticker = null;
      _notifyRepaint();
    }
  }

  void _onFrame(Duration elapsed) {
    if (!mounted) return;
    var delta = elapsed - _lastFrameElapsed;
    _lastFrameElapsed = elapsed;
    if (delta < Duration.zero) delta = Duration.zero;
    _visualPosition += delta;

    final expected = _reportedPosition + (elapsed - _reportedAtElapsed);
    final difference = expected - _visualPosition;
    if (difference.abs() > _seekSnapThreshold) {
      _visualPosition = expected;
    } else if (difference != Duration.zero) {
      _visualPosition += Duration(
        microseconds: (difference.inMicroseconds * _correctionFactor).round(),
      );
    }
    _notifyRepaint();
  }

  void _notifyRepaint() {
    if (!mounted) return;
    _repaint.value++;
  }

  _KaraokeLayout _ensureLayout({
    required String text,
    required double width,
    required TextStyle style,
    required Color sungColor,
    required Color unsungColor,
    required TextScaler textScaler,
    required TextDirection textDirection,
    required TextAlign textAlign,
  }) {
    final existing = _layout;
    if (existing != null &&
        _layoutWidth == width &&
        _layoutStyle == style &&
        _layoutScaler == textScaler &&
        _layoutDirection == textDirection &&
        _layoutAlign == textAlign &&
        _layoutMaxLines == widget.maxLines &&
        identical(_layoutSegments, _segments) &&
        _layoutText == text &&
        _layoutSungColor == sungColor &&
        _layoutUnsungColor == unsungColor) {
      return existing;
    }
    existing?.dispose();
    final layout = _KaraokeLayout.build(
      text: text,
      width: width,
      style: style,
      sungColor: sungColor,
      unsungColor: unsungColor,
      textScaler: textScaler,
      textDirection: textDirection,
      textAlign: textAlign,
      maxLines: widget.maxLines,
      segments: _segments,
    );
    _layout = layout;
    _layoutWidth = width;
    _layoutStyle = style;
    _layoutScaler = textScaler;
    _layoutDirection = textDirection;
    _layoutAlign = textAlign;
    _layoutMaxLines = widget.maxLines;
    _layoutSegments = _segments;
    _layoutText = text;
    _layoutSungColor = sungColor;
    _layoutUnsungColor = unsungColor;
    return layout;
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _layout?.dispose();
    _repaint.dispose();
    _positionNotifier.removeListener(_onPositionTick);
    widget.playerService.isPlayingNotifier.removeListener(_onPlayingChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_segments.isEmpty) {
      return Text(
        widget.lyrics.lines[widget.lineIndex].text,
        maxLines: widget.maxLines,
        overflow: TextOverflow.fade,
        textAlign: widget.textAlign,
        style: widget.style,
      );
    }

    final effectiveStyle = DefaultTextStyle.of(
      context,
    ).style.merge(widget.style);
    if (!_motionAllowed) {
      // Battery saver keeps the active line highlighted without a moving
      // sweep or per-frame ticker.
      return Text(
        widget.lyrics.lines[widget.lineIndex].text,
        maxLines: widget.maxLines,
        overflow: TextOverflow.fade,
        textAlign: widget.textAlign,
        style: effectiveStyle.copyWith(color: widget.sungColor),
      );
    }
    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);
    final text = [for (final segment in _segments) segment.text].join();

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final layout = _ensureLayout(
          text: text,
          width: width,
          style: effectiveStyle,
          sungColor: widget.sungColor,
          unsungColor: widget.unsungColor,
          textScaler: textScaler,
          textDirection: textDirection,
          textAlign: widget.textAlign,
        );
        return SizedBox(
          width: double.infinity,
          height: layout.height,
          child: CustomPaint(
            painter: _KaraokePainter(
              layout: layout,
              segments: _segments,
              effect: widget.effect,
              sungColor: widget.sungColor,
              unsungColor: widget.unsungColor,
              position: () => _visualPosition,
              repaint: _repaint,
            ),
          ),
        );
      },
    );
  }
}

class _KaraokeLayout {
  final double width;
  final double height;
  final TextPainter unsungPainter;
  final TextPainter sungPainter;
  final List<List<Rect>> wordBoxes;

  const _KaraokeLayout({
    required this.width,
    required this.height,
    required this.unsungPainter,
    required this.sungPainter,
    required this.wordBoxes,
  });

  static _KaraokeLayout build({
    required String text,
    required double width,
    required TextStyle style,
    required Color sungColor,
    required Color unsungColor,
    required TextScaler textScaler,
    required TextDirection textDirection,
    required TextAlign textAlign,
    required int? maxLines,
    required List<LyricsWord> segments,
  }) {
    TextPainter createPainter(Color color) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: style.copyWith(color: color),
        ),
        textAlign: textAlign,
        textDirection: textDirection,
        textScaler: textScaler,
        maxLines: maxLines,
      );
      painter.layout(minWidth: width, maxWidth: width);
      return painter;
    }

    final unsung = createPainter(unsungColor);
    final sung = createPainter(sungColor);
    final boxes = <List<Rect>>[];
    var offset = 0;
    for (final segment in segments) {
      final start = offset;
      offset += segment.text.length;
      final selection = TextSelection(baseOffset: start, extentOffset: offset);
      final textBoxes = unsung.getBoxesForSelection(selection);
      boxes.add([
        for (final box in textBoxes)
          Rect.fromLTRB(box.left, box.top, box.right, box.bottom),
      ]);
    }
    return _KaraokeLayout(
      width: width,
      height: unsung.height,
      unsungPainter: unsung,
      sungPainter: sung,
      wordBoxes: boxes,
    );
  }

  void dispose() {
    unsungPainter.dispose();
    sungPainter.dispose();
  }
}

class _KaraokePainter extends CustomPainter {
  static const double _fillEpsilon = 0.0005;
  static const double _sweepEdgeMs = 80;

  final _KaraokeLayout layout;
  final List<LyricsWord> segments;
  final KaraokeEffect effect;
  final Color sungColor;
  final Color unsungColor;
  final Duration Function() position;

  _KaraokePainter({
    required this.layout,
    required this.segments,
    required this.effect,
    required this.sungColor,
    required this.unsungColor,
    required this.position,
    required Listenable repaint,
  }) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    final currentPosition = position();
    final count = segments.length < layout.wordBoxes.length
        ? segments.length
        : layout.wordBoxes.length;
    if (count == 0) return;

    final progress = List<double>.generate(count, (index) {
      final word = segments[index];
      final value = effect == KaraokeEffect.sweep
          ? LyricsService.fillForWord(word, currentPosition)
          : LyricsService.wordIlluminationFor(word, currentPosition);
      return value.clamp(0.0, 1.0);
    });

    var anySung = false;
    var anyUnsung = false;
    for (final value in progress) {
      if (value > _fillEpsilon) anySung = true;
      if (value < 1.0 - _fillEpsilon) anyUnsung = true;
    }

    if (!anySung) {
      layout.unsungPainter.paint(canvas, Offset.zero);
      return;
    }

    // Paint the unsung layer only where words are not fully sung so completed
    // glyphs are never blended twice.
    if (anyUnsung) {
      final path = Path();
      for (var i = 0; i < count; i++) {
        if (progress[i] < 1.0 - _fillEpsilon) {
          _addWordToPath(path, layout.wordBoxes[i]);
        }
      }
      canvas.save();
      canvas.clipPath(path);
      layout.unsungPainter.paint(canvas, Offset.zero);
      canvas.restore();
    }

    final completedPath = Path();
    var hasCompleted = false;
    for (var i = 0; i < count; i++) {
      if (progress[i] >= 1.0 - _fillEpsilon) {
        _addWordToPath(completedPath, layout.wordBoxes[i]);
        hasCompleted = true;
      }
    }
    if (hasCompleted) {
      canvas.save();
      canvas.clipPath(completedPath);
      layout.sungPainter.paint(canvas, Offset.zero);
      canvas.restore();
    }

    for (var i = 0; i < count; i++) {
      final value = progress[i];
      if (value <= _fillEpsilon || value >= 1.0 - _fillEpsilon) continue;
      if (effect == KaraokeEffect.sweep) {
        _paintSweepWord(canvas, i, value);
      } else {
        _paintWordFade(canvas, i, value);
      }
    }
  }

  void _paintSweepWord(Canvas canvas, int index, double progress) {
    final word = segments[index];
    final durationMs = word.end.inMilliseconds - word.start.inMilliseconds;
    final edgeFraction = durationMs > 0
        ? (_sweepEdgeMs / durationMs).clamp(0.0, progress)
        : 0.0;
    final edgeStart = (progress - edgeFraction).clamp(0.0, progress - 0.0001);
    final boxes = layout.wordBoxes[index];
    for (final rect in boxes) {
      if (rect.isEmpty) continue;
      canvas.save();
      canvas.clipRect(rect);
      canvas.saveLayer(rect, Paint());
      layout.sungPainter.paint(canvas, Offset.zero);
      final mask = Paint()..blendMode = BlendMode.dstIn;
      if (edgeFraction > 0.0001) {
        mask.shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [Colors.white, Colors.white, Colors.transparent],
          stops: [0.0, edgeStart, progress],
        ).createShader(rect);
      } else {
        mask.shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [Colors.white, Colors.transparent],
          stops: [0.0, progress],
        ).createShader(rect);
      }
      canvas.drawRect(rect, mask);
      canvas.restore();
      canvas.restore();
    }
  }

  void _paintWordFade(Canvas canvas, int index, double progress) {
    final boxes = layout.wordBoxes[index];
    if (boxes.isEmpty) return;
    final path = Path();
    _addWordToPath(path, boxes);
    final bounds = path.getBounds();
    if (bounds.isEmpty) return;
    canvas.save();
    canvas.clipPath(path);
    canvas.saveLayer(
      bounds,
      Paint()..color = Color.fromRGBO(255, 255, 255, progress),
    );
    layout.sungPainter.paint(canvas, Offset.zero);
    canvas.restore();
    canvas.restore();
  }

  void _addWordToPath(Path path, List<Rect> boxes) {
    for (final rect in boxes) {
      if (!rect.isEmpty) path.addRect(rect);
    }
  }

  @override
  bool shouldRepaint(covariant _KaraokePainter oldDelegate) {
    return oldDelegate.layout != layout ||
        !identical(oldDelegate.segments, segments) ||
        oldDelegate.effect != effect ||
        oldDelegate.sungColor != sungColor ||
        oldDelegate.unsungColor != unsungColor;
  }
}
