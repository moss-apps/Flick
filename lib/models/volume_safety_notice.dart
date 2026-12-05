import 'package:flutter/foundation.dart';

/// One-time notice that a newly connected wired output made Flick lower the
/// playback level for hearing safety.
@immutable
class VolumeSafetyNotice {
  const VolumeSafetyNotice({
    required this.deviceKey,
    required this.previousVolume,
    required this.targetVolume,
    required this.usesSoftwareCurve,
    this.deviceLabel,
  });

  /// Stable key for the physical connection. At most one notice is shown per
  /// key per app session.
  final String deviceKey;

  /// Output name when Android exposes one, for future copy variations.
  final String? deviceLabel;

  /// Level before the safety ceiling was applied, used for the countdown.
  final double previousVolume;

  /// Applied level as a normalized 0..1 value.
  final double targetVolume;

  /// Whether [previousVolume] and [targetVolume] map to Flick's software dB
  /// curve. Normalized hardware DAC attenuation is shown as a percentage only.
  final bool usesSoftwareCurve;
}
