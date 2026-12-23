import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flick/features/player/widgets/landscape_immersive_background.dart';
import 'package:flick/models/player_layout_profile.dart';
import 'package:flick/models/song.dart';
import 'package:flick/widgets/common/animated_album_art.dart';

void main() {
  testWidgets('side cover enables album motion art before expanding', (
    tester,
  ) async {
    const song = Song(
      id: 'motion-art-track',
      title: 'Motion track',
      artist: 'Test artist',
      album: 'Test album',
      duration: Duration(minutes: 3),
      fileType: 'FLAC',
      filePath: '/library/motion-track.flac',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          // Keep MotionArtView dormant so this widget test does not need the
          // full Isar/PlayerService harness; we only assert the wiring.
          data: const MediaQueryData(disableAnimations: true),
          child: LandscapeImmersiveBackground(
            song: song,
            stageSide: PlayerPaneSide.left,
            contentPadding: EdgeInsets.zero,
            lyricsMode: false,
            animatedArtwork: true,
          ),
        ),
      ),
    );

    final art = tester.widget<AnimatedAlbumArt>(find.byType(AnimatedAlbumArt));
    expect(art.motionEnabled, isTrue);
    expect(art.albumName, song.album);
    expect(art.artistName, song.artist);
    expect(art.representativeSongTitle, song.title);
    expect(art.preferVertical, isTrue);

    // Dispose before MotionArtView's debounce lookup starts.
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('landscape artwork curve sweeps smoothly to the pane edge', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1000, 600);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    const song = Song(
      id: 'curve-track',
      title: 'Curve track',
      artist: 'Test artist',
      duration: Duration(minutes: 3),
      fileType: 'FLAC',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: LandscapeImmersiveBackground(
            song: song,
            stageSide: PlayerPaneSide.left,
            contentPadding: EdgeInsets.zero,
            lyricsMode: false,
          ),
        ),
      ),
    );

    final clipFinder = find.byType(ClipPath);
    expect(clipFinder, findsOneWidget);
    final size = tester.getSize(clipFinder);
    final path = tester.widget<ClipPath>(clipFinder).clipper!.getClip(size);
    final metric = path.computeMetrics().single;

    // The closed clip path trails the curve with three straight runs: to the
    // outside bottom corner, up the outside edge, and across the top.
    final curveLength =
        metric.length - (size.width * (0.42 + 0.78) + size.height);
    expect(curveLength, greaterThan(size.height * 0.9));

    const samples = 400;
    var maxTurnRadians = 0.0;
    Offset? previousDirection;
    for (var i = 0; i < samples; i++) {
      final tangent = metric.getTangentForOffset(curveLength * i / samples)!;
      final direction = tangent.vector;
      if (previousDirection != null) {
        final dot =
            (previousDirection.dx * direction.dx +
                    previousDirection.dy * direction.dy)
                .clamp(-1.0, 1.0);
        maxTurnRadians = math.max(maxTurnRadians, math.acos(dot));
      }
      previousDirection = direction;
    }
    expect(
      maxTurnRadians,
      lessThan(1.5 * math.pi / 180),
      reason: 'the curve should have no tangent kink',
    );

    final start = metric.getTangentForOffset(0)!.position;
    final end = metric.getTangentForOffset(curveLength)!.position;
    expect(start.dx, closeTo(size.width * 0.78, 0.01));
    expect(start.dy, closeTo(0, 0.01));
    expect(end.dx, closeTo(size.width * 0.42, 0.01));
    expect(end.dy, closeTo(size.height, 0.01));
  });
}
