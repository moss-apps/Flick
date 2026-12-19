import 'package:flutter/foundation.dart';

/// Rendering choices derived from the active battery-saver mode.
///
/// Audio output, engine polling cadences, and the lock-screen visualizer are
/// intentionally independent of this policy.
@immutable
class AdaptiveRenderingPolicy {
  const AdaptiveRenderingPolicy({
    required this.batterySaverActive,
    required this.visualizerEnabled,
    required this.motionArtEnabled,
    required this.fluidMotionEnabled,
    required this.kenBurnsEnabled,
    required this.karaokeMotionEnabled,
    required this.fullPlayerProgressInterval,
  });

  factory AdaptiveRenderingPolicy.fromBatterySaver(bool active) {
    return AdaptiveRenderingPolicy(
      batterySaverActive: active,
      visualizerEnabled: !active,
      motionArtEnabled: !active,
      fluidMotionEnabled: !active,
      kenBurnsEnabled: !active,
      karaokeMotionEnabled: !active,
      fullPlayerProgressInterval: Duration(milliseconds: active ? 500 : 250),
    );
  }

  static const normal = AdaptiveRenderingPolicy(
    batterySaverActive: false,
    visualizerEnabled: true,
    motionArtEnabled: true,
    fluidMotionEnabled: true,
    kenBurnsEnabled: true,
    karaokeMotionEnabled: true,
    fullPlayerProgressInterval: Duration(milliseconds: 250),
  );

  final bool batterySaverActive;
  final bool visualizerEnabled;
  final bool motionArtEnabled;
  final bool fluidMotionEnabled;
  final bool kenBurnsEnabled;
  final bool karaokeMotionEnabled;
  final Duration fullPlayerProgressInterval;

  @override
  bool operator ==(Object other) {
    return other is AdaptiveRenderingPolicy &&
        other.batterySaverActive == batterySaverActive &&
        other.visualizerEnabled == visualizerEnabled &&
        other.motionArtEnabled == motionArtEnabled &&
        other.fluidMotionEnabled == fluidMotionEnabled &&
        other.kenBurnsEnabled == kenBurnsEnabled &&
        other.karaokeMotionEnabled == karaokeMotionEnabled &&
        other.fullPlayerProgressInterval == fullPlayerProgressInterval;
  }

  @override
  int get hashCode => Object.hash(
    batterySaverActive,
    visualizerEnabled,
    motionArtEnabled,
    fluidMotionEnabled,
    kenBurnsEnabled,
    karaokeMotionEnabled,
    fullPlayerProgressInterval,
  );
}
