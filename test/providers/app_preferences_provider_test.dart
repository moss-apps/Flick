import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flick/core/utils/album_grid_layout.dart';
import 'package:flick/models/player_action_button.dart';
import 'package:flick/models/player_layout_profile.dart';
import 'package:flick/models/player_screen_mode.dart';
import 'package:flick/providers/app_preferences_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'Reset replaces legacy and saved profiles with the factory defaults',
    () async {
      SharedPreferences.setMockInitialValues({
        'artwork_card_text_scale': 1.2,
        'artwork_card_fluid_enabled': true,
        'immersive_background_style': 'blur_gradient',
        'left_action_button': 'queue',
      });
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(appPreferencesProvider.notifier);
      await notifier.loaded;
      final initial = container.read(appPreferencesProvider);
      const artwork = PlayerScreenMode.artworkCard;
      const immersive = PlayerScreenMode.immersive;
      const portrait = PlayerLayoutOrientation.portrait;
      const landscape = PlayerLayoutOrientation.landscape;
      final artworkPortrait = initial.playerLayoutProfileFor(artwork, portrait);
      final artworkLandscape = initial.playerLayoutProfileFor(
        artwork,
        landscape,
      );
      final immersivePortrait = initial.playerLayoutProfileFor(
        immersive,
        portrait,
      );
      final immersiveLandscape = initial.playerLayoutProfileFor(
        immersive,
        landscape,
      );
      expect(artworkPortrait.titleScale, 1.2);
      expect(artworkLandscape.artistScale, 1.2);
      expect(artworkPortrait.titleAlignment, PlayerTextAlignment.left);
      expect(artworkLandscape.titleAlignment, PlayerTextAlignment.left);
      expect(immersiveLandscape.leftAction, PlayerActionButton.queue);
      expect(artworkPortrait.usesAdaptiveSizing, isFalse);
      expect(immersiveLandscape.usesAdaptiveSizing, isFalse);
      expect(artworkLandscape.artworkSide, PlayerPaneSide.left);
      expect(artworkLandscape.lyricsPlacement, PlayerLyricsPlacement.albumArt);
      final olderProfile = PlayerLayoutProfile.fromJson(
        artworkLandscape.toJson()
          ..remove('sizingVersion')
          ..remove('artworkSide')
          ..remove('lyricsPlacement'),
      );
      expect(olderProfile, artworkLandscape);

      final customLandscape = artworkLandscape.copyWith(
        titleScale: 0.5,
        artistAlignment: PlayerTextAlignment.right,
        progressWidthScale: 0.45,
        artworkSide: PlayerPaneSide.right,
      );
      final customArtworkPortrait = artworkPortrait.copyWith(showAlbum: true);
      final customImmersive = immersivePortrait.copyWith(
        showAlbum: true,
        timeMode: PlayerTimeMode.elapsedRemaining,
      );
      final customImmersiveLandscape = immersiveLandscape.copyWith(
        lyricsPlacement: PlayerLyricsPlacement.songInfo,
      );
      await notifier.setPlayerLayoutProfile(
        artwork,
        portrait,
        customArtworkPortrait,
      );
      await notifier.setPlayerLayoutProfile(
        artwork,
        landscape,
        customLandscape,
      );
      await notifier.setPlayerLayoutProfile(
        immersive,
        portrait,
        customImmersive,
      );
      await notifier.setPlayerLayoutProfile(
        immersive,
        landscape,
        customImmersiveLandscape,
      );

      final restored = ProviderContainer();
      addTearDown(restored.dispose);
      final restoredNotifier = restored.read(appPreferencesProvider.notifier);
      await restoredNotifier.loaded;
      final preferences = restored.read(appPreferencesProvider);
      expect(
        preferences.playerLayoutProfileFor(artwork, portrait),
        customArtworkPortrait,
      );
      expect(
        preferences.playerLayoutProfileFor(artwork, landscape),
        customLandscape,
      );
      expect(
        preferences.playerLayoutProfileFor(immersive, portrait),
        customImmersive,
      );
      expect(
        preferences.playerLayoutProfileFor(immersive, landscape),
        customImmersiveLandscape,
      );

      // The last slider edit may still be writing when Reset is confirmed.
      final edit = restoredNotifier.setPlayerLayoutProfile(
        artwork,
        portrait,
        customArtworkPortrait.copyWith(playButtonScale: 1.3),
      );
      final resetting = restoredNotifier.resetAllPlayerLayoutProfiles();
      final afterResetInMemory = restored.read(appPreferencesProvider);
      await Future.wait([edit, resetting]);
      await (await SharedPreferences.getInstance()).reload();
      final afterReset = await restored
          .read(appPreferencesServiceProvider)
          .getPreferences();
      for (final reset in [afterResetInMemory, afterReset]) {
        for (final mode in PlayerScreenMode.values) {
          for (final orientation in PlayerLayoutOrientation.values) {
            expect(
              reset.playerLayoutProfileFor(mode, orientation),
              PlayerLayoutProfile.defaultsFor(mode),
            );
          }
        }
        expect(reset.artworkCardFluidEnabled, isTrue);
        expect(reset.immersiveBackgroundStyle, 'blur_gradient');
      }
    },
  );

  test(
    'Old saved defaults adapt, while saved overrides retain legacy sizing',
    () async {
      const mode = PlayerScreenMode.artworkCard;
      const portrait = PlayerLayoutOrientation.portrait;
      const landscape = PlayerLayoutOrientation.landscape;
      const defaults = PlayerLayoutProfile(showAlbum: true);
      final custom = defaults.copyWith(titleScale: 1.2, actionSpacing: 14);
      String oldJson(PlayerLayoutProfile profile) =>
          jsonEncode(profile.toJson()..remove('sizingVersion'));
      SharedPreferences.setMockInitialValues({
        'player_layout_profile_${PlayerLayoutProfile.keyFor(mode, portrait)}':
            oldJson(defaults),
        'player_layout_profile_${PlayerLayoutProfile.keyFor(mode, landscape)}':
            oldJson(custom),
      });
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(appPreferencesProvider.notifier);
      await notifier.loaded;
      final prefs = container.read(appPreferencesProvider);
      final adaptive = PlayerLayoutProfile.defaultsFor(mode);
      expect(prefs.playerLayoutProfileFor(mode, portrait), adaptive);
      expect(
        prefs.playerLayoutProfileFor(mode, portrait).titleAlignment,
        PlayerTextAlignment.center,
      );
      expect(
        prefs.playerLayoutProfileFor(mode, portrait).artistAlignment,
        PlayerTextAlignment.center,
      );
      expect(
        prefs.playerLayoutProfileFor(mode, portrait).albumAlignment,
        PlayerTextAlignment.center,
      );
      expect(prefs.playerLayoutProfileFor(mode, landscape), custom);
      expect(
        prefs.playerLayoutProfileFor(mode, landscape).titleAlignment,
        PlayerTextAlignment.left,
      );
      expect(
        prefs.playerLayoutProfileFor(PlayerScreenMode.immersive, portrait),
        PlayerLayoutProfile.defaultsFor(PlayerScreenMode.immersive),
      );

      final adjusted = adaptive.copyWith(
        playButtonScale: 1.2,
        controlsSpacing: 20,
      );
      await notifier.setPlayerLayoutProfile(mode, portrait, adjusted);
      await (await SharedPreferences.getInstance()).reload();
      final restored = await container
          .read(appPreferencesServiceProvider)
          .getPreferences();
      expect(restored.playerLayoutProfileFor(mode, portrait), adjusted);
      expect(restored.playerLayoutProfileFor(mode, landscape), custom);
    },
  );

  test('Adaptive defaults use full-width progress and 85 percent sizing', () {
    for (final mode in PlayerScreenMode.values) {
      final profile = PlayerLayoutProfile.defaultsFor(mode);
      expect(profile.sizingVersion, 4);
      expect(profile.usesAdaptiveSizing, isTrue);
      expect(profile.showAlbum, mode == PlayerScreenMode.artworkCard);
      final expectedAlignment = mode == PlayerScreenMode.artworkCard
          ? PlayerTextAlignment.center
          : PlayerTextAlignment.left;
      expect(profile.titleAlignment, expectedAlignment);
      expect(profile.artistAlignment, expectedAlignment);
      expect(profile.albumAlignment, expectedAlignment);
      for (final scale in [
        profile.titleScale,
        profile.artistScale,
        profile.albumScale,
        profile.artworkScale,
        profile.actionIconScale,
        profile.fileBadgeScale,
        profile.timeTextScale,
        profile.sideButtonScale,
        profile.playButtonScale,
      ]) {
        expect(scale, closeTo(0.85, 1e-9));
      }
      expect(profile.progressWidthScale, 1.0);
      expect(profile.bottomSpacing, 10.0);
      expect(profile.immersiveFullViewScale, 1.0);
      expect(PlayerLayoutProfile.fromJson(profile.toJson()), profile);
    }
  });

  test('Previous adaptive defaults migrate while customized profiles stay', () async {
    const artwork = PlayerScreenMode.artworkCard;
    const immersive = PlayerScreenMode.immersive;
    const portrait = PlayerLayoutOrientation.portrait;
    const landscape = PlayerLayoutOrientation.landscape;
    PlayerLayoutProfile previousDefaults(PlayerScreenMode mode) =>
        PlayerLayoutProfile(
          sizingVersion: 2,
          showAlbum: mode == PlayerScreenMode.artworkCard,
          titleAlignment: PlayerTextAlignment.center,
          artistAlignment: PlayerTextAlignment.center,
          albumAlignment: PlayerTextAlignment.center,
        );
    final customArtwork = previousDefaults(
      artwork,
    ).copyWith(titleScale: 1.1, artworkScale: 0.9);
    final customImmersive = previousDefaults(
      immersive,
    ).copyWith(sideButtonScale: 0.9, controlsSpacing: 20);
    SharedPreferences.setMockInitialValues({
      'player_layout_profile_${PlayerLayoutProfile.keyFor(artwork, portrait)}':
          jsonEncode(previousDefaults(artwork).toJson()),
      'player_layout_profile_${PlayerLayoutProfile.keyFor(artwork, landscape)}':
          jsonEncode(customArtwork.toJson()),
      'player_layout_profile_${PlayerLayoutProfile.keyFor(immersive, portrait)}':
          jsonEncode(previousDefaults(immersive).toJson()),
      'player_layout_profile_${PlayerLayoutProfile.keyFor(immersive, landscape)}':
          jsonEncode(customImmersive.toJson()),
    });
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(appPreferencesProvider.notifier);
    await notifier.loaded;
    final prefs = container.read(appPreferencesProvider);
    expect(
      prefs.playerLayoutProfileFor(artwork, portrait),
      PlayerLayoutProfile.defaultsFor(artwork),
    );
    expect(prefs.playerLayoutProfileFor(artwork, landscape), customArtwork);
    expect(
      prefs.playerLayoutProfileFor(immersive, portrait),
      PlayerLayoutProfile.defaultsFor(immersive),
    );
    expect(prefs.playerLayoutProfileFor(immersive, landscape), customImmersive);
  });

  test(
    'Previous 85 percent defaults migrate while customized profiles stay',
    () async {
      const artwork = PlayerScreenMode.artworkCard;
      const immersive = PlayerScreenMode.immersive;
      const portrait = PlayerLayoutOrientation.portrait;
      const landscape = PlayerLayoutOrientation.landscape;
      PlayerLayoutProfile previousDefaults(PlayerScreenMode mode) =>
          PlayerLayoutProfile(
            sizingVersion: 3,
            showAlbum: mode == PlayerScreenMode.artworkCard,
            titleScale: 0.85,
            artistScale: 0.85,
            albumScale: 0.85,
            titleAlignment: PlayerTextAlignment.center,
            artistAlignment: PlayerTextAlignment.center,
            albumAlignment: PlayerTextAlignment.center,
            artworkScale: 0.85,
            actionIconScale: 0.85,
            fileBadgeScale: 0.85,
            progressWidthScale: 0.85,
            timeTextScale: 0.85,
            sideButtonScale: 0.85,
            playButtonScale: 0.85,
          );
      final customArtwork = previousDefaults(
        artwork,
      ).copyWith(bottomSpacing: 4);
      final customImmersive = previousDefaults(
        immersive,
      ).copyWith(progressWidthScale: 0.8);
      SharedPreferences.setMockInitialValues({
        'player_layout_profile_${PlayerLayoutProfile.keyFor(artwork, portrait)}':
            jsonEncode(previousDefaults(artwork).toJson()),
        'player_layout_profile_${PlayerLayoutProfile.keyFor(artwork, landscape)}':
            jsonEncode(customArtwork.toJson()),
        'player_layout_profile_${PlayerLayoutProfile.keyFor(immersive, portrait)}':
            jsonEncode(previousDefaults(immersive).toJson()),
        'player_layout_profile_${PlayerLayoutProfile.keyFor(immersive, landscape)}':
            jsonEncode(customImmersive.toJson()),
      });
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(appPreferencesProvider.notifier);
      await notifier.loaded;
      final prefs = container.read(appPreferencesProvider);
      expect(
        prefs.playerLayoutProfileFor(artwork, portrait),
        PlayerLayoutProfile.defaultsFor(artwork),
      );
      expect(prefs.playerLayoutProfileFor(artwork, landscape), customArtwork);
      expect(
        prefs.playerLayoutProfileFor(immersive, portrait),
        PlayerLayoutProfile.defaultsFor(immersive),
      );
      expect(
        prefs.playerLayoutProfileFor(immersive, landscape),
        customImmersive,
      );
    },
  );

  test(
    'File info arrangement defaults to stacked and persists per profile',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(appPreferencesProvider.notifier);
      await notifier.loaded;
      const mode = PlayerScreenMode.immersive;
      const portrait = PlayerLayoutOrientation.portrait;
      const landscape = PlayerLayoutOrientation.landscape;

      final defaults = container
          .read(appPreferencesProvider)
          .playerLayoutProfileFor(mode, portrait);
      expect(defaults.fileInfoArrangement, PlayerFileInfoArrangement.stacked);
      expect(
        PlayerLayoutProfile.fromJson(
          defaults.toJson()..remove('fileInfoArrangement'),
        ).fileInfoArrangement,
        PlayerFileInfoArrangement.stacked,
      );

      await notifier.setPlayerLayoutProfile(
        mode,
        landscape,
        defaults.copyWith(
          fileInfoArrangement: PlayerFileInfoArrangement.stackedFlipped,
        ),
      );
      await notifier.setPlayerLayoutProfile(
        mode,
        portrait,
        defaults.copyWith(
          fileInfoArrangement: PlayerFileInfoArrangement.inline,
        ),
      );
      final restored = ProviderContainer();
      addTearDown(restored.dispose);
      await restored.read(appPreferencesProvider.notifier).loaded;
      final prefs = restored.read(appPreferencesProvider);
      expect(
        prefs.playerLayoutProfileFor(mode, portrait).fileInfoArrangement,
        PlayerFileInfoArrangement.inline,
      );
      expect(
        prefs.playerLayoutProfileFor(mode, landscape).fileInfoArrangement,
        PlayerFileInfoArrangement.stackedFlipped,
      );
    },
  );

  test(
    'CD toggle keeps the legacy storage key and persists track navigation',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(appPreferencesProvider.notifier);
      await notifier.loaded;
      expect(
        container.read(appPreferencesProvider).artworkDoubleTapMode,
        'toggle_vinyl',
      );

      await notifier.setArtworkDoubleTapMode('navigate_tracks');
      expect(
        container.read(appPreferencesProvider).artworkDoubleTapMode,
        'navigate_tracks',
      );

      final restored = ProviderContainer();
      addTearDown(restored.dispose);
      await restored.read(appPreferencesProvider.notifier).loaded;
      expect(
        restored.read(appPreferencesProvider).artworkDoubleTapMode,
        'navigate_tracks',
      );

      await notifier.setArtworkDoubleTapMode('seek_5_seconds');
      expect(
        container.read(appPreferencesProvider).artworkDoubleTapMode,
        'seek_5_seconds',
      );

      final seekRestored = ProviderContainer();
      addTearDown(seekRestored.dispose);
      await seekRestored.read(appPreferencesProvider.notifier).loaded;
      expect(
        seekRestored.read(appPreferencesProvider).artworkDoubleTapMode,
        'seek_5_seconds',
      );

      await notifier.setArtworkDoubleTapMode('seek_10_seconds');
      expect(
        container.read(appPreferencesProvider).artworkDoubleTapMode,
        'seek_10_seconds',
      );
      final seek10Restored = ProviderContainer();
      addTearDown(seek10Restored.dispose);
      await seek10Restored.read(appPreferencesProvider.notifier).loaded;
      expect(
        seek10Restored.read(appPreferencesProvider).artworkDoubleTapMode,
        'seek_10_seconds',
      );
    },
  );

  test('Replay widgets default to Acid when no look was chosen', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(appPreferencesProvider).widgetReplayLook, 'acid');
    await pumpEventQueue();
    expect(container.read(appPreferencesProvider).widgetReplayLook, 'acid');
    expect(
      await container.read(appPreferencesServiceProvider).getWidgetReplayLook(),
      'acid',
    );
  });

  for (final look in ['night', 'signal', 'artwork', 'acid']) {
    test('Replay widgets preserve a saved $look selection', () async {
      SharedPreferences.setMockInitialValues({'widget_replay_look': look});
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(appPreferencesProvider);
      await pumpEventQueue();
      expect(container.read(appPreferencesProvider).widgetReplayLook, look);
    });
  }

  test('Replay Acid selection persists after changing from Night', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(appPreferencesProvider);
    await pumpEventQueue();
    final notifier = container.read(appPreferencesProvider.notifier);
    await notifier.setWidgetReplayLook('night');
    await notifier.setWidgetReplayLook('acid');
    final restored = ProviderContainer();
    addTearDown(restored.dispose);
    restored.read(appPreferencesProvider);
    await pumpEventQueue();
    expect(restored.read(appPreferencesProvider).widgetReplayLook, 'acid');
  });

  test('Now Playing options persist independently', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(appPreferencesProvider);
    await pumpEventQueue();
    final notifier = container.read(appPreferencesProvider.notifier);

    await notifier.setWidgetNowPlayingShowAlbumArt(false);
    await notifier.setWidgetNowPlayingShowArtist(false);
    await notifier.setWidgetNowPlayingTextScale(1.4);

    final restored = ProviderContainer();
    addTearDown(restored.dispose);
    restored.read(appPreferencesProvider);
    await pumpEventQueue();
    final prefs = restored.read(appPreferencesProvider);
    expect(prefs.widgetNowPlayingShowAlbumArt, isFalse);
    expect(prefs.widgetNowPlayingShowArtist, isFalse);
    expect(prefs.widgetNowPlayingTextScale, 1.4);
    expect(prefs.widgetCompactShowAlbumArt, isTrue);
    expect(prefs.widgetCompactTextScale, 1.0);
  });

  test(
    'visualizer colors default to album art on existing installations',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(
        container.read(appPreferencesProvider).visualizerColorMode,
        'album_art',
      );
      await pumpEventQueue();
      expect(
        container.read(appPreferencesProvider).visualizerColorMode,
        'album_art',
      );
    },
  );

  test(
    'visualizer colors persist independently of shape and movement',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(appPreferencesProvider);
      await pumpEventQueue();
      final notifier = container.read(appPreferencesProvider.notifier);
      await notifier.setVisualizerAnimationStyle('blocks');
      await notifier.setVisualizerFrequencyMode('bass');
      await notifier.setVisualizerMovementMode('smooth');

      for (final mode in ['rainbow', 'monochrome', 'album_art']) {
        await notifier.setVisualizerColorMode(mode);
        final restored = ProviderContainer();
        restored.read(appPreferencesProvider);
        await pumpEventQueue();
        final preferences = restored.read(appPreferencesProvider);
        expect(preferences.visualizerColorMode, mode);
        expect(preferences.visualizerAnimationStyle, 'blocks');
        expect(preferences.visualizerFrequencyMode, 'bass');
        expect(preferences.visualizerMovementMode, 'smooth');
        restored.dispose();
      }
    },
  );

  test(
    'outline borders default to hidden for existing installations',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(
        container.read(appPreferencesProvider).showOutlineBorders,
        isFalse,
      );
      await pumpEventQueue();
      expect(
        container.read(appPreferencesProvider).showOutlineBorders,
        isFalse,
      );
      expect(
        await container
            .read(appPreferencesServiceProvider)
            .getShowOutlineBorders(),
        isFalse,
      );
    },
  );

  test('outline border preference persists across containers', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(appPreferencesProvider);
    await pumpEventQueue();
    await container
        .read(appPreferencesProvider.notifier)
        .setShowOutlineBorders(true);

    final restored = ProviderContainer();
    addTearDown(restored.dispose);
    restored.read(appPreferencesProvider);
    await pumpEventQueue();
    expect(restored.read(appPreferencesProvider).showOutlineBorders, isTrue);
  });

  test(
    'connection notices default to enabled for existing installations',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(
        container.read(appPreferencesProvider).connectionNoticesEnabled,
        isTrue,
      );
      await pumpEventQueue();
      expect(
        container.read(appPreferencesProvider).connectionNoticesEnabled,
        isTrue,
      );
    },
  );

  test(
    'connection notice preference survives a new provider container',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(appPreferencesProvider);
      await pumpEventQueue();
      await container
          .read(appPreferencesProvider.notifier)
          .setConnectionNoticesEnabled(false);
      expect(
        container.read(appPreferencesProvider).connectionNoticesEnabled,
        isFalse,
      );

      final restored = ProviderContainer();
      addTearDown(restored.dispose);
      restored.read(appPreferencesProvider);
      await pumpEventQueue();
      expect(
        restored.read(appPreferencesProvider).connectionNoticesEnabled,
        isFalse,
      );
      await restored
          .read(appPreferencesProvider.notifier)
          .setConnectionNoticesEnabled(true);
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getBool('app_connection_notices_enabled'), isTrue);
    },
  );

  test('refresh rate defaults to adaptive on new installations', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(appPreferencesProvider);
    await pumpEventQueue();
    expect(container.read(appPreferencesProvider).refreshRateMode, 'adaptive');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_refresh_rate_mode'), 'adaptive');
  });

  test(
    'refresh rate keeps the previous default on existing installations',
    () async {
      SharedPreferences.setMockInitialValues({'onboarding_completed': true});
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(appPreferencesProvider);
      await pumpEventQueue();
      expect(container.read(appPreferencesProvider).refreshRateMode, 'high');
    },
  );

  test(
    'refresh rate keeps an explicitly chosen mode on existing installations',
    () async {
      SharedPreferences.setMockInitialValues({
        'onboarding_completed': true,
        'app_refresh_rate_mode': 'standard',
      });
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(appPreferencesProvider);
      await pumpEventQueue();
      expect(
        container.read(appPreferencesProvider).refreshRateMode,
        'standard',
      );
    },
  );

  for (final mode in ['high', 'standard', 'adaptive']) {
    test('refresh rate $mode survives reopening the preferences', () async {
      SharedPreferences.setMockInitialValues({
        'onboarding_completed': true,
        'app_refresh_rate_mode': 'standard',
        'app_haptics_enabled': false,
      });
      final container = ProviderContainer();
      container.read(appPreferencesProvider);
      // This setter must wait for the saved values, rather than comparing
      // against or overwriting the temporary startup defaults.
      await container
          .read(appPreferencesProvider.notifier)
          .setRefreshRateMode(mode);
      container.dispose();

      final restored = ProviderContainer();
      addTearDown(restored.dispose);
      await restored.read(appPreferencesProvider.notifier).loaded;
      expect(restored.read(appPreferencesProvider).refreshRateMode, mode);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('app_refresh_rate_mode'), mode);
      expect(prefs.getBool('app_haptics_enabled'), isFalse);
      expect(prefs.getBool('onboarding_completed'), isTrue);
    });
  }

  test('immersive background defaults to the color gradient', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(appPreferencesProvider);
    await pumpEventQueue();
    expect(
      container.read(appPreferencesProvider).immersiveBackgroundStyle,
      'color_gradient',
    );
  });

  test('immersive blur gradient survives reopening the preferences', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(appPreferencesProvider);
    await pumpEventQueue();
    await container
        .read(appPreferencesProvider.notifier)
        .setImmersiveBackgroundStyle('blur_gradient');
    expect(
      container.read(appPreferencesProvider).immersiveBackgroundStyle,
      'blur_gradient',
    );

    final restored = ProviderContainer();
    addTearDown(restored.dispose);
    restored.read(appPreferencesProvider);
    await pumpEventQueue();
    expect(
      restored.read(appPreferencesProvider).immersiveBackgroundStyle,
      'blur_gradient',
    );

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('immersive_background_style'), 'blur_gradient');
  });

  test('artwork card fluid background defaults to off', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(appPreferencesProvider);
    await pumpEventQueue();
    expect(
      container.read(appPreferencesProvider).artworkCardFluidEnabled,
      isFalse,
    );
  });

  test(
    'artwork card fluid background survives reopening the preferences',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(appPreferencesProvider);
      await pumpEventQueue();
      await container
          .read(appPreferencesProvider.notifier)
          .setArtworkCardFluidEnabled(true);
      expect(
        container.read(appPreferencesProvider).artworkCardFluidEnabled,
        isTrue,
      );

      final restored = ProviderContainer();
      addTearDown(restored.dispose);
      restored.read(appPreferencesProvider);
      await pumpEventQueue();
      expect(
        restored.read(appPreferencesProvider).artworkCardFluidEnabled,
        isTrue,
      );

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('artwork_card_fluid_enabled'), isTrue);
    },
  );

  test('album completeness badge defaults to visible', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(
      container.read(appPreferencesProvider).albumCompletenessBadgeEnabled,
      isTrue,
    );
    await pumpEventQueue();
    expect(
      container.read(appPreferencesProvider).albumCompletenessBadgeEnabled,
      isTrue,
    );
  });

  test(
    'album completeness badge preference survives reopening the preferences',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(appPreferencesProvider);
      await pumpEventQueue();
      await container
          .read(appPreferencesProvider.notifier)
          .setAlbumCompletenessBadgeEnabled(false);
      expect(
        container.read(appPreferencesProvider).albumCompletenessBadgeEnabled,
        isFalse,
      );

      final restored = ProviderContainer();
      addTearDown(restored.dispose);
      restored.read(appPreferencesProvider);
      await pumpEventQueue();
      expect(
        restored.read(appPreferencesProvider).albumCompletenessBadgeEnabled,
        isFalse,
      );

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('album_completeness_badge_enabled'), isFalse);
    },
  );

  test('album grid columns default to automatic and persist', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(
      container.read(appPreferencesProvider).albumGridColumns,
      AlbumGridLayout.automaticColumns,
    );
    await pumpEventQueue();
    expect(
      container.read(appPreferencesProvider).albumGridColumns,
      AlbumGridLayout.automaticColumns,
    );

    await container
        .read(appPreferencesProvider.notifier)
        .setAlbumGridColumns(3);
    expect(container.read(appPreferencesProvider).albumGridColumns, 3);

    final restored = ProviderContainer();
    addTearDown(restored.dispose);
    restored.read(appPreferencesProvider);
    await pumpEventQueue();
    expect(restored.read(appPreferencesProvider).albumGridColumns, 3);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('album_grid_columns'), 3);
  });

  test('album grid columns sanitize invalid values', () async {
    SharedPreferences.setMockInitialValues({'album_grid_columns': 99});
    final restored = ProviderContainer();
    addTearDown(restored.dispose);
    restored.read(appPreferencesProvider);
    await pumpEventQueue();
    expect(restored.read(appPreferencesProvider).albumGridColumns, 4);

    await restored
        .read(appPreferencesProvider.notifier)
        .setAlbumGridColumns(-3);
    expect(restored.read(appPreferencesProvider).albumGridColumns, 0);

    await restored.read(appPreferencesProvider.notifier).setAlbumGridColumns(7);
    expect(restored.read(appPreferencesProvider).albumGridColumns, 4);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('album_grid_columns'), 4);
  });

  test('song grid columns default to three and persist', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(appPreferencesProvider).songGridColumns, 3);
    await pumpEventQueue();
    expect(container.read(appPreferencesProvider).songGridColumns, 3);

    await container.read(appPreferencesProvider.notifier).setSongGridColumns(4);
    expect(container.read(appPreferencesProvider).songGridColumns, 4);

    final restored = ProviderContainer();
    addTearDown(restored.dispose);
    restored.read(appPreferencesProvider);
    await pumpEventQueue();
    expect(restored.read(appPreferencesProvider).songGridColumns, 4);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('song_grid_columns'), 4);
  });

  test('song grid columns sanitize invalid values', () async {
    SharedPreferences.setMockInitialValues({'song_grid_columns': 99});
    final restored = ProviderContainer();
    addTearDown(restored.dispose);
    restored.read(appPreferencesProvider);
    await pumpEventQueue();
    expect(restored.read(appPreferencesProvider).songGridColumns, 4);

    await restored.read(appPreferencesProvider.notifier).setSongGridColumns(-3);
    expect(restored.read(appPreferencesProvider).songGridColumns, 0);

    await restored.read(appPreferencesProvider.notifier).setSongGridColumns(7);
    expect(restored.read(appPreferencesProvider).songGridColumns, 4);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('song_grid_columns'), 4);
  });

  test(
    'startup volume reduction and scrobble switches default on and persist',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(appPreferencesProvider);
      await pumpEventQueue();
      final initial = container.read(appPreferencesProvider);
      expect(initial.reduceVolumeOnStartup, isTrue);
      expect(initial.lastFmScrobblingEnabled, isTrue);
      expect(initial.listenBrainzScrobblingEnabled, isTrue);

      final notifier = container.read(appPreferencesProvider.notifier);
      await notifier.setReduceVolumeOnStartup(false);
      await notifier.setLastFmScrobblingEnabled(false);
      await notifier.setListenBrainzScrobblingEnabled(false);

      final restored = ProviderContainer();
      addTearDown(restored.dispose);
      restored.read(appPreferencesProvider);
      await pumpEventQueue();
      final prefs = restored.read(appPreferencesProvider);
      expect(prefs.reduceVolumeOnStartup, isFalse);
      expect(prefs.lastFmScrobblingEnabled, isFalse);
      expect(prefs.listenBrainzScrobblingEnabled, isFalse);
    },
  );
}
