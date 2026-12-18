import 'package:flick/features/player/widgets/player_action_button_row.dart';
import 'package:flick/l10n/english_l10n.dart';
import 'package:flick/models/album_color_mode.dart';
import 'package:flick/models/audio_engine_type.dart';
import 'package:flick/models/audio_output_diagnostics.dart';
import 'package:flick/models/player_action_button.dart';
import 'package:flick/models/player_layout_profile.dart';
import 'package:flick/models/player_screen_mode.dart';
import 'package:flick/models/song.dart';
import 'package:flick/providers/providers.dart';
import 'package:flick/services/app_preferences_service.dart';
import 'package:flick/services/favorites_service.dart';
import 'package:flick/services/player_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _baseProfile = PlayerLayoutProfile(
  leftTopAction: PlayerActionButton.none,
  leftAction: PlayerActionButton.none,
  rightTopAction: PlayerActionButton.none,
  rightAction: PlayerActionButton.none,
);

const _song = Song(
  id: 'track',
  title: 'Track',
  artist: 'Artist',
  duration: Duration(minutes: 3),
  fileType: 'FLAC',
  sampleRate: 96000,
  bitDepth: 24,
  resolution: '24-bit / 96 kHz',
);

AudioOutputDiagnostics _diagnostics({
  bool verified = true,
  String routeLabel = 'USB DAC',
}) {
  return AudioOutputDiagnostics(
    selectedMode: AudioEngineType.usbDacExperimental,
    initializedMode: AudioEngineType.usbDacExperimental,
    detectedDap: false,
    detectedDapBrand: null,
    pathManagement: AudioPathManagement.directUsbExperimental,
    outputStrategyLabel: 'Direct USB',
    capabilityStateLabel: 'Direct USB',
    backendDescription: 'Rust engine',
    routeType: 'usb',
    routeLabel: routeLabel,
    outputDeviceLabel: 'DAC',
    isMixerManaged: false,
    audioFocusHeld: true,
    directUsbRegistered: true,
    usbInterfaceClaimed: true,
    usbStreamStable: verified,
    trackSampleRate: 96000,
    requestedOutputSampleRate: 96000,
    reportedOutputSampleRate: 96000,
    resamplerActive: false,
    passthroughAllowed: verified,
    activeOutputSignature: null,
    verificationReason: null,
    fallbackReason: null,
    capabilityFlags: AudioCapabilityFlags(
      supportsExclusiveUsbOwnership: true,
      supportsDirectSampleRateSwitching: true,
      supportsVerifiedBitPerfect: verified,
      supportsAndroidManagedHighResOnly: false,
      supportsInternalDapPathOnly: false,
    ),
    verificationStage: null,
    verificationReasons: const [],
    sourceToWireIdentity: 'not_measured',
    dsdEffectiveMode: null,
    dsdTransport: null,
  );
}

class _FakePlayer extends Fake implements PlayerService {
  @override
  final audioOutputDiagnosticsNotifier = ValueNotifier<AudioOutputDiagnostics?>(
    _diagnostics(),
  );
}

class _FakeFavorites extends Fake implements FavoritesService {}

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

Future<void> _pumpRow(
  WidgetTester tester, {
  required _FakePlayer player,
  PlayerLayoutProfile? profile,
  AppPreferencesNotifier Function()? preferences,
  double width = 360,
  bool compact = false,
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
          body: Center(
            child: SizedBox(
              width: width,
              child: PlayerActionButtonRow(
                song: _song,
                lyricsMode: false,
                isVisualizationMode: false,
                playerScreenMode: PlayerScreenMode.immersive,
                albumColor: null,
                albumColorMode: AlbumColorMode.off,
                leftTopAction: PlayerActionButton.none,
                leftAction: PlayerActionButton.none,
                rightTopAction: PlayerActionButton.none,
                rightAction: PlayerActionButton.none,
                playerService: player,
                favoritesService: _FakeFavorites(),
                onToggleLyrics: () {},
                onToggleVisualization: (_) {},
                onOpenQueue: (_) {},
                onShowUsbVolumePopup: (_) {},
                compact: compact,
                layoutProfile:
                    profile ??
                    const PlayerLayoutProfile(
                      leftTopAction: PlayerActionButton.none,
                      leftAction: PlayerActionButton.none,
                      rightTopAction: PlayerActionButton.none,
                      rightAction: PlayerActionButton.none,
                    ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('stacked layout centers resolution above the badge pair', (
    tester,
  ) async {
    final player = _FakePlayer();
    await _pumpRow(tester, player: player);

    final rate = find.text('24-bit / 96 kHz');
    final format = find.text('FLAC');
    final status = find.text(l10n.bitPerfectBadge);
    expect(rate, findsOneWidget);
    expect(format, findsOneWidget);
    expect(status, findsOneWidget);

    final rateRect = tester.getRect(rate);
    final formatRect = tester.getRect(format);
    final statusRect = tester.getRect(status);
    expect(rateRect.bottom, lessThanOrEqualTo(formatRect.top));
    expect((formatRect.center.dy - statusRect.center.dy).abs(), lessThan(1));
    expect(formatRect.left, lessThan(statusRect.left));
    final rowCenter = tester.getCenter(find.byType(PlayerActionButtonRow)).dx;
    expect((rateRect.center.dx - rowCenter).abs(), lessThan(1.5));
    expect(
      ((formatRect.left + statusRect.right) / 2 - rowCenter).abs(),
      lessThan(1.5),
    );
  });

  testWidgets('flipped stacked layout puts badges above resolution', (
    tester,
  ) async {
    final player = _FakePlayer();
    await _pumpRow(
      tester,
      player: player,
      profile: _baseProfile.copyWith(
        fileInfoArrangement: PlayerFileInfoArrangement.stackedFlipped,
      ),
    );

    final rate = find.text('24-bit / 96 kHz');
    final format = find.text('FLAC');
    final status = find.text(l10n.bitPerfectBadge);
    expect(rate, findsOneWidget);
    expect(format, findsOneWidget);
    expect(status, findsOneWidget);

    final rateRect = tester.getRect(rate);
    final formatRect = tester.getRect(format);
    final statusRect = tester.getRect(status);
    expect(rateRect.top, greaterThanOrEqualTo(formatRect.bottom));
    expect((formatRect.center.dy - statusRect.center.dy).abs(), lessThan(1));
    final rowCenter = tester.getCenter(find.byType(PlayerActionButtonRow)).dx;
    expect((rateRect.center.dx - rowCenter).abs(), lessThan(1.5));
    expect(
      ((formatRect.left + statusRect.right) / 2 - rowCenter).abs(),
      lessThan(1.5),
    );
  });

  testWidgets('inline layout puts resolution and badges on one line', (
    tester,
  ) async {
    final player = _FakePlayer();
    await _pumpRow(
      tester,
      player: player,
      width: 500,
      profile: _baseProfile.copyWith(
        fileInfoArrangement: PlayerFileInfoArrangement.inline,
      ),
    );

    final rateRect = tester.getRect(find.text('24-bit / 96 kHz'));
    final formatRect = tester.getRect(find.text('FLAC'));
    final statusRect = tester.getRect(find.text(l10n.bitPerfectBadge));
    expect((rateRect.center.dy - formatRect.center.dy).abs(), lessThan(2));
    expect((statusRect.center.dy - formatRect.center.dy).abs(), lessThan(2));
    expect(formatRect.left, lessThan(rateRect.left));
    expect(rateRect.right, lessThan(statusRect.left));
  });

  testWidgets('inline falls back to stacked when the row is too narrow', (
    tester,
  ) async {
    final player = _FakePlayer();
    await _pumpRow(
      tester,
      player: player,
      width: 260,
      profile: _baseProfile.copyWith(
        fileInfoArrangement: PlayerFileInfoArrangement.inline,
      ),
    );

    final rateRect = tester.getRect(find.text('24-bit / 96 kHz'));
    final formatRect = tester.getRect(find.text('FLAC'));
    final statusRect = tester.getRect(find.text(l10n.bitPerfectBadge));
    expect(rateRect.bottom, lessThanOrEqualTo(formatRect.top));
    expect((formatRect.center.dy - statusRect.center.dy).abs(), lessThan(1));
  });

  testWidgets('capsule preference swaps duplicate claim for the output route', (
    tester,
  ) async {
    final player = _FakePlayer();
    await _pumpRow(
      tester,
      player: player,
      preferences: _CapsulePreferences.new,
    );

    expect(find.text('FLAC'), findsOneWidget);
    expect(find.text(l10n.bitPerfectBadge), findsNothing);
    expect(find.text(l10n.directUsb), findsOneWidget);
  });

  testWidgets('badge toggles hide individual pieces without leaving gaps', (
    tester,
  ) async {
    final player = _FakePlayer();
    await _pumpRow(
      tester,
      player: player,
      profile: _baseProfile.copyWith(
        showFileTypeBadge: false,
        showQualityBadge: false,
      ),
    );

    expect(find.text('FLAC'), findsNothing);
    expect(find.text(l10n.bitPerfectBadge), findsNothing);
    expect(find.text('24-bit / 96 kHz'), findsOneWidget);
  });

  testWidgets('no badges reserves no file-info space', (tester) async {
    final player = _FakePlayer();
    player.audioOutputDiagnosticsNotifier.value = null;
    await _pumpRow(
      tester,
      player: player,
      profile: _baseProfile.copyWith(
        showFileTypeBadge: false,
        showRateBadge: false,
      ),
    );

    expect(find.text('FLAC'), findsNothing);
    expect(find.text('24-bit / 96 kHz'), findsNothing);
    expect(find.text(l10n.standard), findsNothing);
    expect(find.text(l10n.bitPerfectBadge), findsNothing);
  });
}
