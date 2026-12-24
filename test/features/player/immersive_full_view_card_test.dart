import 'package:flick/core/utils/duration_format.dart';
import 'package:flick/features/player/widgets/adaptive_player_layout.dart';
import 'package:flick/features/player/widgets/song_stage.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/models/album_color_mode.dart';
import 'package:flick/models/player_layout_profile.dart';
import 'package:flick/models/player_screen_mode.dart';
import 'package:flick/models/song.dart';
import 'package:flick/providers/uac2_provider.dart';
import 'package:flick/services/lyrics_service.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/widgets/common/cached_image_widget.dart';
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
  id: 'super-shy',
  title: 'Super Shy',
  artist: 'NewJeans',
  album: 'Get Up',
  duration: Duration(minutes: 2, seconds: 34),
  fileType: 'FLAC',
);

Widget _harness({
  required PlayerLayoutProfile profile,
  bool adaptiveMetrics = false,
  void Function(Song song)? onArtistTap,
  void Function(Song song)? onAlbumTap,
}) {
  final stage = SongStage(
    song: _song,
    lyricsMode: false,
    visualizationMode: false,
    immersiveFullView: true,
    playerScreenMode: PlayerScreenMode.immersive,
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
  return ProviderScope(
    overrides: [uac2BitPerfectIndicatorProvider.overrideWithValue(false)],
    child: MaterialApp(
      locale: kFallbackLocale,
      supportedLocales: kSupportedLocales,
      localizationsDelegates: kAppLocalizationsDelegates,
      home: MediaQuery(
        data: const MediaQueryData(size: Size(360, 760)),
        child: Scaffold(
          body: SizedBox(
            width: 360,
            height: 760,
            child: adaptiveMetrics
                ? PlayerLayoutMetrics(size: const Size(360, 760), child: stage)
                : stage,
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

  void configureView(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  for (final adaptive in [false, true]) {
    final modeLabel = adaptive ? 'adaptive' : 'default';

    testWidgets('$modeLabel maximized card uses dedicated metadata defaults', (
      tester,
    ) async {
      configureView(tester);
      var artistTaps = 0;
      await tester.pumpWidget(
        _harness(
          profile: const PlayerLayoutProfile(showAlbum: true),
          adaptiveMetrics: adaptive,
          onArtistTap: (_) => artistTaps++,
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(tester.takeException(), isNull);
      expect(find.text('Super Shy'), findsOneWidget);
      expect(find.text('NewJeans'), findsOneWidget);
      expect(find.text('Get Up'), findsNothing);

      final title = tester.widget<Text>(find.text('Super Shy'));
      final artist = tester.widget<Text>(find.text('NewJeans'));
      expect(title.textAlign, TextAlign.left);
      expect(artist.textAlign, TextAlign.left);

      final titleRect = tester.getRect(find.text('Super Shy'));
      final artistRect = tester.getRect(find.text('NewJeans'));
      expect(titleRect.top, lessThan(artistRect.top));
      expect(artistRect.top - titleRect.bottom, lessThan(12));

      await tester.tap(find.text('NewJeans'));
      await tester.pump();
      expect(artistTaps, 1);
    });

    testWidgets(
      '$modeLabel maximized card ignores regular metadata customization',
      (tester) async {
        configureView(tester);
        await tester.pumpWidget(
          _harness(
            profile: PlayerLayoutProfile.defaultsFor(
              PlayerScreenMode.immersive,
            ),
            adaptiveMetrics: adaptive,
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        final baselineTitle = tester.widget<Text>(find.text('Super Shy'));
        final baselineArtist = tester.widget<Text>(find.text('NewJeans'));
        final baselineTitleRect = tester.getRect(find.text('Super Shy'));
        final baselineArtistRect = tester.getRect(find.text('NewJeans'));
        final baselineArtRect = tester.getRect(find.byType(CachedImageWidget));

        await tester.pumpWidget(
          _harness(
            profile: const PlayerLayoutProfile(
              showTitle: false,
              showArtist: false,
              showAlbum: true,
              titleScale: 1.75,
              artistScale: 1.75,
              albumScale: 1.5,
              titleAlignment: PlayerTextAlignment.center,
              artistAlignment: PlayerTextAlignment.right,
              albumAlignment: PlayerTextAlignment.center,
              titleTopSpacing: 32,
              artistTopSpacing: 32,
              albumTopSpacing: 32,
            ),
            adaptiveMetrics: adaptive,
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        expect(tester.takeException(), isNull);
        expect(find.text('Super Shy'), findsOneWidget);
        expect(find.text('NewJeans'), findsOneWidget);
        expect(find.text('Get Up'), findsNothing);

        final title = tester.widget<Text>(find.text('Super Shy'));
        final artist = tester.widget<Text>(find.text('NewJeans'));
        expect(title.textAlign, TextAlign.left);
        expect(title.style?.fontSize, baselineTitle.style?.fontSize);
        expect(artist.textAlign, TextAlign.left);
        expect(artist.style?.fontSize, baselineArtist.style?.fontSize);
        expect(tester.getRect(find.text('Super Shy')), baselineTitleRect);
        expect(tester.getRect(find.text('NewJeans')), baselineArtistRect);
        expect(tester.getRect(find.byType(CachedImageWidget)), baselineArtRect);
      },
    );
  }

  testWidgets('maximized card keeps its dedicated size slider', (tester) async {
    configureView(tester);
    await tester.pumpWidget(_harness(profile: const PlayerLayoutProfile()));
    await tester.pump(const Duration(milliseconds: 300));
    final baselineArt = tester.getRect(find.byType(CachedImageWidget));

    await tester.pumpWidget(
      _harness(
        profile: const PlayerLayoutProfile(
          immersiveFullViewScale: 1.4,
          titleScale: 0.5,
          artistScale: 0.5,
          showTitle: false,
          showAlbum: true,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
    expect(find.text('Super Shy'), findsOneWidget);
    expect(find.text('Get Up'), findsNothing);
    final scaledArt = tester.getRect(find.byType(CachedImageWidget));
    expect(scaledArt.width, greaterThan(baselineArt.width));
  });
}
