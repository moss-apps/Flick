import 'dart:async';
import 'dart:ui' as ui;

import 'package:flick/features/songs/widgets/album_art_picker_bottom_sheet.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/models/song.dart';
import 'package:flick/services/album_art_import_service.dart';
import 'package:flick/widgets/common/artwork_image_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

AlbumArtCandidate _cover(
  String name, {
  String? title,
  String artist = 'Artist',
  AlbumArtMatchQuality quality = AlbumArtMatchQuality.exact,
}) => AlbumArtCandidate(
  title: title ?? name,
  artist: artist,
  sourceLabel: 'Store',
  previewUrl: 'https://example.org/$name',
  imageUrl: 'https://example.org/full/$name',
  matchQuality: quality,
);

class _Lookup extends Fake implements AlbumArtImportService {
  final searches = <String, void Function(List<AlbumArtCandidate>)>{};
  final pending = Completer<void>();
  final save = Completer<AlbumArtUpdateResult>();
  List<AlbumArtCandidate> results = [_cover('First'), _cover('Second')];

  @override
  bool isCustomArtworkPath(String? path) => false;

  @override
  Future<void> searchOnlineCandidates({
    required String album,
    required String artist,
    required void Function(List<AlbumArtCandidate>) onResults,
    required bool Function() isCurrent,
    String? title,
    String? trackArtist,
    int? year,
  }) {
    searches[album] = onResults;
    onResults(results);
    return pending.future;
  }

  @override
  Future<AlbumArtUpdateResult> applyOnlineCandidate({
    required Song song,
    required AlbumArtCandidate candidate,
  }) => save.future;
}

void main() {
  testWidgets('artwork actions stay visible while browsing long results', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    final lookup = _Lookup()
      ..results = List.generate(12, (i) => _cover('Cover $i'));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AlbumArtPickerBottomSheet(
            service: lookup,
            song: const Song(
              id: '1',
              title: 'Song',
              fileType: 'FLAC',
              artist: 'Artist',
              album: 'Original',
              duration: Duration.zero,
            ),
          ),
        ),
      ),
    );
    lookup.pending.complete();
    await tester.pump();
    final apply = find.text(l10n.applySelected);
    final position = tester.getCenter(apply);
    await tester.tap(find.text(l10n.thisSongOnly));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Song • Artist'), findsOneWidget);
    final last = find.byKey(ValueKey(lookup.results.last.imageUrl));
    await tester.ensureVisible(last);
    await tester.tap(last);
    await tester.pump();
    expect(find.text('Cover 11'), findsNWidgets(2));
    expect(tester.getCenter(apply), position);
    expect(find.text(l10n.pickImage).hitTestable(), findsOneWidget);
    expect(apply.hitTestable(), findsOneWidget);

    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.physicalSize = const Size(320, 400);
    await tester.pump();
    await tester.ensureVisible(apply);
    await tester.pump();
    expect(apply.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'selection retains decoded frames through animation, late results and save failure',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(340, 800);
      addTearDown(tester.view.reset);
      final lookup = _Lookup();
      for (final name in ['First', 'Second', 'Late']) {
        final recorder = ui.PictureRecorder();
        ui.Canvas(recorder);
        final frame = recorder.endRecording().toImageSync(2, 2);
        imageCache.putIfAbsent(
          BoundedArtworkImage(
            path: _cover(name).previewUrl,
            maxWidth: 112,
            maxHeight: 112,
          ),
          () => OneFrameImageStreamCompleter(
            Future.value(ImageInfo(image: frame)),
          ),
        );
      }
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AlbumArtPickerBottomSheet(
              service: lookup,
              song: const Song(
                id: '1',
                title: 'Song',
                fileType: 'FLAC',
                artist: 'Artist',
                album: 'Original',
                duration: Duration.zero,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final tile = find.byKey(ValueKey(_cover('Second').imageUrl));
      final position = tester.getCenter(tile);
      await tester.tap(tile);
      await tester.pump();
      for (var i = 0; i < 12; i++) {
        if (i == 3) {
          lookup.searches['Original']!([_cover('Late'), _cover('First')]);
        }
        await tester.pump(const Duration(milliseconds: 16));
        expect(find.text('Second'), findsNWidgets(2));
        expect(tester.getCenter(tile), position);
        expect(find.byType(RawImage), findsNWidgets(i < 3 ? 3 : 4));
      }
      await tester.tap(find.text(l10n.applySelected));
      await tester.pump();
      expect(find.text(l10n.saving), findsOneWidget);
      lookup.save.completeError(
        const AlbumArtImportException('Download failed'),
      );
      await tester.pump();
      expect(find.text('Download failed'), findsOneWidget);
      expect(find.text('Second'), findsNWidgets(2));
      await tester.tap(find.byTooltip(l10n.searchOnline));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.enterText(find.byType(TextFormField).first, 'Edited');
      await tester.pump();
      await tester.tap(find.text(l10n.search));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      lookup.searches['Original']!([_cover('Late')]);
      lookup.pending.complete();
      await tester.pump();
      expect(lookup.searches.keys, ['Original', 'Edited']);
      expect(find.text('First'), findsNWidgets(2));
    },
  );

  testWidgets(
    'groups editions and hides broader matches without a confident selection',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(340, 800);
      addTearDown(tester.view.reset);
      final lookup = _Lookup()
        ..results = [
          _cover('Edition', quality: AlbumArtMatchQuality.edition),
          _cover(
            'WrongArtist',
            title: 'Album',
            artist: 'Someone Else',
            quality: AlbumArtMatchQuality.broader,
          ),
          _cover(
            'WrongAlbum',
            title: 'Different Album',
            quality: AlbumArtMatchQuality.broader,
          ),
        ];
      for (final name in ['Edition', 'WrongArtist', 'WrongAlbum']) {
        final recorder = ui.PictureRecorder();
        ui.Canvas(recorder);
        final frame = recorder.endRecording().toImageSync(2, 2);
        imageCache.putIfAbsent(
          BoundedArtworkImage(
            path: _cover(name).previewUrl,
            maxWidth: 112,
            maxHeight: 112,
          ),
          () => OneFrameImageStreamCompleter(
            Future.value(ImageInfo(image: frame)),
          ),
        );
      }
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AlbumArtPickerBottomSheet(
              service: lookup,
              song: const Song(
                id: '1',
                title: 'Song',
                fileType: 'FLAC',
                artist: 'Artist',
                album: 'Original',
                duration: Duration.zero,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text(l10n.otherEditions), findsOneWidget);
      expect(find.text(l10n.bestMatches), findsNothing);
      expect(find.text(l10n.showBroaderResults), findsOneWidget);
      expect(
        find.byKey(ValueKey(_cover('WrongArtist').imageUrl)),
        findsNothing,
      );
      expect(find.text(l10n.applySelected), findsNothing);
      expect(find.text(l10n.currentArtwork), findsOneWidget);
      await tester.ensureVisible(find.text(l10n.showBroaderResults));
      await tester.tap(find.text(l10n.showBroaderResults));
      await tester.pump();
      expect(find.text(l10n.otherPossibleMatches), findsOneWidget);
      final broaderTile = find.byKey(ValueKey(_cover('WrongArtist').imageUrl));
      expect(broaderTile, findsOneWidget);
      await tester.ensureVisible(broaderTile);
      await tester.tap(broaderTile);
      await tester.pump();
      expect(find.text(l10n.applySelected), findsOneWidget);
      lookup.pending.complete();
    },
  );
}
