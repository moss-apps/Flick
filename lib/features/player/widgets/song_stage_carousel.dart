import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flick/core/utils/app_haptics.dart';
import 'package:flick/models/song.dart';

/// Horizontal carousel that *only* slides the middle stage (art + identity +
/// waveform). Background, top chrome and [PlayerControls] stay pinned outside.
///
/// Physics:
/// - Drag attaches directly to finger (no setState per frame would drop, but
///   we use a [ValueNotifier] + [AnimatedBuilder] to avoid rebuilding chrome).
/// - Threshold: 28% of width or velocity ±700.
/// - Rubber-band 0.32 when no neighbour.
/// - Commit 320ms easeOutCubic, cancel 260ms.
/// - Peek is natural: adjacent stage at ±width + dragOffset, so ~15% peek
///   appears at ~15% drag.
class SongStageCarousel extends StatefulWidget {
  /// A committed swipe already showed the new artwork in the peek stage.
  /// Avoid following that slide with a second disc exchange.
  static bool arrivedBySlide(BuildContext context) =>
      context.findAncestorStateOfType<SongStageCarouselState>()?._slidIn ??
      false;

  final Song currentSong;
  final Song? nextSong;
  final Song? prevSong;
  final Widget Function(Song song) stageBuilder;
  final Future<void> Function() onNext;
  final Future<void> Function() onPrevious;
  final bool enabled;

  /// Optional tap on the stage; horizontal swipes still take precedence.
  final VoidCallback? onTap;

  /// Optional key for the stage gesture surface (used by artwork tests).
  final Key? gestureKey;

  /// Called when drag starts/ends to let outer screen know swipe is active
  /// (e.g. to suppress vertical dismiss).
  final ValueChanged<bool>? onDragStateChanged;

  const SongStageCarousel({
    super.key,
    required this.currentSong,
    required this.nextSong,
    required this.prevSong,
    required this.stageBuilder,
    required this.onNext,
    required this.onPrevious,
    this.enabled = true,
    this.onTap,
    this.gestureKey,
    this.onDragStateChanged,
  });

  @override
  State<SongStageCarousel> createState() => SongStageCarouselState();
}

class SongStageCarouselState extends State<SongStageCarousel>
    with SingleTickerProviderStateMixin {
  static const double _edgeExclusion = 32.0;
  static const double _commitThresholdFraction = 0.28;
  static const double _velocityThreshold = 700.0;
  static const double _rubberBandFactor = 0.32;

  late AnimationController _controller;
  late Animation<double> _animation;

  /// Drives only the slide transforms, so drag frames never rebuild the
  /// (potentially three) player stages or their visualizers.
  final ValueNotifier<double> _offset = ValueNotifier<double>(0.0);

  double get _dragOffset => _offset.value;
  set _dragOffset(double value) => _offset.value = value;
  double _animStartOffset = 0.0;
  double _animTargetOffset = 0.0;
  bool _isDragging = false;
  bool _isAnimating = false;
  bool _slidIn = false;
  double _dragStartX = double.infinity;
  bool _dragStartedNearSystemBottom = false;
  Size? _lastWindowSize;

  // Frozen stages — prevents the glimpse bug where upNext updates to C
  // (via _setCurrentIndex) before currentSongNotifier flips from A->B,
  // which would otherwise swap nextStage B->C while offset==-width and flash C.
  late Song _stableCurrent;
  Song? _stableNext;
  Song? _stablePrev;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    _animation = Tween<double>(begin: 0, end: 0).animate(_controller);
    _controller.addListener(() {
      if (_isAnimating) {
        _dragOffset = _animation.value;
      }
    });
    _stableCurrent = widget.currentSong;
    _stableNext = widget.nextSong;
    _stablePrev = widget.prevSong;
  }

  @override
  void didUpdateWidget(covariant SongStageCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentSong.id != widget.currentSong.id) {
      // Song changed (our commit or external). Snap offset and sync frozen.
      _slidIn = _dragOffset.abs() > 0.5;
      _controller.stop();
      _isAnimating = false;
      _dragOffset = 0.0;
      _isDragging = false;
      _stableCurrent = widget.currentSong;
      _stableNext = widget.nextSong;
      _stablePrev = widget.prevSong;
      return;
    }
    // No song change: only sync peek neighbours when idle at offset 0.
    // While dragging/animating or mid-commit (offset!=0) we keep frozen
    // to avoid flashing C when upNext flips before currentSong does.
    if (!_isDragging && !_isAnimating && _dragOffset == 0.0) {
      _stableNext = widget.nextSong;
      _stablePrev = widget.prevSong;
      // current unchanged, but keep in sync if parent rebuilt it identically
      _stableCurrent = widget.currentSong;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextSize = MediaQuery.sizeOf(context);
    if (_lastWindowSize != null &&
        nextSize != _lastWindowSize &&
        (_isDragging || _dragOffset != 0)) {
      // Rotation or resize landed mid-swipe. Settle on the current song
      // instead of carrying a half-finished gesture into the new geometry.
      _controller.stop();
      _isAnimating = false;
      _isDragging = false;
      _dragOffset = 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onDragStateChanged?.call(false);
      });
    }
    _lastWindowSize = nextSize;
  }

  @override
  void dispose() {
    _offset.dispose();
    _controller.dispose();
    super.dispose();
  }

  /// True while a drag or programmatic slide is still settling.
  bool get isBusy => _isDragging || _isAnimating || _dragOffset != 0.0;

  /// Programmatic next (control button). Slides out to left, then fires service.
  Future<void> animateToNext() async {
    if (!widget.enabled || _stableNext == null || _isAnimating) {
      await widget.onNext();
      return;
    }
    await _animateToTargetAndCommit(isNext: true);
  }

  Future<void> animateToPrevious() async {
    if (!widget.enabled || _stablePrev == null || _isAnimating) {
      await widget.onPrevious();
      return;
    }
    await _animateToTargetAndCommit(isNext: false);
  }

  Future<void> _animateToTargetAndCommit({required bool isNext}) async {
    final width = context.size?.width ?? MediaQuery.sizeOf(context).width;
    final target = isNext ? -width : width;
    await _animateOffsetTo(
      target,
      commitDuration: const Duration(milliseconds: 320),
    );
    // Service changes song; our didUpdateWidget will snap offset.
    HapticFeedback.lightImpact();
    await _commitSlide(isNext);
  }

  Future<void> _commitSlide(bool next) async {
    await (next ? widget.onNext() : widget.onPrevious());
    if (!mounted || _dragOffset == 0) return;
    // The service may finish before the parent rebuilds. Let didUpdateWidget
    // consume the slide first; only snap back ourselves if the song didn't change.
    await WidgetsBinding.instance.endOfFrame;
    if (mounted && !_isDragging && !_isAnimating && _dragOffset != 0) {
      setState(() => _dragOffset = 0);
    }
  }

  Future<void> _animateOffsetTo(
    double target, {
    required Duration commitDuration,
  }) async {
    if (_dragOffset == target) return;
    _isAnimating = true;
    _animStartOffset = _dragOffset;
    _animTargetOffset = target;
    _animation = Tween<double>(
      begin: _animStartOffset,
      end: _animTargetOffset,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _controller.duration = commitDuration;
    _controller.value = 0;
    await _controller.forward();
    _isAnimating = false;
  }

  void _handleDragStart(DragStartDetails details) {
    if (!widget.enabled || _isAnimating) return;
    // Carousel-local coordinates; the stage may be a pane inside landscape,
    // so global x can never be compared with the local width.
    _dragStartX = details.localPosition.dx;
    _dragStartedNearSystemBottom =
        details.globalPosition.dy >=
        MediaQuery.sizeOf(context).height - _edgeExclusion;
    _controller.stop();
    _isAnimating = false;
    _isDragging = true;
    _animStartOffset = _dragOffset;
    widget.onDragStateChanged?.call(true);
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    if (!widget.enabled || !_isDragging) return;
    final width = context.size?.width ?? MediaQuery.sizeOf(context).width;
    double delta = details.delta.dx;

    // Rubber-band when no neighbour in that direction (use frozen).
    if (delta < 0 && _stableNext == null) {
      delta *= _rubberBandFactor;
      // Also damp overall offset exponentially when beyond edge.
      if (_dragOffset < 0) {
        final overshoot = _dragOffset.abs();
        final damp = math.exp(-overshoot / (width * 0.6));
        delta *= damp;
      }
    } else if (delta > 0 && _stablePrev == null) {
      delta *= _rubberBandFactor;
      if (_dragOffset > 0) {
        final overshoot = _dragOffset.abs();
        final damp = math.exp(-overshoot / (width * 0.6));
        delta *= damp;
      }
    }

    // Clamp to not fly infinitely.
    final maxOffset = width * 1.1;
    _dragOffset = (_dragOffset + delta).clamp(-maxOffset, maxOffset);
  }

  Future<void> _handleDragEnd(DragEndDetails details) async {
    if (!_isDragging) return;
    _isDragging = false;
    widget.onDragStateChanged?.call(false);

    // Edge exclusion: left/right use carousel-local coordinates; the bottom
    // check uses the real system edge captured at drag start.
    final width = context.size?.width ?? MediaQuery.sizeOf(context).width;
    final nearEdge =
        _dragStartX <= _edgeExclusion ||
        _dragStartX >= width - _edgeExclusion ||
        _dragStartedNearSystemBottom;
    if (nearEdge) {
      await _animateOffsetTo(
        0,
        commitDuration: const Duration(milliseconds: 220),
      );
      return;
    }

    final velocity = details.primaryVelocity ?? 0;
    final threshold = width * _commitThresholdFraction;

    final shouldNext =
        (_dragOffset < -threshold || velocity < -_velocityThreshold) &&
        _stableNext != null;
    final shouldPrev =
        (_dragOffset > threshold || velocity > _velocityThreshold) &&
        _stablePrev != null;

    if (shouldNext) {
      HapticFeedback.mediumImpact();
      await _animateOffsetTo(
        -width,
        commitDuration: const Duration(milliseconds: 320),
      );
      await _commitSlide(true);
    } else if (shouldPrev) {
      HapticFeedback.mediumImpact();
      await _animateOffsetTo(
        width,
        commitDuration: const Duration(milliseconds: 320),
      );
      await _commitSlide(false);
    } else {
      if (_dragOffset.abs() > 8) AppHaptics.tap();
      await _animateOffsetTo(
        0,
        commitDuration: const Duration(milliseconds: 260),
      );
    }
  }

  void _handleDragCancel() {
    if (_isDragging) {
      _isDragging = false;
      widget.onDragStateChanged?.call(false);
      _animateOffsetTo(0, commitDuration: const Duration(milliseconds: 260));
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (width <= 0) return const SizedBox.shrink();

        // Precached stages — RepaintBoundary to keep 60fps
        // Use frozen stages to avoid flashing C when upNext flips early.
        final currentStage = RepaintBoundary(
          child: widget.stageBuilder(_stableCurrent),
        );
        final nextStage = _stableNext != null
            ? RepaintBoundary(child: widget.stageBuilder(_stableNext!))
            : null;
        final prevStage = _stablePrev != null
            ? RepaintBoundary(child: widget.stageBuilder(_stablePrev!))
            : null;

        // Simple opacity peek fade: current fades slightly as it slides out
        // (kept minimal per user request: just slide, pinned controls).
        // We keep opacity 1 for now to stay blunt.
        return ClipRect(
          child: GestureDetector(
            key: widget.gestureKey,
            behavior: HitTestBehavior.translucent,
            onTap: widget.onTap,
            onHorizontalDragStart: _handleDragStart,
            onHorizontalDragUpdate: _handleDragUpdate,
            onHorizontalDragEnd: _handleDragEnd,
            onHorizontalDragCancel: _handleDragCancel,
            child: ValueListenableBuilder<double>(
              valueListenable: _offset,
              builder: (context, dragOffset, _) {
                // A clipped neighbour is invisible, but animation and source
                // acquisition would otherwise keep running for all three
                // stages. TickerMode lets AudioVisualizer release the shared
                // capture as soon as the stage is fully offscreen.
                final revealPrev = dragOffset > 0.5;
                final revealNext = dragOffset < -0.5;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    if (prevStage != null)
                      TickerMode(
                        enabled: revealPrev,
                        child: Transform.translate(
                          offset: Offset(-width + dragOffset, 0),
                          child: SizedBox(width: width, child: prevStage),
                        ),
                      ),
                    if (nextStage != null)
                      TickerMode(
                        enabled: revealNext,
                        child: Transform.translate(
                          offset: Offset(width + dragOffset, 0),
                          child: SizedBox(width: width, child: nextStage),
                        ),
                      ),
                    Transform.translate(
                      offset: Offset(dragOffset, 0),
                      child: SizedBox(width: width, child: currentStage),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}
