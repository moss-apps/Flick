import 'package:flutter_test/flutter_test.dart';
import 'package:flick/models/song.dart';

Song _song({
  required String fileType,
  int? sampleRate,
  String? filePath,
}) {
  return Song(
    id: 'track',
    title: 'Track',
    artist: 'Artist',
    duration: const Duration(seconds: 1),
    fileType: fileType,
    sampleRate: sampleRate,
    filePath: filePath,
  );
}

void main() {
  group('DSD rate mapping', () {
    test('labels DSD1024 and DSD2048 exactly', () {
      expect(
        _song(fileType: 'DSF', sampleRate: 45158400).dsdRateLabel,
        'DSD1024',
      );
      expect(
        _song(fileType: 'DFF', sampleRate: 90316800).dsdRateLabel,
        'DSD2048',
      );
    });

    test('DoP carriers divide the bit rate by 16', () {
      expect(Song.dsdToDopRate(2822400), 176400);
      expect(Song.dsdToDopRate(22579200), 1411200);
      expect(Song.dsdToDopRate(45158400), 2822400);
      expect(Song.dsdToDopRate(90316800), 5644800);
    });

    test('PCM rate mappings stay at the managed decimation ceiling', () {
      expect(Song.dsdToPcmRate(45158400), 176400);
      expect(Song.dsdToPcmRate(90316800), 176400);
    });

    test('unknown rates are not guessed', () {
      expect(Song.dsdToDopRate(48000), isNull);
      expect(Song.dsdToPcmRate(48000), isNull);
      expect(Song.dsdToDopRate(null), isNull);
      expect(Song.dsdToPcmRate(null), isNull);
    });
  });

  group('DSD detection', () {
    test('container types are trusted', () {
      expect(_song(fileType: 'DSF').isDsd, isTrue);
      expect(_song(fileType: 'DFF').isDsd, isTrue);
      expect(_song(fileType: 'WV-DSD').isDsd, isTrue);
    });

    test('high-rate PCM is never classified as DSD', () {
      final pcm = _song(fileType: 'FLAC', sampleRate: 45158400);
      expect(pcm.isDsd, isFalse);
      expect(pcm.dsdRateLabel, isEmpty);
    });

    test('a WavPack file needs a known DSD rate', () {
      expect(
        _song(fileType: '', sampleRate: 2822400, filePath: 'a.wv').isDsd,
        isTrue,
      );
      expect(
        _song(fileType: '', sampleRate: 192000, filePath: 'a.wv').isDsd,
        isFalse,
      );
    });

    test('legacy rows may infer DSD only from an exact rate', () {
      expect(_song(fileType: '', sampleRate: 90316800).isDsd, isTrue);
      expect(_song(fileType: '', sampleRate: 96000).isDsd, isFalse);
    });
  });
}
