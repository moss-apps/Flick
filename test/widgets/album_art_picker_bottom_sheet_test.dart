import 'dart:async';
import 'dart:ui' as ui;

import 'package:flick/features/songs/widgets/album_art_picker_bottom_sheet.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/models/song.dart';
import 'package:flick/services/album_art_import_service.dart';
import 'package:flick/widgets/common/artwork_image_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

AlbumArtCandidate _cover(String name) => AlbumArtCandidate(
  title: name,
  artist: 'Artist',
  sourceLabel: 'Store',
  previewUrl: 'https://example.org/$name',
  imageUrl: 'https://example.org/full/$name',
);

class _Lookup extends Fake implements AlbumArtImportService {
  final searches = <String, void Function(List<AlbumArtCandidate>)>{};
  final pending = Completer<void>();
  final save = Completer<AlbumArtUpdateResult>();

  @override
  bool isCustomArtworkPath(String? path) => false;

  @override
  Future<void> searchOnlineCandidates({
    required String album,
    required String artist,
    required void Function(List<AlbumArtCandidate>) onResults,
    required bool Function() isCurrent,
  }) {
    searches[album] = onResults;
    onResults([_cover('First'), _cover('Second')]);
    return pending.future;
  }

  @override
  Future<AlbumArtUpdateResult> applyOnlineCandidate({
    required Song song,
    required AlbumArtCandidate candidate,
  }) => save.future;
}

void main() {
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
        expect(find.text('Second'), findsOneWidget);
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
      expect(find.text('Second'), findsOneWidget);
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
      expect(find.text('First'), findsOneWidget);
    },
  );
}
