import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/core/utils/album_grid_layout.dart';
import 'package:flick/features/songs/screens/songs_screen.dart';
import 'package:flick/features/songs/widgets/song_fast_index_overlay.dart';
import 'package:flick/features/songs/widgets/song_grid_tile.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/models/nav_bar_config.dart';
import 'package:flick/models/song.dart';
import 'package:flick/models/song_view_mode.dart';
import 'package:flick/providers/providers.dart';
import 'package:flick/services/app_preferences_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SongGridSongs extends SongsNotifier {
  _SongGridSongs(this.songs);

  final List<Song> songs;

  @override
  Future<SongsState> build() async =>
      SongsState(songs: songs, sortOption: SongSortOption.title);
}

class _SongGridMode extends SongsViewModeNotifier {
  @override
  SongViewMode build() => SongViewMode.grid;
}

class _SongGridPreferences extends AppPreferencesNotifier {
  _SongGridPreferences({this.columns = 3, this.fastIndexEnabled = false});

  final int columns;
  final bool fastIndexEnabled;

  @override
  AppPreferences build() => AppPreferences(
    songGridColumns: columns,
    fastIndexEnabled: fastIndexEnabled,
    fastIndexTimeoutSeconds: 0,
    swipeActionsEnabled: false,
    orbitShowPath: false,
    orbitShowGlow: false,
  );
}

class _SongGridNavBar extends NavBarConfigNotifier {
  @override
  NavBarConfig build() => const NavBarConfig(
    enabledButtons: [
      NavBarButton.menu,
      NavBarButton.songs,
      NavBarButton.settings,
    ],
  );
}

final _songs = [
  for (final (index, (title, artist)) in const [
    ('Alpha Track', 'The Script'),
    (
      'A very long song title that needs an ellipsis',
      'A very long artist name',
    ),
    ('Échos, Ångström & gjpqy', 'Björk'),
    ('很长的歌曲标题用来测试小屏幕', '一位名字很长的艺术家'),
  ].indexed)
    Song(
      id: 'grid-$index',
      title: title,
      artist: artist,
      album: 'Album $index',
      duration: const Duration(minutes: 4),
      fileType: 'FLAC',
    ),
];

Future<void> _pumpGrid(
  WidgetTester tester, {
  required double width,
  required double textScale,
  List<Song>? songs,
  int columns = 3,
  bool fastIndexEnabled = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 900);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        songsProvider.overrideWith(() => _SongGridSongs(songs ?? _songs)),
        appPreferencesProvider.overrideWith(
          () => _SongGridPreferences(
            columns: columns,
            fastIndexEnabled: fastIndexEnabled,
          ),
        ),
        songsViewModeProvider.overrideWith(_SongGridMode.new),
        navBarConfigProvider.overrideWith(_SongGridNavBar.new),
        currentSongProvider.overrideWith((ref) => null),
        isCastingProvider.overrideWith((ref) => false),
      ],
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        locale: kFallbackLocale,
        supportedLocales: kSupportedLocales,
        localizationsDelegates: kAppLocalizationsDelegates,
        localeResolutionCallback: resolveAppLocale,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const Scaffold(body: SongsScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void _expectGridFits(
  WidgetTester tester, {
  required int columns,
  required double width,
  required List<Song> songs,
}) {
  expect(tester.takeException(), isNull);
  final grid = tester.widget<GridView>(find.byType(GridView));
  final delegate =
      grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
  expect(delegate.crossAxisCount, columns);
  final cardWidth = AlbumGridLayout.cardWidth(
    availableWidth: width,
    columns: columns,
  );

  for (final song in songs) {
    final titleFinder = find.text(song.title);
    final artistFinder = find.text(song.artist);
    if (titleFinder.evaluate().isEmpty) continue;
    final tileFinder = find
        .ancestor(of: titleFinder, matching: find.byType(FlickSongGridTile))
        .first;
    final tile = tester.renderObject<RenderBox>(tileFinder);
    final title = tester.renderObject<RenderParagraph>(titleFinder);
    final artist = tester.renderObject<RenderParagraph>(artistFinder);
    final artwork = tester.getSize(
      find.descendant(of: tileFinder, matching: find.byType(AspectRatio)),
    );

    expect(artwork.width, closeTo(cardWidth, 0.01));
    expect(artwork.height, closeTo(artwork.width, 0.01));
    expect(tile.size.height, closeTo(delegate.mainAxisExtent!, 0.01));
    expect(
      title.localToGlobal(Offset.zero, ancestor: tile).dy,
      closeTo(artwork.height + AppConstants.spacingMd, 0.01),
    );
    expect(
      artist.localToGlobal(Offset(0, artist.size.height), ancestor: tile).dy +
          AppConstants.spacingSm,
      lessThanOrEqualTo(tile.size.height + 0.01),
      reason: '${song.title}: artist and bottom padding must fit in the tile',
    );
    for (final finder in [titleFinder, artistFinder]) {
      final text = tester.widget<Text>(finder);
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(
        find.ancestor(of: finder, matching: find.byType(ClipRRect)),
        findsNothing,
        reason: 'rounded clipping must apply to artwork, not metadata',
      );
    }
  }
}

Future<void> _pinchToColumns(WidgetTester tester, int columns) async {
  final gridRect = tester.getRect(find.byType(GridView));
  final center = Offset(gridRect.width / 2, gridRect.top + 50);
  final first = await tester.startGesture(
    center - const Offset(50, 0),
    pointer: 1,
  );
  final second = await tester.startGesture(
    center + const Offset(50, 0),
    pointer: 2,
  );
  final halfDistance = 150 / columns;
  await first.moveTo(center - Offset(halfDistance, 0));
  await second.moveTo(center + Offset(halfDistance, 0));
  await first.up();
  await second.up();
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final family in ['GoogleSansFlex', 'NotoSansSC']) {
      await (FontLoader(family)
            ..addFont(rootBundle.load('assets/fonts/$family-Regular.ttf'))
            ..addFont(rootBundle.load('assets/fonts/$family-Bold.ttf')))
          .load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    await (FontLoader('packages/lucide_icons_flutter/Lucide')..addFont(
          rootBundle.load('packages/lucide_icons_flutter/assets/lucide.ttf'),
        ))
        .load();
  });

  test('SongViewMode grid round-trips its storage value', () {
    expect(SongViewMode.grid.storageValue, 'grid');
    expect(SongViewModeX.fromStorageValue('grid'), SongViewMode.grid);
    expect(SongViewModeX.fromStorageValue('list'), SongViewMode.list);
    expect(SongViewModeX.fromStorageValue(null), SongViewMode.orbit);
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('default 3-column song grid fits at ${scale}x text', (
      tester,
    ) async {
      await _pumpGrid(tester, width: 396, textScale: scale);
      _expectGridFits(tester, columns: 3, width: 396, songs: _songs);
    });
  }

  testWidgets('narrow 360dp screen still fits 3 columns at 2x text', (
    tester,
  ) async {
    await _pumpGrid(tester, width: 360, textScale: 2.0);
    _expectGridFits(tester, columns: 3, width: 360, songs: _songs);
  });

  for (final columns in [1, 4]) {
    testWidgets('$columns-column pinch updates and persists song grid', (
      tester,
    ) async {
      await _pumpGrid(tester, width: 396, textScale: 1.0);
      _expectGridFits(tester, columns: 3, width: 396, songs: _songs);
      await _pinchToColumns(tester, columns);
      _expectGridFits(tester, columns: columns, width: 396, songs: _songs);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('song_grid_columns'), columns);
    });
  }

  testWidgets('saved explicit song columns are used on launch', (tester) async {
    SharedPreferences.setMockInitialValues({
      'song_grid_columns': 4,
      'fast_index_enabled': false,
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(396, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          songsProvider.overrideWith(() => _SongGridSongs(_songs)),
          songsViewModeProvider.overrideWith(_SongGridMode.new),
          navBarConfigProvider.overrideWith(_SongGridNavBar.new),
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
    _expectGridFits(tester, columns: 4, width: 396, songs: _songs);
  });

  testWidgets('fast index jumps by grid row in grid mode', (tester) async {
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
    await _pumpGrid(
      tester,
      width: 430,
      textScale: 1.0,
      songs: songs,
      fastIndexEnabled: true,
    );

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

  testWidgets('grid tiles support selection mode', (tester) async {
    await _pumpGrid(tester, width: 396, textScale: 1.0);
    await tester.tap(find.byIcon(LucideIcons.checkCheck));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alpha Track'));
    await tester.pumpAndSettle();
    expect(find.textContaining('selected'), findsOneWidget);
    final selectedTile = find.ancestor(
      of: find.text('Alpha Track'),
      matching: find.byType(FlickSongGridTile),
    );
    expect(
      find.descendant(
        of: selectedTile,
        matching: find.byIcon(LucideIcons.check),
      ),
      findsOneWidget,
    );
  });
}
