import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent, ScrollDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flick/core/rendering/adaptive_rendering_scope.dart';
import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/features/player/widgets/album_color_helpers.dart';
import 'package:flick/features/player/widgets/karaoke_lyric_line.dart';
import 'package:flick/features/player/widgets/lyrics_alignment.dart';
import 'package:flick/providers/app_preferences_provider.dart';
import 'package:flick/services/lyrics_romanization_service.dart';
import 'package:flick/services/lyrics_service.dart';
import 'package:flick/services/player_service.dart';

/// Synced lyrics list with a fixed focus anchor: the active line pins at
/// [_anchorFraction] of the viewport height, per-line geometry comes from a
/// measured-height registry (TextPainter estimates until real sizes arrive),
/// and animations are single-flight — a new target simply interrupts the
/// previous animateTo.
///
/// User drags suspend auto-following; it resumes after [_followResumeMs] of
/// idle, or immediately on a tap-to-seek or external seek.
class SyncedLyricsView extends ConsumerStatefulWidget {
  final PlayerService playerService;
  final LyricsService lyricsService;
  final LyricsData lyrics;
  final Color? albumColor;

  /// Playback clock to follow. Defaults to the player's own position, but
  /// carousel peek stages pass a static source so only the playing song's
  /// lyrics run.
  final ValueNotifier<Duration>? positionNotifier;

  /// False for peek stages: renders statically without following playback.
  final bool active;

  const SyncedLyricsView({
    super.key,
    required this.playerService,
    required this.lyricsService,
    required this.lyrics,
    this.albumColor,
    this.positionNotifier,
    this.active = true,
  });

  @override
  ConsumerState<SyncedLyricsView> createState() => _SyncedLyricsViewState();
}

class _SyncedLyricsViewState extends ConsumerState<SyncedLyricsView> {
  static const double _anchorFraction = 0.32;
  static const int _followResumeMs = 4000;
  static const int _seekBackThresholdMs = 1200;
  static const int _seekForwardThresholdMs = 3000;
  static const double _measureEpsilonPx = 0.5;
  static const double _correctionMinDeltaPx = 6;

  final ScrollController _scrollController = ScrollController();
  final LyricsRomanizationService _romanization = LyricsRomanizationService();

  List<double> _inactiveEstimates = const [];
  List<double> _activeEstimates = const [];
  List<double?> _measuredHeights = const [];
  List<double> _lineTops = const [];
  List<String?> _romanizedLines = const [];
  double? _estimatesForWidth;
  LyricsData? _estimatesForLyrics;
  bool? _estimatesForRomanization;
  LyricsData? _romanizationRequestedFor;
  int _romanizationGeneration = 0;
  bool _romanizationRequestInFlight = false;

  int _activeLineIndex = -1;
  Duration _lastTickPosition = Duration.zero;
  bool _following = true;
  Timer? _followResumeTimer;
  bool _needsInitialJump = true;
  final Stopwatch _clock = Stopwatch()..start();
  int _lastActiveChangeMs = -1000000;
  bool _autoScrolling = false;
  bool _scrollCorrectionScheduled = false;
  int _scrollAnimationId = 0;

  ValueNotifier<Duration> get _positionNotifier =>
      widget.positionNotifier ?? widget.playerService.positionNotifier;

  @override
  void initState() {
    super.initState();
    _positionNotifier.addListener(_onPositionChanged);
  }

  @override
  void didUpdateWidget(covariant SyncedLyricsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldNotifier =
        oldWidget.positionNotifier ?? oldWidget.playerService.positionNotifier;
    if (!identical(oldNotifier, _positionNotifier)) {
      oldNotifier.removeListener(_onPositionChanged);
      _positionNotifier.addListener(_onPositionChanged);
    }
    if (!identical(oldWidget.lyrics, widget.lyrics)) {
      _estimatesForWidth = null;
      _estimatesForRomanization = null;
      _romanizationRequestedFor = null;
      _romanizationRequestInFlight = false;
      _romanizationGeneration++;
      _needsInitialJump = true;
    }
    if (oldWidget.active != widget.active && widget.active) {
      _needsInitialJump = true;
    }
  }

  @override
  void dispose() {
    _followResumeTimer?.cancel();
    _positionNotifier.removeListener(_onPositionChanged);
    _scrollController.dispose();
    _clock.stop();
    super.dispose();
  }

  void _onPositionChanged() {
    if (!widget.active) return;
    final position = _positionNotifier.value;
    final deltaMs = position.inMilliseconds - _lastTickPosition.inMilliseconds;
    _lastTickPosition = position;
    final isSeekBack = deltaMs <= -_seekBackThresholdMs;
    final isSeek = isSeekBack || deltaMs >= _seekForwardThresholdMs;

    final newIndex = widget.lyricsService.findCurrentLineIndex(
      widget.lyrics,
      position,
    );
    if (newIndex == _activeLineIndex) {
      if (isSeek) _resumeFollow();
      return;
    }

    // Transient position dips from the audio engine must not scroll back.
    if (newIndex < _activeLineIndex && !isSeekBack) return;

    _setActiveIndex(newIndex);
    if (isSeek) _resumeFollow(animateNow: false);
    if (_following) {
      _animateToActiveLine(immediate: isSeek);
    }
  }

  void _syncToPosition() {
    final position = _positionNotifier.value;
    _lastTickPosition = position;
    final newIndex = widget.lyricsService.findCurrentLineIndex(
      widget.lyrics,
      position,
    );
    if (newIndex != _activeLineIndex) {
      _setActiveIndex(newIndex);
    }
    _jumpToActiveLine();
  }

  Future<void> _seekToLine(int index) async {
    if (index < 0 || index >= widget.lyrics.lines.length) return;
    final target = widget.lyrics.lines[index].timestamp;
    widget.playerService.positionNotifier.value = target;
    _lastTickPosition = target;
    _resumeFollow(animateNow: false);
    _setActiveIndex(index);
    _animateToActiveLine();
    await widget.playerService.seek(target);
  }

  // --- geometry ---------------------------------------------------------

  void _ensureEstimates(double listWidth, {required bool romanization}) {
    if (_estimatesForWidth == listWidth &&
        identical(_estimatesForLyrics, widget.lyrics) &&
        _estimatesForRomanization == romanization) {
      return;
    }
    final lines = widget.lyrics.lines;
    final textWidth = listWidth - 44 > 24 ? listWidth - 44 : 24.0;
    final inactive = <double>[];
    final active = <double>[];
    final romanized = <String?>[];
    for (final line in lines) {
      final roman = romanization ? _romanization.romanizeLine(line.text) : null;
      romanized.add(roman);
      final romanInactive = roman == null
          ? 0.0
          : 2 + _estimateTextHeight(roman, 11, 1.15, 2, textWidth);
      final romanActive = roman == null
          ? 0.0
          : 2 + _estimateTextHeight(roman, 13, 1.15, 2, textWidth);
      inactive.add(
        32 +
            _estimateTextHeight(line.text, 17, 1.24, 2, textWidth) +
            romanInactive,
      );
      active.add(
        28 +
            _estimateTextHeight(
              line.text,
              22,
              1.18,
              2,
              textWidth,
              fontWeight: FontWeight.w700,
            ) +
            romanActive,
      );
    }
    _romanizedLines = romanized;
    _inactiveEstimates = inactive;
    _activeEstimates = active;
    _measuredHeights = List<double?>.filled(lines.length, null);
    _lineTops = List<double>.filled(lines.length, 0);
    _estimatesForWidth = listWidth;
    _estimatesForLyrics = widget.lyrics;
    _estimatesForRomanization = romanization;
    _recomputeTops();
    if (romanization) {
      _requestRomanizationIfNeeded();
    }
  }

  void _requestRomanizationIfNeeded() {
    if (!mounted ||
        _romanizationRequestInFlight ||
        identical(_romanizationRequestedFor, widget.lyrics)) {
      return;
    }
    _romanizationRequestedFor = widget.lyrics;
    _romanizationRequestInFlight = true;
    final generation = ++_romanizationGeneration;
    final texts = [for (final line in widget.lyrics.lines) line.text];
    unawaited(
      _romanization.romanizeLines(texts).then((values) {
        if (!mounted || generation != _romanizationGeneration) return;
        setState(() {
          _romanizedLines = values;
          _estimatesForWidth = null;
          _estimatesForLyrics = null;
          _estimatesForRomanization = null;
          _romanizationRequestInFlight = false;
        });
      }),
    );
  }

  double _estimateTextHeight(
    String text,
    double fontSize,
    double heightFactor,
    int maxLines,
    double maxWidth, {
    FontWeight fontWeight = FontWeight.w500,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'GoogleSansFlex',
          fontFamilyFallback: AppTheme.fontFamilyFallback,
          fontSize: fontSize,
          height: heightFactor,
          fontWeight: fontWeight,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: maxLines,
    );
    painter.layout(maxWidth: maxWidth);
    final height = painter.height;
    painter.dispose();
    return height;
  }

  double _heightOf(int index) {
    final measured = index < _measuredHeights.length
        ? _measuredHeights[index]
        : null;
    if (measured != null) return measured;
    return index == _activeLineIndex
        ? _activeEstimates[index]
        : _inactiveEstimates[index];
  }

  void _recomputeTops() {
    final count = widget.lyrics.lines.length;
    if (_lineTops.length != count) {
      _lineTops = List<double>.filled(count, 0);
    }
    var top = 0.0;
    for (var i = 0; i < count; i++) {
      _lineTops[i] = top;
      top += _heightOf(i);
    }
  }

  void _onLineMeasured(int index, double height) {
    if (index >= _measuredHeights.length) return;
    final current = _heightOf(index);
    if ((current - height).abs() <= _measureEpsilonPx) {
      _measuredHeights[index] = height;
      return;
    }
    _measuredHeights[index] = height;
    _recomputeTops();
    _scheduleScrollCorrection();
  }

  void _scheduleScrollCorrection() {
    if (_scrollCorrectionScheduled || !mounted) return;
    _scrollCorrectionScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollCorrectionScheduled = false;
      if (!mounted || !_following || !_scrollController.hasClients) return;
      if (_autoScrolling) return;
      final target = _targetFor(_activeLineIndex);
      if (target == null) return;
      if ((target - _scrollController.offset).abs() > _correctionMinDeltaPx) {
        _animateToActiveLine(correction: true);
      }
    });
  }

  void _setActiveIndex(int index) {
    if (index == _activeLineIndex) return;
    final hadActiveLine = _activeLineIndex >= 0;
    if (_activeLineIndex >= 0 && _activeLineIndex < _measuredHeights.length) {
      _measuredHeights[_activeLineIndex] = null;
    }
    _activeLineIndex = index;
    if (hadActiveLine) {
      _lastActiveChangeMs = _clock.elapsedMilliseconds;
    }
    if (index >= 0 && index < _measuredHeights.length) {
      _measuredHeights[index] = null;
    }
    _recomputeTops();
    setState(() {});
  }

  // --- scrolling --------------------------------------------------------

  double? _targetFor(int index) {
    if (!_scrollController.hasClients) return null;
    final position = _scrollController.position;
    final viewport = position.viewportDimension;
    final anchorPx = viewport * _anchorFraction;
    if (index < 0) return 0.0;
    if (index >= _lineTops.length) return null;
    final center =
        viewport * _anchorFraction + _lineTops[index] + _heightOf(index) / 2;
    return (center - anchorPx).clamp(0.0, position.maxScrollExtent);
  }

  int _lineDurationMs(int index) {
    if (index < 0 || index >= widget.lyrics.lines.length) return 5000;
    final start = widget.lyrics.lines[index].timestamp;
    final end = index + 1 < widget.lyrics.lines.length
        ? widget.lyrics.lines[index + 1].timestamp
        : start + const Duration(seconds: 5);
    final durationMs = (end - start).inMilliseconds;
    return durationMs > 200 ? durationMs : 5000;
  }

  void _animateToActiveLine({bool immediate = false, bool correction = false}) {
    if (!_scrollController.hasClients) return;
    final target = _targetFor(_activeLineIndex);
    if (target == null) return;
    final distance = (target - _scrollController.offset).abs();
    if (correction && distance <= _correctionMinDeltaPx) return;
    if (!correction && distance <= _measureEpsilonPx) return;

    int durationMs;
    if (immediate) {
      durationMs = 320;
    } else if (correction) {
      durationMs = (90 + distance * 1.2).clamp(90, 170).round();
    } else {
      final base = (280 + distance * 0.45).clamp(280, 520).round();
      final lineCap = (_lineDurationMs(_activeLineIndex) * 0.65)
          .clamp(120, 600)
          .round();
      durationMs = base < lineCap ? base : lineCap;
      final sinceSwitch = _clock.elapsedMilliseconds - _lastActiveChangeMs;
      if (sinceSwitch >= 0 && sinceSwitch < 450) {
        durationMs = durationMs.clamp(120, 240);
      }
    }

    final animationId = ++_scrollAnimationId;
    _autoScrolling = true;
    final animation = _scrollController.animateTo(
      target,
      duration: Duration(milliseconds: durationMs),
      curve: Curves.easeOutCubic,
    );
    unawaited(
      animation.then<void>((_) {}, onError: (_) {}).whenComplete(() {
        if (!mounted || animationId != _scrollAnimationId) return;
        _autoScrolling = false;
        _scheduleScrollCorrection();
      }),
    );
  }

  void _jumpToActiveLine() {
    if (!_scrollController.hasClients) return;
    _scrollAnimationId++;
    _autoScrolling = false;
    final target = _targetFor(_activeLineIndex);
    if (target == null) return;
    _scrollController.jumpTo(target);
  }

  void _suspendFollow() {
    _followResumeTimer?.cancel();
    _followResumeTimer = Timer(
      const Duration(milliseconds: _followResumeMs),
      () {
        if (!mounted) return;
        _following = true;
        _animateToActiveLine();
      },
    );
    _following = false;
  }

  void _resumeFollow({bool animateNow = true}) {
    _followResumeTimer?.cancel();
    _following = true;
    if (animateNow) _animateToActiveLine();
  }

  bool _onScrollNotification(ScrollNotification notification) {
    final userDragging =
        (notification is ScrollStartNotification &&
            notification.dragDetails != null) ||
        (notification is ScrollUpdateNotification &&
            notification.dragDetails != null) ||
        (notification is UserScrollNotification &&
            notification.direction != ScrollDirection.idle);
    if (userDragging) _suspendFollow();
    return false;
  }

  // --- rendering --------------------------------------------------------

  double _opacityForIndex(int index) {
    if (_activeLineIndex < 0) return 0.72;
    final distance = (index - _activeLineIndex).abs();
    switch (distance) {
      case 0:
        return 1;
      case 1:
        return 0.56;
      case 2:
        return 0.36;
      case 3:
        return 0.24;
      default:
        return 0.18;
    }
  }

  TextStyle _textStyle(bool isActive, double opacity) {
    return TextStyle(
      fontFamily: 'GoogleSansFlex',
      fontSize: isActive ? 22 : 17,
      height: isActive ? 1.18 : 1.24,
      fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
      color: Colors.white.withValues(alpha: opacity),
    );
  }

  StrutStyle _strutStyle(bool isActive) {
    return StrutStyle(
      fontFamily: 'GoogleSansFlex',
      fontSize: isActive ? 22 : 17,
      height: isActive ? 1.18 : 1.24,
      forceStrutHeight: true,
    );
  }

  Color get _sungColor {
    final albumColor = widget.albumColor;
    if (albumColor != null) {
      return albumAccent(albumColor, 0.7, lightness: 0.88);
    }
    return Colors.white;
  }

  Widget _buildLine(
    BuildContext context,
    int index,
    LyricsAlignment alignment, {
    required bool karaokeEnabled,
    required KaraokeEffect karaokeEffect,
    required bool romanizationEnabled,
  }) {
    final line = widget.lyrics.lines[index];
    final isActive = index == _activeLineIndex;
    final romanized = romanizationEnabled && index < _romanizedLines.length
        ? _romanizedLines[index]
        : null;

    final lyric = isActive && karaokeEnabled
        ? Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: RepaintBoundary(
              child: KaraokeLyricLine(
                playerService: widget.playerService,
                lyricsService: widget.lyricsService,
                lyrics: widget.lyrics,
                lineIndex: index,
                textAlign: alignment.textAlign,
                style: _textStyle(true, 1),
                sungColor: _sungColor,
                unsungColor: Colors.white.withValues(alpha: 0.30),
                effect: karaokeEffect,
                maxLines: 2,
                positionNotifier: _positionNotifier,
                active: widget.active,
              ),
            ),
          )
        : Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 12,
              vertical: isActive ? 8 : 10,
            ),
            child: Text(
              line.text,
              maxLines: 2,
              overflow: TextOverflow.fade,
              textAlign: alignment.textAlign,
              style: _textStyle(
                isActive,
                isActive ? 1 : _opacityForIndex(index),
              ),
              strutStyle: _strutStyle(isActive),
            ),
          );

    final content = romanized == null
        ? lyric
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: switch (alignment.textAlign) {
              TextAlign.center => CrossAxisAlignment.center,
              TextAlign.right || TextAlign.end => CrossAxisAlignment.end,
              _ => CrossAxisAlignment.start,
            },
            children: [
              lyric,
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                child: Text(
                  romanized,
                  maxLines: 2,
                  overflow: TextOverflow.fade,
                  textAlign: alignment.textAlign,
                  style: TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontFamilyFallback: AppTheme.fontFamilyFallback,
                    fontSize: isActive ? 13 : 11,
                    height: 1.15,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.1,
                    color: Colors.white.withValues(
                      alpha: isActive ? 0.58 : _opacityForIndex(index) * 0.72,
                    ),
                  ),
                ),
              ),
            ],
          );

    return _MeasuredLine(
      index: index,
      isActive: isActive,
      onMeasured: _onLineMeasured,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => unawaited(_seekToLine(index)),
            child: content,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final preferences = ref.watch(appPreferencesProvider);
    final renderingPolicy = AdaptiveRenderingScope.of(context);
    final alignment = resolveLyricsAlignment(preferences.lyricsTextAlign);
    final karaokeEnabled =
        preferences.karaokeEnabled && renderingPolicy.karaokeMotionEnabled;
    final karaokeEffect = KaraokeEffect.fromStorage(preferences.karaokeEffect);
    final romanizationEnabled = preferences.lyricsRomanizationEnabled;

    return LayoutBuilder(
      builder: (context, constraints) {
        _ensureEstimates(
          constraints.maxWidth,
          romanization: romanizationEnabled,
        );
        if (_needsInitialJump) {
          _needsInitialJump = false;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _syncToPosition();
          });
        }

        final anchorPx = constraints.maxHeight * _anchorFraction;
        return NotificationListener<ScrollNotification>(
          onNotification: _onScrollNotification,
          child: ListView.builder(
            controller: _scrollController,
            scrollCacheExtent: ScrollCacheExtent.pixels(900),
            padding: EdgeInsets.only(
              top: anchorPx,
              bottom: constraints.maxHeight - anchorPx,
              left: 10,
              right: 10,
            ),
            itemCount: widget.lyrics.lines.length,
            itemBuilder: (context, index) => _buildLine(
              context,
              index,
              alignment,
              karaokeEnabled: karaokeEnabled,
              karaokeEffect: karaokeEffect,
              romanizationEnabled: romanizationEnabled,
            ),
          ),
        );
      },
    );
  }
}

/// Reports its rendered height after each frame so the parent can keep its
/// line geometry registry in sync with reality.
class _MeasuredLine extends StatefulWidget {
  final int index;
  final bool isActive;
  final void Function(int index, double height) onMeasured;
  final Widget child;

  const _MeasuredLine({
    required this.index,
    required this.isActive,
    required this.onMeasured,
    required this.child,
  });

  @override
  State<_MeasuredLine> createState() => _MeasuredLineState();
}

class _MeasuredLineState extends State<_MeasuredLine> {
  double? _reported;

  @override
  void didUpdateWidget(covariant _MeasuredLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive ||
        oldWidget.index != widget.index) {
      _reported = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _report());
    return widget.child;
  }

  void _report() {
    if (!mounted) return;
    final size = context.size;
    if (size == null) return;
    if (_reported != null && (_reported! - size.height).abs() <= 0.5) {
      return;
    }
    _reported = size.height;
    widget.onMeasured(widget.index, size.height);
  }
}
