import 'package:flick/core/utils/duration_format.dart';
import 'package:flick/features/player/widgets/album_art_box.dart';
import 'package:flick/features/player/widgets/bit_perfect_capsule.dart';
import 'package:flick/features/player/widgets/song_stage.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/models/album_color_mode.dart';
import 'package:flick/models/audio_engine_type.dart';
import 'package:flick/models/audio_output_diagnostics.dart';
import 'package:flick/models/player_layout_profile.dart';
import 'package:flick/models/player_screen_mode.dart';
import 'package:flick/models/song.dart';
import 'package:flick/providers/app_preferences_provider.dart';
import 'package:flick/providers/uac2_provider.dart';
import 'package:flick/services/lyrics_service.dart';
import 'package:flick/services/player_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakePlayerService extends Fake implements PlayerService {
  @override
  final isPlayingNotifier = ValueNotifier(false);
  @override
  final positionNotifier = ValueNotifier(Duration.zero);
  @override
  final durationNotifier = ValueNotifier(_song.duration);
}

const _song = Song(
  id: 'discipline',
  title: 'discipline',
  artist: 'Hellblade',
  album: 'Discipline',
  duration: Duration(minutes: 1, seconds: 25),
  fileType: 'FLAC',
);

const _verifiedUsbDiagnostics = AudioOutputDiagnostics(
  selectedMode: AudioEngineType.usbDacExperimental,
  initializedMode: AudioEngineType.usbDacExperimental,
  detectedDap: false,
  detectedDapBrand: null,
  pathManagement: AudioPathManagement.directUsbExperimental,
  outputStrategyLabel: 'Direct USB',
  capabilityStateLabel: 'Direct USB',
  backendDescription: 'Rust engine',
  routeType: 'usb',
  routeLabel: 'USB DAC',
  outputDeviceLabel: 'DAC',
  isMixerManaged: false,
  audioFocusHeld: true,
  directUsbRegistered: true,
  usbInterfaceClaimed: true,
  usbStreamStable: true,
  trackSampleRate: 96000,
  requestedOutputSampleRate: 96000,
  reportedOutputSampleRate: 96000,
  resamplerActive: false,
  passthroughAllowed: true,
  activeOutputSignature: null,
  verificationReason: null,
  fallbackReason: null,
  capabilityFlags: AudioCapabilityFlags(
    supportsExclusiveUsbOwnership: true,
    supportsDirectSampleRateSwitching: true,
    supportsVerifiedBitPerfect: true,
    supportsAndroidManagedHighResOnly: false,
    supportsInternalDapPathOnly: false,
  ),
);

Widget _harness({
  required PlayerLayoutProfile profile,
  void Function(Song song)? onArtistTap,
  void Function(Song song)? onAlbumTap,
  double textScale = 1.0,
  AudioOutputDiagnostics? diagnostics,
}) {
  return ProviderScope(
    overrides: [
      uac2BitPerfectIndicatorProvider.overrideWithValue(false),
      audioOutputDiagnosticsProvider.overrideWithValue(diagnostics),
    ],
    child: MaterialApp(
      locale: kFallbackLocale,
      supportedLocales: kSupportedLocales,
      localizationsDelegates: kAppLocalizationsDelegates,
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(360, 760),
          textScaler: TextScaler.linear(textScale),
        ),
        child: Scaffold(
          body: SizedBox(
            width: 360,
            height: 760,
            child: Consumer(
              builder: (context, ref, _) {
                ref.watch(appPreferencesProvider);
                return SongStage(
                  song: _song,
                  lyricsMode: false,
                  visualizationMode: false,
                  immersiveFullView: false,
                  playerScreenMode: PlayerScreenMode.artworkCard,
                  albumColorMode: AlbumColorMode.off,
                  playerService: _FakePlayerService(),
                  lyricsService: LyricsService(),
                  positionNotifier: ValueNotifier(Duration.zero),
                  formatDuration: formatDuration,
                  onNavigateToArtistDetail: onArtistTap ?? (_) {},
                  onNavigateToAlbumDetail: onAlbumTap ?? (_) {},
                  buildFileInfoRow: (_, _, _) => const SizedBox(height: 48),
                  showWaveform: false,
                  layoutProfile: profile,
                  motionArtEnabled: false,
                  onToggleLyrics: () {},
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('portrait artwork card uses the large gallery composition', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var artistTaps = 0;
    var albumTaps = 0;

    await tester.pumpWidget(
      _harness(
        profile: const PlayerLayoutProfile(showAlbum: true),
        onArtistTap: (_) => artistTaps++,
        onAlbumTap: (_) => albumTaps++,
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);

    final artwork = tester.getRect(find.byType(AlbumArtBox));
    final title = find.text('discipline');
    final artist = find.text('Hellblade');
    final album = find.text('Discipline');
    final titleRect = tester.getRect(title);
    final artistRect = tester.getRect(artist);
    final albumRect = tester.getRect(album);

    // The cover is the hero: much larger than the old 132dp compact card.
    expect(artwork.width, greaterThan(200));
    expect(artwork.height, equals(artwork.width));

    // Metadata sits below the cover on the same left edge and width.
    expect(titleRect.top, greaterThan(artwork.bottom));
    expect((titleRect.left - artwork.left).abs(), lessThan(1.0));
    expect((artistRect.left - artwork.left).abs(), lessThan(1.0));
    expect((albumRect.left - artwork.left).abs(), lessThan(1.0));
    expect(artistRect.top - titleRect.bottom, greaterThanOrEqualTo(8.0));
    expect(albumRect.top - artistRect.bottom, greaterThanOrEqualTo(6.0));
    // The metadata block anchors above the quick-action slot instead of
    // floating in the middle of the available height.
    expect(albumRect.bottom, greaterThan(690.0));
    expect(titleRect.width, greaterThan(artwork.width - 1));

    await tester.tap(artist);
    await tester.tap(album);
    await tester.pump();
    expect(artistTaps, 1);
    expect(albumTaps, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('gallery respects profile visibility, alignment and scale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _harness(profile: const PlayerLayoutProfile(showAlbum: true)),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final fullSize = tester.getSize(find.byType(AlbumArtBox));

    await tester.pumpWidget(
      _harness(
        profile: const PlayerLayoutProfile(
          showAlbum: false,
          showArtist: false,
          titleAlignment: PlayerTextAlignment.center,
          artworkScale: 0.7,
          titleScale: 1.2,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
    expect(find.text('Discipline'), findsNothing);
    expect(find.text('Hellblade'), findsNothing);
    final scaledSize = tester.getSize(find.byType(AlbumArtBox));
    expect(scaledSize.width, lessThan(fullSize.width));
    final title = tester.widget<Text>(find.text('discipline'));
    expect(title.textAlign, TextAlign.center);
    expect(title.style?.fontSize, greaterThan(24));
    expect(
      (tester.getRect(find.text('discipline')).left -
              tester.getRect(find.byType(AlbumArtBox)).left)
          .abs(),
      lessThan(1.0),
    );
  });

  testWidgets('portrait artwork card keeps the gallery on shorter phones', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _harness(profile: const PlayerLayoutProfile(showAlbum: true)),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
    final artwork = tester.getRect(find.byType(AlbumArtBox));
    final titleRect = tester.getRect(find.text('discipline'));
    expect(artwork.width, greaterThan(150));
    expect(titleRect.top, greaterThan(artwork.bottom));
    expect((titleRect.left - artwork.left).abs(), lessThan(1.0));
  });

  testWidgets('gallery scales down cleanly with large text', (tester) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _harness(
        profile: const PlayerLayoutProfile(showAlbum: true),
        textScale: 1.6,
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
    final artwork = tester.getRect(find.byType(AlbumArtBox));
    expect(artwork.width, greaterThanOrEqualTo(90));
    expect(
      tester.getRect(find.text('discipline')).top,
      greaterThan(artwork.bottom),
    );
  });

  testWidgets('gallery bit-perfect capsule stays compact', (tester) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'replace_album_with_bit_perfect_capsule': true,
    });

    await tester.pumpWidget(
      _harness(
        profile: const PlayerLayoutProfile(showAlbum: true),
        diagnostics: _verifiedUsbDiagnostics,
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
    expect(find.byType(BitPerfectCapsule), findsOneWidget);
    final capsuleSize = tester.getSize(find.byType(BitPerfectCapsule));
    expect(capsuleSize.height, lessThanOrEqualTo(28.0));
    final capsuleText = tester.widget<Text>(
      find.descendant(
        of: find.byType(BitPerfectCapsule),
        matching: find.byType(Text),
      ),
    );
    expect(capsuleText.style?.fontSize, lessThan(14.0));

    final artwork = tester.getRect(find.byType(AlbumArtBox));
    final capsule = tester.getRect(find.byType(BitPerfectCapsule));
    expect(capsule.top, greaterThan(artwork.bottom));
  });
}
