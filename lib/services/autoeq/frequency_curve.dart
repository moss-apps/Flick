import 'dart:math' as math;

class FrequencyPoint {
  const FrequencyPoint(this.frequencyHz, this.db);

  final double frequencyHz;
  final double db;
}

/// A parsed frequency response, sorted by frequency and usable for interpolation.
class MeasurementCurve {
  MeasurementCurve(List<FrequencyPoint> points)
    : points = List.unmodifiable(
        [...points]..sort((a, b) => a.frequencyHz.compareTo(b.frequencyHz)),
      ) {
    if (this.points.length < 2) {
      throw const FormatException('Measurement needs at least two points');
    }
  }

  final List<FrequencyPoint> points;

  double get minHz => points.first.frequencyHz;
  double get maxHz => points.last.frequencyHz;

  /// Interpolate dB at [hz] on a log-frequency axis, flat outside the data.
  double dbAt(double hz) {
    if (hz <= points.first.frequencyHz) return points.first.db;
    if (hz >= points.last.frequencyHz) return points.last.db;
    var lo = 0;
    var hi = points.length - 1;
    while (hi - lo > 1) {
      final mid = (lo + hi) >> 1;
      if (points[mid].frequencyHz <= hz) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    final a = points[lo];
    final b = points[hi];
    final fa = math.log(a.frequencyHz);
    final fb = math.log(b.frequencyHz);
    final t = (math.log(hz) - fa) / (fb - fa);
    return a.db + (b.db - a.db) * t;
  }

  /// Normalize the 500 Hz–1 kHz average to 0 dB. Raw measurement files are
  /// usually stored at absolute SPL and must not leak that offset into a fit.
  MeasurementCurve normalized() {
    final samples = <double>[];
    for (var i = 0; i < 24; i++) {
      final hz = 500.0 * math.pow(2.0, i / 24.0).toDouble();
      samples.add(dbAt(hz));
    }
    final mean = samples.reduce((a, b) => a + b) / samples.length;
    return MeasurementCurve([
      for (final p in points) FrequencyPoint(p.frequencyHz, p.db - mean),
    ]);
  }

  List<FrequencyPoint> sample(List<double> frequenciesHz) => [
    for (final hz in frequenciesHz) FrequencyPoint(hz, dbAt(hz)),
  ];

  static MeasurementCurve average(List<MeasurementCurve> curves) {
    if (curves.isEmpty) {
      throw const FormatException('No channels to average');
    }
    if (curves.length == 1) return curves.first;
    final grid = curves.first.points.map((p) => p.frequencyHz).toList();
    final result = <FrequencyPoint>[];
    for (final hz in grid) {
      var sum = 0.0;
      for (final curve in curves) {
        sum += curve.dbAt(hz);
      }
      result.add(FrequencyPoint(hz, sum / curves.length));
    }
    return MeasurementCurve(result);
  }
}

/// Parse a REW-style text export (`frequency<TAB>dB[<TAB>phase]`). Comment
/// lines start with `*`, headers/non-numeric lines are ignored.
MeasurementCurve parseRewCurve(String text) {
  final byFrequency = <int, List<double>>{};
  for (final rawLine in text.split(RegExp(r'\r?\n'))) {
    final line = rawLine.trim();
    if (line.isEmpty || line.startsWith('*') || line.startsWith('#')) continue;
    final parts = line.split(RegExp(r'[\s,;]+'));
    if (parts.length < 2) continue;
    final hz = double.tryParse(parts[0]);
    final db = double.tryParse(parts[1]);
    if (hz == null || db == null || !hz.isFinite || !db.isFinite || hz <= 0) {
      continue;
    }
    // Collapse duplicate frequencies by averaging them.
    final key = (hz * 1000).round();
    byFrequency.putIfAbsent(key, () => []).add(db);
  }
  final points = <FrequencyPoint>[];
  final keys = byFrequency.keys.toList()..sort();
  for (final key in keys) {
    final values = byFrequency[key]!;
    points.add(
      FrequencyPoint(
        key / 1000.0,
        values.reduce((a, b) => a + b) / values.length,
      ),
    );
  }
  if (points.length < 16) {
    throw const FormatException('Measurement has too few valid points');
  }
  final curve = MeasurementCurve(points);
  if (curve.minHz > 200 || curve.maxHz < 5000) {
    throw const FormatException('Measurement frequency range is too narrow');
  }
  return curve;
}
