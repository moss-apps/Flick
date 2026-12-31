import 'package:flutter_test/flutter_test.dart';

import 'package:flick/models/eq_provenance.dart';
import 'package:flick/providers/equalizer_provider.dart';
import 'package:flick/services/autoeq_catalog_service.dart';
import 'package:flick/services/eq_preset_service.dart';

void main() {
  const provenance = EqProvenance(
    provider: 'OPRA',
    author: 'oratory1990',
    sourceUrl: 'https://example.com/preset',
    license: 'CC BY-SA 4.0',
    details: 'Harman Target',
    generated: true,
    measurementId: 'm1',
    targetId: 't1',
  );

  test('EqProvenance round-trips through JSON', () {
    final parsed = EqProvenance.fromJson(provenance.toJson());
    expect(parsed.provider, 'OPRA');
    expect(parsed.author, 'oratory1990');
    expect(parsed.sourceUrl, 'https://example.com/preset');
    expect(parsed.license, 'CC BY-SA 4.0');
    expect(parsed.details, 'Harman Target');
    expect(parsed.generated, isTrue);
    expect(parsed.measurementId, 'm1');
    expect(parsed.targetId, 't1');
    expect(const EqProvenance().isEmpty, isTrue);
  });

  test(
    'AutoEqEntry serialization preserves provenance and preset carries it',
    () {
      final entry = AutoEqEntry.fromJson({
        'id': 'entry-1',
        'b': 'Sennheiser',
        'm': 'HD 650',
        't': 'over-ear',
        's': 'oratory1990',
        'pa': -5.5,
        'g': [
          [1000, -3.0, 1.2, 'PK'],
        ],
        'pr': 'OPRA',
        'a': 'oratory1990',
        'u': 'https://example.com/preset',
        'l': 'CC BY-SA 4.0',
        'd': 'Harman Target',
        'gen': true,
        'mid': 'm1',
        'tid': 't1',
      });
      expect(entry.provenance.provider, 'OPRA');
      expect(entry.provenance.author, 'oratory1990');
      expect(entry.provenance.generated, isTrue);

      final roundTrip = AutoEqEntry.fromJson(entry.toJson());
      expect(roundTrip.id, entry.id);
      expect(roundTrip.provider, 'OPRA');
      expect(roundTrip.author, 'oratory1990');
      expect(roundTrip.sourceUrl, 'https://example.com/preset');
      expect(roundTrip.license, 'CC BY-SA 4.0');
      expect(roundTrip.details, 'Harman Target');
      expect(roundTrip.generated, isTrue);
      expect(roundTrip.measurementId, 'm1');
      expect(roundTrip.targetId, 't1');

      final preset = entry.toEqPreset();
      expect(preset.provenance?.provider, 'OPRA');
      expect(preset.provenance?.generated, isTrue);
    },
  );

  test('EqPreset and EqualizerState persist provenance', () {
    final preset = EqPreset(
      id: 'custom_1',
      name: 'My Preset',
      enabled: true,
      mode: EqMode.parametric,
      preampDb: -5.5,
      graphicGainsDb: List<double>.filled(10, 0),
      parametricBands: const [
        ParametricBand(
          frequencyHz: 1000,
          gainDb: -3.0,
          q: 1.2,
          type: ParametricBandType.peaking,
        ),
      ],
      provenance: provenance,
    );
    final presetJson = preset.toJson();
    final parsedPreset = EqPreset.fromJson(presetJson);
    expect(parsedPreset.provenance?.provider, 'OPRA');
    expect(parsedPreset.provenance?.author, 'oratory1990');
    expect(parsedPreset.provenance?.generated, isTrue);

    final cleared = parsedPreset.copyWith(clearProvenance: true);
    expect(cleared.provenance, isNull);

    final state = EqualizerState.initial().copyWith(provenance: provenance);
    final stateJson = state.toJson();
    final parsedState = EqualizerState.fromJson(stateJson);
    expect(parsedState.provenance?.provider, 'OPRA');
    expect(parsedState.provenance?.measurementId, 'm1');

    final clearedState = parsedState.copyWith(clearProvenance: true);
    expect(clearedState.provenance, isNull);
  });
}
