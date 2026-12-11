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
}
