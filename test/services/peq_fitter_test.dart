import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:flick/providers/equalizer_provider.dart';
import 'package:flick/services/autoeq/frequency_curve.dart';
import 'package:flick/services/autoeq/peq_fitter.dart';
import 'package:flick/services/autoeq/squiglink_source.dart';
import 'package:flick/services/eq_response_service.dart';

void main() {
  test('fitter improves a synthetic response and respects headroom', () {
    const synthetic = [
      ParametricBand(
        frequencyHz: 100,
        gainDb: 4.0,
        q: 0.7,
        type: ParametricBandType.lowShelf,
      ),
      ParametricBand(
        frequencyHz: 1800,
        gainDb: -3.0,
        q: 1.5,
        type: ParametricBandType.peaking,
      ),
      ParametricBand(
        frequencyHz: 6500,
        gainDb: 2.0,
        q: 2.0,
        type: ParametricBandType.peaking,
      ),
    ];
    double response(double hz) {
      var sum = 0.0;
      for (final band in synthetic) {
        sum += EqResponseService.bandResponseDb(band: band, hz: hz);
      }
      return sum;
    }

    final points = <FrequencyPoint>[];
    for (var i = 0; i < 240; i++) {
      final hz = 20.0 * math.pow(1000.0, i / 239.0).toDouble();
      // Absolute SPL offset plus an inverted correction curve.
      points.add(FrequencyPoint(hz, 94.5 - response(hz)));
    }
    final measurement = SquiglinkMeasurement(
      id: 'squiglink_testmeasurement',
      siteName: 'Acho Reviews',
      username: 'achoreviews',
      databaseType: 'IEMs',
      baseUrl: 'https://achoreviews.squig.link',
      dataBase: 'https://achoreviews.squig.link/',
      file: 'Synthetic IEM',
      brand: 'Synthetic',
      model: 'IEM',
      displayName: 'Synthetic IEM',
    );
    final data = SquiglinkMeasurementData(
      measurement: measurement,
      curve: MeasurementCurve(points),
      channelCount: 2,
      sourceUrls: const [
        'https://achoreviews.squig.link/data/Synthetic%20IEM%20L.txt',
      ],
    );

    final result = PeqFitter.fit(measurement: data);
    expect(result.entry.provider, 'Squiglink');
    expect(result.entry.generated, isTrue);
    expect(result.entry.measurementId, measurement.id);
    expect(result.entry.author, 'Acho Reviews');
    expect(result.entry.provenance.generated, isTrue);
    expect(result.entry.bands, isNotEmpty);
    expect(result.entry.bands.length, lessThanOrEqualTo(PeqFitter.maxBands));
    expect(result.beforeRmsDb, greaterThan(result.rmsResidualDb));
    expect(result.rmsResidualDb, lessThan(result.beforeRmsDb * 0.75));
    expect(result.preampDb, lessThanOrEqualTo(0));
    expect(result.preampDb, greaterThanOrEqualTo(-24));

    var maxCorrected = -1e9;
    for (var i = 0; i < 300; i++) {
      final hz = 20.0 * math.pow(1000.0, i / 299.0).toDouble();
      var gain = 0.0;
      for (final band in result.entry.bands) {
        gain += EqResponseService.bandResponseDb(band: band, hz: hz);
      }
      if (gain > maxCorrected) maxCorrected = gain;
    }
    expect(
      result.preampDb + maxCorrected,
      lessThanOrEqualTo(0.01),
      reason: 'generated preamp must leave headroom',
    );

    for (final band in result.entry.bands) {
      expect(band.frequencyHz, inInclusiveRange(20, 10000));
      expect(band.gainDb, inInclusiveRange(-12, 6));
      expect(band.q, inInclusiveRange(0.3, 8));
    }

    final again = PeqFitter.fit(measurement: data);
    expect(again.entry.id, result.entry.id);
    expect(
      again.entry.bands.map((b) => b.gainDb).toList(),
      result.entry.bands.map((b) => b.gainDb).toList(),
    );
  });

  test('imported target curves normalize and have stable ids', () {
    final curve = MeasurementCurve(const [
      FrequencyPoint(20, 92),
      FrequencyPoint(500, 95),
      FrequencyPoint(1000, 95),
      FrequencyPoint(2000, 95),
      FrequencyPoint(10000, 92),
    ]);
    final target = TargetCurve.imported('My Target', curve);
    expect(target.dbAt(1000).abs(), lessThan(1e-6));
    final target2 = TargetCurve.imported('My Target', curve);
    expect(target2.id, target.id);
    expect(TargetCurve.flat.dbAt(1000), 0);
  });
}
