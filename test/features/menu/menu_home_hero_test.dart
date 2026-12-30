import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/data/repositories/recently_played_repository.dart';
import 'package:flick/features/menu/screens/menu_screen.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/models/song.dart';
import 'package:flick/providers/app_preferences_provider.dart';
import 'package:flick/providers/favorites_provider.dart';
import 'package:flick/providers/player_provider.dart';
import 'package:flick/providers/playlist_provider.dart';
import 'package:flick/providers/songs_provider.dart';
import 'package:flick/providers/uac2_provider.dart';
import 'package:flick/providers/update_check_provider.dart';
import 'package:flick/services/app_preferences_service.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/services/uac2_preferences_service.dart';

const _song = Song(
  id: 'track',
  title: 'Track',
  artist: 'Artist',
  duration: Duration(minutes: 3),
  fileType: 'FLAC',
);

class _EmptyHistoryRepository implements RecentlyPlayedRepository {
  @override
  Future<List<RecentlyPlayedEntry>> getRecentHistory({int limit = 50}) async =>
      const [];

  @override
  Future<Map<ListeningRecapPeriod, ListeningRecap>> getListeningRecaps({
    Iterable<ListeningRecapPeriod>? periods,
    DateTime? now,
  }) async => const {};

  @override
  Stream<void> watchHistory() => const Stream<void>.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePlayer extends Fake implements PlayerService {}

class _EmptySongs extends SongsNotifier {
  @override
  Future<SongsState> build() async => SongsState();
}

class _EmptyFavorites extends FavoritesNotifier {
  @override
  Future<FavoritesState> build() async =>
      const FavoritesState(favoriteIds: {}, isLoading: false);
}

class _EmptyPlaylists extends PlaylistsNotifier {
  @override
  Future<PlaylistsState> build() async =>
      const PlaylistsState(playlists: [], isLoading: false);
}

class _OfflineUpdates extends UpdateCheckNotifier {
  @override
  UpdateCheckState build() => const UpdateCheckState();
}

class _TestPreferences extends AppPreferencesNotifier {
  @override
  AppPreferences build() => const AppPreferences(animationsEnabled: false);
}

Future<void> _pumpMenu(WidgetTester tester, {Song? currentSong}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(430, 900);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentSongProvider.overrideWithValue(currentSong),
        appPreferencesProvider.overrideWith(_TestPreferences.new),
        songsProvider.overrideWith(_EmptySongs.new),
        favoritesProvider.overrideWith(_EmptyFavorites.new),
        playlistsProvider.overrideWith(_EmptyPlaylists.new),
        updateCheckProvider.overrideWith(_OfflineUpdates.new),
        audioEnginePreferenceProvider.overrideWith(
          (ref) async => AudioEnginePreference.exoPlayer,
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        locale: kFallbackLocale,
        supportedLocales: kSupportedLocales,
        localizationsDelegates: kAppLocalizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(
          body: MenuScreen(
            recentlyPlayedRepository: _EmptyHistoryRepository(),
            playerService: _FakePlayer(),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('shows the hero when no track is active', (tester) async {
    final copy = lookupFlickLocalizations(kFallbackLocale);
    await _pumpMenu(tester);

    expect(find.text(copy.startBuildingYourHome), findsOneWidget);
    expect(find.text(copy.openLibrary), findsOneWidget);
  });

  testWidgets('hides the redundant Home hero while a track is active', (
    tester,
  ) async {
    final copy = lookupFlickLocalizations(kFallbackLocale);
    await _pumpMenu(tester, currentSong: _song);

    expect(find.text(copy.nowPlaying), findsNothing);
    expect(find.text(copy.openPlayer), findsNothing);
    expect(find.text(copy.startBuildingYourHome), findsNothing);
  });
}
