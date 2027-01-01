import 'package:flick/models/audio_output_diagnostics.dart';
import 'package:flick/models/audio_path_summary.dart';
import 'package:flick/models/song.dart';

/// Builds a plain-language audio path summary from an existing diagnostics
/// snapshot. Pure and side-effect free: it never polls or talks to the engine.
abstract final class AudioPathSummaryResolver {
  static AudioPathSummary resolve({
    required Song song,
    required AudioOutputDiagnostics? diagnostics,
  }) {
    final sourceFormat = _nonEmpty(song.fileType)?.toUpperCase();
    final sourceRate = song.sampleRate;
    final sourceBitDepth = song.bitDepth;
    final isDsd = song.isDsd;
    final dsdRateLabel = isDsd ? _nonEmpty(song.dsdRateLabel) : null;

    if (diagnostics == null) {
      return AudioPathSummary(
        sourceFormat: sourceFormat,
        sourceSampleRate: sourceRate,
        sourceBitDepth: sourceBitDepth,
        isDsd: isDsd,
        sourceDsdRateLabel: dsdRateLabel,
        processing: AudioPathProcessingState.unknown,
        outputDeviceLabel: null,
        outputRouteLabel: null,
        reportedOutputSampleRate: null,
        displayOutputSampleRate: null,
        outputRateMatchesSource: false,
        requestedOutputSampleRate: null,
        evidenceScope: null,
        checkState: AudioPathCheckState.unavailable,
        checksPassed: false,
        identityState: AudioPathIdentityState.unknown,
        sourceToWireIdentity: null,
        explanation: AudioPathExplanation.noDiagnostics,
      );
    }

    final checksPassed = _checksPassed(diagnostics);
    final processing = _resolveProcessing(
      song: song,
      diagnostics: diagnostics,
      checksPassed: checksPassed,
    );
    final checkState = _resolveCheckState(
      diagnostics: diagnostics,
      checksPassed: checksPassed,
    );
    final explanation = _resolveExplanation(
      diagnostics: diagnostics,
      processing: processing,
      checksPassed: checksPassed,
      scope: diagnostics.verificationScope,
    );

    final reportedRate = diagnostics.reportedOutputSampleRate;
    final rateResolution = _resolveOutputRate(
      song: song,
      reportedRate: reportedRate,
      diagnostics: diagnostics,
    );

    return AudioPathSummary(
      sourceFormat: sourceFormat,
      sourceSampleRate: sourceRate,
      sourceBitDepth: sourceBitDepth,
      isDsd: isDsd,
      sourceDsdRateLabel: dsdRateLabel,
      processing: processing,
      outputDeviceLabel:
          _nonEmpty(diagnostics.outputDeviceLabel) ??
          _nonEmpty(diagnostics.detectedDapBrand),
      outputRouteLabel: _nonEmpty(diagnostics.routeLabel),
      reportedOutputSampleRate: reportedRate,
      displayOutputSampleRate: rateResolution.displayRate,
      outputRateMatchesSource: rateResolution.matchesSource,
      requestedOutputSampleRate: diagnostics.requestedOutputSampleRate,
      evidenceScope: diagnostics.verificationScope,
      checkState: checkState,
      checksPassed: checksPassed,
      identityState: _resolveIdentityState(diagnostics.sourceToWireIdentity),
      sourceToWireIdentity: diagnostics.sourceToWireIdentity,
      explanation: explanation,
    );
  }

  static AudioPathIdentityState _resolveIdentityState(String? value) {
    final normalized = _nonEmpty(value);
    if (normalized == null) return AudioPathIdentityState.unknown;
    if (normalized == 'not_measured') {
      return AudioPathIdentityState.notMeasured;
    }
    return AudioPathIdentityState.reported;
  }

  static bool _checksPassed(AudioOutputDiagnostics diagnostics) =>
      diagnostics.capabilityFlags.supportsVerifiedBitPerfect &&
      diagnostics.passthroughAllowed &&
      !diagnostics.resamplerActive &&
      !diagnostics.dspActive;

  static AudioPathProcessingState _resolveProcessing({
    required Song song,
    required AudioOutputDiagnostics diagnostics,
    required bool checksPassed,
  }) {
    if (song.isDsd) {
      switch (diagnostics.dsdEffectiveMode) {
        case 'native':
          return AudioPathProcessingState.dsdNative;
        case 'dop':
          return AudioPathProcessingState.dsdDop;
        case 'pcm':
          return AudioPathProcessingState.dsdToPcm;
      }
      if (diagnostics.dsdTransport == 'usb-pcm-folddown') {
        return AudioPathProcessingState.dsdToPcm;
      }
    }

    if (diagnostics.resamplerActive) {
      return AudioPathProcessingState.resampling;
    }

    final isDirectUsb =
        diagnostics.pathManagement == AudioPathManagement.directUsbExperimental;
    if (isDirectUsb) {
      if (diagnostics.volumeOnlySelected ||
          diagnostics.directUsbSelectedMode == 'volume_only') {
        return AudioPathProcessingState.volumeOnly;
      }
      if (checksPassed) {
        return AudioPathProcessingState.bypassed;
      }
      if (diagnostics.dspActive) {
        return AudioPathProcessingState.dspActive;
      }
    }

    // Verification reasons describe why Bit Perfect is not verified; they do
    // not mean the output route itself fell back to Android-managed audio.
    if (_nonEmpty(diagnostics.fallbackReason) != null) {
      return AudioPathProcessingState.fallback;
    }

    return AudioPathProcessingState.notReported;
  }

  static AudioPathCheckState _resolveCheckState({
    required AudioOutputDiagnostics diagnostics,
    required bool checksPassed,
  }) {
    switch (diagnostics.verificationScope) {
      case BitPerfectEvidenceScope.directUsbConfigurationAndHealth:
        if (diagnostics.volumeOnlySelected ||
            diagnostics.directUsbSelectedMode == 'volume_only') {
          return AudioPathCheckState.directUsbBitPerfectOff;
        }
        return checksPassed
            ? AudioPathCheckState.directUsbPassed
            : AudioPathCheckState.directUsbIncomplete;
      case BitPerfectEvidenceScope.managedConfigurationOnly:
        return AudioPathCheckState.managedConfigurationOnly;
      case BitPerfectEvidenceScope.unavailable:
        return AudioPathCheckState.unavailable;
    }
  }

  static AudioPathExplanation _resolveExplanation({
    required AudioOutputDiagnostics diagnostics,
    required AudioPathProcessingState processing,
    required bool checksPassed,
    required BitPerfectEvidenceScope scope,
  }) {
    switch (processing) {
      case AudioPathProcessingState.dsdNative:
        return AudioPathExplanation.dsdNative;
      case AudioPathProcessingState.dsdDop:
        return AudioPathExplanation.dsdDop;
      case AudioPathProcessingState.dsdToPcm:
        return AudioPathExplanation.dsdToPcm;
      case AudioPathProcessingState.resampling:
        return AudioPathExplanation.resampling;
      case AudioPathProcessingState.volumeOnly:
        return AudioPathExplanation.volumeOnly;
      case AudioPathProcessingState.dspActive:
        return AudioPathExplanation.dspActive;
      case AudioPathProcessingState.fallback:
        return AudioPathExplanation.fallback;
      case AudioPathProcessingState.bypassed:
      case AudioPathProcessingState.notReported:
      case AudioPathProcessingState.unknown:
        break;
    }

    if (_nonEmpty(diagnostics.fallbackReason) != null) {
      return AudioPathExplanation.fallback;
    }

    if (scope == BitPerfectEvidenceScope.directUsbConfigurationAndHealth) {
      return checksPassed
          ? AudioPathExplanation.directUsbPassed
          : AudioPathExplanation.directUsbIncomplete;
    }

    if (scope == BitPerfectEvidenceScope.managedConfigurationOnly) {
      return AudioPathExplanation.managedConfigurationOnly;
    }

    return AudioPathExplanation.androidManagedShared;
  }

  static ({int? displayRate, bool matchesSource}) _resolveOutputRate({
    required Song song,
    required int? reportedRate,
    required AudioOutputDiagnostics diagnostics,
  }) {
    if (reportedRate == null) {
      return (displayRate: null, matchesSource: false);
    }
    final sourceRate = song.sampleRate;
    if (sourceRate == null) {
      return (displayRate: reportedRate, matchesSource: false);
    }

    if (song.isDsd) {
      // Never infer a DSD bit rate from arithmetic alone: 176.4 kHz PCM
      // decimation is numerically the same as a DSD64 DoP carrier. Only the
      // engine's delivered mode and transport can say what the rate means.
      if (diagnostics.dsdTransport == 'usb-pcm-folddown') {
        return (displayRate: reportedRate, matchesSource: false);
      }
      switch (diagnostics.dsdEffectiveMode) {
        case 'native':
          if (reportedRate == sourceRate) {
            return (displayRate: reportedRate, matchesSource: true);
          }
          if (reportedRate * 8 == sourceRate ||
              reportedRate * 16 == sourceRate ||
              reportedRate * 32 == sourceRate) {
            return (displayRate: sourceRate, matchesSource: true);
          }
          return (displayRate: reportedRate, matchesSource: false);
        case 'dop':
          // The DAC clock carries the DoP carrier, not the DSD bit rate.
          // Keep the actual carrier visible and only mark it as expected
          // when it really is this source's carrier rate.
          return (
            displayRate: reportedRate,
            matchesSource: reportedRate * 16 == sourceRate,
          );
        case 'pcm':
          return (displayRate: reportedRate, matchesSource: false);
        default:
          return (displayRate: reportedRate, matchesSource: false);
      }
    }

    return (
      displayRate: reportedRate,
      matchesSource: reportedRate == sourceRate,
    );
  }

  static String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }
}
