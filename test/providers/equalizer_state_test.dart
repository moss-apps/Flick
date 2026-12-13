import 'package:flutter_test/flutter_test.dart';

import 'package:flick/providers/equalizer_provider.dart';

void main() {
  group('EqualizerState defaults', () {
    test('fresh state starts with processing disabled', () {
      expect(EqualizerState.initial().enabled, isFalse);
    });

    test('default constructor leaves processing disabled', () {
      const state = EqualizerState(
        graphicGainsDb: <double>[0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
        parametricBands: <ParametricBand>[],
      );

      expect(state.enabled, isFalse);
    });

    test('saved enabled state survives a JSON round-trip', () {
      final saved = EqualizerState.initial().copyWith(enabled: true);

      final restored = EqualizerState.fromJson(saved.toJson());

      expect(restored.enabled, isTrue);
    });

    test('saved disabled state survives a JSON round-trip', () {
      final saved = EqualizerState.initial();

      final restored = EqualizerState.fromJson(saved.toJson());

      expect(restored.enabled, isFalse);
    });

    test('missing enabled field defaults to disabled', () {
      final json = EqualizerState.initial().copyWith(enabled: true).toJson()
        ..remove('enabled');

      expect(EqualizerState.fromJson(json).enabled, isFalse);
    });
  });
}
