import 'package:flick/features/player/widgets/album_art_box.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/models/song.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Song _song(String id) => Song(
  id: id,
  title: 'Track $id',
  artist: 'Artist',
  duration: const Duration(minutes: 3),
  fileType: 'FLAC',
);

Widget _harness({
  required Song song,
  required bool vinylMode,
  ValueChanged<bool>? onVinylChanged,
  VoidCallback? onDoubleTapPrevious,
  VoidCallback? onDoubleTapNext,
}) {
  return ProviderScope(
    child: MaterialApp(
      locale: kFallbackLocale,
      supportedLocales: kSupportedLocales,
      localizationsDelegates: kAppLocalizationsDelegates,
      home: Scaffold(
        body: Center(
          child: AlbumArtBox(
            song: song,
            size: 240,
            showFrame: false,
            motionArtEnabled: false,
            vinylMode: vinylMode,
            onVinylChanged: onVinylChanged,
            onDoubleTapPrevious: onDoubleTapPrevious,
            onDoubleTapNext: onDoubleTapNext,
          ),
        ),
      ),
    ),
  );
}

/// The vinyl disc is only painted while the morph value is above ~0, so its
/// presence is an observable proxy for the internal vinyl state.
bool _hasVinylDisc(WidgetTester tester) {
  return tester
      .widgetList(find.byType(CustomPaint))
      .whereType<CustomPaint>()
      .any((w) => w.painter?.runtimeType.toString() == '_VinylDiscPainter');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
    'vinylMode is controlled: double-tap requests, prop drives morph',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      bool? requested;

      await tester.pumpWidget(
        _harness(
          song: _song('song-1'),
          vinylMode: false,
          onVinylChanged: (value) => requested = value,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(_hasVinylDisc(tester), isFalse);

      final center = tester.getCenter(find.byType(AlbumArtBox));
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 100));

      expect(requested, isTrue);
      // Controlled contract: no morph until the parent rebuilds with the prop.
      await tester.pump(const Duration(milliseconds: 800));
      expect(_hasVinylDisc(tester), isFalse);

      await tester.pumpWidget(
        _harness(
          song: _song('song-1'),
          vinylMode: true,
          onVinylChanged: (value) => requested = value,
        ),
      );
      await tester.pump(const Duration(milliseconds: 800));
      expect(_hasVinylDisc(tester), isTrue);

      await tester.pumpWidget(
        _harness(
          song: _song('song-1'),
          vinylMode: false,
          onVinylChanged: (value) => requested = value,
        ),
      );
      await tester.pump(const Duration(milliseconds: 800));
      expect(_hasVinylDisc(tester), isFalse);
    },
  );

  testWidgets(
    'navigate mode maps double-tap thirds to previous/next and center to vinyl',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'artwork_double_tap_mode': 'navigate_tracks',
      });
      var previous = 0;
      var next = 0;
      var vinylRequests = 0;

      await tester.pumpWidget(
        _harness(
          song: _song('song-1'),
          vinylMode: false,
          onVinylChanged: (_) => vinylRequests++,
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
      expect(vinylRequests, 0);

      await doubleTapAt(0.85);
      expect(previous, 1);
      expect(next, 1);
      expect(vinylRequests, 0);

      await doubleTapAt(0.5);
      expect(previous, 1);
      expect(next, 1);
      expect(vinylRequests, 1);
    },
  );

  testWidgets('vinyl morph does not re-decode artwork every frame', (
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
        .toSet();

    await tester.pumpWidget(_harness(song: song, vinylMode: false));
    await tester.pump(const Duration(milliseconds: 100));

    // Morph to vinyl: the art box shrinks every frame, but the decode target
    // must stay constant or the cover flickers placeholder -> image.
    await tester.pumpWidget(_harness(song: song, vinylMode: true));
    final toVinyl = <Object>{};
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      toVinyl.addAll(providers());
    }
    await tester.pump(const Duration(milliseconds: 800));
    toVinyl.addAll(providers());
    expect(toVinyl.length, 1);

    // Morph back to album art.
    await tester.pumpWidget(_harness(song: song, vinylMode: false));
    final toArt = <Object>{};
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      toArt.addAll(providers());
    }
    await tester.pump(const Duration(milliseconds: 800));
    toArt.addAll(providers());
    expect(toArt.length, 1);
  });

  testWidgets('vinyl syncs across song change on a reused element', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    // Starts in vinyl (initState path).
    await tester.pumpWidget(_harness(song: _song('song-1'), vinylMode: true));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_hasVinylDisc(tester), isTrue);

    // Same slot, new song, vinyl off: the reused State must not keep
    // showing the previous song's vinyl disc.
    await tester.pumpWidget(_harness(song: _song('song-2'), vinylMode: false));
    await tester.pump(const Duration(milliseconds: 800));
    expect(_hasVinylDisc(tester), isFalse);

    await tester.pumpWidget(_harness(song: _song('song-2'), vinylMode: true));
    await tester.pump(const Duration(milliseconds: 800));
    expect(_hasVinylDisc(tester), isTrue);
  });
}
