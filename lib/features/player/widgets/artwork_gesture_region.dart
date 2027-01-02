import 'dart:async';
import 'dart:math' as math;

import 'package:flick/core/utils/app_haptics.dart';
import 'package:flick/models/artwork_double_tap_mode.dart';
import 'package:flick/providers/app_preferences_provider.dart';
import 'package:flick/services/player_service.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shared state for the transient double-tap seek feedback shown over artwork.
class ArtworkSeekFeedbackController extends ChangeNotifier {
  int direction = 0;
  int seconds = 0;
  Timer? _timer;

  void record(int direction, int seconds) {
    _timer?.cancel();
    if (this.direction == direction) {
      this.seconds += seconds;
    } else {
      this.direction = direction;
      this.seconds = seconds;
    }
    notifyListeners();
    _timer = Timer(const Duration(milliseconds: 900), clear);
  }

  void clear() {
    _timer?.cancel();
    _timer = null;
    if (direction == 0 && seconds == 0) return;
    direction = 0;
    seconds = 0;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

/// Directional rewind/forward confirmation that fades out after a seek.
class ArtworkSeekFeedback extends StatefulWidget {
  const ArtworkSeekFeedback({
    super.key,
    required this.controller,
    required this.size,
  });

  final ArtworkSeekFeedbackController controller;
  final double size;

  @override
  State<ArtworkSeekFeedback> createState() => _ArtworkSeekFeedbackState();
}

class _ArtworkSeekFeedbackState extends State<ArtworkSeekFeedback>
    with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 720),
  );

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onFeedbackChanged);
  }

  @override
  void didUpdateWidget(covariant ArtworkSeekFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onFeedbackChanged);
      widget.controller.addListener(_onFeedbackChanged);
    }
  }

  void _onFeedbackChanged() {
    if (!mounted) return;
    if (widget.controller.direction != 0) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _animation.value = 1;
      } else {
        _animation.forward(from: 0);
      }
    }
    setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onFeedbackChanged);
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final direction = widget.controller.direction;
    if (direction == 0) return const SizedBox.shrink();
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      child: Align(
        alignment: direction < 0 ? Alignment.centerLeft : Alignment.centerRight,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: (widget.size * 0.07).clamp(8, 24),
          ),
          child: AnimatedBuilder(
            animation: _animation,
            builder: (context, child) {
              final t = _animation.value;
              final opacity = reducedMotion
                  ? 1.0
                  : t <= .55
                  ? 1.0
                  : (1 - ((t - .55) / .45)).clamp(0.0, 1.0);
              final scale = reducedMotion
                  ? 1.0
                  : .88 + .12 * Curves.easeOutCubic.transform(t);
              return Opacity(
                opacity: opacity,
                child: Transform.scale(scale: scale, child: child),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: .58),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    direction < 0
                        ? Icons.fast_rewind_rounded
                        : Icons.fast_forward_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${widget.controller.seconds}s',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Adds invisible double-tap seek regions in the margins beside [builder]'s
/// artwork while keeping the artwork widget itself at its original size.
class ArtworkGestureRegion extends ConsumerStatefulWidget {
  const ArtworkGestureRegion({
    super.key,
    required this.size,
    required this.gestureWidth,
    required this.active,
    required this.playerService,
    required this.builder,
  });

  final double size;
  final double? gestureWidth;
  final bool active;
  final PlayerService? playerService;
  final Widget Function(ArtworkSeekFeedbackController feedbackController)
  builder;

  @override
  ConsumerState<ArtworkGestureRegion> createState() =>
      _ArtworkGestureRegionState();
}

class _ArtworkGestureRegionState extends ConsumerState<ArtworkGestureRegion> {
  final _feedbackController = ArtworkSeekFeedbackController();

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }

  void _seek(int direction, Duration interval) {
    if (!widget.active) return;
    final service = widget.playerService;
    if (service == null) return;
    final seconds = interval.inSeconds;
    AppHaptics.confirm();
    unawaited(service.seekRelative(Duration(seconds: direction * seconds)));
    _feedbackController.record(direction, seconds);
  }

  @override
  Widget build(BuildContext context) {
    final mode = ArtworkDoubleTapMode.fromStorage(
      ref.watch(appPreferencesProvider.select((p) => p.artworkDoubleTapMode)),
    );
    final interval = widget.active ? mode.seekInterval : null;
    final rowWidth = math.max(widget.size, widget.gestureWidth ?? widget.size);
    final margin = (rowWidth - widget.size) / 2;
    final artwork = widget.builder(_feedbackController);
    final canSeek = interval != null;

    Widget sideRegion({required bool left}) {
      return RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        gestures: {
          DoubleTapGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<DoubleTapGestureRecognizer>(
                DoubleTapGestureRecognizer.new,
                (r) => r.onDoubleTap = () =>
                    _seek(left ? -1 : 1, interval!),
              ),
        },
      );
    }

    return SizedBox(
      width: rowWidth,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.square(dimension: widget.size, child: artwork),
          if (canSeek && margin > 0) ...[
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: margin,
              child: sideRegion(left: true),
            ),
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: margin,
              child: sideRegion(left: false),
            ),
          ],
          if (canSeek)
            Positioned.fill(
              child: ArtworkSeekFeedback(
                controller: _feedbackController,
                size: widget.size,
              ),
            ),
        ],
      ),
    );
  }
}
