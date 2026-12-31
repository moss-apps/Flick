import 'package:flutter/foundation.dart';
import 'package:flick/models/audio_engine_type.dart';

enum AudioPathManagement {
  androidManagedShared,
  androidManagedLowLatency,
  directUsbExperimental,
  alsaDirectDap,
  managedDirectExclusive,
}

/// Evidence rungs reported by the direct USB path. These describe what has
/// been observed, not source-to-wire identity.
enum BitPerfectVerificationStage {
  idle('idle'),
  notEligible('not_eligible'),
  configured('configured'),
  formatClockLocked('format_clock_locked'),
  payloadHealthy('payload_healthy'),
  transportContinuous('transport_continuous');

  const BitPerfectVerificationStage(this.wireValue);

  final String wireValue;

  static BitPerfectVerificationStage? fromWire(String? value) {
    if (value == null) return null;
    for (final stage in values) {
      if (stage.wireValue == value) return stage;
    }
    return null;
  }
}

/// How much evidence backs the current bit-perfect claim.
enum BitPerfectEvidenceScope {
  /// Direct USB: configuration, clock, payload health, and transport continuity.
  directUsbConfigurationAndHealth,

  /// Managed/DAP paths: requested and actual configuration only. Payload health
  /// is not observed on these paths.
  managedConfigurationOnly,

  /// No Rust verification evidence is available.
  unavailable,
}

@immutable
class AudioCapabilityFlags {
  const AudioCapabilityFlags({
    required this.supportsExclusiveUsbOwnership,
    required this.supportsDirectSampleRateSwitching,
    required this.supportsVerifiedBitPerfect,
    required this.supportsAndroidManagedHighResOnly,
    required this.supportsInternalDapPathOnly,
  });

  final bool supportsExclusiveUsbOwnership;
  final bool supportsDirectSampleRateSwitching;
  final bool supportsVerifiedBitPerfect;
  final bool supportsAndroidManagedHighResOnly;
  final bool supportsInternalDapPathOnly;
}

@immutable
class UrbTransportInfo {
  const UrbTransportInfo({
    this.activeAltSetting,
    this.activeEndpointAddress,
    this.activeSyncType,
    this.activeUsageType,
    this.activeRefresh,
    this.activeServiceIntervalUs,
    this.activeMaxPacketBytes,
    this.transportFormat,
    this.transportSubslot,
    this.transportBitResolution,
    this.bufferFillMs,
    this.bufferCapacityMs,
    this.bufferTargetMs,
    this.framesPerPacket,
    this.underrunCount,
    this.producerFrames,
    this.consumerFrames,
    this.lostFrames,
    this.dataUrbTimeouts,
    this.transportUnverified = false,
    this.driftMsFromTarget,
  });

  final int? activeAltSetting;
  final int? activeEndpointAddress;
  final String? activeSyncType;
  final String? activeUsageType;
  final int? activeRefresh;
  final int? activeServiceIntervalUs;
  final int? activeMaxPacketBytes;
  final String? transportFormat;
  final int? transportSubslot;
  final int? transportBitResolution;
  final int? bufferFillMs;
  final int? bufferCapacityMs;
  final int? bufferTargetMs;
  final int? framesPerPacket;
  final int? underrunCount;
  final int? producerFrames;
  final int? consumerFrames;

  /// Submitted PCM frames that completions did not credit, including packets
  /// whose partial result cannot be trusted after a timeout.
  final int? lostFrames;
  final int? dataUrbTimeouts;

  /// Latched for the stream even if a timeout reported no frame deficit.
  final bool transportUnverified;
  final int? driftMsFromTarget;

  bool get transportInterrupted =>
      transportUnverified ||
      (lostFrames ?? 0) > 0 ||
      (dataUrbTimeouts ?? 0) > 0;
}

@immutable
class AudioOutputDiagnostics {
  const AudioOutputDiagnostics({
    required this.selectedMode,
    required this.initializedMode,
    required this.detectedDap,
    required this.detectedDapBrand,
    required this.pathManagement,
    required this.outputStrategyLabel,
    required this.capabilityStateLabel,
    required this.backendDescription,
    required this.routeType,
    required this.routeLabel,
    required this.outputDeviceLabel,
    required this.isMixerManaged,
    required this.audioFocusHeld,
    required this.directUsbRegistered,
    required this.usbInterfaceClaimed,
    required this.usbStreamStable,
    required this.trackSampleRate,
    required this.requestedOutputSampleRate,
    required this.reportedOutputSampleRate,
    required this.resamplerActive,
    required this.passthroughAllowed,
    required this.activeOutputSignature,
    required this.verificationReason,
    required this.fallbackReason,
    required this.capabilityFlags,
    this.urbTransport,
    this.dsdEffectiveMode,
    this.dsdTransport,
    this.dsdRequestedMode,
    this.dsdFallbackReason,
    this.hardwareVolumeError,
    this.verificationStage,
    this.verificationReasons = const [],
    this.sourceToWireIdentity,
    this.sourceBitDepth,
    this.sourceChannels,
    this.requestedOutputBitDepth,
    this.requestedOutputChannels,
    this.negotiatedOutputSampleRate,
    this.negotiatedOutputBitDepth,
    this.negotiatedOutputChannels,
    this.outputFormatStrategy,
    this.formatFallbackReason,
    this.outputFormatPinned = false,
    this.dspActive = false,
    this.directUsbSelectedMode,
    this.effectivePcmPath,
    this.processingBlockers = const [],
  });

  final AudioEngineType selectedMode;
  final AudioEngineType? initializedMode;
  final bool detectedDap;
  final String? detectedDapBrand;
  final AudioPathManagement pathManagement;
  final String outputStrategyLabel;
  final String capabilityStateLabel;
  final String backendDescription;
  final String routeType;
  final String routeLabel;
  final String outputDeviceLabel;
  final bool isMixerManaged;
  final bool audioFocusHeld;
  final bool directUsbRegistered;
  final bool usbInterfaceClaimed;
  final bool usbStreamStable;
  final int? trackSampleRate;
  final int? requestedOutputSampleRate;
  final int? reportedOutputSampleRate;
  final bool resamplerActive;
  final bool passthroughAllowed;
  final String? activeOutputSignature;
  final String? verificationReason;
  final String? fallbackReason;
  final AudioCapabilityFlags capabilityFlags;
  final UrbTransportInfo? urbTransport;

  /// Actual negotiated DSD delivery mode from the engine (`native`/`dop`/`pcm`),
  /// not the preference-derived format shown by the device status.
  final String? dsdEffectiveMode;

  /// Actual wire DSD transport label (e.g. `usb-dop-24-bit`, `usb-dsd-native`);
  /// null for PCM.
  final String? dsdTransport;

  /// DSD preference active when the engine was configured (`pcm`/`dop`/
  /// `native`/`auto`), distinct from [dsdEffectiveMode].
  final String? dsdRequestedMode;

  /// Structured reason DSD delivery differs from the requested preference.
  final String? dsdFallbackReason;

  /// Native USB volume discovery/control failure; not an audio-path failure.
  final String? hardwareVolumeError;

  /// Highest direct-USB evidence rung observed for this snapshot.
  final BitPerfectVerificationStage? verificationStage;

  /// All failed direct-USB evidence gates, in the legacy primary-reason order.
  final List<String> verificationReasons;

  /// Source-to-wire identity state. Currently always `not_measured`: the app
  /// does not hash or compare the source samples against the USB payload.
  final String? sourceToWireIdentity;

  /// Source track format, separate from what was requested from the DAC.
  final int? sourceBitDepth;
  final int? sourceChannels;

  /// Requested output format (Direct USB format strategy / source format).
  final int? requestedOutputBitDepth;
  final int? requestedOutputChannels;

  /// Format actually negotiated on the USB wire.
  final int? negotiatedOutputSampleRate;
  final int? negotiatedOutputBitDepth;
  final int? negotiatedOutputChannels;

  /// Human-readable format strategy that selected the current output format.
  final String? outputFormatStrategy;

  /// Why the requested format could not be used and what the DAC accepted.
  final String? formatFallbackReason;

  /// True when the output sample rate is pinned by the format strategy.
  final bool outputFormatPinned;

  /// True when Flick's DSP processing is active on the direct USB path.
  final bool dspActive;

  /// Selected Direct USB processing mode reported by the Rust control path:
  /// `bit_perfect`, `volume_only`, or `dsp`.
  final String? directUsbSelectedMode;

  /// Effective PCM pipeline observed on the wire: `passthrough`, `volume_only`,
  /// or `dsp`.
  final String? effectivePcmPath;

  /// Structured direct-USB verification blockers (user-facing messages).
  final List<String> processingBlockers;

  bool get volumeOnlySelected => directUsbSelectedMode == 'volume_only';

  BitPerfectEvidenceScope get verificationScope {
    switch (pathManagement) {
      case AudioPathManagement.directUsbExperimental:
        return BitPerfectEvidenceScope.directUsbConfigurationAndHealth;
      case AudioPathManagement.alsaDirectDap:
      case AudioPathManagement.managedDirectExclusive:
      case AudioPathManagement.androidManagedLowLatency:
        return BitPerfectEvidenceScope.managedConfigurationOnly;
      case AudioPathManagement.androidManagedShared:
        return BitPerfectEvidenceScope.unavailable;
    }
  }
}
