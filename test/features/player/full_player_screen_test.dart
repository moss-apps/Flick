import 'dart:async';
import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flick/app/app.dart';
import 'package:flick/core/utils/navigation_helper.dart';
import 'package:flick/data/database.dart';
import 'package:flick/features/player/screens/full_player_screen.dart';
import 'package:flick/features/player/widgets/adaptive_player_layout.dart';
import 'package:flick/features/player/widgets/album_art_box.dart';
import 'package:flick/features/player/widgets/ambient_background.dart';
import 'package:flick/features/player/widgets/bit_perfect_capsule.dart';
import 'package:flick/features/player/widgets/diffuse_wallpaper_background.dart';
import 'package:flick/features/player/widgets/inline_lyrics_panel.dart';
import 'package:flick/features/player/widgets/landscape_immersive_background.dart';
import 'package:flick/features/player/widgets/line_seek_bar.dart';
import 'package:flick/features/player/widgets/lyrics_mode_waveform_strip.dart';
import 'package:flick/features/player/widgets/player_action_button_row.dart';
import 'package:flick/features/player/widgets/player_controls.dart';
import 'package:flick/features/player/widgets/player_layout_profile_preview.dart';
import 'package:flick/features/player/widgets/portrait_aperture_background.dart';
import 'package:flick/features/player/widgets/song_stage_carousel.dart';
import 'package:flick/features/player/widgets/waveform_seek_bar.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/models/audio_engine_type.dart';
import 'package:flick/models/audio_output_diagnostics.dart';
import 'package:flick/models/immersive_background_style.dart';
import 'package:flick/models/player_action_button.dart';
import 'package:flick/models/player_layout_profile.dart';
import 'package:flick/models/player_screen_mode.dart';
import 'package:flick/models/progress_bar_style.dart';
import 'package:flick/models/song.dart';
import 'package:flick/providers/app_preferences_provider.dart';
import 'package:flick/providers/connectivity_provider.dart';
import 'package:flick/providers/equalizer_provider.dart';
import 'package:flick/providers/onboarding_provider.dart';
import 'package:flick/providers/progress_bar_style_provider.dart';
import 'package:flick/providers/uac2_provider.dart';
import 'package:flick/services/diffuse_wallpaper_service.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/services/widget_sync_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestEqualizer extends EqualizerNotifier {
  @override
  EqualizerState build() => EqualizerState.initial();
}

class _CompletedOnboarding extends OnboardingCompletedNotifier {
  @override
  bool build() => true;
}

class _OfflineConnectivity extends ConnectivityNotifier {
  @override
  ConnectivityStatus build() => ConnectivityStatus.offline;
}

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

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  const outputEventChannels = [
    MethodChannel('com.mossapps.flick/cast_events'),
    MethodChannel('com.mossapps.flick/bluetooth_events'),
  ];
  Directory? databaseDirectory;

  setUpAll(() async {
    for (final channel in outputEventChannels) {
      binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (_) async => null,
      );
    }
    await Isar.initializeIsarCore(libraries: {Abi.current(): _isarCorePath()});
    final directory = await Directory.systemTemp.createTemp('flick_player_ui');
    databaseDirectory = directory;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      pathProvider,
      (_) async => directory.path,
    );
    await Database.init();
  });

  tearDownAll(() async {
    // The app's widget sync can still be reading the library after the tests
    // finish. Let those reads complete before closing Isar.
    await WidgetSyncService.instance.waitForPendingWrites();
    await Database.close();
    binding.defaultBinaryMessenger.setMockMethodCallHandler(pathProvider, null);
    for (final channel in outputEventChannels) {
      binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
    }
    await databaseDirectory?.delete(recursive: true);
  });

  testWidgets('main shell opens the library without a provider error', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'nav_bar_buttons': 'menu,equalizer,songs,settings,search',
      'streak_popup_snoozed_until': 99991231,
    });
    const homeWidget = MethodChannel('home_widget');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(homeWidget, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(homeWidget, null));
    await tester.runAsync(() async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            connectivityProvider.overrideWith(_OfflineConnectivity.new),
            equalizerProvider.overrideWith(_TestEqualizer.new),
            onboardingCompletedProvider.overrideWith(_CompletedOnboarding.new),
          ],
          child: const FlickPlayerApp(),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Your Library'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  testWidgets('main shell opens the saved startup tab', (tester) async {
    SharedPreferences.setMockInitialValues({
      'nav_bar_buttons': 'menu,equalizer,albums,songs,settings,search',
      'nav_bar_startup_tab': 'albums',
      'streak_popup_snoozed_until': 99991231,
    });
    const homeWidget = MethodChannel('home_widget');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(homeWidget, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(homeWidget, null));
    await tester.runAsync(() async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            connectivityProvider.overrideWith(_OfflineConnectivity.new),
            equalizerProvider.overrideWith(_TestEqualizer.new),
            onboardingCompletedProvider.overrideWith(_CompletedOnboarding.new),
          ],
          child: const FlickPlayerApp(),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Albums'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  testWidgets('full player reopens with the current song selected', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    // Allow the real library reads started by the player to finish.
    await tester.runAsync(() async {
      final player = PlayerService();
      player.currentSongNotifier.value = const Song(
        id: 'selected-song',
        title: 'Selected track',
        artist: 'Test artist',
        duration: Duration(minutes: 3),
        fileType: 'FLAC',
      );
      final navigator = GlobalKey<NavigatorState>();
      final home = GlobalKey();
      try {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              navigatorKey: navigator,
              locale: kFallbackLocale,
              localizationsDelegates: kAppLocalizationsDelegates,
              home: SizedBox.shrink(key: home),
            ),
          ),
        );

        for (var opening = 0; opening < 2; opening++) {
          unawaited(
            NavigationHelper.navigateToFullPlayer(
              home.currentContext!,
              heroTag: 'widget_now_playing',
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('Selected track'), findsAtLeastNWidgets(1));
          final playerState = tester.state(find.byType(FullPlayerScreen));
          unawaited(
            navigator.currentState!.push<void>(
              MaterialPageRoute(
                builder: (_) => const SizedBox(key: Key('queue')),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('queue')), findsOneWidget);
          await NavigationHelper.navigateToFullPlayer(
            home.currentContext!,
            heroTag: 'widget_now_playing',
            revealExisting: true,
          );
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('queue')), findsNothing);
          expect(
            tester.state(find.byType(FullPlayerScreen)),
            same(playerState),
          );
          navigator.currentState!.pop();
          await tester.pumpAndSettle();
        }
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        player.currentSongNotifier.value = null;
      }
    });
  });

  for (final mode in PlayerScreenMode.values) {
    testWidgets('$mode adaptive sizing fits small and large windows', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'player_screen_mode': mode.storageValue,
        'progress_bar_style': 'waveform',
        'album_animated_art': false,
      });
      const insets = FakeViewPadding(left: 12, top: 24, right: 4, bottom: 20);
      const sizes = [
        Size(320, 480),
        Size(320, 568),
        Size(360, 640),
        Size(360, 800),
        Size(390, 844),
        Size(412, 915),
        Size(480, 960),
        Size(600, 960),
        Size(800, 1280),
      ];
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = sizes.first;
      tester.view.padding = insets;
      tester.view.viewPadding = insets;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.runAsync(() async {
        const song = Song(
          id: 'adaptive-layout-track',
          title:
              'A live recording with a very long track title for small windows',
          artist: 'An artist with several collaborators',
          album: 'A long album name with a deluxe edition subtitle',
          duration: Duration(hours: 1, minutes: 23, seconds: 45),
          fileType: 'FLAC',
          resolution: '24-bit / 192kHz / 9216kbps',
        );
        final player = PlayerService();
        player.currentSongNotifier.value = song;
        try {
          await tester.pumpWidget(
            const ProviderScope(
              child: MaterialApp(
                locale: kFallbackLocale,
                localizationsDelegates: kAppLocalizationsDelegates,
                home: FullPlayerScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final screen = tester.element(find.byType(FullPlayerScreen));
          final notifier = ProviderScope.containerOf(
            screen,
          ).read(appPreferencesProvider.notifier);
          await notifier.loaded;
          final defaults = PlayerLayoutProfile.defaultsFor(mode);
          final controls = find.byType(PlayerControls);
          final previous = find.widgetWithIcon(
            IconButton,
            LucideIcons.skipBack,
          );
          final play = find.widgetWithIcon(IconButton, LucideIcons.play);

          Size? smallPlayTarget;
          for (final scale in [1.0, 2.0]) {
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            if (scale == 2.0) {
              final adjusted = defaults.copyWith(
                artworkScale: 1.5,
                showAlbum: true,
                titleScale: 1.75,
                artistScale: 1.75,
                albumScale: 1.75,
                playButtonScale: 1.4,
                sideButtonScale: 1.4,
                actionIconScale: 1.5,
                fileBadgeScale: 1.5,
                timeTextScale: 1.8,
                progressWidthScale: 0.35,
                controlsSpacing: 40,
                actionSpacing: 24,
                actionsTopSpacing: 64,
                progressTopSpacing: 64,
                timeTopSpacing: 64,
                controlsTopSpacing: 64,
                leftTopAction: PlayerActionButton.ratings,
                rightTopAction: PlayerActionButton.queue,
              );
              for (final orientation in PlayerLayoutOrientation.values) {
                await notifier.setPlayerLayoutProfile(
                  mode,
                  orientation,
                  adjusted,
                );
              }
            }
            for (final portrait in sizes) {
              for (final window in [portrait, portrait.flipped]) {
                tester.view.physicalSize = window;
                await tester.pumpAndSettle();
                final label = '$mode on $window at ${scale}x text';
                expect(tester.takeException(), isNull, reason: label);
                expect(previous.hitTestable(), findsOneWidget, reason: label);
                expect(play.hitTestable(), findsOneWidget, reason: label);
                expect(
                  tester.getSize(previous).shortestSide,
                  greaterThanOrEqualTo(48),
                );
                expect(
                  tester.getSize(play).shortestSide,
                  greaterThanOrEqualTo(48),
                );
                expect(
                  tester.getRect(controls).bottom,
                  lessThanOrEqualTo(window.height - insets.bottom + 0.01),
                  reason: label,
                );
                expect(
                  tester.getRect(find.byType(PlaybackTimeLabels)).top,
                  greaterThanOrEqualTo(
                    tester.getRect(find.byType(WaveformSeekBar)).bottom,
                  ),
                  reason: label,
                );
                if (scale == 1.0 && window == sizes.first) {
                  smallPlayTarget = tester.getSize(play);
                } else if (scale == 1.0 && window == sizes.last) {
                  expect(
                    tester.getSize(play).width,
                    greaterThan(smallPlayTarget!.width),
                  );
                }
              }
            }
          }

          await notifier.resetAllPlayerLayoutProfiles();
          tester.platformDispatcher.textScaleFactorTestValue = 1;
          for (final window in const [Size(390, 844), Size(844, 390)]) {
            tester.view.physicalSize = window;
            await tester.pumpAndSettle();
            final liveMetrics = tester.widget<PlayerLayoutMetrics>(
              find.byType(PlayerLayoutMetrics),
            );
            final liveButton = tester.getSize(play);
            final orientation = PlayerLayoutOrientation.forSize(window);
            final navigator = Navigator.of(screen);
            unawaited(
              navigator.push<void>(
                MaterialPageRoute(
                  builder: (_) => Scaffold(
                    body: Center(
                      child: SizedBox(
                        width: 200,
                        child: PlayerLayoutProfilePreview(
                          mode: mode,
                          orientation: orientation,
                          profile: defaults,
                          song: song,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            final preview = find.byType(PlayerLayoutProfilePreview);
            final previewMetrics = tester.widget<PlayerLayoutMetrics>(
              find.descendant(
                of: preview,
                matching: find.byType(PlayerLayoutMetrics),
              ),
            );
            expect(previewMetrics.size, liveMetrics.size);
            expect(previewMetrics.sidePane, liveMetrics.sidePane);
            expect(tester.getSize(play), liveButton);
            expect(tester.takeException(), isNull);
            navigator.pop();
            await tester.pumpAndSettle();
          }
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          player.currentSongNotifier.value = null;
        }
      });
    });
  }

  testWidgets('text placement moves metadata without moving artwork', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'player_screen_mode': 'artwork_card',
      'progress_bar_style': 'waveform',
      'album_animated_art': false,
    });
    const insets = FakeViewPadding(left: 12, top: 24, right: 4, bottom: 20);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.padding = insets;
    tester.view.viewPadding = insets;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);

    await tester.runAsync(() async {
      const song = Song(
        id: 'text-placement-track',
        title: 'Text placement title',
        artist: 'Text placement artist',
        album: 'Text placement album',
        duration: Duration(minutes: 3, seconds: 21),
        fileType: 'FLAC',
      );
      final player = PlayerService();
      player.currentSongNotifier.value = song;
      try {
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              locale: kFallbackLocale,
              localizationsDelegates: kAppLocalizationsDelegates,
              home: FullPlayerScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final screen = tester.element(find.byType(FullPlayerScreen));
        final notifier = ProviderScope.containerOf(
          screen,
        ).read(appPreferencesProvider.notifier);
        await notifier.loaded;
        final defaults = PlayerLayoutProfile.defaultsFor(
          PlayerScreenMode.artworkCard,
        );
        final title = find.text(song.title);
        final artist = find.text(song.artist);
        final album = find.text(song.album!);
        final artwork = find.byType(AlbumArtBox);
        final play = find.widgetWithIcon(IconButton, LucideIcons.play);
        final previous = find.widgetWithIcon(IconButton, LucideIcons.skipBack);

        Future<void> applyOffset(double offset) async {
          for (final orientation in PlayerLayoutOrientation.values) {
            await notifier.setPlayerLayoutProfile(
              PlayerScreenMode.artworkCard,
              orientation,
              defaults.copyWith(textVerticalOffset: offset),
            );
          }
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }

        await applyOffset(0);
        final neutralTitle = tester.getRect(title);
        final neutralArtist = tester.getRect(artist);
        final neutralAlbum = tester.getRect(album);
        final neutralArtwork = tester.getRect(artwork);
        final neutralPlay = tester.getRect(play);
        final neutralPrevious = tester.getRect(previous);

        await applyOffset(40);
        expect(tester.getRect(title).top, greaterThan(neutralTitle.top + 4));
        expect(tester.getRect(artist).top, greaterThan(neutralArtist.top + 4));
        expect(tester.getRect(album).top, greaterThan(neutralAlbum.top + 4));
        expect(tester.getRect(artwork), neutralArtwork);
        expect(tester.getRect(play), neutralPlay);
        expect(tester.getRect(previous), neutralPrevious);

        await applyOffset(-40);
        expect(tester.getRect(title).top, lessThan(neutralTitle.top - 20));
        expect(tester.getRect(artist).top, lessThan(neutralArtist.top - 20));
        expect(tester.getRect(album).top, lessThan(neutralAlbum.top - 20));
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        player.currentSongNotifier.value = null;
      }
    });
  });

  testWidgets('short landscape artwork card pins and aligns playback', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'player_screen_mode': 'artwork_card',
      'progress_bar_style': 'line',
    });
    const insets = FakeViewPadding(left: 16, top: 24, right: 8, bottom: 20);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(900, 392);
    tester.view.padding = insets;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.runAsync(() async {
      const song = Song(
        id: 'landscape-track',
        title: 'A long title for the landscape artwork card',
        artist: 'Test artist',
        album: 'Test album',
        duration: Duration(minutes: 2, seconds: 34),
        fileType: 'FLAC',
        resolution: '16-bit / 44.1kHz / 927kbps',
      );
      final player = PlayerService();
      final oldPosition = player.positionNotifier.value;
      player.currentSongNotifier.value = song;
      player.positionNotifier.value = const Duration(minutes: 1, seconds: 49);
      final home = GlobalKey();
      try {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              locale: kFallbackLocale,
              localizationsDelegates: kAppLocalizationsDelegates,
              home: SizedBox.shrink(key: home),
            ),
          ),
        );
        unawaited(
          NavigationHelper.navigateToFullPlayer(
            home.currentContext!,
            heroTag: 'widget_now_playing',
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final controls = find.byType(PlayerControls);
        final artwork = find.byType(AlbumArtBox);
        final close = find.widgetWithIcon(IconButton, LucideIcons.chevronDown);
        final overflow = find.widgetWithIcon(IconButton, Icons.more_vert);
        final nowPlaying = find.text('Now Playing');
        final elapsed = find.text('01:49');
        final total = find.text('02:34');

        Rect paintedTrack(Finder seekBar) => tester.getRect(
          find.descendant(
            of: seekBar,
            matching: find.byWidgetPredicate(
              (widget) => widget is CustomPaint && widget.painter != null,
            ),
          ),
        );

        void expectStackedTimeline(Finder seekBar) {
          final track = paintedTrack(seekBar);
          final elapsedRect = tester.getRect(elapsed);
          final totalRect = tester.getRect(total);
          expect(elapsedRect.top, greaterThanOrEqualTo(track.bottom));
          expect(totalRect.top, greaterThanOrEqualTo(track.bottom));
          expect(elapsedRect.right, lessThan(totalRect.left));
        }

        final artworkRect = tester.getRect(artwork);
        expect(artworkRect.height, greaterThan(240));
        expect(tester.getRect(close).top, insets.top);
        expect(artworkRect.top, lessThan(tester.getRect(close).bottom));
        expect(tester.getRect(close).left, greaterThan(artworkRect.right));
        expect(tester.getRect(nowPlaying).left, greaterThan(artworkRect.right));
        expect(tester.getRect(overflow).left, greaterThan(artworkRect.right));
        expect(tester.getRect(controls).bottom, 392 - insets.bottom - 8 - 10);
        final line = find.byType(LineSeekBar);
        expectStackedTimeline(line);
        expect(
          tester.getRect(find.byType(PlayerActionButtonRow)).bottom,
          lessThan(tester.getRect(line).top),
        );

        final previous = tester.getRect(
          find.widgetWithIcon(IconButton, LucideIcons.skipBack),
        );
        final play = tester.getRect(
          find.widgetWithIcon(IconButton, LucideIcons.play),
        );
        final next = tester.getRect(
          find.widgetWithIcon(IconButton, LucideIcons.skipForward),
        );
        expect(previous.size, const Size(48, 48));
        expect(play.left - previous.right, greaterThan(8));
        expect(next.left - play.right, greaterThan(8));

        final title = find.text(song.title);
        final centeredTitle = tester.getRect(title);
        final actionRow = find.byType(PlayerActionButtonRow);
        final centeredActions = tester.getRect(actionRow);
        final providers = ProviderScope.containerOf(home.currentContext!);
        await providers
            .read(appPreferencesProvider.notifier)
            .setArtworkCardVerticalOffset(12);
        await tester.pumpAndSettle();
        expect(tester.getRect(title).top, closeTo(centeredTitle.top + 12, 0.5));
        expect(tester.getRect(actionRow).top, centeredActions.top);
        await providers
            .read(appPreferencesProvider.notifier)
            .setArtworkCardVerticalOffset(0);
        await tester.pumpAndSettle();
        expect(tester.getRect(title).top, closeTo(centeredTitle.top, 0.5));

        const mode = PlayerScreenMode.artworkCard;
        const orientation = PlayerLayoutOrientation.landscape;
        final profile = providers
            .read(appPreferencesProvider)
            .playerLayoutProfileFor(mode, orientation);
        final prefs = providers.read(appPreferencesProvider.notifier);
        final controlsElement = tester.element(controls);
        await prefs.setPlayerLayoutProfile(
          mode,
          orientation,
          profile.copyWith(artworkSide: PlayerPaneSide.right),
        );
        await tester.pumpAndSettle();
        expect(
          tester.getRect(controls).right,
          lessThan(tester.getRect(artwork).left),
        );
        expect(
          tester.getRect(close).right,
          lessThan(tester.getRect(artwork).left),
        );

        await tester.tap(find.byTooltip(l10n.showLyrics));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final lyrics = find.byType(InlineLyricsPanel);
        expect(
          tester.getRect(lyrics).left,
          greaterThan(tester.getRect(controls).right),
        );
        expect(artwork, findsNothing);
        expect(title, findsOneWidget);
        expect(tester.element(controls), same(controlsElement));
        expect(
          player.positionNotifier.value,
          const Duration(minutes: 1, seconds: 49),
        );

        await tester.tap(find.byTooltip(l10n.hideLyrics));
        await tester.pumpAndSettle();
        expect(lyrics, findsNothing);
        expect(
          tester.getRect(controls).right,
          lessThan(tester.getRect(artwork).left),
        );
        await prefs.setPlayerLayoutProfile(mode, orientation, profile);

        tester.view.physicalSize = const Size(544, 280);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        await providers
            .read(progressBarStyleProvider.notifier)
            .setStyle(ProgressBarStyle.waveform);
        await tester.pumpAndSettle();
        final waveform = find.byType(WaveformSeekBar);
        expectStackedTimeline(waveform);
        expect(
          find.byKey(const ValueKey('landscape-player-details')),
          findsNothing,
        );
        expect(tester.getRect(controls).bottom, 280 - insets.bottom - 8);
        expect(tester.takeException(), isNull);

        tester.platformDispatcher.clearTextScaleFactorTestValue();
        tester.view.physicalSize = const Size(1280, 650);
        await tester.pumpAndSettle();
        expect(
          tester.getRect(close).left,
          lessThan(tester.getRect(artwork).left),
        );
        expect(
          tester.getRect(close).bottom,
          lessThan(tester.getRect(artwork).top),
        );
        expect(
          tester.getRect(total).top,
          greaterThan(tester.getRect(waveform).bottom),
        );
        expect(tester.takeException(), isNull);
      } finally {
        final navigator = Navigator.of(home.currentContext!);
        if (navigator.canPop()) {
          navigator.pop();
          await tester.pumpAndSettle();
        }
        await tester.pumpWidget(const SizedBox.shrink());
        player.currentSongNotifier.value = null;
        player.positionNotifier.value = oldPosition;
      }
    });
  });

  testWidgets('landscape immersive centers the curved artwork on either side', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'player_screen_mode': 'immersive',
      'progress_bar_style': 'line',
      'album_animated_art': false,
    });
    const pixelRatio = 1.6;
    const insets = EdgeInsets.fromLTRB(24, 24, 8, 16);
    tester.view.devicePixelRatio = pixelRatio;
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.padding = FakeViewPadding(
      left: insets.left * pixelRatio,
      top: insets.top * pixelRatio,
      right: insets.right * pixelRatio,
      bottom: insets.bottom * pixelRatio,
    );
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.runAsync(() async {
      final cover = await _writeContrastCover(databaseDirectory!);
      final song = Song(
        id: 'immersive-landscape-track',
        title: 'Giorgio By Moroder',
        artist: 'Daft Punk',
        duration: const Duration(minutes: 9, seconds: 4),
        fileType: 'DSF',
        sampleRate: 5644800,
        albumArt: cover,
      );
      final player = PlayerService();
      final oldPosition = player.positionNotifier.value;
      player.currentSongNotifier.value = song;
      player.positionNotifier.value = Duration.zero;
      final home = GlobalKey();
      const capture = ValueKey('immersive-landscape-capture');
      try {
        await tester.pumpWidget(
          RepaintBoundary(
            key: capture,
            child: ProviderScope(
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                locale: kFallbackLocale,
                localizationsDelegates: kAppLocalizationsDelegates,
                home: SizedBox.shrink(key: home),
              ),
            ),
          ),
        );
        unawaited(
          NavigationHelper.navigateToFullPlayer(
            home.currentContext!,
            heroTag: 'widget_now_playing',
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final controls = find.byType(PlayerControls);
        final stageFinder = find.byType(SongStageCarousel);
        final close = find.widgetWithIcon(IconButton, LucideIcons.chevronDown);
        final overflow = find.widgetWithIcon(IconButton, Icons.more_vert);

        final providers = ProviderScope.containerOf(home.currentContext!);
        final prefs = providers.read(appPreferencesProvider.notifier);
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(capture),
        );
        final artwork = find.descendant(
          of: find.byType(LandscapeImmersiveBackground),
          matching: find.byType(Image),
        );
        Future<Rect> loadAndMeasureArtwork() async {
          await precacheImage(
            tester.widget<Image>(artwork).image,
            tester.element(artwork),
          );
          await tester.pump();
          return tester.getRect(artwork);
        }

        final leftArt = await loadAndMeasureArtwork();
        expect(leftArt.left, 0);
        expect(leftArt.height, 450);
        expect(leftArt.right, lessThan(tester.getRect(close).left));
        await _expectImmersiveArtwork(boundary, leftArt, fromLeft: true);

        // The blurred option still has a sharp cover and readable controls.
        expect(await loadSharedBlurredArtwork(song), isNotNull);
        await prefs.setImmersiveBackgroundStyle(
          ImmersiveBackgroundStyle.blurGradient.storageValue,
        );
        await tester.pumpAndSettle();
        expect(find.byType(AmbientBackground), findsOneWidget);

        final stage = tester.getRect(stageFinder);
        final nowPlaying = find.text('Now Playing');
        final title = find.text(song.title);
        final artist = find.text(song.artist);
        expect(
          tester.getRect(controls).left - leftArt.right,
          closeTo(LandscapeImmersiveBackground.artworkToControlsGap, 0.01),
        );
        final elapsed = find.text('00:00');
        final total = find.text('09:04');

        Rect paintedTrack(Finder seekBar) => tester.getRect(
          find.descendant(
            of: seekBar,
            matching: find.byWidgetPredicate(
              (widget) => widget is CustomPaint && widget.painter != null,
            ),
          ),
        );

        void expectStackedTimeline(Finder seekBar) {
          final track = paintedTrack(seekBar);
          expect(
            tester.getRect(elapsed).top,
            greaterThanOrEqualTo(track.bottom),
          );
          expect(tester.getRect(total).top, greaterThanOrEqualTo(track.bottom));
          expect(
            tester.getRect(elapsed).right,
            lessThan(tester.getRect(total).left),
          );
        }

        // Short immersive side layouts keep the whole header in the right
        // pane, above the identity, so the left art backdrop stays clear.
        expect(tester.getRect(close).top, closeTo(insets.top, 0.01));
        expect(tester.getRect(close).left, greaterThan(stage.right));
        expect(tester.getRect(nowPlaying).left, greaterThan(stage.right));
        expect(tester.getRect(overflow).left, greaterThan(stage.right));
        expect(tester.getRect(title).left, greaterThan(stage.right));
        expect(tester.getRect(artist).left, greaterThan(stage.right));
        expect(
          find.byKey(const ValueKey('landscape-player-details')),
          findsNothing,
        );

        final line = find.byType(LineSeekBar);
        expectStackedTimeline(line);
        expect(
          tester.getRect(find.byType(PlayerActionButtonRow)).bottom,
          lessThan(tester.getRect(line).top),
        );
        expect(
          tester.getRect(controls).bottom,
          closeTo(450 - insets.bottom - 8 - 10, 0.01),
        );

        final previous = tester.getRect(
          find.widgetWithIcon(IconButton, LucideIcons.skipBack),
        );
        final play = tester.getRect(
          find.widgetWithIcon(IconButton, LucideIcons.play),
        );
        final next = tester.getRect(
          find.widgetWithIcon(IconButton, LucideIcons.skipForward),
        );
        expect(previous.width, closeTo(48, 0.01));
        expect(previous.height, closeTo(48, 0.01));
        expect(play.left - previous.right, greaterThan(8));
        expect(next.left - play.right, greaterThan(8));

        const mode = PlayerScreenMode.immersive;
        const orientation = PlayerLayoutOrientation.landscape;
        final profile = providers
            .read(appPreferencesProvider)
            .playerLayoutProfileFor(mode, orientation);
        await prefs.setPlayerLayoutProfile(
          mode,
          orientation,
          profile.copyWith(artworkSide: PlayerPaneSide.right),
        );
        await tester.pumpAndSettle();
        final rightArt = await loadAndMeasureArtwork();
        expect(rightArt.right, 800);
        expect(rightArt.left, greaterThan(tester.getRect(overflow).right));
        expect(
          rightArt.left - tester.getRect(controls).right,
          closeTo(LandscapeImmersiveBackground.artworkToControlsGap, 0.01),
        );
        await _expectImmersiveArtwork(boundary, rightArt, fromLeft: false);

        await prefs.setPlayerLayoutProfile(
          mode,
          orientation,
          profile.copyWith(
            artworkSide: PlayerPaneSide.right,
            lyricsPlacement: PlayerLyricsPlacement.albumArt,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip(l10n.showLyrics));
        // The timeline's lyrics indicator keeps animating while lyrics are open.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);
        expect(artwork, findsNothing);
        expect(
          tester.getRect(find.byType(InlineLyricsPanel)).left,
          greaterThan(tester.getRect(controls).right),
        );
        // Landscape uses the compact single-chevron swipe hint.
        expect(find.byIcon(Icons.keyboard_arrow_up_rounded), findsOneWidget);
        expect(
          find.byIcon(Icons.keyboard_double_arrow_up_rounded),
          findsNothing,
        );
        await tester.tap(find.byTooltip(l10n.hideLyrics));
        await tester.pumpAndSettle();
        expect(tester.getRect(artwork).right, 800);

        // Lyrics can instead replace the song information, leaving the cover
        // visible. They fill the details pane down to the transport, so the
        // quick actions and waveform give way while time labels stay.
        await prefs.setPlayerLayoutProfile(
          mode,
          orientation,
          profile.copyWith(
            artworkSide: PlayerPaneSide.left,
            lyricsPlacement: PlayerLyricsPlacement.songInfo,
          ),
        );
        await tester.pumpAndSettle();
        final infoArt = await loadAndMeasureArtwork();
        expect(infoArt.left, 0);
        await tester.tap(find.byTooltip(l10n.showLyrics));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);
        expect(artwork, findsOneWidget);
        expect(find.text(song.title), findsNothing);
        expect(find.text(song.artist), findsNothing);
        final paneLyrics = tester.getRect(find.byType(InlineLyricsPanel));
        expect(paneLyrics.left, greaterThan(infoArt.right));
        expect(paneLyrics.right, lessThanOrEqualTo(800 - insets.right));
        expect(find.byType(LyricsModeWaveformStrip), findsNothing);
        expect(find.byTooltip(l10n.hideLyrics), findsOneWidget);
        await tester.tap(find.byTooltip(l10n.hideLyrics));
        await tester.pumpAndSettle();
        expect(find.byType(LyricsModeWaveformStrip), findsOneWidget);
        expect(find.text(song.title), findsOneWidget);
        expect(find.text(song.artist), findsOneWidget);

        tester.view.physicalSize = const Size(640, 320) * pixelRatio;
        await tester.pumpAndSettle();
        expect(tester.getRect(title).height, greaterThanOrEqualTo(20));
        expect(tester.getRect(line).height, greaterThanOrEqualTo(48));
        expect(tester.takeException(), isNull);

        tester.view.physicalSize = const Size(800, 450) * pixelRatio;
        await tester.pumpAndSettle();
        final immersiveTitleTop = tester.getRect(title).top;
        await providers
            .read(appPreferencesProvider.notifier)
            .setArtworkCardVerticalOffset(24);
        await tester.pumpAndSettle();
        // The artwork card's content-placement preference must not move the
        // immersive identity; immersive keeps its own text placement.
        expect(tester.getRect(title).top, closeTo(immersiveTitleTop, 0.5));
        await providers
            .read(appPreferencesProvider.notifier)
            .setArtworkCardVerticalOffset(0);
        await tester.pumpAndSettle();

        tester.view.physicalSize = const Size(544, 280) * pixelRatio;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        await providers
            .read(progressBarStyleProvider.notifier)
            .setStyle(ProgressBarStyle.waveform);
        await tester.pumpAndSettle();
        final waveform = find.byType(WaveformSeekBar);
        expectStackedTimeline(waveform);
        expect(
          find.byKey(const ValueKey('landscape-player-details')),
          findsNothing,
        );
        expect(
          tester.getRect(controls).bottom,
          closeTo(280 - insets.bottom - 8, 0.01),
        );
        expect(tester.takeException(), isNull);

        // Song-info lyrics keep the full details pane even at the tightest
        // short-phone layout.
        await tester.tap(find.byTooltip(l10n.showLyrics));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);
        expect(find.byType(InlineLyricsPanel), findsOneWidget);
        expect(find.byType(LyricsModeWaveformStrip), findsNothing);
        expect(find.byTooltip(l10n.hideLyrics), findsOneWidget);
        await tester.tap(find.byTooltip(l10n.hideLyrics));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        tester.platformDispatcher.clearTextScaleFactorTestValue();
        tester.view.physicalSize = const Size(1280, 650) * pixelRatio;
        await tester.pumpAndSettle();
        final wideStage = tester.getRect(stageFinder);
        expect(tester.getRect(close).left, lessThan(wideStage.left));
        expect(tester.getRect(close).bottom, lessThan(wideStage.top));
        expect(
          find.byKey(const ValueKey('landscape-player-details')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      } finally {
        final navigator = Navigator.of(home.currentContext!);
        if (navigator.canPop()) {
          navigator.pop();
          await tester.pumpAndSettle();
        }
        await tester.pumpWidget(const SizedBox.shrink());
        player.currentSongNotifier.value = null;
        player.positionNotifier.value = oldPosition;
      }
    });
  });

  testWidgets('portrait aperture fits the cover and is exclusive to Fluid', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'player_screen_mode': 'immersive',
      'progress_bar_style': 'line',
      'album_animated_art': false,
      'immersive_background_style': 'fluid',
    });
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(1500, 3300);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final messenger = tester.binding.defaultBinaryMessenger;
    const channel = DiffuseWallpaperService.channel;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return call.method == 'start' ? true : null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await tester.runAsync(() async {
      final cover = await _writeContrastCover(databaseDirectory!);
      final player = PlayerService();
      player.currentSongNotifier.value = Song(
        id: 'portrait-aperture-track',
        title: 'Portrait Aperture',
        artist: 'Test artist',
        duration: const Duration(minutes: 3),
        fileType: 'FLAC',
        albumArt: cover,
      );
      try {
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              locale: kFallbackLocale,
              localizationsDelegates: kAppLocalizationsDelegates,
              home: FullPlayerScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final aperture = find.byType(PortraitApertureBackground);
        final artworkPanel = find.byKey(
          PortraitApertureBackground.artworkPanelKey,
        );
        final lowerPanel = find.byKey(PortraitApertureBackground.lowerPanelKey);
        final fluid = find.byType(DiffuseWallpaperBackground);
        expect(aperture, findsOneWidget);
        expect(artworkPanel, findsOneWidget);
        expect(lowerPanel, findsOneWidget);
        expect(fluid, findsOneWidget);
        expect(
          tester.getRect(artworkPanel),
          const Rect.fromLTWH(0, 0, 500, 638),
        );
        expect(
          tester.getRect(lowerPanel),
          const Rect.fromLTWH(0, 550, 500, 550),
        );

        final artwork = find.descendant(
          of: artworkPanel,
          matching: find.byType(Image),
        );
        expect(artwork, findsOneWidget);
        expect(tester.widget<Image>(artwork).fit, BoxFit.cover);
        expect(tester.getRect(artwork), tester.getRect(artworkPanel));

        final start = calls.single;
        final request = start.arguments['request'];
        expect(start.method, 'start');
        expect(start.arguments, {
          'request': request,
          'width': 382,
          'height': 420,
        });

        await tester.tapAt(const Offset(250, 200));
        await Future<void>.delayed(const Duration(milliseconds: 150));
        await tester.pump();
        expect(find.byType(PortraitArtworkFlight), findsOneWidget);
        await tester.pumpAndSettle();
        expect(find.byType(PortraitArtworkFlight), findsNothing);
        expect(find.byType(PlayerControls), findsNothing);
        expect(aperture, findsNothing);
        expect(fluid, findsNothing);
        expect(calls.last.method, 'stop');
        expect(calls.last.arguments, {'request': request});

        await tester.tapAt(const Offset(250, 200));
        await tester.pump();
        expect(find.byType(PortraitArtworkFlight), findsOneWidget);
        await tester.pumpAndSettle();
        expect(find.byType(PortraitArtworkFlight), findsNothing);
        expect(find.byType(PlayerControls), findsOneWidget);
        expect(aperture, findsOneWidget);
        expect(fluid, findsOneWidget);
        expect(calls.last.method, 'start');
        expect(calls.last.arguments['request'], isNot(request));

        // A tap on the Fluid field outside the curved artwork toggles the
        // full view immediately instead of flying the cover.
        await tester.tapAt(const Offset(20, 660));
        await tester.pump();
        expect(find.byType(PortraitArtworkFlight), findsNothing);
        expect(find.byType(PlayerControls), findsNothing);

        await tester.tapAt(const Offset(250, 200));
        await tester.pumpAndSettle();
        expect(find.byType(PlayerControls), findsOneWidget);

        final preferences = ProviderScope.containerOf(
          tester.element(find.byType(FullPlayerScreen)),
        ).read(appPreferencesProvider.notifier);
        for (final style in [
          ImmersiveBackgroundStyle.colorGradient,
          ImmersiveBackgroundStyle.blurGradient,
        ]) {
          await preferences.setImmersiveBackgroundStyle(style.storageValue);
          await tester.pumpAndSettle();

          expect(aperture, findsNothing);
          expect(fluid, findsNothing);
          final fullBleedCover = find.byWidgetPredicate(
            (widget) => widget is Image && widget.fit == BoxFit.cover,
          );
          expect(tester.getSize(fullBleedCover), const Size(500, 1100));
          final maskedBlur = find.ancestor(
            of: find.byType(AmbientBackground),
            matching: find.byType(ShaderMask),
          );
          expect(
            maskedBlur,
            style == ImmersiveBackgroundStyle.blurGradient
                ? findsOneWidget
                : findsNothing,
          );
        }
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        player.currentSongNotifier.value = null;
      }
    });
  });

  testWidgets(
    'portrait aperture keeps immersive metadata clear of the Bit-Perfect capsule',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'player_screen_mode': 'immersive',
        'progress_bar_style': 'line',
        'album_animated_art': false,
        'immersive_background_style': 'fluid',
        'replace_album_with_bit_perfect_capsule': true,
      });
      const insets = FakeViewPadding(left: 12, top: 24, right: 4, bottom: 20);
      const sizes = [
        Size(320, 568),
        Size(360, 640),
        Size(360, 720),
        Size(393, 873),
        Size(500, 1100),
      ];
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = sizes.first;
      tester.view.padding = insets;
      tester.view.viewPadding = insets;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      addTearDown(() => tester.platformDispatcher.textScaleFactorTestValue = 1);

      await tester.runAsync(() async {
        final cover = await _writeContrastCover(databaseDirectory!);
        final player = PlayerService();
        const song = Song(
          id: 'aperture-capsule-track',
          title: 'A very long portrait aperture track title that wraps',
          artist: 'An artist with a long collaborator credit',
          album: 'A long album name for the capsule',
          duration: Duration(minutes: 4),
          fileType: 'FLAC',
          sampleRate: 96000,
        );
        player.currentSongNotifier.value = Song(
          id: song.id,
          title: song.title,
          artist: song.artist,
          album: song.album,
          duration: song.duration,
          fileType: song.fileType,
          sampleRate: song.sampleRate,
          albumArt: cover,
        );
        try {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                uac2BitPerfectIndicatorProvider.overrideWithValue(false),
                audioOutputDiagnosticsProvider.overrideWithValue(
                  _verifiedUsbDiagnostics,
                ),
              ],
              child: const MaterialApp(
                locale: kFallbackLocale,
                localizationsDelegates: kAppLocalizationsDelegates,
                home: FullPlayerScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final screen = tester.element(find.byType(FullPlayerScreen));
          final preferences = ProviderScope.containerOf(
            screen,
          ).read(appPreferencesProvider.notifier);
          await preferences.loaded;

          final aperture = find.byType(PortraitApertureBackground);
          final artworkPanel = find.byKey(
            PortraitApertureBackground.artworkPanelKey,
          );
          final lowerPanel = find.byKey(
            PortraitApertureBackground.lowerPanelKey,
          );
          final title = find.text(song.title);
          final artist = find.text(song.artist);

          Future<void> expectApertureClear(String label) async {
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: label);
            expect(aperture, findsOneWidget, reason: label);
            final background = tester.widget<PortraitApertureBackground>(
              aperture,
            );
            final metadataTop = background.metadataTop;
            expect(metadataTop, isNotNull, reason: label);
            final windowSize = MediaQuery.sizeOf(screen);
            final geometry = PortraitApertureGeometry.resolve(
              windowSize,
              metadataTop: metadataTop,
            );
            final artworkRect = tester.getRect(artworkPanel);
            final lowerRect = tester.getRect(lowerPanel);
            expect(
              artworkRect.height,
              closeTo(geometry.artworkHeight, 0.01),
              reason: label,
            );
            expect(
              lowerRect.top,
              closeTo(geometry.lowerPanelTop, 0.01),
              reason: label,
            );
            expect(
              artworkRect.width,
              closeTo(windowSize.width, 0.01),
              reason: label,
            );
            final titleRect = tester.getRect(title.first);
            final artistRect = tester.getRect(artist.first);
            expect(
              metadataTop!,
              lessThanOrEqualTo(titleRect.top + 0.5),
              reason: label,
            );
            expect(
              titleRect.top,
              greaterThanOrEqualTo(artworkRect.bottom + 15.5),
              reason: label,
            );
            expect(
              artistRect.top,
              greaterThanOrEqualTo(titleRect.bottom - 0.5),
              reason: label,
            );
            final capsule = find.byType(BitPerfectCapsule);
            if (capsule.evaluate().isNotEmpty) {
              final capsuleRect = tester.getRect(capsule.first);
              expect(
                capsuleRect.top,
                greaterThanOrEqualTo(artistRect.bottom - 0.5),
                reason: label,
              );
            }
            expect(find.byType(PlayerControls), findsOneWidget, reason: label);
          }

          for (final scale in [1.0, 1.5]) {
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            for (final size in sizes) {
              tester.view.physicalSize = size;
              await expectApertureClear('capsule @ $size scale $scale');
            }
          }

          tester.view.physicalSize = const Size(360, 720);
          tester.platformDispatcher.textScaleFactorTestValue = 1.5;
          await tester.pumpAndSettle();
          expect(find.byType(BitPerfectCapsule), findsOneWidget);

          final adjustedProfile =
              PlayerLayoutProfile.defaultsFor(
                PlayerScreenMode.immersive,
              ).copyWith(
                textVerticalOffset: -24,
                actionsTopSpacing: 8,
                bottomSpacing: 16,
              );
          await preferences.setPlayerLayoutProfile(
            PlayerScreenMode.immersive,
            PlayerLayoutOrientation.portrait,
            adjustedProfile,
          );
          await expectApertureClear('custom spacing with capsule');

          await preferences.setReplaceAlbumWithBitPerfectCapsule(false);
          await expectApertureClear('capsule hidden');
          expect(find.byType(BitPerfectCapsule), findsNothing);

          await preferences.setReplaceAlbumWithBitPerfectCapsule(true);
          await expectApertureClear('capsule restored');

          final windowSize = MediaQuery.sizeOf(screen);
          final background = tester.widget<PortraitApertureBackground>(
            aperture,
          );
          final expectedGeometry = PortraitApertureGeometry.resolve(
            windowSize,
            metadataTop: background.metadataTop,
          );
          expect(
            expectedGeometry.curveDepth,
            lessThan(windowSize.height * 0.08),
          );

          final artworkTap = Offset(windowSize.width / 2, 120);
          await tester.tapAt(artworkTap);
          await Future<void>.delayed(const Duration(milliseconds: 150));
          await tester.pump();
          expect(find.byType(PortraitArtworkFlight), findsOneWidget);
          final expandFlight = tester.widget<PortraitArtworkFlight>(
            find.byType(PortraitArtworkFlight),
          );
          expect(expandFlight.from, expectedGeometry.artworkRect);
          expect(expandFlight.curveDepth, expectedGeometry.curveDepth);
          await tester.pumpAndSettle();
          expect(find.byType(PortraitArtworkFlight), findsNothing);
          expect(find.byType(PlayerControls), findsNothing);
          expect(aperture, findsNothing);

          await tester.tapAt(artworkTap);
          await tester.pump();
          expect(find.byType(PortraitArtworkFlight), findsOneWidget);
          final collapseFlight = tester.widget<PortraitArtworkFlight>(
            find.byType(PortraitArtworkFlight),
          );
          expect(collapseFlight.to, expectedGeometry.artworkRect);
          expect(collapseFlight.curveDepth, expectedGeometry.curveDepth);
          await tester.pumpAndSettle();
          expect(find.byType(PortraitArtworkFlight), findsNothing);
          await expectApertureClear('after collapse');
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          player.currentSongNotifier.value = null;
        }
      });
    },
  );

  testWidgets(
    'landscape immersive artwork expands while fluid background taps do not',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'player_screen_mode': 'immersive',
        'progress_bar_style': 'line',
        'album_animated_art': false,
      });
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(800, 450);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      await tester.runAsync(() async {
        final cover = await _writeContrastCover(databaseDirectory!);
        final song = Song(
          id: 'immersive-artwork-flight-track',
          title: 'Giorgio By Moroder',
          artist: 'Daft Punk',
          duration: const Duration(minutes: 9, seconds: 4),
          fileType: 'DSF',
          sampleRate: 5644800,
          albumArt: cover,
        );
        final player = PlayerService();
        final oldPosition = player.positionNotifier.value;
        player.currentSongNotifier.value = song;
        player.positionNotifier.value = Duration.zero;
        final home = GlobalKey();
        try {
          await tester.pumpWidget(
            ProviderScope(
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                locale: kFallbackLocale,
                localizationsDelegates: kAppLocalizationsDelegates,
                home: SizedBox.shrink(key: home),
              ),
            ),
          );
          unawaited(
            NavigationHelper.navigateToFullPlayer(
              home.currentContext!,
              heroTag: 'widget_now_playing_flight_test',
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final providers = ProviderScope.containerOf(home.currentContext!);
          await providers
              .read(appPreferencesProvider.notifier)
              .setImmersiveBackgroundStyle(
                ImmersiveBackgroundStyle.fluid.storageValue,
              );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));

          final controls = find.byType(PlayerControls);
          final sideBackground = find.byType(LandscapeImmersiveBackground);
          final artworkTap = find.byKey(
            LandscapeImmersiveBackground.artworkTapKey,
          );
          expect(controls, findsOneWidget);
          expect(sideBackground, findsOneWidget);
          expect(artworkTap, findsOneWidget);

          // The fluid field between the curved cover and the controls is not
          // an expansion target.
          final cover = find
              .descendant(of: sideBackground, matching: find.byType(Image))
              .first;
          final coverRect = tester.getRect(cover);
          await tester.tapAt(
            Offset(
              coverRect.right +
                  LandscapeImmersiveBackground.artworkToControlsGap / 2,
              coverRect.center.dy,
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          expect(controls, findsOneWidget);
          expect(sideBackground, findsOneWidget);

          await tester.tap(artworkTap);
          // Let the window-sized artwork decode complete before the overlay is
          // inserted (or hit the 120ms preload cap).
          await Future<void>.delayed(const Duration(milliseconds: 250));
          await tester.pump();
          expect(find.byType(LandscapeArtworkFlight), findsOneWidget);
          await tester.pump(const Duration(milliseconds: 400));
          // Commit the full view, then let the flight leave the tree.
          await tester.pump();
          await tester.pump();
          expect(controls, findsNothing);
          expect(sideBackground, findsNothing);
          expect(find.byType(LandscapeArtworkFlight), findsNothing);
          // Landscape full view keeps the sharp cover instead of replacing it
          // with the fluid rendering.
          expect(find.byType(DiffuseWallpaperBackground), findsNothing);

          await tester.tapAt(const Offset(400, 225));
          await tester.pump();
          expect(find.byType(LandscapeArtworkFlight), findsOneWidget);
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pump();
          await tester.pump();
          expect(controls, findsOneWidget);
          expect(sideBackground, findsOneWidget);
          expect(find.byType(LandscapeArtworkFlight), findsNothing);
          expect(tester.takeException(), isNull);
        } finally {
          final navigator = Navigator.of(home.currentContext!);
          if (navigator.canPop()) {
            navigator.pop();
            await tester.pump();
          }
          await tester.pumpWidget(const SizedBox.shrink());
          player.currentSongNotifier.value = null;
          player.positionNotifier.value = oldPosition;
        }
      });
    },
  );
}

Future<String> _writeContrastCover(Directory directory) async {
  final recorder = ui.PictureRecorder();
  // Two asymmetric details mark the source center and expose a flipped crop.
  Canvas(recorder)
    ..drawColor(Colors.white, BlendMode.src)
    ..drawRect(
      const Rect.fromLTWH(64, 69, 16, 22),
      Paint()..color = const Color(0xFFE53423),
    )
    ..drawRect(
      const Rect.fromLTWH(80, 69, 16, 22),
      Paint()..color = const Color(0xFF158FE6),
    );
  final picture = recorder.endRecording();
  final image = await picture.toImage(160, 160);
  picture.dispose();
  try {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('${directory.path}/immersive-cover.png');
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    return file.path;
  } finally {
    image.dispose();
  }
}

Future<void> _expectImmersiveArtwork(
  RenderRepaintBoundary boundary,
  Rect artwork, {
  required bool fromLeft,
}) async {
  final image = await boundary.toImage();
  try {
    final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    (int, int, int) rgbAt(double x, double y) {
      final offset = 4 * (y.round() * image.width + x.round());
      return (
        data.getUint8(offset),
        data.getUint8(offset + 1),
        data.getUint8(offset + 2),
      );
    }

    final center = artwork.center;
    final (red, _, lowBlue) = rgbAt(center.dx - 16, center.dy);
    final (lowRed, _, blue) = rgbAt(center.dx + 16, center.dy);
    expect(red - lowBlue, greaterThan(125));
    expect(blue - lowRed, greaterThan(125));

    // At the same horizontal point the cover reaches into the middle but
    // sweeps away below, leaving the controls on a dark background.
    final nearRim = artwork.left + artwork.width * (fromLeft ? 0.85 : 0.15);
    expect(rgbAt(nearRim, center.dy).$1, greaterThan(230));
    expect(rgbAt(nearRim, artwork.height * 0.84).$1, lessThan(120));
    expect(rgbAt(fromLeft ? image.width - 8 : 8, center.dy).$1, lessThan(100));
  } finally {
    image.dispose();
  }
}

String _isarCorePath() {
  final override = Platform.environment['ISAR_CORE_LIB'];
  if (override != null) return override;

  final library = switch (Abi.current()) {
    Abi.linuxX64 => 'linux/libisar.so',
    Abi.macosX64 || Abi.macosArm64 => 'macos/libisar.dylib',
    Abi.windowsX64 => 'windows/libisar.dll',
    _ => throw UnsupportedError('Set ISAR_CORE_LIB for ${Abi.current()}'),
  };
  final config = File('.dart_tool/package_config.json').absolute;
  final packages = jsonDecode(config.readAsStringSync())['packages'] as List;
  final isarPackage = packages.firstWhere(
    (package) => package['name'] == 'isar_community_flutter_libs',
  );
  final packageRoot = Directory.fromUri(
    config.uri.resolve(isarPackage['rootUri'] as String),
  );
  return packageRoot.uri.resolve(library).toFilePath();
}
