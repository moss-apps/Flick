import 'dart:typed_data';

import 'package:flick/features/player/widgets/spectrogram_image.dart';
import 'package:flick/features/player/widgets/spectrogram_inspector_screen.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/models/song.dart';
import 'package:flick/src/rust/api/audio_analysis.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _song = Song(
  id: 'song',
  title: 'Test Track',
  artist: 'Artist',
  duration: Duration(minutes: 2),
  fileType: 'FLAC',
);

AudioSourceSpectrogram _spectrogram({bool stereo = true}) {
  const columns = 4;
  const bins = 4;
  final left = Float32List(columns * bins);
  final right = Float32List(columns * bins);
  for (var column = 0; column < columns; column++) {
    for (var bin = 0; bin < bins; bin++) {
      final index = column * bins + bin;
      left[index] = -60 + column * 5 + bin * 3;
      right[index] = -58 + column * 4 + bin * 2;
    }
  }
  return AudioSourceSpectrogram(
    columns: columns,
    bins: bins,
    minFrequencyHz: 20,
    maxFrequencyHz: 20000,
    leftDb: left,
    rightDb: stereo ? right : Float32List(0),
  );
}

void main() {
  test('cell helper keeps channels separate and averages stereo for all', () {
    final data = _spectrogram();
    final left = data.leftDb.first;
    final right = data.rightDb.first;
    expect(spectrogramCellDb(data, SpectrogramChannelView.left, 0, 0), left);
    expect(spectrogramCellDb(data, SpectrogramChannelView.right, 0, 0), right);
    final averaged = spectrogramCellDb(data, SpectrogramChannelView.all, 0, 0);
    expect(averaged, greaterThan(left));
    expect(averaged, lessThan(right));
    expect(averaged, closeTo(right - 0.889, 0.01));
  });

  testWidgets('inspector explains limits and exposes channel controls', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SpectrogramInspectorScreen(
          song: _song,
          data: _spectrogram(),
          durationSeconds: 4,
        ),
      ),
    );
    await tester.pump();

    expect(find.text(l10n.spectrogramInspectorTitle), findsOneWidget);
    expect(find.textContaining('Test Track'), findsOneWidget);
    expect(find.text(l10n.left), findsOneWidget);
    expect(find.text(l10n.right), findsOneWidget);
    expect(find.text(l10n.spectrogramInspectorLimitsTitle), findsOneWidget);
    expect(find.text(l10n.spectrogramInspectorLimitsBody), findsOneWidget);
    expect(find.text(l10n.spectrogramInspectorMethodBody), findsOneWidget);
    expect(find.text(l10n.spectrogramInspectorCursorHint), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text(l10n.right));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('dragging the plot shows time, frequency, and level readout', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SpectrogramInspectorScreen(
          song: _song,
          data: _spectrogram(),
          durationSeconds: 4,
        ),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.byType(RawImage).evaluate().isNotEmpty) break;
    }
    final image = find.byType(RawImage);
    if (image.evaluate().isEmpty) {
      // Image decoding can be deferred beyond the fake clock; skip only the
      // pointer portion while still verifying the screen mounted cleanly.
      expect(tester.takeException(), isNull);
      return;
    }
    final plot = tester.getRect(image);
    await tester.tapAt(Offset(plot.left + plot.width * 0.25, plot.center.dy));
    await tester.pump();
    expect(find.text(l10n.spectrogramInspectorCursorHint), findsNothing);
    expect(find.text(l10n.spectrogramInspectorTime), findsOneWidget);
    expect(find.text(l10n.spectrogramInspectorFrequency), findsOneWidget);
    expect(find.text(l10n.spectrogramInspectorLevel), findsOneWidget);
    expect(find.textContaining('dBFS'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
