import 'package:flick/core/rendering/adaptive_rendering_scope.dart';
import 'package:flick/features/player/widgets/ambient_background.dart';
import 'package:flick/features/player/widgets/fluid_background.dart';
import 'package:flick/features/player/widgets/motion_art_widget.dart';
import 'package:flick/models/adaptive_rendering_policy.dart';
import 'package:flick/models/song.dart';
import 'package:flick/widgets/common/animated_album_art.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _song = Song(
  id: 'fluid-track',
  title: 'Track',
  artist: 'Artist',
  duration: Duration(minutes: 3),
  fileType: 'FLAC',
  filePath: '/library/fluid-track.flac',
);

Widget _albumArtHost({
  required AdaptiveRenderingPolicy policy,
  required bool motionEnabled,
}) {
  return MaterialApp(
    home: AdaptiveRenderingScope(
      policy: policy,
      child: Scaffold(
        body: SizedBox.square(
          dimension: 220,
          child: AnimatedAlbumArt(
            dominantColor: Colors.red,
            albumName: 'Album',
            artistName: 'Artist',
            representativeSongTitle: 'Track',
            motionEnabled: motionEnabled,
          ),
        ),
      ),
    ),
  );
}

Widget _fluidHost(AdaptiveRenderingPolicy policy) {
  return MaterialApp(
    home: AdaptiveRenderingScope(
      policy: policy,
      child: const Scaffold(
        body: FluidBackground(
          song: _song,
          albumColor: Colors.blue,
          backgroundBlend: 0.5,
          isPlaying: true,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('scope falls back to the normal policy when absent', (
    tester,
  ) async {
    late AdaptiveRenderingPolicy resolved;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            resolved = AdaptiveRenderingScope.of(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(resolved, AdaptiveRenderingPolicy.normal);
  });

  testWidgets('battery saver renders static album art without Motion Art', (
    tester,
  ) async {
    final saver = AdaptiveRenderingPolicy.fromBatterySaver(true);
    await tester.pumpWidget(_albumArtHost(policy: saver, motionEnabled: true));
    await tester.pump();

    expect(
      find.descendant(
        of: find.byType(AnimatedAlbumArt),
        matching: find.byType(MotionArtView),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byType(AnimatedAlbumArt),
        matching: find.byType(AnimatedBuilder),
      ),
      findsNothing,
    );
    expect(tester.binding.transientCallbackCount, 0);

    await tester.pumpWidget(
      _albumArtHost(
        policy: AdaptiveRenderingPolicy.normal,
        motionEnabled: false,
      ),
    );
    await tester.pump();
    expect(
      find.descendant(
        of: find.byType(AnimatedAlbumArt),
        matching: find.byType(AnimatedBuilder),
      ),
      findsOneWidget,
    );
    expect(tester.binding.transientCallbackCount, greaterThan(0));

    await tester.pumpWidget(_albumArtHost(policy: saver, motionEnabled: false));
    await tester.pump();
    expect(
      find.descendant(
        of: find.byType(AnimatedAlbumArt),
        matching: find.byType(AnimatedBuilder),
      ),
      findsNothing,
    );
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('battery saver keeps FluidBackground static', (tester) async {
    final saver = AdaptiveRenderingPolicy.fromBatterySaver(true);
    await tester.pumpWidget(_fluidHost(saver));
    await tester.pump(const Duration(milliseconds: 50));

    expect(
      find.descendant(
        of: find.byType(FluidBackground),
        matching: find.byType(AmbientBackground),
      ),
      findsOneWidget,
    );
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.takeException(), isNull);
  });
}
