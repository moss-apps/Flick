import 'package:flick/services/player_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('resolveRelativeSeekTarget', () {
    test('adds forward and backward deltas', () {
      expect(
        resolveRelativeSeekTarget(
          position: const Duration(seconds: 90),
          delta: const Duration(seconds: 10),
          duration: const Duration(minutes: 4),
        ),
        const Duration(seconds: 100),
      );
      expect(
        resolveRelativeSeekTarget(
          position: const Duration(seconds: 90),
          delta: const Duration(seconds: -5),
          duration: const Duration(minutes: 4),
        ),
        const Duration(seconds: 85),
      );
    });

    test('clamps to the start and end of the track', () {
      expect(
        resolveRelativeSeekTarget(
          position: const Duration(seconds: 3),
          delta: const Duration(seconds: -10),
          duration: const Duration(minutes: 4),
        ),
        Duration.zero,
      );
      expect(
        resolveRelativeSeekTarget(
          position: const Duration(minutes: 3, seconds: 57),
          delta: const Duration(seconds: 10),
          duration: const Duration(minutes: 4),
        ),
        const Duration(minutes: 4),
      );
    });

    test('allows forward seeking when duration is unknown', () {
      expect(
        resolveRelativeSeekTarget(
          position: const Duration(seconds: 30),
          delta: const Duration(seconds: 10),
          duration: Duration.zero,
        ),
        const Duration(seconds: 40),
      );
    });
  });
}
