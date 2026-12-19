import 'package:flick/models/adaptive_rendering_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normal policy keeps all visual rendering and 250ms progress', () {
    const policy = AdaptiveRenderingPolicy.normal;
    expect(policy, AdaptiveRenderingPolicy.fromBatterySaver(false));
    expect(policy.batterySaverActive, isFalse);
    expect(policy.visualizerEnabled, isTrue);
    expect(policy.motionArtEnabled, isTrue);
    expect(policy.fluidMotionEnabled, isTrue);
    expect(policy.kenBurnsEnabled, isTrue);
    expect(policy.karaokeMotionEnabled, isTrue);
    expect(
      policy.fullPlayerProgressInterval,
      const Duration(milliseconds: 250),
    );
  });

  test('battery saver policy disables visual motion and slows progress', () {
    final policy = AdaptiveRenderingPolicy.fromBatterySaver(true);
    expect(policy.batterySaverActive, isTrue);
    expect(policy.visualizerEnabled, isFalse);
    expect(policy.motionArtEnabled, isFalse);
    expect(policy.fluidMotionEnabled, isFalse);
    expect(policy.kenBurnsEnabled, isFalse);
    expect(policy.karaokeMotionEnabled, isFalse);
    expect(
      policy.fullPlayerProgressInterval,
      const Duration(milliseconds: 500),
    );
    expect(policy, isNot(AdaptiveRenderingPolicy.normal));
  });
}
