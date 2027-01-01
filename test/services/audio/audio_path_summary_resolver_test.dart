import 'package:flick/models/audio_engine_type.dart';
import 'package:flick/models/audio_output_diagnostics.dart';
import 'package:flick/models/audio_path_summary.dart';
import 'package:flick/models/song.dart';
import 'package:flick/services/audio/audio_path_summary_resolver.dart';
import 'package:flutter_test/flutter_test.dart';

const _pcmSong = Song(
  id: 'track',
  title: 'Track',
  artist: 'Artist',
  duration: Duration(minutes: 3),
  fileType: 'flac',
  sampleRate: 96000,
  bitDepth: 24,
);

const _dsdSong = Song(
  id: 'dsd',
  title: 'DSD Track',
  artist: 'Artist',
  duration: Duration(minutes: 3),
  fileType: 'DSF',
  sampleRate: 2822400,
);

AudioOutputDiagnostics _diagnostics({
  AudioPathManagement pathManagement =
      AudioPathManagement.directUsbExperimental,
  bool supportsVerifiedBitPerfect = true,
  bool resamplerActive = false,
  int? requestedRate = 96000,
  int? reportedRate = 96000,
  String? dsdEffectiveMode,
  String? dsdTransport,
  String? verificationReason,
  String? fallbackReason,
  String? sourceToWireIdentity = 'not_measured',
  String? outputDeviceLabel = 'DAC',
  String? routeLabel = 'USB DAC',
  bool dspActive = false,
  String? directUsbSelectedMode,
}) {
  final direct = pathManagement == AudioPathManagement.directUsbExperimental;
  final mode = direct
      ? AudioEngineType.usbDacExperimental
      : AudioEngineType.normalAndroid;
  return AudioOutputDiagnostics(
    selectedMode: mode,
    initializedMode: mode,
    detectedDap: false,
    detectedDapBrand: null,
    pathManagement: pathManagement,
    outputStrategyLabel: 'Strategy',
    capabilityStateLabel: 'State',
    backendDescription: 'Rust engine',
    routeType: 'usb',
    routeLabel: routeLabel ?? '',
    outputDeviceLabel: outputDeviceLabel ?? '',
    isMixerManaged: !direct,
    audioFocusHeld: true,
    directUsbRegistered: direct,
    usbInterfaceClaimed: direct,
    usbStreamStable: supportsVerifiedBitPerfect,
    trackSampleRate: 96000,
    requestedOutputSampleRate: requestedRate,
    reportedOutputSampleRate: reportedRate,
    resamplerActive: resamplerActive,
    passthroughAllowed:
        supportsVerifiedBitPerfect &&
        !resamplerActive &&
        !dspActive &&
        directUsbSelectedMode != 'volume_only',
    activeOutputSignature: null,
    verificationReason: verificationReason,
    fallbackReason: fallbackReason,
    capabilityFlags: AudioCapabilityFlags(
      supportsExclusiveUsbOwnership: direct,
      supportsDirectSampleRateSwitching: direct,
      supportsVerifiedBitPerfect: supportsVerifiedBitPerfect,
      supportsAndroidManagedHighResOnly: false,
      supportsInternalDapPathOnly: false,
    ),
    dsdEffectiveMode: dsdEffectiveMode,
    dsdTransport: dsdTransport,
    sourceToWireIdentity: sourceToWireIdentity,
    dspActive: dspActive,
    directUsbSelectedMode: directUsbSelectedMode,
  );
}

void main() {
  group('AudioPathSummaryResolver', () {
    test('missing diagnostics render unknown, not guessed claims', () {
      final summary = AudioPathSummaryResolver.resolve(
        song: _pcmSong,
        diagnostics: null,
      );

      expect(summary.sourceFormat, 'FLAC');
      expect(summary.sourceSampleRate, 96000);
      expect(summary.sourceBitDepth, 24);
      expect(summary.processing, AudioPathProcessingState.unknown);
      expect(summary.checkState, AudioPathCheckState.unavailable);
      expect(summary.checksPassed, isFalse);
      expect(summary.evidenceScope, isNull);
      expect(summary.outputDeviceLabel, isNull);
      expect(summary.sourceToWireIdentity, isNull);
      expect(summary.identityState, AudioPathIdentityState.unknown);
      expect(summary.explanation, AudioPathExplanation.noDiagnostics);
    });

    test('verified direct USB separates checks passed from byte identity', () {
      final summary = AudioPathSummaryResolver.resolve(
        song: _pcmSong,
        diagnostics: _diagnostics(),
      );

      expect(summary.processing, AudioPathProcessingState.bypassed);
      expect(summary.checkState, AudioPathCheckState.directUsbPassed);
      expect(summary.checksPassed, isTrue);
      expect(
        summary.evidenceScope,
        BitPerfectEvidenceScope.directUsbConfigurationAndHealth,
      );
      expect(summary.sourceToWireIdentity, 'not_measured');
      expect(summary.identityState, AudioPathIdentityState.notMeasured);
      expect(summary.explanation, AudioPathExplanation.directUsbPassed);
      expect(summary.outputDeviceLabel, 'DAC');
      expect(summary.outputRouteLabel, 'USB DAC');
      expect(summary.displayOutputSampleRate, 96000);
      expect(summary.outputRateMatchesSource, isTrue);
    });

    test('DSP-active direct USB is not reported as bypassed', () {
      final summary = AudioPathSummaryResolver.resolve(
        song: _pcmSong,
        diagnostics: _diagnostics(dspActive: true),
      );

      expect(summary.processing, AudioPathProcessingState.dspActive);
      expect(summary.checkState, AudioPathCheckState.directUsbIncomplete);
      expect(summary.checksPassed, isFalse);
      expect(summary.explanation, AudioPathExplanation.dspActive);
    });

    test('Volume only is a selected mode, not a fallback route', () {
      final summary = AudioPathSummaryResolver.resolve(
        song: _pcmSong,
        diagnostics: _diagnostics(
          supportsVerifiedBitPerfect: false,
          verificationReason: 'Volume only mode selected',
          directUsbSelectedMode: 'volume_only',
        ),
      );

      expect(summary.processing, AudioPathProcessingState.volumeOnly);
      expect(summary.checkState, AudioPathCheckState.directUsbBitPerfectOff);
      expect(summary.checksPassed, isFalse);
      expect(summary.explanation, AudioPathExplanation.volumeOnly);
      expect(summary.processing, isNot(AudioPathProcessingState.fallback));
    });

    test('verification reason alone is not route fallback', () {
      final summary = AudioPathSummaryResolver.resolve(
        song: _pcmSong,
        diagnostics: _diagnostics(
          supportsVerifiedBitPerfect: false,
          verificationReason: 'DAC clock not verified',
        ),
      );

      expect(summary.processing, AudioPathProcessingState.notReported);
      expect(summary.checkState, AudioPathCheckState.directUsbIncomplete);
      expect(summary.explanation, AudioPathExplanation.directUsbIncomplete);

      final fallback = AudioPathSummaryResolver.resolve(
        song: _pcmSong,
        diagnostics: _diagnostics(
          supportsVerifiedBitPerfect: false,
          fallbackReason: 'USB direct backend was unavailable',
        ),
      );
      expect(fallback.processing, AudioPathProcessingState.fallback);
      expect(fallback.explanation, AudioPathExplanation.fallback);
    });

    test('resampling is active and the direct USB checks are incomplete', () {
      final summary = AudioPathSummaryResolver.resolve(
        song: _pcmSong,
        diagnostics: _diagnostics(
          supportsVerifiedBitPerfect: false,
          resamplerActive: true,
          requestedRate: 48000,
          reportedRate: 48000,
          verificationReason: 'source was resampled before USB',
        ),
      );

      expect(summary.processing, AudioPathProcessingState.resampling);
      expect(summary.checkState, AudioPathCheckState.directUsbIncomplete);
      expect(summary.outputRateMatchesSource, isFalse);
      expect(summary.explanation, AudioPathExplanation.resampling);
    });

    test('DSD native, DoP, and PCM conversion map from effective mode', () {
      final native = AudioPathSummaryResolver.resolve(
        song: _dsdSong,
        diagnostics: _diagnostics(
          requestedRate: 2822400,
          reportedRate: 2822400,
          dsdEffectiveMode: 'native',
        ),
      );
      expect(native.sourceFormat, 'DSF');
      expect(native.sourceDsdRateLabel, 'DSD64');
      expect(native.processing, AudioPathProcessingState.dsdNative);
      expect(native.explanation, AudioPathExplanation.dsdNative);

      final dop = AudioPathSummaryResolver.resolve(
        song: _dsdSong,
        diagnostics: _diagnostics(
          requestedRate: 176400,
          reportedRate: 176400,
          dsdEffectiveMode: 'dop',
        ),
      );
      expect(dop.processing, AudioPathProcessingState.dsdDop);
      expect(dop.explanation, AudioPathExplanation.dsdDop);
      expect(dop.displayOutputSampleRate, 176400);
      expect(dop.outputRateMatchesSource, isTrue);

      final pcm = AudioPathSummaryResolver.resolve(
        song: _dsdSong,
        diagnostics: _diagnostics(
          requestedRate: 176400,
          reportedRate: 176400,
          dsdEffectiveMode: 'pcm',
        ),
      );
      expect(pcm.processing, AudioPathProcessingState.dsdToPcm);
      expect(pcm.explanation, AudioPathExplanation.dsdToPcm);
      // 176.4 kHz PCM decimation of DSD64 is numerically a DoP carrier, but
      // must never be normalized to 2.82 MHz or marked as matching source.
      expect(pcm.displayOutputSampleRate, 176400);
      expect(pcm.outputRateMatchesSource, isFalse);

      final foldDown = AudioPathSummaryResolver.resolve(
        song: _dsdSong,
        diagnostics: _diagnostics(
          requestedRate: 176400,
          reportedRate: 176400,
          dsdTransport: 'usb-pcm-folddown',
        ),
      );
      expect(foldDown.processing, AudioPathProcessingState.dsdToPcm);
      expect(foldDown.displayOutputSampleRate, 176400);
      expect(foldDown.outputRateMatchesSource, isFalse);
    });

    test(
      'native DSD normalizes divided wire clocks, unknown mode does not',
      () {
        final byteRate = AudioPathSummaryResolver.resolve(
          song: _dsdSong,
          diagnostics: _diagnostics(
            requestedRate: 352800,
            reportedRate: 352800,
            dsdEffectiveMode: 'native',
          ),
        );
        expect(byteRate.displayOutputSampleRate, 2822400);
        expect(byteRate.outputRateMatchesSource, isTrue);

        final wireClock = AudioPathSummaryResolver.resolve(
          song: _dsdSong,
          diagnostics: _diagnostics(
            requestedRate: 88200,
            reportedRate: 88200,
            dsdEffectiveMode: 'native',
          ),
        );
        expect(wireClock.displayOutputSampleRate, 2822400);
        expect(wireClock.outputRateMatchesSource, isTrue);

        final unknown = AudioPathSummaryResolver.resolve(
          song: _dsdSong,
          diagnostics: _diagnostics(
            requestedRate: 176400,
            reportedRate: 176400,
          ),
        );
        expect(unknown.displayOutputSampleRate, 176400);
        expect(unknown.outputRateMatchesSource, isFalse);

        final unexpectedNative = AudioPathSummaryResolver.resolve(
          song: _dsdSong,
          diagnostics: _diagnostics(
            requestedRate: 48000,
            reportedRate: 48000,
            dsdEffectiveMode: 'native',
          ),
        );
        expect(unexpectedNative.displayOutputSampleRate, 48000);
        expect(unexpectedNative.outputRateMatchesSource, isFalse);
      },
    );

    test('managed paths claim configuration only', () {
      final summary = AudioPathSummaryResolver.resolve(
        song: _pcmSong,
        diagnostics: _diagnostics(
          pathManagement: AudioPathManagement.androidManagedLowLatency,
          supportsVerifiedBitPerfect: true,
        ),
      );

      expect(summary.processing, AudioPathProcessingState.notReported);
      expect(summary.checkState, AudioPathCheckState.managedConfigurationOnly);
      expect(
        summary.evidenceScope,
        BitPerfectEvidenceScope.managedConfigurationOnly,
      );
      expect(
        summary.explanation,
        AudioPathExplanation.managedConfigurationOnly,
      );
    });

    test('fallback and shared routes are described without overclaiming', () {
      final fallback = AudioPathSummaryResolver.resolve(
        song: _pcmSong,
        diagnostics: _diagnostics(
          pathManagement: AudioPathManagement.androidManagedShared,
          supportsVerifiedBitPerfect: false,
          reportedRate: null,
          requestedRate: null,
          fallbackReason: 'USB transfer timed out',
        ),
      );
      expect(fallback.processing, AudioPathProcessingState.fallback);
      expect(fallback.checkState, AudioPathCheckState.unavailable);
      expect(fallback.explanation, AudioPathExplanation.fallback);
      expect(fallback.displayOutputSampleRate, isNull);

      final shared = AudioPathSummaryResolver.resolve(
        song: _pcmSong,
        diagnostics: _diagnostics(
          pathManagement: AudioPathManagement.androidManagedShared,
          supportsVerifiedBitPerfect: false,
        ),
      );
      expect(shared.processing, AudioPathProcessingState.notReported);
      expect(shared.explanation, AudioPathExplanation.androidManagedShared);
    });

    test('missing output labels and source rate stay null/unknown', () {
      const bareSong = Song(
        id: 'bare',
        title: 'Bare',
        artist: 'Artist',
        duration: Duration(minutes: 1),
        fileType: '',
      );
      final summary = AudioPathSummaryResolver.resolve(
        song: bareSong,
        diagnostics: _diagnostics(
          reportedRate: null,
          requestedRate: null,
          outputDeviceLabel: null,
          routeLabel: null,
          sourceToWireIdentity: null,
        ),
      );

      expect(summary.sourceFormat, isNull);
      expect(summary.sourceSampleRate, isNull);
      expect(summary.outputDeviceLabel, isNull);
      expect(summary.outputRouteLabel, isNull);
      expect(summary.displayOutputSampleRate, isNull);
      expect(summary.sourceToWireIdentity, isNull);
      expect(summary.identityState, AudioPathIdentityState.unknown);
    });
  });
}
