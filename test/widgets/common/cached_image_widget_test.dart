import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flick/widgets/common/artwork_image_provider.dart';
import 'package:flick/widgets/common/cached_image_widget.dart';
import 'package:flick/widgets/common/flick_artwork_placeholder.dart';
import 'package:image/image.dart' as img;

void main() {
  late Directory tempDir;
  late String imagePath;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('flick_cached_image_');
    final file = File('${tempDir.path}/cover.png');
    file.writeAsBytesSync(
      Uint8List.fromList(img.encodePng(img.Image(width: 4, height: 2))),
    );
    imagePath = file.path;
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  Widget host({
    String? path,
    String? audioSourcePath,
    double width = 120,
    double height = 80,
    bool useThumbnail = false,
    int? thumbnailWidth,
    int? thumbnailHeight,
    double decodeScale = 1.0,
  }) {
    return MediaQuery(
      data: const MediaQueryData(size: Size(800, 600), devicePixelRatio: 2.0),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: width,
            height: height,
            child: CachedImageWidget(
              imagePath: path ?? imagePath,
              audioSourcePath: audioSourcePath,
              useThumbnail: useThumbnail,
              thumbnailWidth: thumbnailWidth,
              thumbnailHeight: thumbnailHeight,
              decodeScale: decodeScale,
            ),
          ),
        ),
      ),
    );
  }

  BoundedArtworkImage providerOf(WidgetTester tester) {
    final image = tester.widget<Image>(find.byType(Image));
    return image.image as BoundedArtworkImage;
  }

  Future<void> seedImage(WidgetTester tester, String path) async {
    final key = BoundedArtworkImage(path: path, maxWidth: 240, maxHeight: 160);
    final image = await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawRect(
        const ui.Rect.fromLTWH(0, 0, 4, 2),
        ui.Paint()..color = const ui.Color(0xFF3366CC),
      );
      final picture = recorder.endRecording();
      final image = await picture.toImage(4, 2);
      picture.dispose();
      return image;
    });
    PaintingBinding.instance.imageCache.putIfAbsent(
      key,
      () => OneFrameImageStreamCompleter(
        SynchronousFuture(ImageInfo(image: image!)),
      ),
    );
    addTearDown(image!.dispose);
  }

  testWidgets('decodes to the layout rectangle scaled by DPR', (tester) async {
    await tester.pumpWidget(host());

    final provider = providerOf(tester);
    expect(provider.maxWidth, 240);
    expect(provider.maxHeight, 160);
  });

  testWidgets('decode headroom multiplies the layout target', (tester) async {
    await tester.pumpWidget(host(decodeScale: 1.5));

    final provider = providerOf(tester);
    expect(provider.maxWidth, 360);
    expect(provider.maxHeight, 240);
  });

  testWidgets('explicit thumbnail size wins and stays physical', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(useThumbnail: true, thumbnailWidth: 90, thumbnailHeight: 45),
    );

    final provider = providerOf(tester);
    expect(provider.maxWidth, 90);
    expect(provider.maxHeight, 45);
  });

  testWidgets('a width-only thumbnail keeps the layout height', (tester) async {
    await tester.pumpWidget(host(useThumbnail: true, thumbnailWidth: 90));

    final provider = providerOf(tester);
    expect(provider.maxWidth, 90);
    expect(provider.maxHeight, 160);
  });

  testWidgets('keeps the current frame while same-song artwork refreshes', (
    tester,
  ) async {
    await seedImage(tester, imagePath);
    await tester.pumpWidget(host(audioSourcePath: 'song-a.flac'));
    await tester.pump();
    expect(find.byType(FlickArtworkPlaceholder), findsNothing);
    final firstImage = tester.widget<Image>(find.byType(Image)).image;

    final replacement = File('${tempDir.path}/replacement.png');
    replacement.writeAsBytesSync(
      Uint8List.fromList(img.encodePng(img.Image(width: 8, height: 4))),
    );
    await tester.pumpWidget(
      host(path: replacement.path, audioSourcePath: 'song-a.flac'),
    );

    expect(
      find.byType(FlickArtworkPlaceholder),
      findsNothing,
      reason: 'a same-song refresh must not blink back to the placeholder',
    );
    final refreshedImage = tester.widget<Image>(find.byType(Image)).image;
    expect(refreshedImage, isNot(firstImage));
    await tester.pumpAndSettle();
    expect(find.byType(FlickArtworkPlaceholder), findsNothing);
  });

  testWidgets(
    'does not retain the previous song frame across identity changes',
    (tester) async {
      await seedImage(tester, imagePath);
      await tester.pumpWidget(host(audioSourcePath: 'song-a.flac'));
      await tester.pump();
      expect(find.byType(FlickArtworkPlaceholder), findsNothing);

      final next = File('${tempDir.path}/next.png');
      next.writeAsBytesSync(
        Uint8List.fromList(img.encodePng(img.Image(width: 8, height: 4))),
      );
      await tester.pumpWidget(
        host(path: next.path, audioSourcePath: 'song-b.flac'),
      );

      final key = tester.widget<Image>(find.byType(Image)).key;
      expect((key as ValueKey).value, 'song-b.flac');
      expect(
        find.byType(FlickArtworkPlaceholder),
        findsOneWidget,
        reason: 'a different song must decode behind its own placeholder',
      );
      await tester.pumpAndSettle();
    },
  );

  testWidgets('missing managed cache path shows placeholder without decoding', (
    tester,
  ) async {
    final missing = '${tempDir.path}/embedded-artwork:v4:${'a' * 32}';
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(800, 600), devicePixelRatio: 2.0),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(
            width: 120,
            height: 80,
            child: CachedImageWidget(imagePath: missing),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(Image), findsNothing);
    expect(find.byType(FlickArtworkPlaceholder), findsOneWidget);
  });

  testWidgets('network cover marker is not painted as a file path', (
    tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(800, 600), devicePixelRatio: 2.0),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(
            width: 120,
            height: 80,
            child: CachedImageWidget(imagePath: 'subsonic-cover://server/123'),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(Image), findsNothing);
    expect(find.byType(FlickArtworkPlaceholder), findsOneWidget);
  });
}
