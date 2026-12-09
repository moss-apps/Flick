import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flick/widgets/common/artwork_image_provider.dart';
import 'package:flick/widgets/common/cached_image_widget.dart';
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
              imagePath: imagePath,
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
}
