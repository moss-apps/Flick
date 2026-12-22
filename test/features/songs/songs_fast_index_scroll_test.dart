import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/features/songs/screens/songs_screen.dart';
import 'package:flick/features/songs/widgets/song_fast_index_overlay.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/models/nav_bar_config.dart';
import 'package:flick/models/song.dart';
import 'package:flick/models/song_view_mode.dart';
import 'package:flick/providers/providers.dart';
import 'package:flick/services/app_preferences_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _ScrollSongs extends SongsNotifier {
  _ScrollSongs(this._songs);

  final List<Song> _songs;

  @override
  Future<SongsState> build() async =>
      SongsState(songs: _songs, sortOption: SongSortOption.albumArtist);
}

class _ScrollPreferences extends AppPreferencesNotifier {
  @override
  AppPreferences build() => const AppPreferences(
    fastIndexEnabled: true,
    fastIndexTimeoutSeconds: 0,
    swipeActionsEnabled: false,
    orbitShowPath: false,
    orbitShowGlow: false,
  );
}

class _ListMode extends SongsViewModeNotifier {
  @override
  SongViewMode build() => SongViewMode.list;
}

class _NavBarWithoutSearch extends NavBarConfigNotifier {
  @override
  NavBarConfig build() => const NavBarConfig(
    enabledButtons: [
      NavBarButton.menu,
      NavBarButton.songs,
      NavBarButton.settings,
    ],
  );
}

void main() {
  testWidgets('fast index jumps past the first fifty songs in list mode', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final songs = [
      for (var i = 0; i < 60; i++)
        Song(
          id: 'a-$i',
          title: 'A Track $i',
          artist: 'A Artist',
          albumArtist: 'A Artist',
          duration: const Duration(minutes: 3),
          fileType: 'FLAC',
        ),
      for (var i = 0; i < 20; i++)
        Song(
          id: 'j-$i',
          title: 'J Track $i',
          artist: 'J Artist',
          albumArtist: 'J Artist',
          duration: const Duration(minutes: 3),
          fileType: 'FLAC',
        ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          songsProvider.overrideWith(() => _ScrollSongs(songs)),
          appPreferencesProvider.overrideWith(_ScrollPreferences.new),
          songsViewModeProvider.overrideWith(_ListMode.new),
          navBarConfigProvider.overrideWith(_NavBarWithoutSearch.new),
          currentSongProvider.overrideWith((ref) => null),
          isCastingProvider.overrideWith((ref) => false),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          locale: kFallbackLocale,
          supportedLocales: kSupportedLocales,
          localizationsDelegates: kAppLocalizationsDelegates,
          home: const Scaffold(body: SongsScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('A Track 0'), findsOneWidget);
    expect(find.text('J Track 0'), findsNothing);

    final rail = find.byType(SongFastIndexOverlay);
    expect(rail, findsOneWidget);
    await tester.tap(find.descendant(of: rail, matching: find.text('J')));
    await tester.pumpAndSettle();

    expect(find.text('J Track 0'), findsOneWidget);
    expect(find.text('A Track 0'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
