import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/features/player/widgets/player_controls.dart';
import 'package:flick/features/player/widgets/player_layout_profile_preview.dart';
import 'package:flick/features/player/widgets/player_layout_sheet.dart';
import 'package:flick/features/player/widgets/song_metadata_sheet.dart';
import 'package:flick/features/player/widgets/speed_bottom_sheet.dart';
import 'package:flick/features/player/widgets/pitch_bottom_sheet.dart';
import 'package:flick/features/player/widgets/sleep_timer_bottom_sheet.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/models/player_layout_profile.dart';
import 'package:flick/models/player_screen_mode.dart';
import 'package:flick/models/song.dart';
import 'package:flick/providers/player_provider.dart';
import 'package:flick/services/player_service.dart';

class _Player extends Fake implements PlayerService {
  @override
  final currentSongNotifier = ValueNotifier<Song?>(null);
  @override
  final playbackSpeedNotifier = ValueNotifier(1.0);
  @override
  final pitchSemitonesNotifier = ValueNotifier(0.0);
  @override
  final sleepTimerRemainingNotifier = ValueNotifier<Duration?>(null);

  @override
  Future<void> setPlaybackSpeed(double value) async =>
      playbackSpeedNotifier.value = value;
  @override
  Future<void> setPitchSemitones(double value) async =>
      pitchSemitonesNotifier.value = value;
  @override
  void setSleepTimer(Duration duration) =>
      sleepTimerRemainingNotifier.value = duration;
  @override
  void cancelSleepTimer() => sleepTimerRemainingNotifier.value = null;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => LocaleController.instance.bindLocale(kFallbackLocale));

  Widget host(Widget child, Locale locale, double scale) => ProviderScope(
    overrides: [currentSongProvider.overrideWithValue(null)],
    child: MaterialApp(
      theme: AppTheme.darkTheme,
      locale: locale,
      supportedLocales: kSupportedLocales,
      localizationsDelegates: kAppLocalizationsDelegates,
      builder: (context, child) {
        LocaleController.instance.bind(AppLocalizations.of(context));
        return MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        );
      },
      home: Scaffold(body: child),
    ),
  );

  for (final locale in kSupportedLocales) {
    for (final size in const [Size(640, 320), Size(1280, 800)]) {
      testWidgets('layout editor uses landscape columns at $size $locale', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          host(
            PlayerLayoutSheet(
              playerService: _Player(),
              initialMode: PlayerScreenMode.immersive,
              onModeChanged: (_) async {},
              song: null,
            ),
            locale,
            2,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final text = lookupFlickLocalizations(
          locale == kFilipinoLocale ? kFallbackLocale : locale,
        );
        final artwork = tester.getRect(find.text(text.artworkCard).first);
        expect(find.text(text.fullscreen), findsNothing);
        final fullscreen = tester.getRect(find.byTooltip(text.fullscreen));
        expect(artwork.left, greaterThan(fullscreen.right));
      });
    }
  }

  for (final mode in [
    PlayerScreenMode.immersive,
    PlayerScreenMode.artworkCard,
  ]) {
    testWidgets('$mode portrait preview has one fullscreen action', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          Scaffold(
            body: SizedBox(
              width: 320,
              child: PlayerLayoutPreviewTile(
                mode: mode,
                orientation: PlayerLayoutOrientation.portrait,
                profile: const PlayerLayoutProfile(),
              ),
            ),
          ),
          kFallbackLocale,
          1,
        ),
      );
      await tester.pumpAndSettle();
      final preview = find.byType(PlayerLayoutProfilePreview);
      final caption = find.text('${l10n.samplePreview} · ${l10n.portrait}');
      expect(tester.getCenter(caption).dx, tester.getCenter(preview).dx);
      expect(find.byIcon(Icons.open_in_full_rounded), findsOneWidget);
      expect(find.byType(PlaybackTimeLabels), findsOneWidget);
      for (final target in [find.byTooltip(l10n.fullscreen), preview]) {
        // The preview body ignores pointers so the tile's tap target handles it.
        await tester.tap(target, warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(find.byType(AppBar), findsOneWidget);
        expect(find.byType(PlaybackTimeLabels), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    });
  }

  testWidgets('landscape preview follows artwork side and lyrics target', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      host(
        PlayerLayoutSheet(
          playerService: _Player(),
          initialMode: PlayerScreenMode.immersive,
          onModeChanged: (_) async {},
          song: null,
        ),
        kFallbackLocale,
        1,
      ),
    );
    await tester.pumpAndSettle();

    final preview = find.byType(PlayerLayoutProfilePreview);
    final title = find.descendant(
      of: preview,
      matching: find.text(l10n.layoutPreviewSongTitle),
    );
    final lyrics = find.descendant(
      of: preview,
      matching: find.text(l10n.lyrics),
    );
    final artworkLeft = find
        .widgetWithText(ChoiceChip, l10n.playerPaneLeft)
        .first;
    final artworkRight = find
        .widgetWithText(ChoiceChip, l10n.playerPaneRight)
        .first;
    final lyricsOnArt = find.widgetWithText(ChoiceChip, l10n.lyricsOnAlbumArt);
    final lyricsOnInfo = find.widgetWithText(ChoiceChip, l10n.lyricsOnSongInfo);
    final toggle = find.byTooltip(l10n.lyricsPreview);

    Future<void> choose(Finder chip) async {
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();
    }

    expect(
      tester.getCenter(title).dx,
      greaterThan(tester.getCenter(preview).dx),
    );
    expect(lyrics, findsNothing);
    await choose(artworkRight);
    expect(tester.getCenter(title).dx, lessThan(tester.getCenter(preview).dx));

    await choose(lyricsOnArt);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(title, findsOneWidget);
    expect(
      tester.getCenter(lyrics).dx,
      greaterThan(tester.getCenter(preview).dx),
    );
    expect(tester.getCenter(title).dx, lessThan(tester.getCenter(preview).dx));

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(lyrics, findsNothing);
    expect(tester.getCenter(title).dx, lessThan(tester.getCenter(preview).dx));

    // Replacing song info keeps the artwork on its side and puts the lyrics
    // in the controls pane opposite it.
    await choose(artworkLeft);
    await choose(lyricsOnInfo);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(title, findsNothing);
    expect(
      tester.getCenter(lyrics).dx,
      greaterThan(tester.getCenter(preview).dx),
    );

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(lyrics, findsNothing);
    expect(
      tester.getCenter(title).dx,
      greaterThan(tester.getCenter(preview).dx),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('short landscape utility sheets remain scrollable at 2x text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(640, 320);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final service = _Player();
    for (final child in [
      SpeedBottomSheet(playerService: service),
      PitchBottomSheet(playerService: service),
      SleepTimerBottomSheet(playerService: service),
      const SongMetadataSheet(
        song: Song(
          id: 'test',
          title: 'A long song title',
          artist: 'A long artist name',
          album: 'A long album name',
          duration: Duration(minutes: 4),
          fileType: 'FLAC',
        ),
      ),
    ]) {
      await tester.pumpWidget(host(child, kFallbackLocale, 2));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '${child.runtimeType}');
      // Do not drag across a slider: its end callback deliberately closes the
      // modal in production, while this fixture hosts each surface directly.
      final scroll = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      scroll.position.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
