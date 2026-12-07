import 'package:flick/models/audio_engine_type.dart';
import 'package:flick/models/audio_output_diagnostics.dart';
import 'package:flutter_test/flutter_test.dart';

AudioOutputDiagnostics _diagnostics(AudioPathManagement path) {
  const flags = AudioCapabilityFlags(
    supportsExclusiveUsbOwnership: false,
    supportsDirectSampleRateSwitching: false,
    supportsVerifiedBitPerfect: false,
    supportsAndroidManagedHighResOnly: false,
    supportsInternalDapPathOnly: false,
  );
  return AudioOutputDiagnostics(
    selectedMode: AudioEngineType.normalAndroid,
    initializedMode: AudioEngineType.normalAndroid,
    detectedDap: false,
    detectedDapBrand: null,
    pathManagement: path,
    outputStrategyLabel: 'test',
    capabilityStateLabel: 'test',
    backendDescription: 'test',
    routeType: 'unknown',
    routeLabel: 'test',
    outputDeviceLabel: 'test',
    isMixerManaged: false,
    audioFocusHeld: false,
    directUsbRegistered: false,
    usbInterfaceClaimed: false,
    usbStreamStable: false,
    trackSampleRate: null,
    requestedOutputSampleRate: null,
    reportedOutputSampleRate: null,
    resamplerActive: false,
    passthroughAllowed: false,
    activeOutputSignature: null,
    verificationReason: null,
    fallbackReason: null,
    capabilityFlags: flags,
  );
}

void main() {
  test('verification stage parses the native wire values', () {
    for (final stage in BitPerfectVerificationStage.values) {
      expect(BitPerfectVerificationStage.fromWire(stage.wireValue), stage);
    }
    expect(BitPerfectVerificationStage.fromWire('unknown'), isNull);
    expect(BitPerfectVerificationStage.fromWire(null), isNull);
  });

  test('evidence scope follows the output path', () {
    expect(
      _diagnostics(AudioPathManagement.directUsbExperimental).verificationScope,
      BitPerfectEvidenceScope.directUsbConfigurationAndHealth,
    );
    for (final path in [
      AudioPathManagement.alsaDirectDap,
      AudioPathManagement.managedDirectExclusive,
      AudioPathManagement.androidManagedLowLatency,
    ]) {
      expect(
        _diagnostics(path).verificationScope,
        BitPerfectEvidenceScope.managedConfigurationOnly,
      );
    }
    expect(
      _diagnostics(AudioPathManagement.androidManagedShared).verificationScope,
      BitPerfectEvidenceScope.unavailable,
    );
  });

  test('evidence fields default safely for old native builds', () {
    final diagnostics = _diagnostics(AudioPathManagement.directUsbExperimental);
    expect(diagnostics.verificationStage, isNull);
    expect(diagnostics.verificationReasons, isEmpty);
    expect(diagnostics.sourceToWireIdentity, isNull);
  });
}
