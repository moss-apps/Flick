import 'package:flutter_test/flutter_test.dart';

import 'package:flick/core/utils/artwork_path_utils.dart';

void main() {
  group('canCarryArtworkPointer', () {
    final timestamp = DateTime.fromMillisecondsSinceEpoch(1700000000000);

    test('drops a missing or empty pointer', () {
      expect(
        canCarryArtworkPointer(
          albumArtPath: null,
          existingLastModified: timestamp,
          existingFileSize: 100,
          lastModified: timestamp,
          fileSize: 100,
        ),
        isFalse,
      );
      expect(
        canCarryArtworkPointer(
          albumArtPath: '',
          existingLastModified: timestamp,
          existingFileSize: 100,
          lastModified: timestamp,
          fileSize: 100,
        ),
        isFalse,
      );
    });

    test('keeps custom artwork even when the file changed', () {
      expect(
        canCarryArtworkPointer(
          albumArtPath: '/docs/album_art_overrides/abc.cover',
          existingLastModified: timestamp,
          existingFileSize: 100,
          lastModified: timestamp.add(const Duration(days: 1)),
          fileSize: 200,
        ),
        isTrue,
      );
    });

    test('keeps auto artwork while timestamp and size match', () {
      expect(
        canCarryArtworkPointer(
          albumArtPath: '/artwork/embedded-artwork:abc',
          existingLastModified: timestamp,
          existingFileSize: 100,
          lastModified: timestamp,
          fileSize: 100,
        ),
        isTrue,
      );
    });

    test('drops auto artwork when the timestamp changes', () {
      expect(
        canCarryArtworkPointer(
          albumArtPath: '/artwork/embedded-artwork:abc',
          existingLastModified: timestamp,
          existingFileSize: 100,
          lastModified: timestamp.add(const Duration(seconds: 1)),
          fileSize: 100,
        ),
        isFalse,
      );
    });

    test('drops auto artwork when the size changes', () {
      expect(
        canCarryArtworkPointer(
          albumArtPath: '/artwork/embedded-artwork:abc',
          existingLastModified: timestamp,
          existingFileSize: 100,
          lastModified: timestamp,
          fileSize: 101,
        ),
        isFalse,
      );
    });

    test('keeps auto artwork when the new size is unknown', () {
      expect(
        canCarryArtworkPointer(
          albumArtPath: '/artwork/embedded-artwork:abc',
          existingLastModified: timestamp,
          existingFileSize: 100,
          lastModified: timestamp,
          fileSize: null,
        ),
        isTrue,
      );
    });
  });
}
