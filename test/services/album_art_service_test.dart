import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flick/data/entities/song_entity.dart';
import 'package:flick/services/album_art_service.dart';
import 'package:image/image.dart' as img;

SongEntity _song(String path) => SongEntity()
  ..filePath = path
  ..title = 'Title'
  ..artist = 'Artist';

/// A valid, realistically large cover (>512 KiB, long edge >1000) so the old
/// normalizer would have resized and JPEG-re-encoded it.
Uint8List _largeArtworkPng() {
  final image = img.Image(width: 1200, height: 900);
  final random = math.Random(7);
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      image.setPixelRgb(
        x,
        y,
        random.nextInt(256),
        random.nextInt(256),
        random.nextInt(256),
      );
    }
  }
  return Uint8List.fromList(img.encodePng(image));
}

void main() {
  group('isFolderCoverImageName', () {
    test('accepts the classic cover/folder names', () {
      expect(isFolderCoverImageName('cover.jpg'), isTrue);
      expect(isFolderCoverImageName('folder.png'), isTrue);
      expect(isFolderCoverImageName('album.webp'), isTrue);
      expect(isFolderCoverImageName('albumart.jpeg'), isTrue);
      expect(isFolderCoverImageName('front.gif'), isTrue);
    });

    test('is case-insensitive', () {
      expect(isFolderCoverImageName('Cover.JPG'), isTrue);
      expect(isFolderCoverImageName('FOLDER.Png'), isTrue);
    });

    test('accepts suffixed variants', () {
      expect(isFolderCoverImageName('cover.front.jpg'), isTrue);
      expect(isFolderCoverImageName('album.1.png'), isTrue);
    });

    test('rejects non-cover images', () {
      expect(isFolderCoverImageName('back.jpg'), isFalse);
      expect(isFolderCoverImageName('track.jpg'), isFalse);
      expect(isFolderCoverImageName('cover.jpg.bak'), isFalse);
    });

    test('rejects non-image extensions', () {
      expect(isFolderCoverImageName('cover.txt'), isFalse);
      expect(isFolderCoverImageName('cover'), isFalse);
    });
  });

  group('resolveMissingArtwork progress', () {
    test('reports every song, including skipped ones', () async {
      final reported = <(int, int)>[];
      await AlbumArtService.instance.resolveMissingArtwork([
        _song(''),
        _song('https://example.com/stream.flac'),
        _song('http://example.com/stream.flac'),
      ], onProgress: (completed, total) => reported.add((completed, total)));

      expect(reported, [(0, 3), (1, 3), (2, 3), (3, 3)]);
    });

    test('reports zero of zero for an empty list', () async {
      final reported = <(int, int)>[];
      await AlbumArtService.instance.resolveMissingArtwork(
        const [],
        onProgress: (completed, total) => reported.add((completed, total)),
      );

      expect(reported, [(0, 0)]);
    });
  });

  group('artwork cache', () {
    late Directory tempDir;
    late Uint8List largePng;

    setUpAll(() {
      largePng = _largeArtworkPng();
    });

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('flick_artwork_');
      AlbumArtService.instance.debugArtworkDirectoryOverride = tempDir;
    });

    tearDown(() async {
      AlbumArtService.instance.debugArtworkDirectoryOverride = null;
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('stores extracted bytes untouched instead of re-encoding', () async {
      expect(largePng.length, greaterThan(512 * 1024));

      final cachedPath = await AlbumArtService.instance
          .cacheArtworkBytesForTest(largePng);

      expect(cachedPath, contains('embedded-artwork:v3:x:0:'));
      expect(await File(cachedPath).readAsBytes(), largePng);
    });

    test('content addressing reuses one file for identical bytes', () async {
      final first = await AlbumArtService.instance.cacheArtworkBytesForTest(
        largePng,
      );
      final second = await AlbumArtService.instance.cacheArtworkBytesForTest(
        largePng,
      );

      expect(second, first);
    });

    test('distinguishes legacy and current managed cache paths', () {
      expect(
        AlbumArtService.isLegacyArtworkPath('embedded-artwork:0123abcd'),
        isTrue,
      );
      expect(
        AlbumArtService.isLegacyArtworkPath('embedded-artwork:v2:0123abcd'),
        isTrue,
      );
      expect(
        AlbumArtService.isLegacyArtworkPath(
          '/data/user/0/app/files/artwork/embedded-artwork:v2:0123abcd',
        ),
        isTrue,
      );
      expect(
        AlbumArtService.isLegacyArtworkPath(
          '/data/user/0/app/files/artwork/embedded-artwork:v3:f:abc:def',
        ),
        isFalse,
      );
      expect(
        AlbumArtService.isManagedArtworkPath('embedded-artwork:0123abcd'),
        isTrue,
      );
      expect(
        AlbumArtService.isManagedArtworkPath('embedded-artwork:v2:0123abcd'),
        isTrue,
      );
      expect(
        AlbumArtService.isManagedArtworkPath(
          '/data/user/0/app/files/artwork/embedded-artwork:v3:e:abc:def',
        ),
        isTrue,
      );
      expect(
        AlbumArtService.isManagedArtworkPath(
          '/data/user/0/app/files/album_art_overrides/abc.cover',
        ),
        isFalse,
      );
      expect(
        AlbumArtService.isManagedArtworkPath('https://example.com/cover.jpg'),
        isFalse,
      );
    });

    test('refreshes replaced and deleted folder covers', () async {
      final musicDir = Directory('${tempDir.path}/music');
      await musicDir.create();
      final audio = File('${musicDir.path}/track.flac');
      await audio.writeAsBytes([0, 1, 2, 3]);
      final cover = File('${musicDir.path}/cover.jpg');
      final firstBytes = Uint8List.fromList(largePng);
      await cover.writeAsBytes(firstBytes);

      final first = await AlbumArtService.instance.resolveArtworkPath(
        audioSourcePath: audio.path,
      );
      expect(first, isNotNull);
      expect(first, contains('embedded-artwork:v3:f:'));
      expect(await File(first!).readAsBytes(), firstBytes);

      final secondBytes = Uint8List.fromList(
        img.encodePng(img.Image(width: 2, height: 2)),
      );
      await cover.writeAsBytes(secondBytes);
      final second = await AlbumArtService.instance.resolveArtworkPath(
        existingPath: first,
        audioSourcePath: audio.path,
      );
      expect(second, isNotNull);
      expect(second, isNot(first));
      expect(await File(second!).readAsBytes(), secondBytes);

      await cover.delete();
      final third = await AlbumArtService.instance.resolveArtworkPath(
        existingPath: second,
        audioSourcePath: audio.path,
      );
      expect(third, isNull);
    });
  });
}
