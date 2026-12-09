import 'package:flutter_test/flutter_test.dart';
import 'package:flick/widgets/common/artwork_image_provider.dart';

void main() {
  group('BoundedArtworkImage.targetSizeFor', () {
    test('covers a square box without distortion', () {
      final target = BoundedArtworkImage.targetSizeFor(
        intrinsicWidth: 1000,
        intrinsicHeight: 1000,
        maxWidth: 300,
        maxHeight: 200,
      );

      expect(target.width, 300);
      expect(target.height, 300);
    });

    test('landscape source keeps enough pixels for a cover crop', () {
      final target = BoundedArtworkImage.targetSizeFor(
        intrinsicWidth: 2000,
        intrinsicHeight: 1000,
        maxWidth: 300,
        maxHeight: 200,
      );

      expect(target.width, 400);
      expect(target.height, 200);
    });

    test('portrait source keeps enough pixels for a cover crop', () {
      final target = BoundedArtworkImage.targetSizeFor(
        intrinsicWidth: 1000,
        intrinsicHeight: 2000,
        maxWidth: 300,
        maxHeight: 200,
      );

      expect(target.width, 300);
      expect(target.height, 600);
    });

    test('preserves the source aspect ratio', () {
      final target = BoundedArtworkImage.targetSizeFor(
        intrinsicWidth: 3000,
        intrinsicHeight: 2000,
        maxWidth: 200,
        maxHeight: 100,
      );

      expect(target.width, 200);
      expect(target.height, 133);
    });

    test('never upscales a source smaller than the target', () {
      final target = BoundedArtworkImage.targetSizeFor(
        intrinsicWidth: 100,
        intrinsicHeight: 50,
        maxWidth: 300,
        maxHeight: 200,
      );

      expect(target.width, isNull);
      expect(target.height, isNull);
    });

    test('a single axis preserves the other by aspect ratio', () {
      final target = BoundedArtworkImage.targetSizeFor(
        intrinsicWidth: 1000,
        intrinsicHeight: 500,
        maxWidth: 300,
      );

      expect(target.width, 300);
      expect(target.height, 150);
    });

    test('invalid intrinsic dimensions decode at native size', () {
      final target = BoundedArtworkImage.targetSizeFor(
        intrinsicWidth: 0,
        intrinsicHeight: 0,
        maxWidth: 300,
        maxHeight: 300,
      );

      expect(target.width, isNull);
      expect(target.height, isNull);
    });
  });

  group('BoundedArtworkImage keys', () {
    test('same path and target share an image-cache key', () {
      const a = BoundedArtworkImage(
        path: '/tmp/cover.jpg',
        maxWidth: 300,
        maxHeight: 200,
      );
      const b = BoundedArtworkImage(
        path: '/tmp/cover.jpg',
        maxWidth: 300,
        maxHeight: 200,
      );

      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('different targets decode separately', () {
      const a = BoundedArtworkImage(
        path: '/tmp/cover.jpg',
        maxWidth: 300,
        maxHeight: 200,
      );
      const b = BoundedArtworkImage(
        path: '/tmp/cover.jpg',
        maxWidth: 600,
        maxHeight: 400,
      );

      expect(a, isNot(b));
    });
  });
}
