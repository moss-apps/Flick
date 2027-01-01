import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';

import 'package:flick/models/eq_limits.dart';
import 'package:flick/providers/equalizer_provider.dart';
import 'package:flick/services/autoeq/frequency_curve.dart';
import 'package:flick/services/autoeq/squiglink_source.dart';
import 'package:flick/services/autoeq_catalog_service.dart';
import 'package:flick/services/autoeq_format.dart';
import 'package:flick/services/eq_response_service.dart';

/// A target response. Only flat and user-imported targets are bundled by
/// default; third-party target redistribution has to be reviewed separately.
class TargetCurve {
  const TargetCurve._({required this.id, required this.name, this.curve});

  final String id;
  final String name;
  final MeasurementCurve? curve;

  static const flat = TargetCurve._(id: 'flat', name: 'Flat');

  factory TargetCurve.imported(String name, MeasurementCurve curve) {
    final normalized = curve.normalized();
    return TargetCurve._(
      id: 'imported_${sha256.convert(utf8.encode(name)).toString().substring(0, 12)}',
      name: name,
      curve: normalized,
    );
  }

  double dbAt(double hz) => curve?.dbAt(hz) ?? 0.0;
}

class FitResult {
  const FitResult({
    required this.entry,
    required this.preampDb,
    required this.rmsResidualDb,
    required this.beforeRmsDb,
    required this.measured,
    required this.target,
    required this.corrected,
    required this.fitterVersion,
  });

  final AutoEqEntry entry;
  final double preampDb;
  final double rmsResidualDb;
  final double beforeRmsDb;
  final MeasurementCurve measured;
  final MeasurementCurve target;
  final MeasurementCurve corrected;
  final String fitterVersion;
}

/// Pure-Dart, deterministic parametric EQ fitter for locally generated presets.
///
/// Generated filters obey the same strict ranges as catalog presets. Bounds are
/// optimization constraints, not clamps on imported data: an invalid result
/// fails validation rather than being silently changed.
class PeqFitter {
  PeqFitter._();

  static const fitterVersion = '1';
  static const maxBands = 10;
  static const minFrequencyHz = 20.0;
  static const maxFrequencyHz = 10000.0;
  static const maxBoostDb = 6.0;
  static const maxCutDb = 12.0;
  static const minQ = 0.3;
  static const maxQ = 8.0;
  static const preampMarginDb = 1.0;
  static const sampleRateHz = EqResponseService.defaultSampleRateHz;

  static final List<double> _grid = _buildGrid();

  static List<double> _buildGrid() {
    const count = 160;
    final out = <double>[];
    final lo = math.log(20.0);
    final hi = math.log(20000.0);
    for (var i = 0; i < count; i++) {
      out.add(math.exp(lo + (hi - lo) * i / (count - 1)));
    }
    return List.unmodifiable(out);
  }

  static FitResult fit({
    required SquiglinkMeasurementData measurement,
    TargetCurve target = TargetCurve.flat,
    int maxBandCount = maxBands,
  }) {
    final normalized = measurement.curve.normalized();
    final desiredGrid = [
      for (final hz in _grid)
        (target.dbAt(hz) - normalized.dbAt(hz))
            .clamp(-maxCutDb, maxBoostDb)
            .toDouble(),
    ];

    // Optimize only inside the stated correction range; above 10 kHz the fitted
    // high-frequency skirt is still included in the preamp headroom check.
    final fitEnd = _grid.lastIndexWhere((hz) => hz <= maxFrequencyHz);
    final fitCount = fitEnd + 1;
    final response = List<double>.filled(_grid.length, 0.0);
    final bands = <ParametricBand>[];
    final baselineSse = _sse(desiredGrid, response, fitCount);

    for (var band = 0; band < maxBandCount; band++) {
      var peakIndex = 0;
      var peakAbs = 0.0;
      for (var i = 0; i < fitCount; i++) {
        final residual = (desiredGrid[i] - response[i]).abs();
        if (residual > peakAbs) {
          peakAbs = residual;
          peakIndex = i;
        }
      }
      if (peakAbs < 0.25) break;
      final peakHz = _grid[peakIndex];
      final peakGain = (desiredGrid[peakIndex] - response[peakIndex]).clamp(
        -maxCutDb,
        maxBoostDb,
      );

      final types = <ParametricBandType>[
        ParametricBandType.peaking,
        if (peakHz <= 150) ParametricBandType.lowShelf,
        if (peakHz >= 5000) ParametricBandType.highShelf,
      ];
      final qCandidates = <double>[
        0.4,
        0.6,
        0.85,
        1.1,
        1.4,
        1.9,
        2.6,
        3.6,
        5.0,
        7.0,
      ];
      final freqFactors = <double>[0.8, 0.92, 1.0, 1.08, 1.25];
      final gainFactors = <double>[0.55, 0.75, 0.9, 1.0, 1.15];

      ParametricBand? best;
      List<double>? bestResponse;
      var bestSse = _sse(desiredGrid, response, fitCount);
      final minImprovement = (baselineSse * 0.0005 / (band + 1)).clamp(
        1e-6,
        double.infinity,
      );

      for (final type in types) {
        for (final q in qCandidates) {
          if (type != ParametricBandType.peaking && q > 1.2) continue;
          for (final freqFactor in freqFactors) {
            final frequency = (peakHz * freqFactor)
                .clamp(minFrequencyHz, maxFrequencyHz)
                .toDouble();
            for (final gainFactor in gainFactors) {
              final gain = (peakGain * gainFactor)
                  .clamp(-maxCutDb, maxBoostDb)
                  .toDouble();
              if (gain.abs() < 0.15) continue;
              final candidate = ParametricBand(
                frequencyHz: frequency,
                gainDb: gain,
                q: q.clamp(minQ, maxQ).toDouble(),
                type: type,
              );
              final candidateResponse = _applyBand(
                response,
                candidate,
                fitCount,
              );
              final sse = _sse(desiredGrid, candidateResponse, fitCount);
              if (sse < bestSse - minImprovement) {
                bestSse = sse;
                best = candidate;
                bestResponse = candidateResponse;
              }
            }
          }
        }
      }

      if (best == null || bestResponse == null) break;
      bands.add(best);
      for (var i = 0; i < response.length; i++) {
        response[i] = bestResponse[i];
      }
    }

    if (bands.isEmpty) {
      // Even a flat correction needs a valid profile/preamp; retain one 0 dB
      // band because AutoEqProfile requires at least one filter.
      bands.add(
        const ParametricBand(
          frequencyHz: 1000,
          gainDb: 0,
          q: 1.0,
          type: ParametricBandType.peaking,
        ),
      );
    }

    _refine(bands, desiredGrid, response, fitCount);

    final finalResponse = _combinedResponse(bands, _grid.length);
    var maxBoost = 0.0;
    for (final value in finalResponse) {
      if (value > maxBoost) maxBoost = value;
    }
    var preamp = -(maxBoost > 0 ? maxBoost + preampMarginDb : 0.0);
    preamp = math.max(preamp, EqLimits.minPreampDb);
    // If stacked boosts would require more than the supported preamp range,
    // scale the generated boost down until it is safely representable.
    var scale = 1.0;
    var safety = 0;
    while (-preamp + 0.0001 < maxBoost && maxBoost > 0 && safety++ < 12) {
      scale *= 0.9;
      for (var i = 0; i < bands.length; i++) {
        final b = bands[i];
        bands[i] = ParametricBand(
          frequencyHz: b.frequencyHz,
          gainDb: b.gainDb * scale,
          q: b.q,
          type: b.type,
        );
      }
      final scaledResponse = _combinedResponse(bands, _grid.length);
      maxBoost = 0.0;
      for (final value in scaledResponse) {
        if (value > maxBoost) maxBoost = value;
      }
      preamp = math.max(
        -(maxBoost > 0 ? maxBoost + preampMarginDb : 0.0),
        EqLimits.minPreampDb,
      );
    }

    final filtersJson = [
      for (final band in bands)
        [
          _round(band.frequencyHz, 3),
          _round(band.gainDb, 3),
          _round(band.q, 3),
          switch (band.type) {
            ParametricBandType.peaking => 'PK',
            ParametricBandType.lowShelf => 'LS',
            ParametricBandType.highShelf => 'HS',
            _ => throw StateError('Generated unsupported filter type'),
          },
        ],
    ];
    final preampRounded = _round(preamp, 2);
    final AutoEqProfile profile;
    try {
      profile = AutoEqProfile.fromJson({'pa': preampRounded, 'g': filtersJson});
    } catch (e) {
      throw StateError('Generated profile failed validation: $e');
    }
    final validBands = [
      for (final filter in profile.filters)
        ParametricBand(
          frequencyHz: filter.frequencyHz,
          gainDb: filter.gainDb,
          q: filter.q,
          type: switch (filter.type) {
            'PK' => ParametricBandType.peaking,
            'LS' => ParametricBandType.lowShelf,
            'HS' => ParametricBandType.highShelf,
            _ => throw StateError('Unsupported generated filter'),
          },
        ),
    ];

    final fittedResponse = _combinedResponse(validBands, _grid.length);
    var sseBefore = 0.0;
    var sseAfter = 0.0;
    for (var i = 0; i < fitCount; i++) {
      sseBefore += math.pow(desiredGrid[i], 2);
      sseAfter += math.pow(desiredGrid[i] - fittedResponse[i], 2);
    }
    final beforeRms = math.sqrt(sseBefore / fitCount);
    final afterRms = math.sqrt(sseAfter / fitCount);

    final corrected = MeasurementCurve([
      for (final point in normalized.points)
        FrequencyPoint(
          point.frequencyHz,
          point.db + _responseAt(validBands, point.frequencyHz),
        ),
    ]);
    final targetCurve = MeasurementCurve([
      for (final point in normalized.points)
        FrequencyPoint(point.frequencyHz, target.dbAt(point.frequencyHz)),
    ]);

    final measurementInfo = measurement.measurement;
    final entryHash = sha256.convert(
      utf8.encode(
        '${measurementInfo.id}|${target.id}|$fitterVersion|'
        '${preampRounded.toStringAsFixed(2)}|'
        '${filtersJson.toString()}',
      ),
    );
    final type = switch (measurementInfo.databaseType.toLowerCase()) {
      'iem' || 'iems' => 'in-ear',
      'earbud' || 'earbuds' => 'earbud',
      '5128' => 'in-ear',
      _ => 'over-ear',
    };
    final sourceUrl = measurement.sourceUrls.isEmpty
        ? measurementInfo.sourceUrl
        : measurement.sourceUrls.first;
    final entry = AutoEqEntry.fromJson({
      'id': 'squiglink_${entryHash.toString()}',
      'b': measurementInfo.brand,
      'm': measurementInfo.model,
      'n': measurementInfo.displayName,
      't': type,
      's': measurementInfo.siteName,
      'pa': profile.preampDb,
      'g': profile.filters.map((f) => f.toJson()).toList(),
      'pr': 'Squiglink',
      'a': measurementInfo.siteName,
      'u': sourceUrl,
      'l': 'Measurement creator terms',
      'd': target.name,
      'tg': target.name,
      'gen': true,
      'mid': measurementInfo.id,
      'tid': target.id,
    });

    return FitResult(
      entry: entry,
      preampDb: profile.preampDb,
      rmsResidualDb: afterRms,
      beforeRmsDb: beforeRms,
      measured: normalized,
      target: targetCurve,
      corrected: corrected,
      fitterVersion: fitterVersion,
    );
  }

  static void _refine(
    List<ParametricBand> bands,
    List<double> desired,
    List<double> response,
    int fitCount,
  ) {
    void recompute() {
      final next = _combinedResponse(bands, fitCount);
      for (var i = 0; i < fitCount; i++) {
        response[i] = next[i];
      }
    }

    recompute();
    var bestSse = _sse(desired, response, fitCount);
    for (var pass = 0; pass < 2; pass++) {
      for (var i = 0; i < bands.length; i++) {
        final original = bands[i];
        var bestBand = original;
        var improved = false;
        final trials = <ParametricBand>[];
        for (final dGain in [-0.5, 0.5, -0.2, 0.2]) {
          trials.add(
            ParametricBand(
              frequencyHz: original.frequencyHz,
              gainDb: (original.gainDb + dGain)
                  .clamp(-maxCutDb, maxBoostDb)
                  .toDouble(),
              q: original.q,
              type: original.type,
            ),
          );
        }
        for (final fFactor in [0.88, 0.94, 1.06, 1.14]) {
          trials.add(
            ParametricBand(
              frequencyHz: (original.frequencyHz * fFactor)
                  .clamp(minFrequencyHz, maxFrequencyHz)
                  .toDouble(),
              gainDb: original.gainDb,
              q: original.q,
              type: original.type,
            ),
          );
        }
        for (final qFactor in [0.82, 0.92, 1.08, 1.22]) {
          trials.add(
            ParametricBand(
              frequencyHz: original.frequencyHz,
              gainDb: original.gainDb,
              q: (original.q * qFactor).clamp(minQ, maxQ).toDouble(),
              type: original.type,
            ),
          );
        }
        for (final trial in trials) {
          bands[i] = trial;
          final nextResponse = _combinedResponse(bands, fitCount);
          final sse = _sse(desired, nextResponse, fitCount);
          if (sse < bestSse - 1e-7) {
            bestSse = sse;
            bestBand = trial;
            improved = true;
          }
        }
        bands[i] = bestBand;
        if (improved) {
          recompute();
        } else {
          recompute();
        }
      }
    }
  }

  static double _sse(List<double> desired, List<double> response, int count) {
    var sum = 0.0;
    for (var i = 0; i < count; i++) {
      final diff = desired[i] - response[i];
      sum += diff * diff;
    }
    return sum;
  }

  static List<double> _applyBand(
    List<double> current,
    ParametricBand band,
    int count,
  ) {
    final out = List<double>.of(current);
    for (var i = 0; i < count; i++) {
      out[i] += _bandDb(band, _grid[i]);
    }
    return out;
  }

  static List<double> _combinedResponse(List<ParametricBand> bands, int count) {
    final out = List<double>.filled(count, 0.0);
    for (var i = 0; i < count; i++) {
      final hz = _grid[i];
      var sum = 0.0;
      for (final band in bands) {
        sum += _bandDb(band, hz);
      }
      out[i] = sum;
    }
    return out;
  }

  static double _responseAt(List<ParametricBand> bands, double hz) {
    var sum = 0.0;
    for (final band in bands) {
      sum += _bandDb(band, hz);
    }
    return sum;
  }

  static double _bandDb(ParametricBand band, double hz) {
    return EqResponseService.bandResponseDb(
      band: band,
      hz: hz,
      sampleRateHz: sampleRateHz,
    );
  }

  static double _round(double value, int digits) {
    final factor = math.pow(10, digits).toDouble();
    return (value * factor).roundToDouble() / factor;
  }
}
