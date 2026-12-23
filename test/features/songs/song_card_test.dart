import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flick/features/songs/widgets/song_card.dart';
import 'package:flick/models/song.dart';
import 'package:flick/widgets/common/cached_image_widget.dart';

const _song = Song(
  id: 'card-song',
  title: 'Original title',
  artist: 'Original artist',
  duration: Duration(minutes: 4),
  fileType: 'FLAC',
);

Widget _host({
  Song song = _song,
  double width = 320,
  double textScale = 1,
  double scale = 1,
  double opacity = 1,
  bool isSelected = false,
  double? focusProgress,
  bool isSelectionMode = false,
  bool isMultiSelected = false,
  double artSizeLarge = 110,
  double artResolutionMultiplier = 1.5,
  double maxScale = 1.25,
  VoidCallback? onTap,
  VoidCallback? onSwipeLeft,
  VoidCallback? onSwipeRight,
}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: TextScaler.linear(textScale)),
    child: child!,
  ),
  home: Scaffold(
    body: Center(
      child: SongCard(
        song: song,
        width: width,
        scale: scale,
        opacity: opacity,
        isSelected: isSelected,
        focusProgress: focusProgress,
        isSelectionMode: isSelectionMode,
        isMultiSelected: isMultiSelected,
        artSizeBase: 70,
        artSizeLarge: artSizeLarge,
        artResolutionMultiplier: artResolutionMultiplier,
        maxScale: maxScale,
        swipeActionsEnabled: true,
        onTap: onTap,
        onSwipeLeft: onSwipeLeft,
        onSwipeRight: onSwipeRight,
      ),
    ),
  ),
);

const _resolvedSong = Song(
  id: 'resolved-card-song',
  title: 'Resolved song',
  artist: 'Resolved artist',
  duration: Duration(minutes: 4),
  fileType: 'FLAC',
  resolution: '24-bit / 96kHz',
);

void main() {
  testWidgets('motion retains the card face and its painted content', (
    tester,
  ) async {
    await tester.pumpWidget(_host(scale: 0.9, opacity: 0.8));
    final imageFinder = find.byType(CachedImageWidget).first;
    final image = tester.widget<CachedImageWidget>(imageFinder);
    final imageState = tester.state(imageFinder);
    final boundaryFinder = find.descendant(
      of: find.byType(SongCard),
      matching: find.byType(RepaintBoundary),
    );
    final boundary = tester.renderObject<RenderRepaintBoundary>(boundaryFinder);
    final paintedContent = boundary.debugLayer!.firstChild;
    expect(paintedContent, isNotNull);

    await tester.pumpWidget(_host(scale: 0.8, opacity: 0.7));
    expect(tester.widget(imageFinder), same(image));
    expect(tester.state(imageFinder), same(imageState));
    expect(tester.renderObject(boundaryFinder), same(boundary));
    expect(boundary.debugLayer!.firstChild, same(paintedContent));

    final opacity = tester.widget<Opacity>(
      find
          .descendant(of: find.byType(SongCard), matching: find.byType(Opacity))
          .first,
    );
    expect(opacity.child, isA<RepaintBoundary>());
    expect(tester.takeException(), isNull);
  });

  testWidgets('focus progress moves card content continuously', (tester) async {
    await tester.pumpWidget(_host(focusProgress: 0));
    final title = find.text(_song.title);
    final artist = find.text(_song.artist);
    final badge = find.text('FLAC');
    final imageFinder = find.byType(CachedImageWidget).first;
    final image = tester.widget<CachedImageWidget>(imageFinder);
    final imageState = tester.state(imageFinder);

    final titleLeft = tester.getTopLeft(title).dx;
    final artistTop = tester.getTopLeft(artist).dy;
    final badgeLeft = tester.getTopLeft(badge).dx;

    await tester.pumpWidget(_host(focusProgress: 0.5));
    final midTitleLeft = tester.getTopLeft(title).dx;
    final midArtistTop = tester.getTopLeft(artist).dy;
    final midBadgeLeft = tester.getTopLeft(badge).dx;
    expect(midTitleLeft, greaterThan(titleLeft));
    expect(midArtistTop, greaterThan(artistTop));
    expect(midBadgeLeft, greaterThan(badgeLeft));
    expect(tester.widget(imageFinder), same(image));
    expect(tester.state(imageFinder), same(imageState));

    await tester.pumpWidget(_host(focusProgress: 1));
    expect(tester.getTopLeft(title).dx, greaterThan(midTitleLeft));
    expect(tester.getTopLeft(artist).dy, greaterThan(midArtistTop));
    expect(tester.getTopLeft(badge).dx, greaterThan(midBadgeLeft));
    expect(tester.widget(imageFinder), same(image));
    expect(tester.state(imageFinder), same(imageState));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'same-ID metadata and artwork updates refresh the retained face',
    (tester) async {
      await tester.pumpWidget(_host());
      final imageFinder = find.byType(CachedImageWidget).first;
      final originalImage = tester.widget<CachedImageWidget>(imageFinder);
      final imageState = tester.state(imageFinder);
      final edited = _song.copyWith(
        title: 'Edited title',
        artist: 'Edited artist',
        albumArt: '/missing/edited-cover.png',
        duration: const Duration(minutes: 5),
        fileType: 'WAV',
      );
      // Song equality compares IDs, not the metadata displayed by the card.
      expect(edited, _song);

      await tester.pumpWidget(_host(song: edited));
      expect(find.text('Original title'), findsNothing);
      expect(find.text('Edited title'), findsOneWidget);
      expect(find.text('Edited artist'), findsOneWidget);
      expect(find.text('05:00'), findsOneWidget);
      expect(find.text('WAV'), findsOneWidget);
      final updatedImage = tester.widget<CachedImageWidget>(imageFinder);
      expect(updatedImage, isNot(same(originalImage)));
      expect(updatedImage.imagePath, '/missing/edited-cover.png');
      expect(tester.state(imageFinder), same(imageState));
    },
  );

  testWidgets('landscape card keeps artwork above the song footer', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SongCard(
              song: _song,
              width: 220,
              height: 110,
              artSizeBase: 70,
              artworkAbove: true,
            ),
          ),
        ),
      ),
    );

    expect(find.byType(CachedImageWidget), findsOneWidget);
    final art = tester.getRect(find.byType(CachedImageWidget));
    final title = tester.getRect(find.text('Original title'));
    final artist = tester.getRect(find.text('Original artist'));
    expect(art.bottom, lessThanOrEqualTo(title.top));
    expect(title.bottom, lessThanOrEqualTo(artist.top));
    expect(tester.takeException(), isNull);
  });

  testWidgets('selection and artwork preferences refresh the retained face', (
    tester,
  ) async {
    await tester.pumpWidget(_host());
    final imageFinder = find.byType(CachedImageWidget).first;
    final imageState = tester.state(imageFinder);
    // Medium (1.5) at the default 1.25 max scale: 0.5 + 0.25 * 1.5 = 0.875.
    expect(
      tester.widget<CachedImageWidget>(imageFinder).decodeScale,
      closeTo(1.09375, 1e-9),
    );

    // Selection changes the card face, but not the decode resolution.
    await tester.pumpWidget(_host(isSelected: true));
    expect(
      tester.widget<CachedImageWidget>(imageFinder).decodeScale,
      closeTo(1.09375, 1e-9),
    );
    expect(tester.state(imageFinder), same(imageState));

    // High (2.0) decodes at screen-native size at maximum focus scale.
    await tester.pumpWidget(_host(artResolutionMultiplier: 2));
    expect(
      tester.widget<CachedImageWidget>(imageFinder).decodeScale,
      closeTo(1.25, 1e-9),
    );
    expect(tester.state(imageFinder), same(imageState));

    // Larger configured focus scales add matching headroom.
    await tester.pumpWidget(_host(artResolutionMultiplier: 2, maxScale: 1.8));
    expect(
      tester.widget<CachedImageWidget>(imageFinder).decodeScale,
      closeTo(1.8, 1e-9),
    );
    expect(tester.state(imageFinder), same(imageState));
    expect(tester.takeException(), isNull);
  });

  testWidgets('multiselect changes refresh the retained face', (tester) async {
    await tester.pumpWidget(_host());
    expect(find.byIcon(Icons.radio_button_unchecked_rounded), findsNothing);

    await tester.pumpWidget(_host(isSelectionMode: true));
    expect(find.byIcon(Icons.radio_button_unchecked_rounded), findsOneWidget);

    await tester.pumpWidget(
      _host(isSelectionMode: true, isMultiSelected: true),
    );
    expect(find.byIcon(Icons.radio_button_unchecked_rounded), findsNothing);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
  });

  testWidgets('retained content uses current tap and swipe callbacks', (
    tester,
  ) async {
    var oldTaps = 0;
    var taps = 0;
    var queued = 0;
    var favorites = 0;
    await tester.pumpWidget(_host(onTap: () => oldTaps++));
    await tester.pumpWidget(
      _host(
        scale: 0.95,
        onTap: () => taps++,
        onSwipeLeft: () => queued++,
        onSwipeRight: () => favorites++,
      ),
    );
    await tester.tap(find.byType(SongCard));
    expect(oldTaps, 0);
    expect(taps, 1);

    await tester.drag(find.byType(SongCard), const Offset(-150, 0));
    await tester.pumpAndSettle();
    expect(queued, 1);
    expect(favorites, 0);

    await tester.drag(find.byType(SongCard), const Offset(150, 0));
    await tester.pumpAndSettle();
    expect(queued, 1);
    expect(favorites, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('narrow card keeps file type intact and drops resolution', (
    tester,
  ) async {
    const narrowSong = Song(
      id: 'narrow-card-song',
      title: 'Narrow title',
      artist: 'Narrow artist',
      duration: Duration(minutes: 4),
      fileType: 'OPUS',
      resolution: '24-bit / 96kHz',
    );
    await tester.pumpWidget(_host(song: narrowSong, width: 200));

    expect(find.text('OPUS'), findsOneWidget);
    expect(find.text('04:00'), findsOneWidget);
    expect(find.text('24-bit / 96kHz'), findsNothing);
    expect(find.text('•'), findsNothing);
    _expectSingleLine(tester, 'OPUS');
    _expectSingleLine(tester, '04:00');
    expect(tester.takeException(), isNull);
  });

  testWidgets('wide card retains resolution alongside badge and duration', (
    tester,
  ) async {
    await tester.pumpWidget(_host(song: _resolvedSong, width: 480));

    expect(find.text('FLAC'), findsOneWidget);
    expect(find.text('04:00'), findsOneWidget);
    expect(find.text('24-bit / 96kHz'), findsOneWidget);
    _expectSingleLine(tester, 'FLAC');
    _expectSingleLine(tester, '04:00');
    expect(tester.takeException(), isNull);
  });

  testWidgets('extremely narrow card scales metadata onto one line', (
    tester,
  ) async {
    await tester.pumpWidget(_host(song: _resolvedSong, width: 180));

    expect(find.text('FLAC'), findsOneWidget);
    expect(find.text('04:00'), findsOneWidget);
    expect(find.text('24-bit / 96kHz'), findsNothing);
    _expectSingleLine(tester, 'FLAC');
    _expectSingleLine(tester, '04:00');
    expect(tester.takeException(), isNull);
  });

  testWidgets('large text scaling keeps file type on one line', (tester) async {
    await tester.pumpWidget(
      _host(song: _resolvedSong, width: 236, textScale: 1.5),
    );

    expect(find.text('FLAC'), findsOneWidget);
    expect(find.text('04:00'), findsOneWidget);
    _expectSingleLine(tester, 'FLAC');
    _expectSingleLine(tester, '04:00');
    expect(tester.takeException(), isNull);
  });
}

void _expectSingleLine(WidgetTester tester, String text) {
  final paragraph = tester.renderObject<RenderParagraph>(
    find.descendant(of: find.text(text), matching: find.byType(RichText)),
  );
  final boxes = paragraph.getBoxesForSelection(
    TextSelection(baseOffset: 0, extentOffset: text.length),
  );
  expect(boxes, isNotEmpty);
  expect(
    boxes.every((box) => (box.top - boxes.first.top).abs() < 1),
    isTrue,
    reason: '$text must stay on one line',
  );
}
