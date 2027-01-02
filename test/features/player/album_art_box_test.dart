import 'dart:async';

import 'package:flick/features/player/widgets/album_art_box.dart';
import 'package:flick/features/player/widgets/artwork_gesture_region.dart';
import 'package:flick/features/player/widgets/cd_player_view.dart';
import 'package:flick/features/player/widgets/motion_art_widget.dart';
import 'package:flick/features/player/widgets/song_stage_carousel.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/models/song.dart';
import 'package:flick/providers/app_preferences_provider.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/widgets/common/animated_album_art.dart';
import 'package:flick/widgets/common/cached_image_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Player extends Fake implements PlayerService {
  @override
  final isPlayingNotifier = ValueNotifier(false);
  @override
  final positionNotifier = ValueNotifier(Duration.zero);
  @override
  final durationNotifier = ValueNotifier(const Duration(minutes: 3));

  bool seeking = false;
  int seekCalls = 0;
  int relativeSeekCalls = 0;
  Duration? lastSeek;
  Duration? lastRelativeSeek;
  Completer<void>? seekGate;

  @override
  void beginInteractiveSeek() => seeking = true;
  @override
  void endInteractiveSeek() => seeking = false;
  @override
  Future<void> seek(Duration position) {
    seekCalls++;
    lastSeek = position;
    return seekGate?.future ?? Future<void>.value();
  }

  @override
  Future<void> seekRelative(Duration delta) {
    relativeSeekCalls++;
    lastRelativeSeek = delta;
    return Future<void>.value();
  }
}

Song _song(String id, {String? album, String? art}) => Song(
  id: id,
  title: 'Track $id',
  artist: 'Artist',
  album: album,
  albumArt: art,
  duration: const Duration(minutes: 3),
  fileType: 'FLAC',
);

Widget _harness({
  required Song song,
  required bool cdMode,
  ValueChanged<bool>? onCdChanged,
  PlayerService? player,
  ValueChanged<bool>? onRotationEnabledChanged,
  bool active = true,
  bool disableAnimations = false,
  VoidCallback? onDoubleTapPrevious,
  VoidCallback? onDoubleTapNext,
  double? gestureWidth,
}) {
  return ProviderScope(
    child: MaterialApp(
      locale: kFallbackLocale,
      supportedLocales: kSupportedLocales,
      localizationsDelegates: kAppLocalizationsDelegates,
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: ArtworkGestureRegion(
            size: 240,
            gestureWidth: gestureWidth,
            active: active,
            playerService: player,
            builder: (feedbackController) => AlbumArtBox(
              song: song,
              size: 240,
              showFrame: false,
              motionArtEnabled: false,
              active: active,
              cdMode: cdMode,
              onCdChanged: onCdChanged,
              playerService: player,
              onRotationEnabledChanged: onRotationEnabledChanged,
              onDoubleTapPrevious: onDoubleTapPrevious,
              onDoubleTapNext: onDoubleTapNext,
              seekFeedbackController: feedbackController,
            ),
          ),
        ),
      ),
    ),
  );
}

double _rotation(WidgetTester tester) => tester
    .widget<Transform>(
      find
          .descendant(
            of: find.byType(CompactDisc),
            matching: find.byType(Transform),
          )
          .first,
    )
    .transform
    .storage[1];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('animated art defaults off and toggles immediately', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      _harness(song: _song('song-1', album: 'Album'), cdMode: false),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(CachedImageWidget), findsOneWidget);
    expect(find.byType(MotionArtView), findsNothing);
    expect(find.byType(AnimatedAlbumArt), findsNothing);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(AlbumArtBox)),
    );
    final notifier = container.read(appPreferencesProvider.notifier);
    await notifier.loaded;
    await notifier.setAnimatedAlbumArt(true);
    await tester.pump();

    expect(find.byType(MotionArtView), findsOneWidget);
    expect(find.byType(AnimatedAlbumArt), findsOneWidget);

    await notifier.setAnimatedAlbumArt(false);
    await tester.pump();

    expect(find.byType(CachedImageWidget), findsOneWidget);
    expect(find.byType(MotionArtView), findsNothing);
    expect(find.byType(AnimatedAlbumArt), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('long press on artwork invokes the lyrics shortcut', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    var longPresses = 0;

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: kFallbackLocale,
          supportedLocales: kSupportedLocales,
          localizationsDelegates: kAppLocalizationsDelegates,
          home: Scaffold(
            body: Center(
              child: AlbumArtBox(
                song: const Song(
                  id: 'song',
                  title: 'Track',
                  artist: 'Artist',
                  duration: Duration(minutes: 3),
                  fileType: 'FLAC',
                ),
                size: 240,
                showFrame: false,
                motionArtEnabled: false,
                onLongPress: () => longPresses++,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    await tester.longPress(find.byType(AlbumArtBox));
    await tester.pump();

    expect(longPresses, 1);
  });

  testWidgets(
    'double-tap requests CD mode, parent drives load, clamp and release',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      bool? requested;

      await tester.pumpWidget(
        _harness(
          song: _song('song-1'),
          cdMode: false,
          onCdChanged: (value) => requested = value,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(CdPlayerView), findsNothing);

      final center = tester.getCenter(find.byType(AlbumArtBox));
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 100));

      expect(requested, isTrue);
      // Controlled contract: no morph until the parent rebuilds with the prop.
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.byType(CdPlayerView), findsNothing);

      await tester.pumpWidget(
        _harness(
          song: _song('song-1'),
          cdMode: true,
          onCdChanged: (value) => requested = value,
        ),
      );
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.byType(CdPlayerView), findsOneWidget);
      expect(tester.widget<CompactDisc>(find.byType(CompactDisc)).clamp, 0);
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.widget<CompactDisc>(find.byType(CompactDisc)).clamp, 1);

      await tester.pumpWidget(
        _harness(
          song: _song('song-1'),
          cdMode: false,
          onCdChanged: (value) => requested = value,
        ),
      );
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.byType(CdPlayerView), findsNothing);
      expect(find.byType(CompactDisc), findsNothing);
    },
  );

  testWidgets(
    'navigate mode maps double-tap thirds to previous/next and center to CD',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'artwork_double_tap_mode': 'navigate_tracks',
      });
      var previous = 0;
      var next = 0;
      var cdRequests = 0;

      await tester.pumpWidget(
        _harness(
          song: _song('song-1'),
          cdMode: true,
          onCdChanged: (_) => cdRequests++,
          onDoubleTapPrevious: () => previous++,
          onDoubleTapNext: () => next++,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      final rect = tester.getRect(
        find.descendant(
          of: find.byType(AlbumArtBox),
          matching: find.byType(RawGestureDetector),
        ),
      );
      Future<void> doubleTapAt(double fraction) async {
        final point = Offset(rect.left + rect.width * fraction, rect.center.dy);
        await tester.tapAt(point);
        await tester.pump(const Duration(milliseconds: 80));
        await tester.tapAt(point);
        await tester.pump(const Duration(milliseconds: 400));
      }

      await doubleTapAt(0.15);
      expect(previous, 1);
      expect(next, 0);
      expect(cdRequests, 0);

      await doubleTapAt(0.85);
      expect(previous, 1);
      expect(next, 1);
      expect(cdRequests, 0);

      await doubleTapAt(0.5);
      expect(previous, 1);
      expect(next, 1);
      expect(cdRequests, 1);
    },
  );

  testWidgets(
    'seek modes double-tap artwork margins and thirds, center toggles CD',
    (tester) async {
      for (final (mode, expected) in [
        ('seek_5_seconds', const Duration(seconds: 5)),
        ('seek_10_seconds', const Duration(seconds: 10)),
      ]) {
        SharedPreferences.setMockInitialValues({
          'artwork_double_tap_mode': mode,
        });
        final player = _Player();
        var cdRequests = 0;

        await tester.pumpWidget(
          _harness(
            song: _song('song-1'),
            cdMode: false,
            player: player,
            gestureWidth: 400,
            onCdChanged: (_) => cdRequests++,
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));

        final art = tester.getRect(find.byType(CdPlayerTransition));
        final row = Rect.fromCenter(
          center: art.center,
          width: 400,
          height: art.height,
        );
        Future<void> doubleTapAt(Offset point) async {
          await tester.tapAt(point);
          await tester.pump(const Duration(milliseconds: 40));
          await tester.tapAt(point);
          await tester.pump(const Duration(milliseconds: 40));
        }

        // Far left margin, outside the cover's square.
        await doubleTapAt(Offset(row.left + 8, row.center.dy));
        expect(player.relativeSeekCalls, 1);
        expect(player.lastRelativeSeek, -expected);
        expect(cdRequests, 0);

        // Far right margin.
        await doubleTapAt(Offset(row.right - 8, row.center.dy));
        expect(player.relativeSeekCalls, 2);
        expect(player.lastRelativeSeek, expected);

        // Left third of the cover itself.
        await doubleTapAt(
          Offset(art.center.dx - art.width * 0.35, art.center.dy),
        );
        expect(player.relativeSeekCalls, 3);
        expect(player.lastRelativeSeek, -expected);

        // Center toggles the CD view instead of seeking.
        await doubleTapAt(art.center);
        expect(player.relativeSeekCalls, 3);
        expect(cdRequests, 1);
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpWidget(const SizedBox.shrink());
      }
    },
  );

  testWidgets('repeated seek double-taps accumulate visual feedback', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'artwork_double_tap_mode': 'seek_10_seconds',
    });
    final player = _Player();
    await tester.pumpWidget(
      _harness(
        song: _song('song-1'),
        cdMode: false,
        player: player,
        gestureWidth: 400,
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final art = tester.getRect(find.byType(CdPlayerTransition));
    final point = Offset(art.center.dx + 200 - 8, art.center.dy);

    Future<void> doubleTap() async {
      await tester.tapAt(point);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(point);
      await tester.pump(const Duration(milliseconds: 400));
    }

    await doubleTap();
    await doubleTap();
    expect(player.relativeSeekCalls, 2);
    expect(player.lastRelativeSeek, const Duration(seconds: 10));
    expect(find.text('20s'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 950));
    expect(find.text('20s'), findsNothing);
  });

  testWidgets('toggle mode leaves expanded artwork margins inert', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    var cdRequests = 0;
    var previous = 0;
    var next = 0;

    await tester.pumpWidget(
      _harness(
        song: _song('song-1'),
        cdMode: false,
        gestureWidth: 400,
        onCdChanged: (_) => cdRequests++,
        onDoubleTapPrevious: () => previous++,
        onDoubleTapNext: () => next++,
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final art = tester.getRect(find.byType(AlbumArtBox));
    final point = Offset(art.left - 8, art.center.dy);
    await tester.tapAt(point);
    await tester.pump(const Duration(milliseconds: 40));
    await tester.tapAt(point);
    await tester.pump(const Duration(milliseconds: 40));

    expect(cdRequests, 0);
    expect(previous, 0);
    expect(next, 0);
  });

  testWidgets('one bounded cover decode target through loading and ejection', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    // A network path keeps a real Image widget in the tree without touching
    // the filesystem; the provider key is what this test inspects.
    final song = Song(
      id: 'song-1',
      title: 'Track song-1',
      artist: 'Artist',
      duration: const Duration(minutes: 3),
      fileType: 'FLAC',
      albumArt: 'https://example.test/art.jpg',
    );

    Set<Object> providers() => tester
        .widgetList<Image>(find.byType(Image))
        .map((widget) => widget.image)
        .where((image) => image is! AssetImage)
        .toSet();

    await tester.pumpWidget(_harness(song: song, cdMode: false));
    await tester.pump(const Duration(milliseconds: 100));

    // Morph to CD: the art box shrinks every frame, but the decode target
    // must stay constant or the cover flickers placeholder -> image.
    final keys = providers();
    await tester.pumpWidget(_harness(song: song, cdMode: true));
    for (var i = 0; i < 70; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      keys.addAll(providers());
    }
    expect(keys.length, 1);

    // Morph back to album art.
    await tester.pumpWidget(_harness(song: song, cdMode: false));
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      keys.addAll(providers());
    }
    expect(keys.length, 1);
  });

  testWidgets('CD mode syncs across song changes on a reused element', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(_harness(song: _song('song-1'), cdMode: true));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(CompactDisc), findsOneWidget);

    await tester.pumpWidget(_harness(song: _song('song-2'), cdMode: false));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.byType(CompactDisc), findsNothing);

    await tester.pumpWidget(_harness(song: _song('song-2'), cdMode: true));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.byType(CompactDisc), findsOneWidget);
  });

  testWidgets('disc coasts on pause and resumes from its last angle', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final player = _Player()..isPlayingNotifier.value = true;
    await tester.pumpWidget(
      _harness(song: _song('a'), cdMode: true, player: player),
    );
    await tester.pump(const Duration(milliseconds: 750));
    final playing = _rotation(tester);
    expect(playing, greaterThan(0));
    player.isPlayingNotifier.value = false;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final paused = _rotation(tester);
    expect(paused, greaterThan(playing));
    await tester.pump(const Duration(seconds: 2));
    expect(_rotation(tester), paused);
    player.isPlayingNotifier.value = true;
    await tester.pump();
    expect(_rotation(tester), closeTo(paused, 1e-6));
    await tester.pump(const Duration(milliseconds: 450));
    expect(_rotation(tester), greaterThan(paused));
  });

  testWidgets('peeks and reduced motion show a stationary loaded CD', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final player = _Player()..isPlayingNotifier.value = true;
    for (final active in [false, true]) {
      await tester.pumpWidget(
        _harness(
          song: _song('a'),
          cdMode: true,
          player: player,
          active: active,
          disableAnimations: active,
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(tester.widget<CompactDisc>(find.byType(CompactDisc)).clamp, 1);
      expect(_rotation(tester), 0);
      expect(find.byType(BlankDiscPrint), findsOneWidget);
    }
  });

  testWidgets(
    'same album keeps turning; rapid album changes load only the last cover',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final player = _Player()
        ..isPlayingNotifier.value = true
        ..positionNotifier.value = const Duration(minutes: 2);
      Future<void> change(String id, String album) => tester.pumpWidget(
        _harness(
          song: _song(id, album: album, art: 'https://example.test/$album.jpg'),
          cdMode: true,
          player: player,
        ),
      );
      String? printPath() => tester
          .widget<CachedImageWidget>(find.byType(CachedImageWidget))
          .imagePath;
      await change('1', 'first');
      await tester.pump(const Duration(milliseconds: 700));
      final before = _rotation(tester);
      await change('2', 'first');
      expect(_rotation(tester), before);
      player.positionNotifier.value = const Duration(milliseconds: 25);
      await tester.pump(const Duration(milliseconds: 180));
      expect(_rotation(tester), greaterThan(before));
      expect(tester.widget<CompactDisc>(find.byType(CompactDisc)).clamp, 1);
      final outgoingAngle = _rotation(tester);
      await change('3', 'second');
      await tester.pump(const Duration(milliseconds: 200));
      expect(_rotation(tester), outgoingAngle);
      expect(printPath(), endsWith('first.jpg'));
      expect(tester.widget<CompactDisc>(find.byType(CompactDisc)).clamp, 0);
      await change('4', 'third');
      await tester.pump(const Duration(milliseconds: 300));
      expect(printPath(), endsWith('third.jpg'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.widget<CompactDisc>(find.byType(CompactDisc)).clamp, 1);
    },
  );

  testWidgets(
    'a swipe lands on the seated CD without replaying the album exchange',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final first = _song('1', album: 'First');
      final second = _song('2', album: 'Second');
      var current = first;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Center(
              child: SizedBox.square(
                dimension: 300,
                child: StatefulBuilder(
                  builder: (_, update) => SongStageCarousel(
                    currentSong: current,
                    nextSong: current == first ? second : null,
                    prevSong: current == second ? first : null,
                    onNext: () async => update(() => current = second),
                    onPrevious: () async => update(() => current = first),
                    stageBuilder: (song) => AlbumArtBox(
                      song: song,
                      size: 240,
                      cdMode: true,
                      active: song == current,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.drag(find.byType(SongStageCarousel), const Offset(-175, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(current, second);
      final active = find.byWidgetPredicate(
        (w) => w is AlbumArtBox && w.active,
      );
      final disc = find.descendant(
        of: active,
        matching: find.byType(CompactDisc),
      );
      expect(tester.widget<CompactDisc>(disc).clamp, 1);
    },
  );

  testWidgets(
    'rotation drag tracks a quarter turn and commits one seek on release',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final player = _Player();
      final changes = <bool>[];
      await tester.pumpWidget(
        _harness(
          song: _song('a'),
          cdMode: true,
          player: player,
          onRotationEnabledChanged: changes.add,
        ),
      );
      final center = tester.getCenter(find.byType(CompactDisc));
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 400));
      expect(changes, [true]);
      final gesture = await tester.startGesture(center + const Offset(80, 0));
      await gesture.moveTo(center + const Offset(76, 20));
      await gesture.moveTo(center + const Offset(0, 80));
      expect(player.seeking, isTrue);
      expect(player.seekCalls, 0);
      expect(player.lastSeek, isNull);
      expect(player.positionNotifier.value.inMilliseconds, closeTo(7500, 1));
      await tester.pump();
      final held = _rotation(tester);
      await tester.pump(const Duration(milliseconds: 400));
      expect(_rotation(tester), closeTo(held, 1e-6));
      expect(player.seekCalls, 0);

      await gesture.up();
      await tester.pump();
      expect(player.seekCalls, 1);
      expect(player.lastSeek?.inMilliseconds, closeTo(7500, 1));
      expect(player.seeking, isFalse);
      await tester.pump(const Duration(milliseconds: 200));
      expect(_rotation(tester), closeTo(held, 1e-6));
    },
  );

  testWidgets(
    'disc holds still under the finger and resumes spin after release',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final player = _Player()..isPlayingNotifier.value = true;
      await tester.pumpWidget(
        _harness(song: _song('a'), cdMode: true, player: player),
      );
      await tester.pump(const Duration(milliseconds: 1200));
      final center = tester.getCenter(find.byType(CompactDisc));
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 400));
      final gesture = await tester.startGesture(center + const Offset(80, 0));
      await gesture.moveTo(center + const Offset(76, 20));
      await gesture.moveTo(center + const Offset(0, 80));
      await tester.pump();
      final held = _rotation(tester);
      await tester.pump(const Duration(milliseconds: 400));
      expect(_rotation(tester), closeTo(held, 1e-6));
      expect(player.seekCalls, 0);

      await gesture.up();
      await tester.pump();
      expect(player.seekCalls, 1);
      await tester.pump(const Duration(milliseconds: 200));
      expect(_rotation(tester), isNot(closeTo(held, 1e-6)));
    },
  );

  testWidgets('rotation keeps scrubbed position until seek commit completes', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final player = _Player()..seekGate = Completer<void>();
    await tester.pumpWidget(
      _harness(song: _song('a'), cdMode: true, player: player),
    );
    final center = tester.getCenter(find.byType(CompactDisc));
    await tester.tapAt(center);
    await tester.pump(const Duration(milliseconds: 400));
    final gesture = await tester.startGesture(center + const Offset(80, 0));
    await gesture.moveTo(center + const Offset(76, 20));
    await gesture.moveTo(center + const Offset(0, 80));
    await gesture.up();
    await tester.pump();
    expect(player.seekCalls, 1);
    expect(player.seeking, isTrue);

    // A late engine tick must not trigger the playback-jump spin effect.
    player.positionNotifier.value = Duration.zero;
    await tester.pump();
    final held = _rotation(tester);
    await tester.pump(const Duration(milliseconds: 300));
    expect(_rotation(tester), closeTo(held, 1e-6));

    player.seekGate!.complete();
    await tester.pump();
    expect(player.seeking, isFalse);
    expect(player.positionNotifier.value.inMilliseconds, closeTo(7500, 1));
    expect(_rotation(tester), closeTo(held, 1e-6));
  });

  testWidgets('leaving CD mode releases active rotation gesture', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final player = _Player();
    final changes = <bool>[];
    Widget harness(bool cd) => _harness(
      song: _song('a'),
      cdMode: cd,
      player: player,
      onRotationEnabledChanged: changes.add,
    );
    await tester.pumpWidget(harness(true));
    final center = tester.getCenter(find.byType(CompactDisc));
    await tester.tapAt(center);
    await tester.pump(const Duration(milliseconds: 400));
    final gesture = await tester.startGesture(center + const Offset(80, 0));
    await gesture.moveTo(center + const Offset(76, 20));
    expect(player.seeking, isTrue);
    await tester.pumpWidget(harness(false));
    expect(player.seeking, isFalse);
    expect(changes, [true, false]);
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 400));
  });
}
