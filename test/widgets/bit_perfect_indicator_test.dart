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

const _dsdSong = Song(
  id: 'dsd-track',
  title: 'DSD Track',
  artist: 'Artist',
  duration: Duration(minutes: 3),
  fileType: 'DSF',
  sampleRate: 11289600,
  bitDepth: 1,
);

const _dsd64Song = Song(
  id: 'dsd64-track',
  title: 'DSD64 Track',
  artist: 'Artist',
  duration: Duration(minutes: 3),
  fileType: 'DSF',
  sampleRate: 2822400,
  bitDepth: 1,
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
  String? dsdEffectiveMode,
  String? dsdTransport,
  String? dsdRequestedMode,
  String? dsdFallbackReason,
  UrbTransportInfo? urbTransport,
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
    dsdEffectiveMode: dsdEffectiveMode,
    dsdTransport: dsdTransport,
    dsdRequestedMode: dsdRequestedMode,
    dsdFallbackReason: dsdFallbackReason,
    urbTransport: urbTransport,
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

class _CapsulePreferences extends AppPreferencesNotifier {
  @override
  AppPreferences build() => const AppPreferences(
    visualizerEnabled: false,
    replaceAlbumWithBitPerfectCapsule: true,
  );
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
  Song song = _song,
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
                song: song,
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

Future<void> _pumpBadge(
  WidgetTester tester, {
  required _FakePlayer player,
  Song song = _song,
  AppPreferencesNotifier Function()? preferences,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        playerServiceProvider.overrideWithValue(player),
        appPreferencesProvider.overrideWith(
          preferences ?? _TestPreferences.new,
        ),
        albumColorModeProvider.overrideWith(_TestAlbumColorMode.new),
        albumDominantColorSyncProvider.overrideWithValue(null),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: BitPerfectIndicator(song: song, playerService: player),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets(
    'compact badge shows playback status instead of duplicating format',
    (tester) async {
      final player = _FakePlayer();
      await _pumpBadge(tester, player: player);

      expect(find.text(l10n.bitPerfectBadge), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(find.text('FLAC'), findsNothing);
      expect(find.text('HQ'), findsNothing);
      expect(find.text('SD'), findsNothing);
    },
  );

  testWidgets('status follows live playback diagnostics', (tester) async {
    final player = _FakePlayer();
    await _pumpBadge(tester, player: player);

    player.audioOutputDiagnosticsNotifier.value = _diagnostics(
      direct: true,
      verified: false,
      requestedRate: 48000,
      reportedRate: 48000,
      trackSampleRate: 44100,
      resamplerActive: true,
      passthroughAllowed: false,
    );
    await tester.pump();
    expect(find.text(l10n.processedBadge), findsOneWidget);
    expect(find.text(l10n.bitPerfectBadge), findsNothing);

    player.audioOutputDiagnosticsNotifier.value = _androidShared;
    await tester.pump();
    expect(find.text(l10n.standard), findsOneWidget);
    expect(find.text(l10n.processedBadge), findsNothing);

    player.audioOutputDiagnosticsNotifier.value = null;
    await tester.pump();
    expect(find.text(l10n.standard), findsNothing);
    expect(find.text(l10n.processedBadge), findsNothing);
  });

  testWidgets('DSD status distinguishes native, DoP, and PCM conversion', (
    tester,
  ) async {
    final player = _FakePlayer();
    player.audioOutputDiagnosticsNotifier.value = _diagnostics(
      direct: true,
      verified: true,
      trackSampleRate: 11289600,
      requestedRate: 1411200,
      reportedRate: 1411200,
      dsdEffectiveMode: 'native',
    );
    await _pumpBadge(tester, player: player, song: _dsdSong);
    expect(find.text(l10n.nativeDsd), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);

    player.audioOutputDiagnosticsNotifier.value = _diagnostics(
      direct: true,
      verified: true,
      trackSampleRate: 11289600,
      requestedRate: 705600,
      reportedRate: 705600,
      dsdEffectiveMode: 'dop',
    );
    await tester.pump();
    expect(find.text(l10n.dop), findsOneWidget);
    expect(find.text(l10n.nativeDsd), findsNothing);

    player.audioOutputDiagnosticsNotifier.value = _diagnostics(
      direct: true,
      verified: false,
      trackSampleRate: 11289600,
      dsdEffectiveMode: 'pcm',
    );
    await tester.pump();
    expect(find.text(l10n.processedBadge), findsOneWidget);
    expect(find.text(l10n.dop), findsNothing);
  });

  testWidgets('capsule only hides the redundant bit-perfect badge', (
    tester,
  ) async {
    final player = _FakePlayer();
    await _pumpBadge(
      tester,
      player: player,
      preferences: _CapsulePreferences.new,
    );

    expect(find.text(l10n.bitPerfectBadge), findsNothing);
    expect(find.text(l10n.directUsb), findsOneWidget);
    expect(
      BitPerfectIndicator.isSupersededByCapsule(
        song: _song,
        diagnostics: _verifiedUsb,
        replaceAlbumWithBitPerfectCapsule: true,
      ),
      isTrue,
    );
    expect(
      BitPerfectIndicator.isSupersededByCapsule(
        song: _song,
        diagnostics: _verifiedUsb,
        replaceAlbumWithBitPerfectCapsule: false,
      ),
      isFalse,
    );

    player.audioOutputDiagnosticsNotifier.value = _diagnostics(
      direct: false,
      verified: true,
    );
    await tester.pump();
    expect(find.text(l10n.bitPerfectBadge), findsNothing);
    expect(find.text('USB DAC'), findsOneWidget);

    player.audioOutputDiagnosticsNotifier.value = _diagnostics(
      direct: true,
      verified: false,
      requestedRate: 48000,
      reportedRate: 48000,
      trackSampleRate: 44100,
      resamplerActive: true,
      passthroughAllowed: false,
    );
    await tester.pump();
    expect(find.text(l10n.processedBadge), findsOneWidget);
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

  testWidgets(
    'DSD64 PCM fallback shows the real 176.4 kHz rate and explains DoP fallback',
    (tester) async {
      final player = await _openSheet(
        tester,
        song: _dsd64Song,
        diagnostics: _diagnostics(
          direct: false,
          verified: false,
          trackSampleRate: 2822400,
          requestedRate: 176400,
          reportedRate: 176400,
          dsdEffectiveMode: 'pcm',
          dsdTransport: 'pcm',
          dsdRequestedMode: 'dop',
          dsdFallbackReason: 'dop_verification_failed',
        ),
      );
      final check = find.byIcon(Icons.check_circle_rounded);

      expect(
        _rowChild(l10n.outputRate, find.text(l10n.khz2('176.4'))),
        findsOneWidget,
      );
      expect(
        _rowChild(l10n.outputRate, find.text(l10n.mhz('2.82'))),
        findsNothing,
      );
      expect(_rowChild(l10n.outputRate, check), findsNothing);
      expect(find.text(l10n.audioProcessingDsdToPcm), findsOneWidget);
      expect(find.text(l10n.dsdFallbackDopVerificationFailed), findsOneWidget);
      expect(find.textContaining('DoP active'), findsNothing);

      player.audioOutputDiagnosticsNotifier.value = _diagnostics(
        direct: false,
        verified: false,
        trackSampleRate: 2822400,
        requestedRate: 176400,
        reportedRate: 176400,
        dsdEffectiveMode: 'dop',
        dsdTransport: 'dap-dop',
        dsdRequestedMode: 'dop',
      );
      await tester.pumpAndSettle();

      expect(
        _rowChild(l10n.outputRate, find.text(l10n.khz2('176.4'))),
        findsOneWidget,
      );
      expect(_rowChild(l10n.outputRate, check), findsOneWidget);
      expect(
        _rowChild(l10n.outputRate, find.text(l10n.mhz('2.82'))),
        findsNothing,
      );
      expect(find.text(l10n.audioProcessingDsdToPcm), findsNothing);
    },
  );

  testWidgets('DSD mode row does not turn a preference into a delivery claim', (
    tester,
  ) async {
    await _openSheet(
      tester,
      song: _dsd64Song,
      diagnostics: _diagnostics(
        direct: false,
        verified: false,
        trackSampleRate: 2822400,
        requestedRate: 176400,
        reportedRate: 176400,
      ),
    );

    expect(_rowChild(l10n.dsdMode, find.text(l10n.unknown)), findsOneWidget);
    expect(_rowChild(l10n.dsdMode, find.text(l10n.dop)), findsNothing);
    expect(_rowChild(l10n.dsdMode, find.text(l10n.nativeDsd)), findsNothing);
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
    final resampledRow = find.ancestor(
      of: find.text('source was resampled before USB'),
      matching: find.byType(Row),
    );
    expect(resampledRow, findsOneWidget);
    expect(
      find.descendant(
        of: resampledRow,
        matching: find.text(l10n.audioPathChecksIncomplete),
      ),
      findsOneWidget,
    );
    expect(find.text(l10n.verified), findsNothing);
  });

  testWidgets('unverified carrier is checks incomplete, not a fallback', (
    tester,
  ) async {
    final player = await _openSheet(tester);
    const reason =
        '32-bit integer/float carrier is not exact through the f32 path';
    player.audioOutputDiagnosticsNotifier.value = _diagnostics(
      direct: true,
      verified: false,
      reportedRate: 96000,
      verificationReason: reason,
    );
    await tester.pumpAndSettle();

    final verificationRow = find.ancestor(
      of: find.text(reason),
      matching: find.byType(Row),
    );
    expect(verificationRow, findsOneWidget);
    expect(
      find.descendant(
        of: verificationRow,
        matching: find.text(l10n.audioPathChecksIncomplete),
      ),
      findsOneWidget,
    );
    expect(find.text(l10n.fallback), findsNothing);
    expect(find.text(l10n.verified), findsNothing);
  });

  testWidgets('shows queued USB buffer delay estimate on direct USB', (
    tester,
  ) async {
    final player = await _openSheet(
      tester,
      diagnostics: _diagnostics(
        direct: true,
        verified: true,
        reportedRate: 96000,
        urbTransport: const UrbTransportInfo(bufferFillMs: 7),
      ),
    );

    expect(
      _rowChild(l10n.usbBufferDelay, find.text(l10n.usbBufferDelayEstimate(7))),
      findsOneWidget,
    );
    expect(find.text(l10n.usbBufferDelayNote), findsOneWidget);

    player.audioOutputDiagnosticsNotifier.value = _diagnostics(
      direct: true,
      verified: true,
      reportedRate: 96000,
      urbTransport: const UrbTransportInfo(bufferFillMs: 0),
    );
    await tester.pumpAndSettle();
    expect(
      _rowChild(l10n.usbBufferDelay, find.text(l10n.usbBufferDelayEstimate(0))),
      findsOneWidget,
    );

    player.audioOutputDiagnosticsNotifier.value = _diagnostics(
      direct: true,
      verified: true,
      reportedRate: 96000,
    );
    await tester.pumpAndSettle();
    expect(
      _rowChild(l10n.usbBufferDelay, find.text(l10n.signalNotReported)),
      findsOneWidget,
    );
  });

  testWidgets('USB buffer delay is hidden outside direct USB', (tester) async {
    final player = await _openSheet(tester);
    expect(find.text(l10n.usbBufferDelay), findsOneWidget);

    player.audioOutputDiagnosticsNotifier.value = _androidShared;
    await tester.pumpAndSettle();

    expect(find.text(l10n.usbBufferDelay), findsNothing);
    expect(find.text(l10n.usbBufferDelayNote), findsNothing);
  });
}
