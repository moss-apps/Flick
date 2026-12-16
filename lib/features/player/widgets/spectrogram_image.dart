import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flick/src/rust/api/audio_analysis.dart';

enum SpectrogramChannelView { all, left, right }

/// Reads one cell of the log-frequency, log-time spectrogram grid.
double spectrogramCellDb(
  AudioSourceSpectrogram data,
  SpectrogramChannelView view,
  int column,
  int bin,
) {
  final index = column * data.bins + bin;
  final left = data.leftDb[index];
  final right = data.rightDb.isEmpty ? left : data.rightDb[index];
  if (view == SpectrogramChannelView.right && data.rightDb.isNotEmpty) {
    return right;
  }
  if (view != SpectrogramChannelView.all) return left;
  // Average the two channel powers (−3.0103 dB at equal levels).
  final maxDb = math.max(left, right);
  final minDb = math.min(left, right);
  return maxDb +
      10 * math.log(1 + math.pow(10, (minDb - maxDb) / 10)) / math.ln10 -
      3.010299956639812;
}

Future<ui.Image> renderSpectrogramImage(
  AudioSourceSpectrogram data,
  SpectrogramChannelView view,
) {
  final columns = data.columns;
  final bins = data.bins;
  final pixels = Uint8List(columns * bins * 4);
  final lut = _spectrogramLut;

  for (var column = 0; column < columns; column++) {
    for (var bin = 0; bin < bins; bin++) {
      final db = spectrogramCellDb(data, view, column, bin);
      final level = ((db + 120) / 120).clamp(0.0, 1.0);
      final lutIndex = (level * 255).round() * 3;
      final row = bins - 1 - bin;
      final pixel = (row * columns + column) * 4;
      pixels[pixel] = lut[lutIndex];
      pixels[pixel + 1] = lut[lutIndex + 1];
      pixels[pixel + 2] = lut[lutIndex + 2];
      pixels[pixel + 3] = 255;
    }
  }

  final completer = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    pixels,
    columns,
    bins,
    ui.PixelFormat.rgba8888,
    completer.complete,
  );
  return completer.future;
}

final Uint8List _spectrogramLut = _buildSpectrogramLut();

Uint8List _buildSpectrogramLut() {
  const stops = <(double, int, int, int)>[
    (0.0, 5, 5, 13),
    (0.16, 26, 11, 61),
    (0.34, 85, 15, 121),
    (0.52, 176, 26, 122),
    (0.68, 232, 75, 47),
    (0.84, 247, 176, 43),
    (1.0, 255, 255, 242),
  ];
  final lut = Uint8List(256 * 3);
  var stop = 0;
  for (var i = 0; i < 256; i++) {
    final t = i / 255;
    while (stop < stops.length - 2 && t > stops[stop + 1].$1) {
      stop++;
    }
    final start = stops[stop];
    final end = stops[stop + 1];
    final fraction = ((t - start.$1) / (end.$1 - start.$1)).clamp(0.0, 1.0);
    lut[i * 3] = (start.$2 + (end.$2 - start.$2) * fraction).round();
    lut[i * 3 + 1] = (start.$3 + (end.$3 - start.$3) * fraction).round();
    lut[i * 3 + 2] = (start.$4 + (end.$4 - start.$4) * fraction).round();
  }
  return lut;
}
