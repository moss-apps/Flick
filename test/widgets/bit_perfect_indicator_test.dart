import 'package:flick/features/player/widgets/bit_perfect_indicator.dart';
import 'package:flick/l10n/english_l10n.dart';
import 'package:flick/models/album_color_mode.dart';
import 'package:flick/models/audio_engine_type.dart';
import 'package:flick/models/audio_output_diagnostics.dart';
import 'package:flick/models/song.dart';
import 'package:flick/providers/providers.dart';
import 'package:flick/services/app_preferences_service.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/services/visualizer_source.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _song = Song(
  id: 'track',
  title: 'Track',
  artist: 'Artist',
  duration: Duration(minutes: 3),
  fileType: 'FLAC',
  sampleRate: 96000,
  bitDepth: 24,
);

AudioOutputDiagnostics _diagnostics({
  required bool direct,
  required bool verified,
  int? requestedRate = 96000,
  int? reportedRate,
  int trackSampleRate = 96000,
  bool resamplerActive = false,
  bool? passthroughAllowed,
  String? verificationReason,
  BitPerfectVerificationStage? verificationStage,
  List<String> verificationReasons = const [],
  String? sourceToWireIdentity = 'not_measured',
  AudioPathManagement? pathManagement,
}) {
  final mode = direct
      ? AudioEngineType.usbDacExperimental
      : AudioEngineType.normalAndroid;
  final strategy = direct ? 'Direct USB' : 'Android shared';
  return AudioOutputDiagnostics(
    selectedMode: mode,
    initializedMode: mode,
    detectedDap: false,
    detectedDapBrand: null,
    pathManagement:
        pathManagement ??
        (direct
            ? AudioPathManagement.directUsbExperimental
            : AudioPathManagement.androidManagedShared),
    outputStrategyLabel: strategy,
    capabilityStateLabel: strategy,
    backendDescription: direct ? 'Rust engine' : 'just_audio / ExoPlayer',
    routeType: 'usb',
    routeLabel: 'USB DAC',
    outputDeviceLabel: 'DAC',
    isMixerManaged: !direct,
    audioFocusHeld: true,
    directUsbRegistered: direct,
    usbInterfaceClaimed: direct,
    usbStreamStable: verified,
    trackSampleRate: trackSampleRate,
    requestedOutputSampleRate: requestedRate,
    reportedOutputSampleRate: reportedRate,
    resamplerActive: resamplerActive,
    passthroughAllowed: passthroughAllowed ?? verified,
    activeOutputSignature: null,
    verificationReason: verificationReason,
    fallbackReason: direct ? null : 'USB transfer timed out',
    capabilityFlags: AudioCapabilityFlags(
      supportsExclusiveUsbOwnership: direct,
      supportsDirectSampleRateSwitching: direct,
      supportsVerifiedBitPerfect: verified,
      supportsAndroidManagedHighResOnly: false,
      supportsInternalDapPathOnly: false,
    ),
    verificationStage: verificationStage,
    verificationReasons: verificationReasons,
    sourceToWireIdentity: sourceToWireIdentity,
  );
}

final _verifiedUsb = _diagnostics(
  direct: true,
  verified: true,
  reportedRate: 96000,
);
final _pendingUsb = _diagnostics(direct: true, verified: false);
final _androidShared = _diagnostics(direct: false, verified: false);

class _FakePlayer extends Fake implements PlayerService {
  @override
  final currentSongNotifier = ValueNotifier<Song?>(_song);
  @override
  final isPlayingNotifier = ValueNotifier(false);
  @override
  final positionNotifier = ValueNotifier(Duration.zero);
  @override
  final volumeTierNotifier = ValueNotifier(VolumeTier.system);
  @override
  final audioOutputDiagnosticsNotifier = ValueNotifier<AudioOutputDiagnostics?>(
    _verifiedUsb,
  );
}

class _TestPreferences extends AppPreferencesNotifier {
  @override
  AppPreferences build() => const AppPreferences(visualizerEnabled: false);
}

class _TestAlbumColorMode extends AlbumColorModeNotifier {
  @override
  AlbumColorMode build() => AlbumColorMode.off;
}

class _SilentVisualizer extends VisualizerSource {
  @override
  VisualizerSourceMode get mode => VisualizerSourceMode.unavailable;
  @override
  List<double>? get bars => null;
  @override
  bool get isAvailable => false;
  @override
  bool get needsPermission => false;
  @override
  Future<bool> prepare() async => false;
  @override
  void acquire() {}
  @override
  void release() {}
}

Future<_FakePlayer> _openSheet(
  WidgetTester tester, {
  AudioOutputDiagnostics? diagnostics,
  bool missingDiagnostics = false,
}) async {
  final player = _FakePlayer();
  final effectiveDiagnostics = missingDiagnostics
      ? null
      : (diagnostics ?? _verifiedUsb);
  player.audioOutputDiagnosticsNotifier.value = effectiveDiagnostics;
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(411, 960);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        playerServiceProvider.overrideWithValue(player),
        appPreferencesProvider.overrideWith(_TestPreferences.new),
        albumColorModeProvider.overrideWith(_TestAlbumColorMode.new),
        albumDominantColorSyncProvider.overrideWithValue(null),
        visualizerSourceProvider.overrideWith((ref) => _SilentVisualizer()),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => BitPerfectIndicator.showInfoSheet(
                context,
                song: _song,
                diagnostics: effectiveDiagnostics,
                deviceStatus: null,
                playerService: player,
              ),
              child: const Text('Open sheet'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open sheet'));
  await tester.pumpAndSettle();
  return player;
}

Finder _rowChild(String label, Finder child) {
  final row = find.ancestor(of: find.text(label), matching: find.byType(Row));
  expect(row, findsOneWidget);
  return find.descendant(of: row, matching: child);
}

void main() {
  testWidgets('compact badge shows format instead of an HQ/SD grade', (
    tester,
  ) async {
    final player = _FakePlayer();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          playerServiceProvider.overrideWithValue(player),
          appPreferencesProvider.overrideWith(_TestPreferences.new),
          albumColorModeProvider.overrideWith(_TestAlbumColorMode.new),
          albumDominantColorSyncProvider.overrideWithValue(null),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: BitPerfectIndicator(song: _song, playerService: player),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('FLAC'), findsOneWidget);
    expect(find.text('HQ'), findsNothing);
    expect(find.text('SD'), findsNothing);
  });

  testWidgets('plain-language summary stays available on every route', (
    tester,
  ) async {
    final player = await _openSheet(tester);
    expect(find.text(l10n.audioPathSummaryTitle), findsOneWidget);
    expect(find.text(l10n.audioProcessingBypassed), findsOneWidget);
    expect(find.text(l10n.audioPathChecksPassed), findsOneWidget);
    expect(find.text(l10n.audioPathExplanationDirectUsbPassed), findsOneWidget);
    expect(find.text('FLAC · 24-bit · ${l10n.khz2('96.0')}'), findsOneWidget);
    expect(
      find.text('${l10n.sourceToWireIdentity}: ${l10n.notMeasured}'),
      findsOneWidget,
    );

    player.audioOutputDiagnosticsNotifier.value = _androidShared;
    await tester.pumpAndSettle();

    expect(find.text(l10n.audioPathSummaryTitle), findsOneWidget);
    expect(find.text(l10n.audioProcessingFallback), findsOneWidget);
    expect(find.text(l10n.audioPathExplanationFallback), findsOneWidget);
    expect(find.text(l10n.audioPathChecksPassed), findsNothing);
    expect(
      find.text('${l10n.sourceToWireIdentity}: ${l10n.notMeasured}'),
      findsOneWidget,
    );

    player.audioOutputDiagnosticsNotifier.value = _diagnostics(
      direct: true,
      verified: false,
      requestedRate: 48000,
      reportedRate: 48000,
      trackSampleRate: 44100,
      resamplerActive: true,
      passthroughAllowed: false,
    );
    await tester.pumpAndSettle();

    expect(find.text(l10n.audioProcessingResampling), findsOneWidget);
    expect(find.text(l10n.audioPathExplanationResampling), findsOneWidget);
    expect(find.text(l10n.audioPathChecksIncomplete), findsOneWidget);
  });

  testWidgets('summary renders unknown honestly when diagnostics are missing', (
    tester,
  ) async {
    await _openSheet(tester, missingDiagnostics: true);

    expect(find.text(l10n.audioPathSummaryTitle), findsOneWidget);
    expect(find.text(l10n.audioPathExplanationNoDiagnostics), findsOneWidget);
    expect(
      find.text('${l10n.sourceToWireIdentity}: ${l10n.unknown}'),
      findsOneWidget,
    );
    expect(find.text(l10n.audioPathChecksPassed), findsNothing);
    expect(find.text(l10n.audioPathChecksIncomplete), findsNothing);
    expect(find.text(l10n.notMeasured), findsNothing);
  });

  testWidgets('only the reported rate gets a match indicator after fallback', (
    tester,
  ) async {
    final player = await _openSheet(tester);
    final check = find.byIcon(Icons.check_circle_rounded);
    final rate = find.text(l10n.khz2('96.0'));

    expect(find.text(l10n.bitPerfectVerified).hitTestable(), findsOneWidget);
    expect(_rowChild(l10n.outputRate, rate), findsOneWidget);
    expect(_rowChild(l10n.outputRate, check), findsOneWidget);

    player.audioOutputDiagnosticsNotifier.value = _androidShared;
    await tester.pumpAndSettle();

    expect(find.text(l10n.bitPerfectVerified), findsNothing);
    expect(find.text(l10n.direct), findsNothing);
    expect(find.text(l10n.mixer), findsOneWidget);
    expect(find.text(l10n.outputRate), findsNothing);
    expect(_rowChild(l10n.requestedOutputRate, rate), findsOneWidget);
    expect(_rowChild(l10n.requestedOutputRate, check), findsNothing);

    player.audioOutputDiagnosticsNotifier.value = _diagnostics(
      direct: false,
      verified: false,
      requestedRate: null,
    );
    await tester.pumpAndSettle();

    expect(_rowChild(l10n.outputRate, find.text(l10n.unknown)), findsOneWidget);
    expect(_rowChild(l10n.outputRate, check), findsNothing);
  });

  testWidgets('expanded verification chip follows live diagnostics', (
    tester,
  ) async {
    final player = await _openSheet(tester);
    final expandButton = find.byIcon(Icons.open_in_full_rounded);
    await tester.ensureVisible(expandButton);
    await tester.pumpAndSettle();
    await tester.tap(expandButton);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(l10n.bitPerfect2));
    await tester.pumpAndSettle();
    expect(find.text(l10n.bitPerfect2).hitTestable(), findsOneWidget);

    player.audioOutputDiagnosticsNotifier.value = _pendingUsb;
    await tester.pumpAndSettle();
    expect(find.text(l10n.bitPerfect2), findsNothing);
    expect(find.text(l10n.directUsb).hitTestable(), findsOneWidget);

    player.audioOutputDiagnosticsNotifier.value = _androidShared;
    await tester.pumpAndSettle();
    expect(find.text(l10n.bitPerfect2), findsNothing);
    expect(find.text(l10n.directUsb), findsNothing);
  });

  testWidgets('shows verification evidence without changing the badge', (
    tester,
  ) async {
    final player = await _openSheet(tester);
    player.audioOutputDiagnosticsNotifier.value = _diagnostics(
      direct: true,
      verified: true,
      reportedRate: 96000,
      verificationStage: BitPerfectVerificationStage.formatClockLocked,
      verificationReasons: const ['source carrier exactness is unverified'],
      sourceToWireIdentity: 'not_measured',
    );
    await tester.pumpAndSettle();

    expect(find.text(l10n.bitPerfectVerified).hitTestable(), findsOneWidget);
    expect(
      _rowChild(
        l10n.verificationStage,
        find.text(l10n.verificationStageFormatClockLocked),
      ),
      findsOneWidget,
    );
    expect(
      _rowChild(l10n.evidenceScope, find.text(l10n.configurationPlusHealth)),
      findsOneWidget,
    );
    expect(
      _rowChild(l10n.sourceToWireIdentity, find.text(l10n.notMeasured)),
      findsOneWidget,
    );

    player.audioOutputDiagnosticsNotifier.value = _diagnostics(
      direct: false,
      verified: true,
      pathManagement: AudioPathManagement.androidManagedLowLatency,
      sourceToWireIdentity: 'not_measured',
    );
    await tester.pumpAndSettle();
    expect(
      _rowChild(l10n.evidenceScope, find.text(l10n.configurationOnly)),
      findsOneWidget,
    );
  });

  testWidgets('resampled source is blocked and never labelled verified', (
    tester,
  ) async {
    final player = await _openSheet(tester);
    player.audioOutputDiagnosticsNotifier.value = _diagnostics(
      direct: true,
      verified: false,
      requestedRate: 48000,
      reportedRate: 48000,
      trackSampleRate: 44100,
      resamplerActive: true,
      passthroughAllowed: false,
      verificationReason: 'source was resampled before USB',
    );
    await tester.pumpAndSettle();

    expect(find.text(l10n.bitPerfectVerified), findsNothing);
    expect(_rowChild(l10n.resampler, find.text(l10n.active)), findsOneWidget);
    expect(
      _rowChild(l10n.passthrough, find.text(l10n.blocked)),
      findsOneWidget,
    );
    expect(
      _rowChild(l10n.fallback, find.text('source was resampled before USB')),
      findsOneWidget,
    );
    expect(find.text(l10n.verified), findsNothing);
  });
}
