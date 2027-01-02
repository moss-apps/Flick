import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flick/core/utils/album_grid_layout.dart';
import 'package:flick/services/app_preferences_service.dart';
import 'package:flick/models/player_action_button.dart';
import 'package:flick/models/player_layout_profile.dart';
import 'package:flick/models/player_screen_mode.dart';
import 'package:flick/models/update_channel.dart';

final appPreferencesServiceProvider = Provider<AppPreferencesService>((ref) {
  return AppPreferencesService();
});

class AppPreferencesNotifier extends Notifier<AppPreferences> {
  Future<void>? _loadFuture;
  Future<void> _profileWrites = Future.value();
  Map<String, PlayerLayoutProfile> _savedProfiles = const {};
  bool _preferencesLoaded = false;

  @override
  AppPreferences build() {
    _loadFuture ??= Future<void>.microtask(_loadPreferences);
    return const AppPreferences();
  }

  /// Completes once persisted preferences have replaced the startup defaults.
  Future<void> get loaded => _loadFuture!;

  Future<void> _loadPreferences() async {
    final preferences = await ref
        .read(appPreferencesServiceProvider)
        .getPreferences();
    if (ref.mounted) {
      _savedProfiles = preferences.playerLayoutProfiles;
      _preferencesLoaded = true;
      state = preferences.copyWith(
        albumGridColumns: AlbumGridLayout.sanitizePreference(
          preferences.albumGridColumns,
        ),
        songGridColumns: AlbumGridLayout.sanitizePreference(
          preferences.songGridColumns,
        ),
      );
    }
  }

  Future<void> setPlayerLayoutProfile(
    PlayerScreenMode mode,
    PlayerLayoutOrientation orientation,
    PlayerLayoutProfile profile,
  ) async {
    if (!_preferencesLoaded) await loaded;
    if (!ref.mounted) return;
    if (state.playerLayoutProfileFor(mode, orientation) == profile) return;
    await _savePlayerProfiles(
      state.withPlayerLayoutProfile(mode, orientation, profile),
    );
  }

  Future<void> resetAllPlayerLayoutProfiles() async {
    if (!_preferencesLoaded) await loaded;
    if (!ref.mounted) return;
    await _savePlayerProfiles({
      for (final mode in PlayerScreenMode.values)
        for (final orientation in PlayerLayoutOrientation.values)
          PlayerLayoutProfile.keyFor(mode, orientation):
              PlayerLayoutProfile.defaultsFor(mode),
    });
  }

  Future<void> _savePlayerProfiles(
    Map<String, PlayerLayoutProfile> profiles, {
    AppPreferences? updatedPreferences,
  }) {
    final service = ref.read(appPreferencesServiceProvider);
    final write = _profileWrites.then((_) async {
      try {
        await service.setPlayerLayoutProfiles(profiles);
        _savedProfiles = profiles;
      } catch (_) {
        if (ref.mounted && identical(state.playerLayoutProfiles, profiles)) {
          state = state.copyWith(playerLayoutProfiles: _savedProfiles);
        }
        rethrow;
      }
    });
    // A drag can enqueue several changes before the first one is written.
    // Keep their order, including when a reset follows a drag.
    _profileWrites = write.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    state = (updatedPreferences ?? state).copyWith(
      playerLayoutProfiles: profiles,
    );
    return write;
  }

  Future<void> _syncPlayerProfiles(
    PlayerScreenMode mode,
    PlayerLayoutProfile Function(PlayerLayoutProfile profile) transform,
    AppPreferences updatedPreferences,
  ) async {
    final profiles = <String, PlayerLayoutProfile>{
      ...state.playerLayoutProfiles,
    };
    for (final orientation in PlayerLayoutOrientation.values) {
      final current = state.playerLayoutProfileFor(mode, orientation);
      final next = transform(current);
      profiles[PlayerLayoutProfile.keyFor(mode, orientation)] = next;
    }
    await _savePlayerProfiles(profiles, updatedPreferences: updatedPreferences);
  }

  Future<void> _syncAllPlayerProfileActions(
    PlayerLayoutProfile Function(PlayerLayoutProfile profile) transform,
    AppPreferences updatedPreferences,
  ) async {
    final profiles = <String, PlayerLayoutProfile>{
      ...state.playerLayoutProfiles,
    };
    for (final mode in PlayerScreenMode.values) {
      for (final orientation in PlayerLayoutOrientation.values) {
        final current = state.playerLayoutProfileFor(mode, orientation);
        final next = transform(current);
        final key = PlayerLayoutProfile.keyFor(mode, orientation);
        profiles[key] = next;
      }
    }
    await _savePlayerProfiles(profiles, updatedPreferences: updatedPreferences);
  }

  Future<void> setAnimationsEnabled(bool value) async {
    if (state.animationsEnabled == value) return;
    state = state.copyWith(animationsEnabled: value);
    await ref.read(appPreferencesServiceProvider).setAnimationsEnabled(value);
  }

  Future<void> setShowOutlineBorders(bool value) async {
    if (state.showOutlineBorders == value) return;
    state = state.copyWith(showOutlineBorders: value);
    await ref.read(appPreferencesServiceProvider).setShowOutlineBorders(value);
  }

  Future<void> setHapticsEnabled(bool value) async {
    if (state.hapticsEnabled == value) return;
    state = state.copyWith(hapticsEnabled: value);
    await ref.read(appPreferencesServiceProvider).setHapticsEnabled(value);
  }

  Future<void> setConnectionNoticesEnabled(bool value) async {
    if (state.connectionNoticesEnabled == value) return;
    state = state.copyWith(connectionNoticesEnabled: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setConnectionNoticesEnabled(value);
  }

  Future<void> setShowSmartMixes(bool value) async {
    if (state.showSmartMixes == value) return;
    state = state.copyWith(showSmartMixes: value);
    await ref.read(appPreferencesServiceProvider).setShowSmartMixes(value);
  }

  Future<void> setShowRecentArtists(bool value) async {
    if (state.showRecentArtists == value) return;
    state = state.copyWith(showRecentArtists: value);
    await ref.read(appPreferencesServiceProvider).setShowRecentArtists(value);
  }

  Future<void> setShowRecentTracks(bool value) async {
    if (state.showRecentTracks == value) return;
    state = state.copyWith(showRecentTracks: value);
    await ref.read(appPreferencesServiceProvider).setShowRecentTracks(value);
  }

  Future<void> setShowPlaylistPreviews(bool value) async {
    if (state.showPlaylistPreviews == value) return;
    state = state.copyWith(showPlaylistPreviews: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setShowPlaylistPreviews(value);
  }

  Future<void> setShowBrowseMore(bool value) async {
    if (state.showBrowseMore == value) return;
    state = state.copyWith(showBrowseMore: value);
    await ref.read(appPreferencesServiceProvider).setShowBrowseMore(value);
  }

  Future<void> setShowQuickAccess(bool value) async {
    if (state.showQuickAccess == value) return;
    state = state.copyWith(showQuickAccess: value);
    await ref.read(appPreferencesServiceProvider).setShowQuickAccess(value);
  }

  Future<void> setShowEngineSelector(bool value) async {
    if (state.showEngineSelector == value) return;
    state = state.copyWith(showEngineSelector: value);
    await ref.read(appPreferencesServiceProvider).setShowEngineSelector(value);
  }

  Future<void> setShowUsbVolumeOnMenu(bool value) async {
    if (state.showUsbVolumeOnMenu == value) return;
    state = state.copyWith(showUsbVolumeOnMenu: value);
    await ref.read(appPreferencesServiceProvider).setShowUsbVolumeOnMenu(value);
  }

  Future<void> setShowUsbVolumeOnSettings(bool value) async {
    if (state.showUsbVolumeOnSettings == value) return;
    state = state.copyWith(showUsbVolumeOnSettings: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setShowUsbVolumeOnSettings(value);
  }

  Future<void> setCrossfadeEnabled(bool value) async {
    if (state.crossfadeEnabled == value) return;
    state = state.copyWith(crossfadeEnabled: value);
    await ref.read(appPreferencesServiceProvider).setCrossfadeEnabled(value);
  }

  Future<void> setCrossfadeDurationSecs(double value) async {
    if (state.crossfadeDurationSecs == value) return;
    state = state.copyWith(crossfadeDurationSecs: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setCrossfadeDurationSecs(value);
  }

  Future<void> setCrossfadeCurveIndex(int value) async {
    if (state.crossfadeCurveIndex == value) return;
    state = state.copyWith(crossfadeCurveIndex: value);
    await ref.read(appPreferencesServiceProvider).setCrossfadeCurveIndex(value);
  }

  Future<void> setCrossfeedLevel(int value) async {
    if (state.crossfeedLevel == value) return;
    state = state.copyWith(crossfeedLevel: value);
    await ref.read(appPreferencesServiceProvider).setCrossfeedLevel(value);
  }

  Future<void> setExtendedVolumeEnabled(bool value) async {
    if (state.extendedVolumeEnabled == value) return;
    state = state.copyWith(extendedVolumeEnabled: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setExtendedVolumeEnabled(value);
  }

  Future<void> setReduceVolumeOnStartup(bool value) async {
    if (state.reduceVolumeOnStartup == value) return;
    state = state.copyWith(reduceVolumeOnStartup: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setReduceVolumeOnStartup(value);
  }

  Future<void> setLastFmScrobblingEnabled(bool value) async {
    if (state.lastFmScrobblingEnabled == value) return;
    state = state.copyWith(lastFmScrobblingEnabled: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setLastFmScrobblingEnabled(value);
  }

  Future<void> setListenBrainzScrobblingEnabled(bool value) async {
    if (state.listenBrainzScrobblingEnabled == value) return;
    state = state.copyWith(listenBrainzScrobblingEnabled: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setListenBrainzScrobblingEnabled(value);
  }

  Future<void> setReplayGainMode(String value) async {
    if (state.replayGainMode == value) return;
    state = state.copyWith(replayGainMode: value);
    await ref.read(appPreferencesServiceProvider).setReplayGainMode(value);
  }

  Future<void> setLyricsTextAlign(String value) async {
    if (state.lyricsTextAlign == value) return;
    state = state.copyWith(lyricsTextAlign: value);
    await ref.read(appPreferencesServiceProvider).setLyricsTextAlign(value);
  }

  Future<void> setReplayGainPreampDb(double value) async {
    if (state.replayGainPreampDb == value) return;
    state = state.copyWith(replayGainPreampDb: value);
    await ref.read(appPreferencesServiceProvider).setReplayGainPreampDb(value);
  }

  Future<void> setReplayGainPreventClipping(bool value) async {
    if (state.replayGainPreventClipping == value) return;
    state = state.copyWith(replayGainPreventClipping: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setReplayGainPreventClipping(value);
  }

  Future<void> setSwipeActionsEnabled(bool value) async {
    if (state.swipeActionsEnabled == value) return;
    state = state.copyWith(swipeActionsEnabled: value);
    await ref.read(appPreferencesServiceProvider).setSwipeActionsEnabled(value);
  }

  Future<void> setArtworkDoubleTapMode(String value) async {
    if (state.artworkDoubleTapMode == value) return;
    state = state.copyWith(artworkDoubleTapMode: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setArtworkDoubleTapMode(value);
  }

  Future<void> setFavoriteRemovalMode(String value) async {
    if (state.favoriteRemovalMode == value) return;
    state = state.copyWith(favoriteRemovalMode: value);
    await ref.read(appPreferencesServiceProvider).setFavoriteRemovalMode(value);
  }

  Future<void> setSearchPlaybackMode(String value) async {
    if (state.searchPlaybackMode == value) return;
    state = state.copyWith(searchPlaybackMode: value);
    await ref.read(appPreferencesServiceProvider).setSearchPlaybackMode(value);
  }

  Future<void> setFastIndexEnabled(bool value) async {
    if (state.fastIndexEnabled == value) return;
    state = state.copyWith(fastIndexEnabled: value);
    await ref.read(appPreferencesServiceProvider).setFastIndexEnabled(value);
  }

  Future<void> setFastIndexTimeoutSeconds(int value) async {
    if (state.fastIndexTimeoutSeconds == value) return;
    state = state.copyWith(fastIndexTimeoutSeconds: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setFastIndexTimeoutSeconds(value);
  }

  Future<void> setImmersiveAutoFullViewSeconds(int value) async {
    if (state.immersiveAutoFullViewSeconds == value) return;
    state = state.copyWith(immersiveAutoFullViewSeconds: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setImmersiveAutoFullViewSeconds(value);
  }

  Future<void> setImmersiveBackgroundStyle(String value) async {
    if (state.immersiveBackgroundStyle == value) return;
    state = state.copyWith(immersiveBackgroundStyle: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setImmersiveBackgroundStyle(value);
  }

  Future<void> setVisualizerAnimationStyle(String value) async {
    if (state.visualizerAnimationStyle == value) return;
    state = state.copyWith(visualizerAnimationStyle: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setVisualizerAnimationStyle(value);
  }

  Future<void> setVisualizerFrequencyMode(String value) async {
    if (state.visualizerFrequencyMode == value) return;
    state = state.copyWith(visualizerFrequencyMode: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setVisualizerFrequencyMode(value);
  }

  Future<void> setVisualizerMovementMode(String value) async {
    if (state.visualizerMovementMode == value) return;
    state = state.copyWith(visualizerMovementMode: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setVisualizerMovementMode(value);
  }

  Future<void> setVisualizerColorMode(String value) async {
    if (state.visualizerColorMode == value) return;
    state = state.copyWith(visualizerColorMode: value);
    await ref.read(appPreferencesServiceProvider).setVisualizerColorMode(value);
  }

  Future<void> setArtworkCardArtworkScale(double value) async {
    if (state.artworkCardArtworkScale == value) return;
    await _syncPlayerProfiles(
      PlayerScreenMode.artworkCard,
      (p) => p.copyWith(artworkScale: value),
      state.copyWith(artworkCardArtworkScale: value),
    );
    await ref
        .read(appPreferencesServiceProvider)
        .setArtworkCardArtworkScale(value);
  }

  Future<void> setArtworkCardTextScale(double value) async {
    if (state.artworkCardTextScale == value) return;
    await _syncPlayerProfiles(
      PlayerScreenMode.artworkCard,
      (p) =>
          p.copyWith(titleScale: value, artistScale: value, albumScale: value),
      state.copyWith(artworkCardTextScale: value),
    );
    await ref
        .read(appPreferencesServiceProvider)
        .setArtworkCardTextScale(value);
  }

  Future<void> setArtworkCardVerticalOffset(double value) async {
    if (state.artworkCardVerticalOffset == value) return;
    await _syncPlayerProfiles(
      PlayerScreenMode.artworkCard,
      (p) => p.copyWith(textVerticalOffset: value),
      state.copyWith(artworkCardVerticalOffset: value),
    );
    await ref
        .read(appPreferencesServiceProvider)
        .setArtworkCardVerticalOffset(value);
  }

  Future<void> setArtworkCardArtworkOffset(double value) async {
    if (state.artworkCardArtworkOffset == value) return;
    await _syncPlayerProfiles(
      PlayerScreenMode.artworkCard,
      (p) => p.copyWith(artworkVerticalOffset: value),
      state.copyWith(artworkCardArtworkOffset: value),
    );
    await ref
        .read(appPreferencesServiceProvider)
        .setArtworkCardArtworkOffset(value);
  }

  Future<void> setArtworkCardShowTitle(bool value) async {
    if (state.artworkCardShowTitle == value) return;
    await _syncPlayerProfiles(
      PlayerScreenMode.artworkCard,
      (p) => p.copyWith(showTitle: value),
      state.copyWith(artworkCardShowTitle: value),
    );
    await ref
        .read(appPreferencesServiceProvider)
        .setArtworkCardShowTitle(value);
  }

  Future<void> setArtworkCardShowArtist(bool value) async {
    if (state.artworkCardShowArtist == value) return;
    await _syncPlayerProfiles(
      PlayerScreenMode.artworkCard,
      (p) => p.copyWith(showArtist: value),
      state.copyWith(artworkCardShowArtist: value),
    );
    await ref
        .read(appPreferencesServiceProvider)
        .setArtworkCardShowArtist(value);
  }

  Future<void> setArtworkCardShowAlbum(bool value) async {
    if (state.artworkCardShowAlbum == value) return;
    await _syncPlayerProfiles(
      PlayerScreenMode.artworkCard,
      (p) => p.copyWith(showAlbum: value),
      state.copyWith(artworkCardShowAlbum: value),
    );
    await ref
        .read(appPreferencesServiceProvider)
        .setArtworkCardShowAlbum(value);
  }

  Future<void> setArtworkCardShowFileInfo(bool value) async {
    if (state.artworkCardShowFileInfo == value) return;
    await _syncPlayerProfiles(
      PlayerScreenMode.artworkCard,
      (p) => p.copyWith(showFileInfo: value),
      state.copyWith(artworkCardShowFileInfo: value),
    );
    await ref
        .read(appPreferencesServiceProvider)
        .setArtworkCardShowFileInfo(value);
  }

  Future<void> setArtworkCardShowFrame(bool value) async {
    if (state.artworkCardShowFrame == value) return;
    await _syncPlayerProfiles(
      PlayerScreenMode.artworkCard,
      (p) => p.copyWith(showFrame: value),
      state.copyWith(artworkCardShowFrame: value),
    );
    await ref
        .read(appPreferencesServiceProvider)
        .setArtworkCardShowFrame(value);
  }

  Future<void> setArtworkCardFluidEnabled(bool value) async {
    if (state.artworkCardFluidEnabled == value) return;
    state = state.copyWith(artworkCardFluidEnabled: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setArtworkCardFluidEnabled(value);
  }

  Future<void> setImmersiveTextScale(double value) async {
    if (state.immersiveTextScale == value) return;
    await _syncPlayerProfiles(
      PlayerScreenMode.immersive,
      (p) =>
          p.copyWith(titleScale: value, artistScale: value, albumScale: value),
      state.copyWith(immersiveTextScale: value),
    );
    await ref.read(appPreferencesServiceProvider).setImmersiveTextScale(value);
  }

  Future<void> setImmersiveVerticalOffset(double value) async {
    if (state.immersiveVerticalOffset == value) return;
    await _syncPlayerProfiles(
      PlayerScreenMode.immersive,
      (p) => p.copyWith(textVerticalOffset: value),
      state.copyWith(immersiveVerticalOffset: value),
    );
    await ref
        .read(appPreferencesServiceProvider)
        .setImmersiveVerticalOffset(value);
  }

  Future<void> setImmersiveFullViewScale(double value) async {
    if (state.immersiveFullViewScale == value) return;
    await _syncPlayerProfiles(
      PlayerScreenMode.immersive,
      (p) => p.copyWith(immersiveFullViewScale: value),
      state.copyWith(immersiveFullViewScale: value),
    );
    await ref
        .read(appPreferencesServiceProvider)
        .setImmersiveFullViewScale(value);
  }

  Future<void> setImmersiveShowTitle(bool value) async {
    if (state.immersiveShowTitle == value) return;
    await _syncPlayerProfiles(
      PlayerScreenMode.immersive,
      (p) => p.copyWith(showTitle: value),
      state.copyWith(immersiveShowTitle: value),
    );
    await ref.read(appPreferencesServiceProvider).setImmersiveShowTitle(value);
  }

  Future<void> setImmersiveShowArtist(bool value) async {
    if (state.immersiveShowArtist == value) return;
    await _syncPlayerProfiles(
      PlayerScreenMode.immersive,
      (p) => p.copyWith(showArtist: value),
      state.copyWith(immersiveShowArtist: value),
    );
    await ref.read(appPreferencesServiceProvider).setImmersiveShowArtist(value);
  }

  Future<void> setImmersiveShowFileInfo(bool value) async {
    if (state.immersiveShowFileInfo == value) return;
    await _syncPlayerProfiles(
      PlayerScreenMode.immersive,
      (p) => p.copyWith(showFileInfo: value),
      state.copyWith(immersiveShowFileInfo: value),
    );
    await ref
        .read(appPreferencesServiceProvider)
        .setImmersiveShowFileInfo(value);
  }

  Future<void> setWidgetBgOpacity(int value) async {
    if (state.widgetBgOpacity == value) return;
    state = state.copyWith(widgetBgOpacity: value);
    await ref.read(appPreferencesServiceProvider).setWidgetBgOpacity(value);
  }

  Future<void> setWidgetShowAlbumArt(bool value) async {
    if (state.widgetShowAlbumArt == value) return;
    state = state.copyWith(widgetShowAlbumArt: value);
    await ref.read(appPreferencesServiceProvider).setWidgetShowAlbumArt(value);
  }

  Future<void> setWidgetShowArtist(bool value) async {
    if (state.widgetShowArtist == value) return;
    state = state.copyWith(widgetShowArtist: value);
    await ref.read(appPreferencesServiceProvider).setWidgetShowArtist(value);
  }

  Future<void> setWidgetAccentColor(String value) async {
    if (state.widgetAccentColor == value) return;
    state = state.copyWith(widgetAccentColor: value);
    await ref.read(appPreferencesServiceProvider).setWidgetAccentColor(value);
  }

  Future<void> setWidgetFlagshipTheme(String value) async {
    if (state.widgetFlagshipTheme == value) return;
    state = state.copyWith(widgetFlagshipTheme: value);
    await ref.read(appPreferencesServiceProvider).setWidgetFlagshipTheme(value);
  }

  Future<void> setWidgetFlagshipAccent(String value) async {
    if (state.widgetFlagshipAccent == value) return;
    state = state.copyWith(widgetFlagshipAccent: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setWidgetFlagshipAccent(value);
  }

  Future<void> setWidgetFlagshipShowArtist(bool value) async {
    if (state.widgetFlagshipShowArtist == value) return;
    state = state.copyWith(widgetFlagshipShowArtist: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setWidgetFlagshipShowArtist(value);
  }

  Future<void> setWidgetCompactBgOpacity(int value) async {
    if (state.widgetCompactBgOpacity == value) return;
    state = state.copyWith(widgetCompactBgOpacity: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setWidgetCompactBgOpacity(value);
  }

  Future<void> setWidgetCompactShowAlbumArt(bool value) async {
    if (state.widgetCompactShowAlbumArt == value) return;
    state = state.copyWith(widgetCompactShowAlbumArt: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setWidgetCompactShowAlbumArt(value);
  }

  Future<void> setWidgetCompactShowArtist(bool value) async {
    if (state.widgetCompactShowArtist == value) return;
    state = state.copyWith(widgetCompactShowArtist: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setWidgetCompactShowArtist(value);
  }

  Future<void> setWidgetCompactAccent(String value) async {
    if (state.widgetCompactAccent == value) return;
    state = state.copyWith(widgetCompactAccent: value);
    await ref.read(appPreferencesServiceProvider).setWidgetCompactAccent(value);
  }

  Future<void> setWidgetTextScale(double value) async {
    if (state.widgetTextScale == value) return;
    state = state.copyWith(widgetTextScale: value);
    await ref.read(appPreferencesServiceProvider).setWidgetTextScale(value);
  }

  Future<void> setWidgetFlagshipTextScale(double value) async {
    if (state.widgetFlagshipTextScale == value) return;
    state = state.copyWith(widgetFlagshipTextScale: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setWidgetFlagshipTextScale(value);
  }

  Future<void> setWidgetCompactTextScale(double value) async {
    if (state.widgetCompactTextScale == value) return;
    state = state.copyWith(widgetCompactTextScale: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setWidgetCompactTextScale(value);
  }

  Future<void> setWidgetNowPlayingShowAlbumArt(bool value) async {
    if (state.widgetNowPlayingShowAlbumArt == value) return;
    state = state.copyWith(widgetNowPlayingShowAlbumArt: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setWidgetNowPlayingShowAlbumArt(value);
  }

  Future<void> setWidgetNowPlayingShowArtist(bool value) async {
    if (state.widgetNowPlayingShowArtist == value) return;
    state = state.copyWith(widgetNowPlayingShowArtist: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setWidgetNowPlayingShowArtist(value);
  }

  Future<void> setWidgetNowPlayingTextScale(double value) async {
    if (state.widgetNowPlayingTextScale == value) return;
    state = state.copyWith(widgetNowPlayingTextScale: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setWidgetNowPlayingTextScale(value);
  }

  Future<void> setWidgetReplayLook(String value) async {
    if (state.widgetReplayLook == value) return;
    state = state.copyWith(widgetReplayLook: value);
    await ref.read(appPreferencesServiceProvider).setWidgetReplayLook(value);
  }

  Future<void> setLyricsMatchAudioFilename(bool value) async {
    if (state.lyricsMatchAudioFilename == value) return;
    state = state.copyWith(lyricsMatchAudioFilename: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setLyricsMatchAudioFilename(value);
  }

  Future<void> setKaraokeEnabled(bool value) async {
    if (state.karaokeEnabled == value) return;
    state = state.copyWith(karaokeEnabled: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setLyricsKaraokeEnabled(value);
  }

  Future<void> setKaraokeEffect(String value) async {
    if (state.karaokeEffect == value) return;
    state = state.copyWith(karaokeEffect: value);
    await ref.read(appPreferencesServiceProvider).setLyricsKaraokeEffect(value);
  }

  Future<void> setLyricsRomanizationEnabled(bool value) async {
    if (state.lyricsRomanizationEnabled == value) return;
    state = state.copyWith(lyricsRomanizationEnabled: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setLyricsRomanizationEnabled(value);
  }

  Future<void> setLeftActionButton(String value) async {
    if (state.leftActionButton == value) return;
    await _syncAllPlayerProfileActions(
      (p) =>
          p.copyWith(leftAction: PlayerActionButtonX.fromStorageValue(value)),
      state.copyWith(leftActionButton: value),
    );
    await ref.read(appPreferencesServiceProvider).setLeftActionButton(value);
  }

  Future<void> setRightActionButton(String value) async {
    if (state.rightActionButton == value) return;
    await _syncAllPlayerProfileActions(
      (p) =>
          p.copyWith(rightAction: PlayerActionButtonX.fromStorageValue(value)),
      state.copyWith(rightActionButton: value),
    );
    await ref.read(appPreferencesServiceProvider).setRightActionButton(value);
  }

  Future<void> setLeftTopActionButton(String value) async {
    if (state.leftTopActionButton == value) return;
    await _syncAllPlayerProfileActions(
      (p) => p.copyWith(
        leftTopAction: PlayerActionButtonX.fromStorageValue(value),
      ),
      state.copyWith(leftTopActionButton: value),
    );
    await ref.read(appPreferencesServiceProvider).setLeftTopActionButton(value);
  }

  Future<void> setRightTopActionButton(String value) async {
    if (state.rightTopActionButton == value) return;
    await _syncAllPlayerProfileActions(
      (p) => p.copyWith(
        rightTopAction: PlayerActionButtonX.fromStorageValue(value),
      ),
      state.copyWith(rightTopActionButton: value),
    );
    await ref
        .read(appPreferencesServiceProvider)
        .setRightTopActionButton(value);
  }

  Future<void> setWelcomeCardDismissed(bool value) async {
    if (state.welcomeCardDismissed == value) return;
    state = state.copyWith(welcomeCardDismissed: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setWelcomeCardDismissed(value);
  }

  Future<void> setGlanceCardHidden(bool value) async {
    if (state.glanceCardHidden == value) return;
    state = state.copyWith(glanceCardHidden: value);
    await ref.read(appPreferencesServiceProvider).setGlanceCardHidden(value);
  }

  Future<void> setGlanceCardMinimized(bool value) async {
    if (state.glanceCardMinimized == value) return;
    state = state.copyWith(glanceCardMinimized: value);
    await ref.read(appPreferencesServiceProvider).setGlanceCardMinimized(value);
  }

  Future<void> setAlbumCompletenessBadgeEnabled(bool value) async {
    if (state.albumCompletenessBadgeEnabled == value) return;
    state = state.copyWith(albumCompletenessBadgeEnabled: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setAlbumCompletenessBadgeEnabled(value);
  }

  Future<void> setReplaceAlbumWithBitPerfectCapsule(bool value) async {
    if (state.replaceAlbumWithBitPerfectCapsule == value) return;
    state = state.copyWith(replaceAlbumWithBitPerfectCapsule: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setReplaceAlbumWithBitPerfectCapsule(value);
  }

  Future<void> setAlbumsStretchArtwork(bool value) async {
    if (state.albumsStretchArtwork == value) return;
    state = state.copyWith(albumsStretchArtwork: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setAlbumsStretchArtwork(value);
  }

  Future<void> setAnimatedAlbumArt(bool value) async {
    if (state.animatedAlbumArt == value) return;
    state = state.copyWith(animatedAlbumArt: value);
    await ref.read(appPreferencesServiceProvider).setAnimatedAlbumArt(value);
  }

  Future<void> setFolderGridPageSize(int value) async {
    if (state.folderGridPageSize == value) return;
    state = state.copyWith(folderGridPageSize: value);
    await ref.read(appPreferencesServiceProvider).setFolderGridPageSize(value);
  }

  Future<void> setAlbumGridColumns(int value) async {
    final sanitized = AlbumGridLayout.sanitizePreference(value);
    if (state.albumGridColumns == sanitized) return;
    state = state.copyWith(albumGridColumns: sanitized);
    await ref
        .read(appPreferencesServiceProvider)
        .setAlbumGridColumns(sanitized);
  }

  Future<void> setSongGridColumns(int value) async {
    final sanitized = AlbumGridLayout.sanitizePreference(value);
    if (state.songGridColumns == sanitized) return;
    state = state.copyWith(songGridColumns: sanitized);
    await ref.read(appPreferencesServiceProvider).setSongGridColumns(sanitized);
  }

  Future<void> setLastSeenChangelogVersion(String? value) async {
    if (state.lastSeenChangelogVersion == value) return;
    state = state.copyWith(lastSeenChangelogVersion: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setLastSeenChangelogVersion(value);
  }

  Future<void> setBottomBarAutoCollapseEnabled(bool value) async {
    if (state.bottomBarAutoCollapseEnabled == value) return;
    state = state.copyWith(bottomBarAutoCollapseEnabled: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setBottomBarAutoCollapseEnabled(value);
  }

  Future<void> setBottomBarAutoCollapseSeconds(int value) async {
    if (state.bottomBarAutoCollapseSeconds == value) return;
    state = state.copyWith(bottomBarAutoCollapseSeconds: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setBottomBarAutoCollapseSeconds(value);
  }

  Future<void> setMiniPlayerSwipeAction(String value) async {
    if (state.miniPlayerSwipeAction == value) return;
    state = state.copyWith(miniPlayerSwipeAction: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setMiniPlayerSwipeAction(value);
  }

  Future<void> setSeparateMiniPlayerFromNavBar(bool value) async {
    if (state.separateMiniPlayerFromNavBar == value) return;
    state = state.copyWith(separateMiniPlayerFromNavBar: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setSeparateMiniPlayerFromNavBar(value);
  }

  Future<void> setKeepPlayingOnQuit(bool value) async {
    if (state.keepPlayingOnQuit == value) return;
    state = state.copyWith(keepPlayingOnQuit: value);
    await ref.read(appPreferencesServiceProvider).setKeepPlayingOnQuit(value);
  }

  Future<void> setPriorityAnchorEnabled(bool value) async {
    if (state.priorityAnchorEnabled == value) return;
    state = state.copyWith(priorityAnchorEnabled: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setPriorityAnchorEnabled(value);
  }

  Future<void> setMotionArtDuringBitPerfect(bool value) async {
    if (state.motionArtDuringBitPerfect == value) return;
    state = state.copyWith(motionArtDuringBitPerfect: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setMotionArtDuringBitPerfect(value);
  }

  Future<void> setPauseOnBluetoothDisconnect(bool value) async {
    if (state.pauseOnBluetoothDisconnect == value) return;
    state = state.copyWith(pauseOnBluetoothDisconnect: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setPauseOnBluetoothDisconnect(value);
  }

  Future<void> setPauseOnUsbDacDisconnect(bool value) async {
    if (state.pauseOnUsbDacDisconnect == value) return;
    state = state.copyWith(pauseOnUsbDacDisconnect: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setPauseOnUsbDacDisconnect(value);
  }

  Future<void> setResumeOnBluetoothReconnect(bool value) async {
    if (state.resumeOnBluetoothReconnect == value) return;
    state = state.copyWith(resumeOnBluetoothReconnect: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setResumeOnBluetoothReconnect(value);
  }

  Future<void> setPauseOnBluetoothConnect(bool value) async {
    if (state.pauseOnBluetoothConnect == value) return;
    state = state.copyWith(pauseOnBluetoothConnect: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setPauseOnBluetoothConnect(value);
  }

  Future<void> setPauseOnUsbDacConnect(bool value) async {
    if (state.pauseOnUsbDacConnect == value) return;
    state = state.copyWith(pauseOnUsbDacConnect: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setPauseOnUsbDacConnect(value);
  }

  Future<void> setPreferredBluetoothDevice(String value) async {
    if (state.preferredBluetoothDevice == value) return;
    state = state.copyWith(preferredBluetoothDevice: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setPreferredBluetoothDevice(value);
  }

  Future<void> setBtLdacBitrate(String value) async {
    if (state.btLdacBitrate == value) return;
    state = state.copyWith(btLdacBitrate: value);
    await ref.read(appPreferencesServiceProvider).setBtLdacBitrate(value);
  }

  Future<void> setBtPreferredCodec(int value) async {
    if (state.btPreferredCodec == value) return;
    state = state.copyWith(btPreferredCodec: value);
    await ref.read(appPreferencesServiceProvider).setBtPreferredCodec(value);
  }

  Future<void> setBtAbsoluteVolumeSync(bool value) async {
    if (state.btAbsoluteVolumeSync == value) return;
    state = state.copyWith(btAbsoluteVolumeSync: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setBtAbsoluteVolumeSync(value);
  }

  Future<void> setBtEnableCodecControl(bool value) async {
    if (state.btEnableCodecControl == value) return;
    state = state.copyWith(btEnableCodecControl: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setBtEnableCodecControl(value);
  }

  Future<void> setBtSampleRate(int value) async {
    if (state.btSampleRate == value) return;
    state = state.copyWith(btSampleRate: value);
    await ref.read(appPreferencesServiceProvider).setBtSampleRate(value);
  }

  Future<void> setBtLdacBitsPerSample(int value) async {
    if (state.btLdacBitsPerSample == value) return;
    state = state.copyWith(btLdacBitsPerSample: value);
    await ref.read(appPreferencesServiceProvider).setBtLdacBitsPerSample(value);
  }

  Future<void> setFloatingPlayerEnabled(bool value) async {
    if (state.floatingPlayerEnabled == value) return;
    state = state.copyWith(floatingPlayerEnabled: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setFloatingPlayerEnabled(value);
  }

  Future<void> setFloatingIslandEnabled(bool value) async {
    if (state.floatingIslandEnabled == value) return;
    state = state.copyWith(floatingIslandEnabled: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setFloatingIslandEnabled(value);
  }

  Future<void> setAutoFocusSearch(bool value) async {
    if (state.autoFocusSearch == value) return;
    state = state.copyWith(autoFocusSearch: value);
    await ref.read(appPreferencesServiceProvider).setAutoFocusSearch(value);
  }

  Future<void> setRefreshRateMode(String value) async {
    await loaded;
    if (!ref.mounted) return;
    if (state.refreshRateMode == value) return;
    state = state.copyWith(refreshRateMode: value);
    await ref.read(appPreferencesServiceProvider).setRefreshRateMode(value);
  }

  Future<void> setUpdateChannel(UpdateChannel value) async {
    await loaded;
    if (!ref.mounted || state.updateChannel == value) return;
    state = state.copyWith(updateChannel: value);
    await ref.read(appPreferencesServiceProvider).setUpdateChannel(value);
  }

  Future<void> setVisualizerEnabled(bool value) async {
    if (state.visualizerEnabled == value) return;
    state = state.copyWith(visualizerEnabled: value);
    await ref.read(appPreferencesServiceProvider).setVisualizerEnabled(value);
  }

  Future<void> setLockScreenVisualizerEnabled(bool value) async {
    await loaded;
    if (!ref.mounted || state.lockScreenVisualizerEnabled == value) return;
    state = state.copyWith(lockScreenVisualizerEnabled: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setLockScreenVisualizerEnabled(value);
  }

  Future<void> setSimulatedAodEnabled(bool value) async {
    await loaded;
    if (!ref.mounted || state.simulatedAodEnabled == value) return;
    state = state.copyWith(simulatedAodEnabled: value);
    await ref.read(appPreferencesServiceProvider).setSimulatedAodEnabled(value);
  }

  Future<void> setOrbitPortraitOnRight(bool value) async {
    if (state.orbitPortraitOnRight == value) return;
    state = state.copyWith(orbitPortraitOnRight: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setOrbitPortraitOnRight(value);
  }

  Future<void> setOrbitRadiusRatio(double value) async {
    if (state.orbitRadiusRatio == value) return;
    state = state.copyWith(orbitRadiusRatio: value);
    await ref.read(appPreferencesServiceProvider).setOrbitRadiusRatio(value);
  }

  Future<void> setOrbitCenterOffsetRatio(double value) async {
    if (state.orbitCenterOffsetRatio == value) return;
    state = state.copyWith(orbitCenterOffsetRatio: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setOrbitCenterOffsetRatio(value);
  }

  Future<void> setOrbitCenterYRatio(double value) async {
    if (state.orbitCenterYRatio == value) return;
    state = state.copyWith(orbitCenterYRatio: value);
    await ref.read(appPreferencesServiceProvider).setOrbitCenterYRatio(value);
  }

  Future<void> setOrbitItemSpacing(double value) async {
    if (state.orbitItemSpacing == value) return;
    state = state.copyWith(orbitItemSpacing: value);
    await ref.read(appPreferencesServiceProvider).setOrbitItemSpacing(value);
  }

  Future<void> setOrbitSelectedScale(double value) async {
    if (state.orbitSelectedScale == value) return;
    state = state.copyWith(orbitSelectedScale: value);
    await ref.read(appPreferencesServiceProvider).setOrbitSelectedScale(value);
  }

  Future<void> setOrbitDepth(double value) async {
    if (state.orbitDepth == value) return;
    state = state.copyWith(orbitDepth: value);
    await ref.read(appPreferencesServiceProvider).setOrbitDepth(value);
  }

  Future<void> setOrbitVisibleItems(int value) async {
    if (state.orbitVisibleItems == value) return;
    state = state.copyWith(orbitVisibleItems: value);
    await ref.read(appPreferencesServiceProvider).setOrbitVisibleItems(value);
  }

  Future<void> setOrbitCardArtSize(double value) async {
    if (state.orbitCardArtSize == value) return;
    state = state.copyWith(orbitCardArtSize: value);
    await ref.read(appPreferencesServiceProvider).setOrbitCardArtSize(value);
  }

  Future<void> setOrbitCardWidthRatio(double value) async {
    if (state.orbitCardWidthRatio == value) return;
    state = state.copyWith(orbitCardWidthRatio: value);
    await ref.read(appPreferencesServiceProvider).setOrbitCardWidthRatio(value);
  }

  Future<void> setOrbitArtResolutionMultiplier(double value) async {
    if (state.orbitArtResolutionMultiplier == value) return;
    state = state.copyWith(orbitArtResolutionMultiplier: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setOrbitArtResolutionMultiplier(value);
  }

  Future<void> setOrbitShowPath(bool value) async {
    if (state.orbitShowPath == value) return;
    state = state.copyWith(orbitShowPath: value);
    await ref.read(appPreferencesServiceProvider).setOrbitShowPath(value);
  }

  Future<void> setOrbitShowGlow(bool value) async {
    if (state.orbitShowGlow == value) return;
    state = state.copyWith(orbitShowGlow: value);
    await ref.read(appPreferencesServiceProvider).setOrbitShowGlow(value);
  }

  Future<void> setOrbitCardBackgroundStyle(String value) async {
    if (state.orbitCardBackgroundStyle == value) return;
    state = state.copyWith(orbitCardBackgroundStyle: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setOrbitCardBackgroundStyle(value);
  }

  Future<void> setOrbitLandscapeRadiusRatio(double value) async {
    if (state.orbitLandscapeRadiusRatio == value) return;
    state = state.copyWith(orbitLandscapeRadiusRatio: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setOrbitLandscapeRadiusRatio(value);
  }

  Future<void> setOrbitLandscapeCenterYRatio(double value) async {
    if (state.orbitLandscapeCenterYRatio == value) return;
    state = state.copyWith(orbitLandscapeCenterYRatio: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setOrbitLandscapeCenterYRatio(value);
  }

  Future<void> setOrbitLandscapeItemSpacing(double value) async {
    if (state.orbitLandscapeItemSpacing == value) return;
    state = state.copyWith(orbitLandscapeItemSpacing: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setOrbitLandscapeItemSpacing(value);
  }

  Future<void> setOrbitLandscapeSelectedScale(double value) async {
    if (state.orbitLandscapeSelectedScale == value) return;
    state = state.copyWith(orbitLandscapeSelectedScale: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setOrbitLandscapeSelectedScale(value);
  }

  Future<void> setOrbitLandscapeDepth(double value) async {
    if (state.orbitLandscapeDepth == value) return;
    state = state.copyWith(orbitLandscapeDepth: value);
    await ref.read(appPreferencesServiceProvider).setOrbitLandscapeDepth(value);
  }

  Future<void> setOrbitLandscapeVisibleItems(int value) async {
    if (state.orbitLandscapeVisibleItems == value) return;
    state = state.copyWith(orbitLandscapeVisibleItems: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setOrbitLandscapeVisibleItems(value);
  }

  Future<void> setOrbitLandscapeCardWidthRatio(double value) async {
    if (state.orbitLandscapeCardWidthRatio == value) return;
    state = state.copyWith(orbitLandscapeCardWidthRatio: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setOrbitLandscapeCardWidthRatio(value);
  }

  Future<void> setStreaksEnabled(bool value) async {
    if (state.streaksEnabled == value) return;
    state = state.copyWith(streaksEnabled: value);
    await ref.read(appPreferencesServiceProvider).setStreaksEnabled(value);
  }

  Future<void> setShowMoreFromArtist(bool value) async {
    if (state.showMoreFromArtist == value) return;
    state = state.copyWith(showMoreFromArtist: value);
    await ref.read(appPreferencesServiceProvider).setShowMoreFromArtist(value);
  }

  Future<void> setShowMoreArtists(bool value) async {
    if (state.showMoreArtists == value) return;
    state = state.copyWith(showMoreArtists: value);
    await ref.read(appPreferencesServiceProvider).setShowMoreArtists(value);
  }

  Future<void> setDetailHeaderArtExpanded(bool value) async {
    if (state.detailHeaderArtExpanded == value) return;
    state = state.copyWith(detailHeaderArtExpanded: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setDetailHeaderArtExpanded(value);
  }

  Future<void> setDetailHeaderCenteredTitle(bool value) async {
    if (state.detailHeaderCenteredTitle == value) return;
    state = state.copyWith(detailHeaderCenteredTitle: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setDetailHeaderCenteredTitle(value);
  }

  Future<void> setSongTileThumbnailMode(String value) async {
    if (state.songTileThumbnailMode == value) return;
    state = state.copyWith(songTileThumbnailMode: value);
    await ref
        .read(appPreferencesServiceProvider)
        .setSongTileThumbnailMode(value);
  }

  Future<void> resetOrbitLayout({required bool landscape}) async {
    if (landscape) {
      state = state.copyWith(
        orbitLandscapeRadiusRatio: 1.0,
        orbitLandscapeCenterYRatio: 0.48,
        orbitLandscapeItemSpacing: 0.28,
        orbitLandscapeSelectedScale: 1.25,
        orbitLandscapeDepth: 0.75,
        orbitLandscapeVisibleItems: 5,
        orbitLandscapeCardWidthRatio: 0.68,
      );
      await ref.read(appPreferencesServiceProvider).clearOrbitLandscapeLayout();
      return;
    }
    state = state.copyWith(
      orbitPortraitOnRight: false,
      orbitRadiusRatio: 1.0,
      orbitCenterOffsetRatio: -0.5,
      orbitCenterYRatio: 0.42,
      orbitItemSpacing: 0.28,
      orbitSelectedScale: 1.25,
      orbitDepth: 0.75,
      orbitVisibleItems: 5,
      orbitCardArtSize: 64.0,
      orbitCardWidthRatio: 0.68,
      orbitCardBackgroundStyle: 'black_gradient',
    );
    await ref.read(appPreferencesServiceProvider).clearOrbitPortraitLayout();
  }

  Future<void> resetOrbitSettings() async {
    state = state.copyWith(
      orbitPortraitOnRight: false,
      orbitRadiusRatio: 1.0,
      orbitCenterOffsetRatio: -0.5,
      orbitCenterYRatio: 0.42,
      orbitItemSpacing: 0.28,
      orbitSelectedScale: 1.25,
      orbitDepth: 0.75,
      orbitVisibleItems: 5,
      orbitCardArtSize: 64.0,
      orbitCardWidthRatio: 0.68,
      orbitArtResolutionMultiplier: 2.0,
      orbitShowPath: true,
      orbitShowGlow: true,
      orbitCardBackgroundStyle: 'black_gradient',
      orbitLandscapeRadiusRatio: 1.0,
      orbitLandscapeCenterYRatio: 0.48,
      orbitLandscapeItemSpacing: 0.28,
      orbitLandscapeSelectedScale: 1.25,
      orbitLandscapeDepth: 0.75,
      orbitLandscapeVisibleItems: 5,
      orbitLandscapeCardWidthRatio: 0.68,
    );
    await ref.read(appPreferencesServiceProvider).clearOrbitSettings();
  }
}

final appPreferencesProvider =
    NotifierProvider<AppPreferencesNotifier, AppPreferences>(
      AppPreferencesNotifier.new,
    );
