import 'dart:async';
import 'dart:math' as math;

import 'package:flick/core/rendering/adaptive_rendering_scope.dart';
import 'package:flick/core/utils/app_haptics.dart';
import 'package:flick/core/utils/responsive.dart';
import 'package:flick/features/player/widgets/artwork_gesture_region.dart';
import 'package:flick/features/player/widgets/cd_player_view.dart';
import 'package:flick/features/player/widgets/motion_art_widget.dart';
import 'package:flick/features/player/widgets/song_stage_carousel.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/models/artwork_double_tap_mode.dart';
import 'package:flick/models/song.dart';
import 'package:flick/providers/app_preferences_provider.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/widgets/common/animated_album_art.dart';
import 'package:flick/widgets/common/cached_image_widget.dart';
import 'package:flick/widgets/common/flick_artwork_placeholder.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AlbumArtBox extends ConsumerStatefulWidget {
  final Song song;
  final double? size;
  final PlayerService? playerService;
  final ValueChanged<bool>? onRotationEnabledChanged;

  /// The parent controls the mode for the current and adjacent stages.
  final bool cdMode;
  final ValueChanged<bool>? onCdChanged;
  final bool showFrame;
  final double? cornerRadius;
  final VoidCallback? onLongPress;
  final VoidCallback? onDoubleTapPrevious;
  final VoidCallback? onDoubleTapNext;
  final bool motionArtEnabled;
  final bool active;

  /// Shared feedback state supplied by [ArtworkGestureRegion]. When null the
  /// artwork renders and owns its feedback overlay.
  final ArtworkSeekFeedbackController? seekFeedbackController;

  const AlbumArtBox({
    super.key,
    required this.song,
    this.size,
    this.playerService,
    this.onRotationEnabledChanged,
    this.cdMode = false,
    this.onCdChanged,
    this.showFrame = true,
    this.cornerRadius,
    this.onLongPress,
    this.onDoubleTapPrevious,
    this.onDoubleTapNext,
    this.motionArtEnabled = true,
    this.active = true,
    this.seekFeedbackController,
  });

  @override
  ConsumerState<AlbumArtBox> createState() => _AlbumArtBoxState();
}

class _AlbumArtBoxState extends ConsumerState<AlbumArtBox>
    with TickerProviderStateMixin {
  static const _turn = 2 * math.pi;
  static const _secondsPerRotation = 30;
  static const _seekThresholdMs = 1500;
  static const _hapticTickInterval = math.pi / 16;
  // CD-player motion stays independent from the animated-album-art toggle.
  static final _motionPreference = appPreferencesProvider.select(
    (p) => p.animationsEnabled,
  );
  static final _artworkMotionPreference = appPreferencesProvider.select(
    (p) => p.animatedAlbumArt && p.animationsEnabled,
  );

  late final _load = AnimationController(
    vsync: this,
    value: widget.cdMode ? 1 : 0,
    duration: const Duration(milliseconds: 1050),
    reverseDuration: const Duration(milliseconds: 740),
  );
  late final _exchange = AnimationController(
    vsync: this,
    value: 1,
    duration: const Duration(milliseconds: 860),
  );
  late final _spin = AnimationController.unbounded(vsync: this);
  late final _seek = AnimationController.unbounded(vsync: this);
  late final _outline = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  final _localSeekFeedbackController = ArtworkSeekFeedbackController();
  bool _visible = false;
  bool _motionEnabled = false;
  bool _motionArtAllowed = true;
  bool _rotationEnabled = false;
  bool _dragging = false;
  bool _committingSeek = false;
  double? _resumeVelocity;
  double _dragAngle = 0;
  Duration _dragStart = Duration.zero;
  Duration? _dragPosition;
  PlayerService? _interactiveSeekService;
  int _seekCommitId = 0;
  double _hapticDistance = 0;
  double _tapFraction = .5;
  Duration? _lastPosition;
  Song? _outgoing;

  bool get _seated =>
      widget.cdMode && _load.isCompleted && _exchange.isCompleted;
  bool get _playing => widget.playerService?.isPlayingNotifier.value ?? false;

  @override
  void initState() {
    super.initState();
    _load.addStatusListener(_onLoadStatus);
    _exchange.addStatusListener(_onLoadStatus);
    _exchange.addListener(_changePrint);
    _listen(widget.playerService);
    ref.listenManual(_motionPreference, (_, enabled) {
      setState(() => _syncMotion(enabled));
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motionArtAllowed = AdaptiveRenderingScope.of(context).motionArtEnabled;
    _visible =
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context);
    _syncMotion(ref.read(_motionPreference));
  }

  void _syncMotion(bool preference) {
    final enabled = _visible && preference && widget.active;
    if (enabled == _motionEnabled) return;
    _motionEnabled = enabled;
    if (!enabled) {
      _outgoing = null;
      _load.value = widget.cdMode ? 1 : 0;
      _exchange.value = 1;
      _outline.value = _rotationEnabled ? 1 : 0;
      _spin.value = 0;
      _seek.value = 0;
    } else {
      _onPlayingChanged();
    }
  }

  void _listen(PlayerService? service) {
    _lastPosition = service?.positionNotifier.value ?? Duration.zero;
    service?.positionNotifier.addListener(_onPositionChanged);
    service?.isPlayingNotifier.addListener(_onPlayingChanged);
  }

  void _unlisten(PlayerService? service) {
    service?.positionNotifier.removeListener(_onPositionChanged);
    service?.isPlayingNotifier.removeListener(_onPlayingChanged);
  }

  @override
  void didUpdateWidget(covariant AlbumArtBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    final songChanged = oldWidget.song.id != widget.song.id;
    final serviceChanged = oldWidget.playerService != widget.playerService;
    final modeChanged = oldWidget.cdMode != widget.cdMode;
    if (songChanged ||
        serviceChanged ||
        modeChanged ||
        (oldWidget.active && !widget.active)) {
      _releaseSeek(oldWidget);
      // A gapless handoff can publish the new title before the clock resets.
      // The first position on the new track isn't a backwards seek.
      if (songChanged) {
        _lastPosition = null;
        (widget.seekFeedbackController ?? _localSeekFeedbackController).clear();
      }
      _seek.value = 0;
    }
    if (serviceChanged) {
      _unlisten(oldWidget.playerService);
      _listen(widget.playerService);
    }
    if (oldWidget.active != widget.active) {
      _syncMotion(ref.read(_motionPreference));
    }
    if (modeChanged) {
      _outgoing = null;
      _spin.stop();
      _exchange.value = 1;
      if (!_motionEnabled) {
        _load.value = widget.cdMode ? 1 : 0;
      } else if (widget.cdMode) {
        _load.forward();
      } else {
        _load.reverse();
      }
    } else if (songChanged && widget.cdMode && _motionEnabled) {
      if (SongStageCarousel.arrivedBySlide(context)) {
        _outgoing = null;
        _spin.value = 0;
        _exchange.value = 1;
      } else if (_seated && !_sameDisc(oldWidget.song, widget.song)) {
        _spin.stop();
        _outgoing = oldWidget.song;
        _exchange.forward(from: 0);
      }
      // A skip during an exchange replaces the incoming print directly.
      // A same-album advance keeps the current spindle angle and velocity.
    }
    if (serviceChanged || (songChanged && !_spin.isAnimating)) {
      _onPlayingChanged();
    }
  }

  static bool _sameDisc(Song a, Song b) {
    String normalize(String? value) => value?.trim().toLowerCase() ?? '';
    String artist(Song s) => normalize(s.albumArtist).isEmpty
        ? normalize(s.artist)
        : normalize(s.albumArtist);
    final album = normalize(a.album);
    if (album.isEmpty && normalize(b.album).isEmpty) {
      return a.albumArt != null &&
          a.albumArt!.isNotEmpty &&
          a.albumArt == b.albumArt;
    }
    return album == normalize(b.album) &&
        artist(a) == artist(b) &&
        (a.discNumber ?? 1) == (b.discNumber ?? 1);
  }

  void _changePrint() {
    if (_outgoing == null || _exchange.value < .46) return;
    _spin.value = 0;
    setState(() => _outgoing = null);
  }

  void _onLoadStatus(AnimationStatus status) {
    if (_load.isDismissed) _spin.value = 0;
    if (status != AnimationStatus.completed || !_seated || !_motionEnabled) {
      return;
    }
    AppHaptics.tap();
    _onPlayingChanged();
  }

  void _onPlayingChanged() {
    final resumeVelocity = _resumeVelocity;
    _resumeVelocity = null;
    if (!_motionEnabled || !_seated || _dragging) return;
    final velocity = resumeVelocity ?? _spin.velocity;
    if (!_playing && velocity == 0) {
      _spin.stop();
      return;
    }
    _spin.animateWith(_Spindle(_spin.value % _turn, velocity, _playing));
  }

  void _onPositionChanged() {
    final position = widget.playerService!.positionNotifier.value;
    final previous = _lastPosition;
    _lastPosition = position;
    if (previous == null ||
        !_seated ||
        !_motionEnabled ||
        _dragging ||
        _committingSeek) {
      return;
    }
    final deltaMs = (position - previous).inMilliseconds;
    if (deltaMs >= 0 && deltaMs <= _seekThresholdMs) return;
    final turns = (deltaMs.abs() / _seekThresholdMs).round().clamp(1, 5);
    _seek.animateTo(
      _seek.value + deltaMs.sign * turns * _turn,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
  }

  void _handleDoubleTap() {
    if (!widget.active) return;
    final mode = ArtworkDoubleTapMode.fromStorage(
      ref.read(appPreferencesProvider).artworkDoubleTapMode,
    );
    final seekInterval = mode.seekInterval;
    final onOuterThird = _tapFraction < 1 / 3 || _tapFraction > 2 / 3;
    if (seekInterval != null && onOuterThird) {
      _seekRelative(seekInterval, direction: _tapFraction < .5 ? -1 : 1);
      return;
    }
    if (mode == ArtworkDoubleTapMode.navigateTracks && onOuterThird) {
      final navigate = _tapFraction < .5
          ? widget.onDoubleTapPrevious
          : widget.onDoubleTapNext;
      if (navigate != null) {
        AppHaptics.confirm();
        navigate();
      }
      return;
    }
    AppHaptics.confirm();
    widget.onCdChanged?.call(!widget.cdMode);
  }

  void _seekRelative(Duration interval, {required int direction}) {
    if (_dragging || _committingSeek) return;
    final service = widget.playerService;
    if (service == null) return;
    final seconds = interval.inSeconds;
    AppHaptics.confirm();
    unawaited(service.seekRelative(Duration(seconds: direction * seconds)));
    (widget.seekFeedbackController ?? _localSeekFeedbackController).record(
      direction,
      seconds,
    );
  }

  void _handleSingleTap() {
    if (!_seated || _dragging) return;
    AppHaptics.confirm();
    setState(() => _rotationEnabled = !_rotationEnabled);
    widget.onRotationEnabledChanged?.call(_rotationEnabled);
    if (!_motionEnabled) {
      _outline.value = _rotationEnabled ? 1 : 0;
    } else if (_rotationEnabled) {
      _outline.forward();
    } else {
      _outline.reverse();
    }
  }

  void _releaseSeek(AlbumArtBox oldWidget) {
    _seekCommitId++;
    _committingSeek = false;
    _dragging = false;
    _dragPosition = null;
    _resumeVelocity = null;
    final interactive = _interactiveSeekService;
    if (interactive != null) {
      interactive.endInteractiveSeek();
      _interactiveSeekService = null;
    }
    _outline.value = 0;
    if (!_rotationEnabled) return;
    _rotationEnabled = false;
    // A track/layout change can remove the gesture surface during build.
    final notify = oldWidget.onRotationEnabledChanged;
    WidgetsBinding.instance.addPostFrameCallback((_) => notify?.call(false));
  }

  void _onRotationStart() {
    final service = widget.playerService;
    if (!_seated || !_rotationEnabled || service == null) return;
    _dragging = true;
    _seekCommitId++;
    _committingSeek = false;
    _hapticDistance = 0;
    _resumeVelocity = _spin.velocity;
    _spin.stop();
    _spin.value = (_spin.value + _seek.value) % _turn;
    _seek.stop();
    _seek.value = 0;
    _dragAngle = 0;
    _dragStart = service.positionNotifier.value;
    _dragPosition = _dragStart;
    service.beginInteractiveSeek();
    _interactiveSeekService = service;
    AppHaptics.confirm();
  }

  void _onRotationUpdate(double delta) {
    final service = widget.playerService;
    if (!_dragging || service == null) return;
    _spin.value += delta;
    _dragAngle += delta;
    _hapticDistance += delta.abs();
    if (_hapticDistance >= _hapticTickInterval) {
      _hapticDistance %= _hapticTickInterval;
      AppHaptics.tap();
    }
    final deltaMs = (_dragAngle * _secondsPerRotation * 1000 / _turn).round();
    final current = _dragStart.inMilliseconds;
    final duration = service.durationNotifier.value.inMilliseconds;
    final target = (current + deltaMs).clamp(
      0,
      duration > 0 ? duration : 0x7FFFFFFF,
    );
    final position = Duration(milliseconds: target);
    _dragPosition = position;
    if (service.positionNotifier.value != position) {
      service.positionNotifier.value = position;
    }
  }

  void _onRotationEnd() {
    if (!_dragging) return;
    _dragging = false;
    final service = widget.playerService;
    if (service == null) {
      _resumeVelocity = null;
      return;
    }
    final target = _dragPosition ?? service.positionNotifier.value;
    _dragPosition = null;
    final commitId = ++_seekCommitId;
    _committingSeek = true;
    _onPlayingChanged();
    unawaited(
      service.seek(target).whenComplete(() {
        if (commitId != _seekCommitId ||
            !identical(_interactiveSeekService, service)) {
          return;
        }
        _lastPosition = target;
        if (service.positionNotifier.value != target) {
          service.positionNotifier.value = target;
        }
        service.endInteractiveSeek();
        _interactiveSeekService = null;
        _committingSeek = false;
      }),
    );
    AppHaptics.confirm();
  }

  @override
  void dispose() {
    _releaseSeek(widget);
    _unlisten(widget.playerService);
    _localSeekFeedbackController.dispose();
    _outline.dispose();
    _seek.dispose();
    _spin.dispose();
    _exchange.dispose();
    _load.dispose();
    super.dispose();
  }

  Widget _buildArtwork(double size, bool disc, bool artworkMotionEnabled) {
    final song = _outgoing ?? widget.song;
    final placeholder = disc
        ? const BlankDiscPrint()
        : ColoredBox(
            color: Colors.white.withValues(alpha: .05),
            child: Transform.translate(
              offset: const Offset(0, 6),
              child: FlickArtworkPlaceholder(
                size: math.max(52.0, size * .24) * 1.42,
                opacity: .92,
              ),
            ),
          );
    final staticArt = CachedImageWidget(
      imagePath: song.albumArt,
      audioSourcePath: song.filePath,
      placeholder: placeholder,
      errorWidget: placeholder,
      decodeScale: 1.12, // Match AnimatedAlbumArt's fixed decode target.
    );
    if (disc || !artworkMotionEnabled || !_motionArtAllowed) return staticArt;
    final album = song.album;
    final albumArtist = song.albumArtist;
    final useAlbum = album != null && album.trim().isNotEmpty;
    return MotionArtView(
      title: useAlbum ? album : song.title,
      artist: (albumArtist != null && albumArtist.trim().isNotEmpty)
          ? albumArtist
          : song.artist,
      album: album,
      albumMode: useAlbum,
      representativeSongTitle: useAlbum ? song.title : null,
      duration: song.duration,
      enabled: widget.motionArtEnabled,
      loadingFallback: staticArt,
      fallback: AnimatedAlbumArt(
        imagePath: song.albumArt,
        audioSourcePath: song.filePath,
        placeholder: placeholder,
        errorWidget: placeholder,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double size = widget.size ?? context.responsive(280.0, 320.0, 360.0);
    final artworkMotionEnabled =
        ref.watch(_artworkMotionPreference) && _visible && widget.active;
    return Center(
      child: RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        gestures: {
          DoubleTapGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<DoubleTapGestureRecognizer>(
                DoubleTapGestureRecognizer.new,
                (r) {
                  r.onDoubleTapDown = (d) =>
                      _tapFraction = d.localPosition.dx / size;
                  r.onDoubleTap = _handleDoubleTap;
                },
              ),
          TapGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                TapGestureRecognizer.new,
                (r) => r.onTap = _handleSingleTap,
              ),
          if (widget.onLongPress != null)
            LongPressGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<
                  LongPressGestureRecognizer
                >(
                  LongPressGestureRecognizer.new,
                  (r) => r.onLongPress = widget.onLongPress,
                ),
          if (_rotationEnabled)
            _RotationSeekRecognizer:
                GestureRecognizerFactoryWithHandlers<_RotationSeekRecognizer>(
                  () => _RotationSeekRecognizer(
                    onStart: _onRotationStart,
                    onUpdate: _onRotationUpdate,
                    onEnd: _onRotationEnd,
                  ),
                  (r) => r.center = Offset(size / 2, size / 2),
                ),
        },
        child: SizedBox.square(
          dimension: size,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AnimatedBuilder(
                animation: Listenable.merge([_load, _exchange, _outline]),
                builder: (context, _) {
                  final disc = widget.cdMode || !_load.isDismissed;
                  final artwork = _buildArtwork(
                    size,
                    disc,
                    artworkMotionEnabled,
                  );
                  // Undo the shortest arc before the disc becomes a square again.
                  final orientation = const Interval(
                    .59,
                    .83,
                    curve: Curves.easeInOut,
                  ).transform(_load.value);
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      CdPlayerTransition(
                        size: size,
                        showFrame: widget.showFrame,
                        cornerRadius: widget.cornerRadius,
                        load: _load.value,
                        exchange: _exchange.value,
                        artwork: !disc
                            ? artwork
                            : RepaintBoundary(
                                child: AnimatedBuilder(
                                  animation: Listenable.merge([_spin, _seek]),
                                  child: artwork,
                                  builder: (context, child) {
                                    final angle =
                                        (_spin.value + _seek.value + math.pi) %
                                            _turn -
                                        math.pi;
                                    return Transform.rotate(
                                      angle: angle * orientation,
                                      child: child,
                                    );
                                  },
                                ),
                              ),
                      ),
                      if (_outline.value > 0)
                        IgnorePointer(
                          child: CustomPaint(
                            painter: _SeekReadyHalo(_outline.value),
                          ),
                        ),
                    ],
                  );
                },
              ),
              if (widget.seekFeedbackController == null)
                Positioned.fill(
                  child: ArtworkSeekFeedback(
                    controller: _localSeekFeedbackController,
                    size: size,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Constant acceleration into a 5.5 s revolution, or down to rest. Starting
/// with the controller's current velocity keeps rapid pause/resume continuous.
class _Spindle extends Simulation {
  _Spindle(this.angle, this.initial, bool playing)
    : target = playing ? 2 * math.pi / 5.5 : 0,
      ramp = playing ? .55 : .4;

  final double angle;
  final double initial;
  final double target;
  final double ramp;

  @override
  double dx(double time) =>
      initial + (target - initial) * math.min(time / ramp, 1);

  @override
  double x(double time) {
    final t = math.min(time, ramp);
    return angle + (initial + dx(t)) * t / 2 + target * (time - t);
  }

  @override
  bool isDone(double time) => target == 0 && time >= ramp;
}

class _RotationSeekRecognizer extends OneSequenceGestureRecognizer {
  _RotationSeekRecognizer({
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
  });

  final VoidCallback onStart;
  final ValueChanged<double> onUpdate;
  final VoidCallback onEnd;
  late Offset center;
  int? _pointer;
  late Offset _start;
  double? _lastAngle;

  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      _pointer == null && super.isPointerAllowed(event);

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    _pointer = event.pointer;
    _start = event.localPosition - center;
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerUpEvent || event is PointerCancelEvent) {
      if (_lastAngle != null) onEnd();
      stopTrackingPointer(event.pointer);
      return;
    }
    if (event is! PointerMoveEvent) return;
    final radius = event.localPosition - center;
    if (_lastAngle == null) {
      final motion = radius - _start;
      if (motion.distance < 8) return;
      // Claim only tangential drags, never radial swipes or spindle taps.
      final dot = motion.dx * _start.dx + motion.dy * _start.dy;
      if (_start.distance < 10 ||
          dot.abs() > .8 * motion.distance * _start.distance) {
        resolve(GestureDisposition.rejected);
        return;
      }
      resolve(GestureDisposition.accepted);
      _lastAngle = _start.direction;
      onStart();
    }
    final delta = radius.direction - _lastAngle!;
    onUpdate((delta + math.pi) % (2 * math.pi) - math.pi);
    _lastAngle = radius.direction;
  }

  @override
  void acceptGesture(int pointer) {}

  @override
  void rejectGesture(int pointer) => stopTrackingPointer(pointer);

  @override
  void didStopTrackingLastPointer(int pointer) {
    _pointer = null;
    _lastAngle = null;
  }

  @override
  String get debugDescription => l10n.rotationSeek;
}

/// A status halo on the well lip, echoing the CD-01's amber power LED.
class _SeekReadyHalo extends CustomPainter {
  const _SeekReadyHalo(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final sweep = Curves.easeOutCubic.transform(progress);
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * (CdPlayerView.discRatio / 2 + .017);
    final bounds = Rect.fromCircle(center: center, radius: radius);
    const start = -math.pi / 2;
    final arc = 2 * math.pi * sweep;

    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.shortestSide * .024
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFFF9B3D).withValues(alpha: .16 * sweep)
      ..maskFilter = MaskFilter.blur(
        BlurStyle.normal,
        size.shortestSide * .012,
      );
    canvas.drawArc(bounds, start, arc, false, glow);

    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.6, size.shortestSide * .006)
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFFFB25C).withValues(alpha: .9 * sweep);
    canvas.drawArc(bounds, start, arc, false, rim);

    final core = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(.6, size.shortestSide * .0018)
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFFFE3BF).withValues(alpha: .8 * sweep);
    canvas.drawArc(bounds, start, arc, false, core);
  }

  @override
  bool shouldRepaint(_SeekReadyHalo old) => old.progress != progress;
}
