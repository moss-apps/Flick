import 'dart:io';
import 'dart:ui' as ui;

import 'package:flick/features/player/widgets/diffuse_wallpaper_background.dart';
import 'package:flick/features/player/widgets/portrait_aperture_background.dart';
import 'package:flick/models/song.dart';
import 'package:flick/services/diffuse_wallpaper_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const song = Song(
    id: 'portrait-aperture-track',
    title: 'Aperture',
    artist: 'Test artist',
    duration: Duration(minutes: 3),
    fileType: 'FLAC',
  );

  Widget host([String? cover]) {
    return MaterialApp(
      home: Scaffold(
        body: PortraitApertureBackground(
          song: cover == null ? song : song.copyWith(albumArt: cover),
          albumColor: const Color(0xFF3A7BD5),
          backgroundBlend: 0.8,
        ),
      ),
    );
  }

  testWidgets('the curve bows below the halfway point on portrait windows', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    for (final size in [const Size(450, 1000), const Size(450, 700)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(host());
      await tester.pumpAndSettle();

      final lowerPanel = find.byKey(PortraitApertureBackground.lowerPanelKey);
      final artwork = find.byKey(PortraitApertureBackground.artworkPanelKey);
      final artworkSize = tester.getSize(artwork);
      final clip = tester
          .widget<ClipPath>(artwork)
          .clipper!
          .getClip(artworkSize);
      final halfway = size.height / 2;
      expect(tester.getTopLeft(lowerPanel).dy, halfway);
      expect(artworkSize.height, closeTo(size.height * 0.58, 0.01));
      expect(clip.contains(Offset(1, halfway - 1)), isTrue);
      expect(clip.contains(Offset(1, halfway + 4)), isFalse);
      expect(clip.contains(Offset(size.width - 1, halfway + 4)), isFalse);
      expect(
        clip.contains(Offset(size.width / 2, artworkSize.height - 1)),
        isTrue,
      );
    }
  });

  test('artwork taps follow the curved aperture', () {
    const size = Size(500, 1100);
    expect(
      PortraitApertureBackground.isArtworkTap(size, const Offset(250, 600)),
      isTrue,
    );
    expect(
      PortraitApertureBackground.isArtworkTap(size, const Offset(250, 700)),
      isFalse,
    );
    expect(
      PortraitApertureBackground.isArtworkTap(size, const Offset(2, 540)),
      isTrue,
    );
    expect(
      PortraitApertureBackground.isArtworkTap(size, const Offset(2, 560)),
      isFalse,
    );
    expect(
      PortraitApertureBackground.isArtworkTap(size, const Offset(250, -1)),
      isFalse,
    );
    expect(
      PortraitApertureBackground.isArtworkTap(size, const Offset(501, 300)),
      isFalse,
    );
  });

  testWidgets('zoomed covers fill the aperture without distortion', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(240, 520);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final directory = Directory.systemTemp.createTempSync('aperture-cover-');
    addTearDown(() => directory.deleteSync(recursive: true));

    for (final source in [const Size(80, 40), const Size(40, 80)]) {
      final cover = File('${directory.path}/cover-${source.width}.png');
      final artwork = find.descendant(
        of: find.byKey(PortraitApertureBackground.artworkPanelKey),
        matching: find.byType(Image),
      );
      await tester.runAsync(() async {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        canvas.drawColor(const Color(0xFFFF0000), BlendMode.src);
        canvas.drawRect(
          Rect.fromCenter(
            center: source.center(Offset.zero),
            width: source.shortestSide / 2,
            height: source.shortestSide / 2,
          ),
          Paint()..color = Colors.white,
        );
        final picture = recorder.endRecording();
        final image = await picture.toImage(
          source.width.toInt(),
          source.height.toInt(),
        );
        picture.dispose();
        final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
        image.dispose();
        await cover.writeAsBytes(png.buffer.asUint8List());
        await tester.pumpWidget(host(cover.path));
        await precacheImage(
          tester.widget<Image>(artwork).image,
          tester.element(artwork),
        );
      });
      await tester.pumpAndSettle();

      expect(tester.widget<Image>(artwork).fit, BoxFit.cover);
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find
            .descendant(
              of: find.byType(PortraitApertureBackground),
              matching: find.byType(RepaintBoundary),
            )
            .first,
      );
      final pixels = (await tester.runAsync(() async {
        final image = await boundary.toImage();
        final bytes = await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        image.dispose();
        return bytes;
      }))!;

      int green(int x, int y) => pixels.getUint8((y * 240 + x) * 4 + 1);
      bool isWhite(int x, int y) => green(x, y) > 250;

      // The cover reaches both sides instead of letterboxing against the tint.
      expect(green(2, 260), lessThan(20));
      expect(green(237, 260), lessThan(20));

      var left = 120;
      while (left > 0 && isWhite(left - 1, 151)) {
        left--;
      }
      var right = 120;
      while (right < 239 && isWhite(right + 1, 151)) {
        right++;
      }
      var top = 151;
      while (top > 0 && isWhite(120, top - 1)) {
        top--;
      }
      var bottom = 151;
      while (bottom < 300 && isWhite(120, bottom + 1)) {
        bottom++;
      }

      // A square in the source stays square after the zoom.
      expect(
        (right - left) - (bottom - top),
        inInclusiveRange(-3, 3),
        reason: '${source.width}x${source.height}',
      );
      expect(right - left, greaterThan(50));
    }
  });

  testWidgets('fluid style sizes the native texture and stops on dispose', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(1500, 3000);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final messenger = tester.binding.defaultBinaryMessenger;
    const channel = DiffuseWallpaperService.channel;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return call.method == 'start' ? true : null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    final fluid = find.byType(DiffuseWallpaperBackground);
    expect(fluid, findsOneWidget);
    final start = calls.single;
    final request = start.arguments['request'];
    expect(start.method, 'start');
    expect(start.arguments, {'request': request, 'width': 420, 'height': 420});

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(calls.last.method, 'stop');
    expect(calls.last.arguments, {'request': request});
  });
}
