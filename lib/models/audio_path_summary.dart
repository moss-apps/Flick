import 'package:flick/models/audio_output_diagnostics.dart';

/// Plain-language state of the processing applied to the current track.
enum AudioPathProcessingState {
  /// Direct USB checks passed and supported processing is bypassed.
  bypassed,

  /// The active route reports sample-rate conversion.
  resampling,

  /// DSD is delivered natively.
  dsdNative,

  /// DSD is delivered as DSD over PCM (DoP).
  dsdDop,

  /// DSD is converted to PCM for the active route.
  dsdToPcm,

  /// Direct USB Volume only: optional DSP bypassed, Bit Perfect deliberately off.
  volumeOnly,

  /// Direct USB DSP processing is active, blocking Bit Perfect.
  dspActive,

  /// A fallback route or explanation is active.
  fallback,

  /// Diagnostics exist, but this route does not report a processing state.
  notReported,

  /// No diagnostics are available.
  unknown,
}

/// Operational check state for the named route, independent of byte identity.
enum AudioPathCheckState {
  directUsbPassed,
  directUsbIncomplete,
  directUsbBitPerfectOff,
  managedConfigurationOnly,
  unavailable,
}

/// Source-to-wire identity evidence state. Kept separate from the named route
/// checks because passing configuration/health checks never establishes it.
enum AudioPathIdentityState { notMeasured, reported, unknown }

/// Calm explanation category; localized by the UI layer.
enum AudioPathExplanation {
  directUsbPassed,
  directUsbIncomplete,
  volumeOnly,
  dspActive,
  resampling,
  dsdNative,
  dsdDop,
  dsdToPcm,
  fallback,
  managedConfigurationOnly,
  androidManagedShared,
  noDiagnostics,
}

/// Language-independent summary of the current audio path.
///
/// The resolver deliberately keeps source facts, processing, delivery, and
/// evidence separate. It never turns a passing configuration/health check into
/// a source-to-wire identity claim.
class AudioPathSummary {
  const AudioPathSummary({
    required this.sourceFormat,
    required this.sourceSampleRate,
    required this.sourceBitDepth,
    required this.isDsd,
    required this.sourceDsdRateLabel,
    required this.processing,
    required this.outputDeviceLabel,
    required this.outputRouteLabel,
    required this.reportedOutputSampleRate,
    required this.displayOutputSampleRate,
    required this.outputRateMatchesSource,
    required this.requestedOutputSampleRate,
    required this.evidenceScope,
    required this.checkState,
    required this.checksPassed,
    required this.identityState,
    required this.sourceToWireIdentity,
    required this.explanation,
  });

  final String? sourceFormat;
  final int? sourceSampleRate;
  final int? sourceBitDepth;
  final bool isDsd;
  final String? sourceDsdRateLabel;

  final AudioPathProcessingState processing;

  final String? outputDeviceLabel;
  final String? outputRouteLabel;
  final int? reportedOutputSampleRate;

  /// Rate shown for the active path: native DSD wire rates are normalized to
  /// the DSD bit rate, DoP shows its PCM carrier, and PCM conversion shows the
  /// actual PCM output rate without arithmetic normalization.
  final int? displayOutputSampleRate;
  final bool outputRateMatchesSource;
  final int? requestedOutputSampleRate;

  final BitPerfectEvidenceScope? evidenceScope;
  final AudioPathCheckState checkState;
  final bool checksPassed;

  final AudioPathIdentityState identityState;

  /// Raw diagnostics value, if any, for diagnostics/detail surfaces.
  final String? sourceToWireIdentity;

  final AudioPathExplanation explanation;
}
