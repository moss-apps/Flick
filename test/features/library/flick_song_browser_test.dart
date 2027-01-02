import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/data/database.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/features/genres/screens/genres_screen.dart';
import 'package:flick/features/library/widgets/flick_song_browser.dart';
import 'package:flick/features/library/widgets/flick_song_list_tile.dart';
import 'package:flick/features/settings/screens/network_server_browse_screen.dart';
import 'package:flick/features/songs/widgets/song_card.dart';
import 'package:flick/features/songs/widgets/song_fast_index_overlay.dart';
import 'package:flick/features/songs/widgets/song_grid_tile.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/models/library_source.dart';
import 'package:flick/models/song.dart';
import 'package:flick/models/song_view_mode.dart';
import 'package:flick/providers/providers.dart';
import 'package:flick/services/app_preferences_service.dart';
import 'package:flick/services/sources/network_browse.dart';
import 'package:flick/widgets/common/glass_bottom_sheet.dart';

const _songs = [
  Song(
    id: 'song-1',
    title: 'Alpha',
    artist: 'Artist',
    album: 'Album',
    duration: Duration(minutes: 3),
    fileType: 'FLAC',
  ),
  Song(
    id: 'song-2',
    title: 'Beta',
    artist: 'Artist',
    duration: Duration(minutes: 4),
    fileType: 'MP3',
  ),
  Song(
    id: 'song-3',
    title: 'Gamma',
    artist: 'Other Artist',
    duration: Duration(minutes: 5),
    fileType: 'WAV',
  ),
];

class _TestPreferences extends AppPreferencesNotifier {
  _TestPreferences({this.fastIndexEnabled = false});

  final bool fastIndexEnabled;

  @override
  AppPreferences build() => AppPreferences(
    fastIndexEnabled: fastIndexEnabled,
    fastIndexTimeoutSeconds: 0,
    swipeActionsEnabled: false,
    orbitShowPath: false,
    orbitShowGlow: false,
  );
}

class _TestViewMode extends SongsViewModeNotifier {
  _TestViewMode(this._mode);

  SongViewMode _mode;

  @override
  SongViewMode build() => _mode;

  void select(SongViewMode mode) {
    _mode = mode;
    state = mode;
  }
}

class _FakePlayer extends PlayerNotifier {
  final List<Song> played = [];

  @override
  PlayerState build() => const PlayerState();

  @override
  Future<void> play(
    Song song, {
    List<Song>? playlist,
    PlaybackContext? context,
  }) async {
    played.add(song);
  }

  @override
  Future<int> addToQueue(Song song) async => 0;

  @override
  Future<void> removeFromQueue(int index) async {}
}

class _FakeRepository implements SongRepository {
  _FakeRepository({this.remoteSongs = const [], this.genres = const []});

  final List<Song> remoteSongs;
  final List<GenreGroup> genres;

  @override
  Future<List<Song>> getSongsForRemoteServer(
    int remoteServerId, {
    bool includeHidden = false,
  }) async => remoteSongs;

  @override
  Future<List<GenreGroup>> getGenreGroups({
    LibrarySource source = const AllMusic(),
  }) async => genres;

  @override
  Future<List<Song>> getSongsForSource(LibrarySource source) async => _songs;

  @override
  Future<List<Song>> getAllSongs({bool includeHidden = false}) async => _songs;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSync extends NetworkSyncCoordinator {
  @override
  NetworkSyncState build() => const NetworkSyncState();

  @override
  Future<NetworkSyncScopeEntity?> getScope(int serverId) async => null;
}

class _FakeBrowse implements NetworkBrowseService {
  _FakeBrowse(this.items, {this.children = const {}});

  final List<NetworkBrowseItem> items;
  final Map<String, List<NetworkBrowseItem>> children;

  @override
  String get protocol => 'webdav';

  @override
  Future<NetworkBrowseCapabilities> browseCapabilities(server) async =>
      const NetworkBrowseCapabilities(
        supportsRemoteBrowsing: true,
        supportsSelectiveSync: true,
      );

  @override
  Future<NetworkBrowsePage> browse(
    server, {
    String? parentId,
    String? cursor,
    int limit = 100,
  }) async => NetworkBrowsePage(
    items: parentId == null ? items : (children[parentId] ?? items),
  );
}

Widget _host({
  required Widget child,
  required SongViewMode mode,
  SongRepository? repository,
  NetworkSyncCoordinator Function()? sync,
  PlayerNotifier Function()? player,
  bool fastIndexEnabled = false,
  double shellBottomPadding = 0,
}) => ProviderScope(
  overrides: [
    appPreferencesProvider.overrideWith(
      () => _TestPreferences(fastIndexEnabled: fastIndexEnabled),
    ),
    songsViewModeProvider.overrideWith(() => _TestViewMode(mode)),
    songRepositoryProvider.overrideWithValue(repository ?? _FakeRepository()),
    networkSyncProvider.overrideWith(sync ?? _FakeSync.new),
    libraryChangeRevisionProvider.overrideWith((ref) => const Stream.empty()),
    if (player != null) playerProvider.overrideWith(player),
  ],
  child: MaterialApp(
    theme: AppTheme.darkTheme,
    locale: kFallbackLocale,
    supportedLocales: kSupportedLocales,
    localizationsDelegates: kAppLocalizationsDelegates,
    builder: (context, child) {
      final media = MediaQuery.of(context);
      if (shellBottomPadding == 0) return child!;
      return MediaQuery(
        data: media.copyWith(
          padding: media.padding.copyWith(bottom: shellBottomPadding),
          viewPadding: media.viewPadding.copyWith(bottom: shellBottomPadding),
        ),
        child: child!,
      );
    },
    home: Scaffold(body: child),
  ),
);

void main() {
  testWidgets('shared browser follows the selected list/orbit mode', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final played = <Song>[];
    await tester.pumpWidget(
      _host(
        mode: SongViewMode.list,
        child: FlickSongBrowser(
          entries: [
            for (final song in _songs) FlickSongBrowserEntry(song: song),
          ],
          onPlay: (song, songs, index) async => played.add(song),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(FlickSongListTile), findsNWidgets(3));
    expect(find.byType(SongCard), findsNothing);
    await tester.tap(find.text('Alpha'));
    await tester.pump();
    expect(played.map((song) => song.id), ['song-1']);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(FlickSongBrowser)),
    );
    (container.read(songsViewModeProvider.notifier) as _TestViewMode).select(
      SongViewMode.orbit,
    );
    await tester.pumpAndSettle();

    expect(find.byType(SongCard), findsWidgets);
    expect(find.byType(FlickSongListTile), findsNothing);
    await tester.tap(
      find.byWidgetPredicate(
        (widget) => widget is SongCard && widget.isSelected,
      ),
    );
    await tester.pumpAndSettle();
    expect(played.length, greaterThan(1));
  });

  testWidgets('shared browser renders individual-song grid and plays taps', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final played = <Song>[];
    await tester.pumpWidget(
      _host(
        mode: SongViewMode.grid,
        child: FlickSongBrowser(
          entries: [
            for (final song in _songs) FlickSongBrowserEntry(song: song),
          ],
          onPlay: (song, songs, index) async => played.add(song),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(FlickSongGridTile), findsNWidgets(3));
    expect(find.byType(FlickSongListTile), findsNothing);
    final grid = tester.widget<GridView>(find.byType(GridView));
    final delegate =
        grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 3);

    await tester.tap(find.text('Alpha'));
    await tester.pump();
    expect(played.map((song) => song.id), ['song-1']);
  });

  testWidgets('grid mode honors remote entry icons, selection and trailing', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    var toggled = 0;
    await tester.pumpWidget(
      _host(
        mode: SongViewMode.grid,
        child: FlickSongBrowser(
          entries: [
            FlickSongBrowserEntry(
              song: _songs.first,
              subtitle: 'Remote folder',
              leadingIcon: Icons.folder,
              selectable: true,
              onToggleSelection: () => toggled++,
              trailing: Checkbox(value: false, onChanged: (_) {}),
            ),
          ],
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(FlickSongGridTile), findsOneWidget);
    expect(find.byIcon(Icons.folder), findsOneWidget);
    expect(find.text('Remote folder'), findsOneWidget);
    expect(find.byType(Checkbox), findsOneWidget);
    await tester.longPress(find.byType(FlickSongGridTile));
    await tester.pump();
    expect(toggled, 1);
  });

  testWidgets('unsynced remote entries browse/select without playback', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    var browsed = 0;
    var selected = false;
    var tappedTrack = 0;
    final played = <Song>[];
    final remoteSongs = [
      Song(
        id: 'remote:1:folder',
        title: 'Music',
        artist: 'Library',
        duration: Duration.zero,
        fileType: 'folder',
        sourceType: 'webdav',
        remoteServerId: 1,
        remoteId: 'folder',
      ),
      Song(
        id: 'remote:1:track',
        title: 'Remote Track',
        artist: 'Artist',
        duration: const Duration(minutes: 3),
        fileType: 'FLAC',
        sourceType: 'webdav',
        remoteServerId: 1,
        remoteId: 'track',
      ),
    ];
    Widget buildBrowser() => FlickSongBrowser(
      entries: [
        FlickSongBrowserEntry(
          song: remoteSongs[0],
          subtitle: 'Folder',
          leadingIcon: Icons.folder,
          selectable: true,
          selected: selected,
          allowSwipe: false,
          onTap: () => browsed++,
          onToggleSelection: () => selected = !selected,
          trailing: Checkbox(
            value: selected,
            onChanged: (_) => selected = !selected,
          ),
        ),
        FlickSongBrowserEntry(
          song: remoteSongs[1],
          subtitle: 'Artist',
          allowSwipe: false,
          onTap: () => tappedTrack++,
        ),
      ],
      swipeActionsEnabled: false,
      enableSongActions: false,
      onPlay: (song, songs, index) async => played.add(song),
    );

    await tester.pumpWidget(
      _host(mode: SongViewMode.list, child: buildBrowser()),
    );
    await tester.pump();
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    expect(selected, isTrue);

    await tester.tap(find.text('Remote Track'));
    await tester.pump();
    expect(tappedTrack, 1);
    expect(played, isEmpty);

    await tester.tap(find.text('Music'));
    await tester.pump();
    expect(browsed, 1);
    expect(played, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shared browser fast index jumps past the first fifty rows', (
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
          duration: const Duration(minutes: 3),
          fileType: 'FLAC',
        ),
      for (var i = 0; i < 10; i++)
        Song(
          id: 'j-$i',
          title: 'J Track $i',
          artist: 'J Artist',
          duration: const Duration(minutes: 3),
          fileType: 'FLAC',
        ),
    ];
    await tester.pumpWidget(
      _host(
        mode: SongViewMode.list,
        fastIndexEnabled: true,
        child: FlickSongBrowser(
          entries: [
            for (final song in songs) FlickSongBrowserEntry(song: song),
          ],
        ),
      ),
    );
    await tester.pump();

    expect(find.text('A Track 0'), findsOneWidget);
    expect(find.text('J Track 0'), findsNothing);

    final rail = find.byType(SongFastIndexOverlay);
    await tester.tap(find.descendant(of: rail, matching: find.text('J')));
    await tester.pumpAndSettle();

    expect(find.text('J Track 0'), findsOneWidget);
    expect(find.text('A Track 0'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('genre detail uses the shared list/orbit browser', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    late _FakePlayer player;
    await tester.pumpWidget(
      _host(
        mode: SongViewMode.list,
        shellBottomPadding: 150,
        repository: _FakeRepository(
          genres: [GenreGroup(name: 'Jazz', songs: _songs)],
        ),
        player: () => player = _FakePlayer(),
        child: const GenresScreen(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jazz'));
    await tester.pumpAndSettle();

    expect(find.byType(FlickSongBrowser), findsOneWidget);
    expect(find.byType(FlickSongListTile), findsNWidgets(3));
    expect(tester.getBottomLeft(find.byType(FlickSongBrowser)).dy, 900);
    final genreList = tester.widget<ListView>(
      find.descendant(
        of: find.byType(FlickSongBrowser),
        matching: find.byType(ListView),
      ),
    );
    expect(
      (genreList.padding! as EdgeInsets).bottom,
      greaterThanOrEqualTo(150),
    );
    await tester.tap(find.text('Play'));
    await tester.pump();
    expect(player.played.single.id, 'song-1');

    final container = ProviderScope.containerOf(
      tester.element(find.byType(FlickSongBrowser)),
    );
    (container.read(songsViewModeProvider.notifier) as _TestViewMode).select(
      SongViewMode.orbit,
    );
    await tester.pumpAndSettle();
    expect(find.byType(SongCard), findsWidgets);
    expect(find.byType(FlickSongListTile), findsNothing);
  });

  testWidgets(
    'server browser honors list/orbit and keeps remote tracks browse-only',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(430, 900);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final player = _FakePlayer();
      final server = NetworkServerEntity()
        ..id = 7
        ..label = 'Home NAS'
        ..protocol = 'webdav'
        ..baseUrl = 'https://dav.example.com/music';
      final remoteItems = [
        const NetworkBrowseItem(
          id: 'music',
          name: 'Music',
          type: NetworkBrowseItemType.library,
          canBrowse: true,
          selectableRootId: 'music',
        ),
        const NetworkBrowseItem(
          id: 'remote-track',
          name: 'Remote Track',
          type: NetworkBrowseItemType.track,
          artist: 'Remote Artist',
          durationMs: 180000,
        ),
      ];
      await tester.pumpWidget(
        _host(
          mode: SongViewMode.list,
          shellBottomPadding: 150,
          repository: _FakeRepository(remoteSongs: [_songs.first]),
          player: () => player,
          child: NetworkServerBrowseScreen(
            server: server,
            browseServiceOverride: _FakeBrowse(remoteItems),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FlickSongBrowser), findsOneWidget);
      expect(find.byType(FlickSongListTile), findsOneWidget);
      expect(find.text('Alpha'), findsOneWidget);
      expect(tester.getBottomLeft(find.byType(FlickSongBrowser)).dy, 900);
      final serverList = tester.widget<ListView>(
        find.descendant(
          of: find.byType(FlickSongBrowser),
          matching: find.byType(ListView),
        ),
      );
      expect(
        (serverList.padding! as EdgeInsets).bottom,
        greaterThanOrEqualTo(150),
      );

      final container = ProviderScope.containerOf(
        tester.element(find.byType(FlickSongBrowser)),
      );
      (container.read(songsViewModeProvider.notifier) as _TestViewMode).select(
        SongViewMode.orbit,
      );
      await tester.pumpAndSettle();
      expect(find.byType(SongCard), findsWidgets);

      await tester.tap(find.text('On server'));
      await tester.pumpAndSettle();
      expect(find.text('Music'), findsOneWidget);
      expect(find.text('Remote Track'), findsOneWidget);
      expect(find.byType(SongCard), findsWidgets);
      expect(
        find.widgetWithText(OutlinedButton, 'Choose what to sync'),
        findsNothing,
      );
      expect(find.byTooltip('Choose what to sync'), findsOneWidget);

      (container.read(songsViewModeProvider.notifier) as _TestViewMode).select(
        SongViewMode.list,
      );
      await tester.pumpAndSettle();
      expect(find.byType(Checkbox), findsOneWidget);
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      expect(find.text('1 selected'), findsOneWidget);

      await tester.tap(find.text('Remote Track'));
      await tester.pump();
      expect(player.played, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'server browser scope sheet is shared style and folder back has no crumb row',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(430, 900);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final server = NetworkServerEntity()
        ..id = 8
        ..label = 'Home NAS'
        ..protocol = 'webdav'
        ..baseUrl = 'https://dav.example.com/music';
      final browse = _FakeBrowse(
        const [
          NetworkBrowseItem(
            id: 'music',
            name: 'Music',
            type: NetworkBrowseItemType.library,
            canBrowse: true,
            selectableRootId: 'music',
          ),
        ],
        children: const {
          'music': [
            NetworkBrowseItem(
              id: 'child-track',
              name: 'Child Track',
              type: NetworkBrowseItemType.track,
              artist: 'Remote Artist',
              durationMs: 120000,
            ),
          ],
        },
      );
      await tester.pumpWidget(
        _host(
          mode: SongViewMode.list,
          child: NetworkServerBrowseScreen(
            server: server,
            browseServiceOverride: browse,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('On server'));
      await tester.pumpAndSettle();
      expect(find.text('Music'), findsOneWidget);
      expect(
        find.widgetWithText(OutlinedButton, 'Choose what to sync'),
        findsNothing,
      );

      await tester.tap(find.byTooltip('Choose what to sync'));
      await tester.pumpAndSettle();
      expect(find.byType(AppBottomSheetSurface), findsOneWidget);
      expect(find.byType(GlassBottomSheet), findsOneWidget);
      expect(find.text('Entire server'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(AppBottomSheetSurface), findsNothing);

      await tester.tap(find.text('Music'));
      await tester.pumpAndSettle();
      expect(find.text('Child Track'), findsOneWidget);
      expect(find.text('Music'), findsNothing);

      await tester.tap(find.byIcon(LucideIcons.chevronLeft).first);
      await tester.pumpAndSettle();
      expect(find.text('Music'), findsOneWidget);
      expect(find.text('Child Track'), findsNothing);
      expect(find.byType(NetworkServerBrowseScreen), findsOneWidget);
    },
  );
}
