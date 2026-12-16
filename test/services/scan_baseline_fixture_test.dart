import 'package:flutter_test/flutter_test.dart';

import '../fixtures/synthetic_scan_library.dart';

void main() {
  test('synthetic scan fixture has stable size, mix, and identities', () {
    final library = buildSyntheticScanLibrary(trackCount: 1000);
    expect(library.tracks, hasLength(1000));
    expect(library.folderUri, '/storage/emulated/0/Music');

    final compositeKeys = {
      for (final song in library.tracks) (song.filePath, song.startOffsetMs),
    };
    expect(compositeKeys, hasLength(1000));

    final mix = library.mix;
    expect(mix['dsd'], 20);
    expect(mix['wavpack'], 40);
    expect(mix['cueTracks'], 40);
    expect(mix['largeArtwork'], greaterThan(0));
    expect(
      mix['flac']! +
          mix['mp3']! +
          mix['wav']! +
          mix['m4a']! +
          mix['ogg']! +
          mix['wavpack']! +
          mix['dsd']!,
      1000,
    );

    final cueTracks = library.tracks
        .where((song) => song.title.startsWith('Cue Group'))
        .toList();
    expect(cueTracks, hasLength(40));
    expect(cueTracks[0].filePath, cueTracks[1].filePath);
    expect(cueTracks[0].startOffsetMs, 0);
    expect(cueTracks[1].startOffsetMs, 240000);

    expect(buildSyntheticScanLibrary(trackCount: 0).tracks, isEmpty);
    expect(
      () => buildSyntheticScanLibrary(trackCount: -1),
      throwsArgumentError,
    );
  });
}
