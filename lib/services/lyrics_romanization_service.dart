import 'dart:async';

import 'package:flutter/services.dart';

typedef JapaneseReadingLoader =
    Future<List<String?>> Function(List<String> texts);
typedef ChineseReadingLoader =
    Future<List<String?>> Function(List<String> texts);

/// Lightweight, offline romanization for lyric display.
///
/// Korean Hangul (Revised Romanization) and Japanese kana (Hepburn) are
/// romanized directly. Japanese lines that also contain kanji ask the Android
/// host for Kuromoji readings first, so those readings can be romanized with
/// the same kana rules. Chinese lyrics without Japanese kana ask the host for
/// Mandarin Pinyin instead of being sent through the Japanese dictionary.
/// The original lyric text is always what gets saved or exported.
class LyricsRomanizationService {
  static const MethodChannel _channel = MethodChannel(
    'com.mossapps.flick/lyrics_romanization',
  );

  final JapaneseReadingLoader _japaneseReader;
  final ChineseReadingLoader _chineseReader;
  final Map<String, String?> _cache = {};

  LyricsRomanizationService({
    JapaneseReadingLoader? japaneseReader,
    ChineseReadingLoader? chineseReader,
  }) : _japaneseReader = japaneseReader ?? _platformJapaneseReadings,
       _chineseReader = chineseReader ?? _platformChineseReadings;

  /// Returns a romanized version of [line], or null when the line contains no
  /// romanizable script (or would be unchanged).
  ///
  /// Lines that need Japanese kanji readings return their kana-only partial
  /// result here. Use [romanizeLines] to load the complete reading.
  String? romanizeLine(String line) {
    if (_cache.containsKey(line)) return _cache[line];
    final result = _normalize(line, _romanize(line));
    // A line containing Han characters may still need context-aware Japanese
    // or Mandarin readings. Do not cache the sync partial and poison that pass.
    if (!_hasKanji(line)) {
      _cache[line] = result;
    }
    return result;
  }

  /// Resolves the complete romanization for [lines].
  ///
  /// Japanese lyrics use Kuromoji readings for kanji. Chinese lyrics use
  /// Mandarin Pinyin. The distinction is made per lyric set: kana anywhere
  /// marks the set as Japanese, while Han-only text is treated as Chinese.
  Future<List<String?>> romanizeLines(List<String> lines) async {
    final unique = lines.toSet();
    final hasJapaneseContext = unique.any(_hasKana);
    final unresolvedJapanese = <String>[];
    final unresolvedChinese = <String>[];
    for (final line in unique) {
      if (_cache.containsKey(line) || !_hasKanji(line)) continue;
      if (hasJapaneseContext) {
        unresolvedJapanese.add(line);
      } else {
        unresolvedChinese.add(line);
      }
    }

    if (unresolvedJapanese.isNotEmpty) {
      try {
        final readings = await _japaneseReader(unresolvedJapanese);
        for (var i = 0; i < unresolvedJapanese.length; i++) {
          final reading = i < readings.length ? readings[i] : null;
          _cache[unresolvedJapanese[i]] = _normalize(
            unresolvedJapanese[i],
            reading == null || reading.trim().isEmpty
                ? _romanize(unresolvedJapanese[i])
                : _romanize(reading),
          );
        }
      } catch (_) {
        // Keep the existing kana-only result when the host tokenizer is not
        // available (tests, unsupported platforms, or initialization failure).
        for (final line in unresolvedJapanese) {
          _cache[line] = _normalize(line, _romanize(line));
        }
      }
    }

    if (unresolvedChinese.isNotEmpty) {
      try {
        final readings = await _chineseReader(unresolvedChinese);
        for (var i = 0; i < unresolvedChinese.length; i++) {
          final reading = i < readings.length ? readings[i] : null;
          _cache[unresolvedChinese[i]] = _normalize(
            unresolvedChinese[i],
            reading == null || reading.trim().isEmpty
                ? _romanize(unresolvedChinese[i])
                : reading,
          );
        }
      } catch (_) {
        for (final line in unresolvedChinese) {
          _cache[line] = _normalize(line, _romanize(line));
        }
      }
    }

    return [for (final line in lines) romanizeLine(line)];
  }

  bool _hasKana(String text) {
    for (var i = 0; i < text.length; i++) {
      final rune = Rune(text, i);
      if (rune.value.isKana) return true;
      i += rune.length - 1;
    }
    return false;
  }

  bool _hasKanji(String text) {
    for (var i = 0; i < text.length; i++) {
      final rune = Rune(text, i);
      if (rune.value.isKanji) return true;
      i += rune.length - 1;
    }
    return false;
  }

  /// True when the line contains both kanji and Japanese kana. This avoids
  /// sending Chinese-only text through a Japanese dictionary.
  bool needsJapaneseReadings(String text) {
    var sawKanji = false;
    var sawKana = false;
    for (var i = 0; i < text.length; i++) {
      final rune = Rune(text, i);
      sawKanji = sawKanji || rune.value.isKanji;
      sawKana = sawKana || rune.value.isKana;
      if (sawKanji && sawKana) return true;
      i += rune.length - 1;
    }
    return false;
  }

  String? _normalize(String line, String? output) {
    final normalized = output?.trim();
    if (normalized == null || normalized.isEmpty || normalized == line) {
      return null;
    }
    return normalized;
  }

  static Future<List<String?>> _platformJapaneseReadings(
    List<String> texts,
  ) async {
    try {
      final readings = await _channel.invokeListMethod<String>(
        'romanizeJapanese',
        {'texts': texts},
      );
      return [
        for (var i = 0; i < texts.length; i++)
          i < (readings?.length ?? 0) ? readings![i] : null,
      ];
    } on MissingPluginException {
      return List<String?>.filled(texts.length, null);
    } on PlatformException {
      return List<String?>.filled(texts.length, null);
    }
  }

  static Future<List<String?>> _platformChineseReadings(
    List<String> texts,
  ) async {
    try {
      final readings = await _channel.invokeListMethod<String>(
        'romanizeChinese',
        {'texts': texts},
      );
      return [
        for (var i = 0; i < texts.length; i++)
          i < (readings?.length ?? 0) ? readings![i] : null,
      ];
    } on MissingPluginException {
      return List<String?>.filled(texts.length, null);
    } on PlatformException {
      return List<String?>.filled(texts.length, null);
    }
  }

  String? _romanize(String text) {
    final buffer = StringBuffer();
    var sawSupported = false;
    var i = 0;
    String? pendingInitial;
    while (i < text.length) {
      final rune = Rune(text, i);
      final char = text.substring(i, i + rune.length);

      if (rune.value.isHangulSyllable) {
        sawSupported = true;
        final parts = _hangulParts(rune.value);
        var finalIndex = parts.finalIndex;
        final initialOverride = pendingInitial;
        pendingInitial = null;

        if (finalIndex != 0 && _liaisonInitials.containsKey(finalIndex)) {
          final nextRune = i + rune.length < text.length
              ? Rune(text, i + rune.length)
              : null;
          if (nextRune != null && nextRune.value.isHangulSyllable) {
            final nextParts = _hangulParts(nextRune.value);
            if (nextParts.initialIndex == 11) {
              pendingInitial = _liaisonInitials[finalIndex];
              finalIndex = 0;
            }
          }
        }

        buffer.write(
          _romanizeHangulParts(
            initialIndex: parts.initialIndex,
            medialIndex: parts.medialIndex,
            finalIndex: finalIndex,
            initialOverride: initialOverride,
          ),
        );
        i += rune.length;
        continue;
      }

      final kana = _kana[rune.value];
      if (kana != null) {
        sawSupported = true;
        final isSmallTsu = rune.value == 0x3063 || rune.value == 0x30C3;
        if (isSmallTsu) {
          final next = _nextKanaRomaji(text, i + rune.length);
          if (next != null && next.isNotEmpty) {
            buffer.write(next.startsWith('ch') ? 't' : next[0]);
          }
        } else if (_isSmallVowel(rune.value)) {
          buffer.write(kana);
        } else {
          final combined = _combinedKana(text, i, rune.value);
          if (combined != null) {
            buffer.write(combined.text);
            i += combined.length;
            continue;
          }
          buffer.write(kana);
        }
        i += rune.length;
        continue;
      }

      if (rune.value == 0x30FC) {
        // Katakana long-vowel mark: repeat the previous vowel when possible.
        final previous = buffer.toString();
        final match = RegExp(r'[aeiou]$').firstMatch(previous);
        if (match != null) buffer.write(match.group(0));
        i += rune.length;
        continue;
      }

      // Latin, punctuation, kanji, hanzi, emoji: preserve verbatim.
      buffer.write(char);
      i += rune.length;
    }

    return sawSupported ? buffer.toString() : null;
  }

  ({String text, int length})? _combinedKana(
    String text,
    int offset,
    int rune,
  ) {
    final first = _kana[rune];
    if (first == null || offset + 1 >= text.length) return null;
    final nextRune = Rune(text, offset + 1);
    final combo = _kanaCombos[rune]?[nextRune.value];
    if (combo == null) return null;
    return (text: combo, length: 1 + nextRune.length);
  }

  String? _nextKanaRomaji(String text, int offset) {
    if (offset >= text.length) return null;
    final rune = Rune(text, offset);
    return _kana[rune.value];
  }

  bool _isSmallVowel(int rune) {
    return const {
      0x3041,
      0x3043,
      0x3045,
      0x3047,
      0x3049,
      0x30A1,
      0x30A3,
      0x30A5,
      0x30A7,
      0x30A9,
    }.contains(rune);
  }

  ({int initialIndex, int medialIndex, int finalIndex}) _hangulParts(int rune) {
    final index = rune - 0xAC00;
    if (index < 0 || index > 11171) {
      return (initialIndex: 0, medialIndex: 0, finalIndex: 0);
    }
    return (
      initialIndex: index ~/ 588,
      medialIndex: (index % 588) ~/ 28,
      finalIndex: index % 28,
    );
  }

  String _romanizeHangulParts({
    required int initialIndex,
    required int medialIndex,
    required int finalIndex,
    String? initialOverride,
  }) {
    final initial = initialOverride ?? _hangulInitials[initialIndex];
    return initial + _hangulMedials[medialIndex] + _hangulFinals[finalIndex];
  }

  /// Revised Romanization's common liaison: a final consonant moves to the
  /// next syllable when that syllable starts with a silent ㅇ.
  static const _liaisonInitials = {
    1: 'g',
    2: 'kk',
    4: 'n',
    7: 'd',
    8: 'r',
    16: 'm',
    17: 'b',
    19: 's',
    20: 'ss',
    22: 'j',
    23: 'ch',
    24: 'k',
    25: 't',
    26: 'p',
    27: '',
  };

  static const _hangulInitials = [
    'g',
    'kk',
    'n',
    'd',
    'tt',
    'r',
    'm',
    'b',
    'pp',
    's',
    'ss',
    '',
    'j',
    'jj',
    'ch',
    'k',
    't',
    'p',
    'h',
  ];

  static const _hangulMedials = [
    'a',
    'ae',
    'ya',
    'yae',
    'eo',
    'e',
    'yeo',
    'ye',
    'o',
    'wa',
    'wae',
    'oe',
    'yo',
    'u',
    'wo',
    'we',
    'wi',
    'yu',
    'eu',
    'ui',
    'i',
  ];

  static const _hangulFinals = [
    '',
    'k',
    'k',
    'ks',
    'n',
    'nj',
    'nh',
    't',
    'l',
    'lk',
    'lm',
    'lb',
    'ls',
    'lt',
    'lp',
    'lh',
    'm',
    'p',
    'ps',
    't',
    't',
    'ng',
    't',
    't',
    'k',
    't',
    'p',
    'h',
  ];

  static const Map<int, String> _kana = {
    // Hiragana
    0x3042: 'a', 0x3044: 'i', 0x3046: 'u', 0x3048: 'e', 0x304A: 'o',
    0x3041: 'a', 0x3043: 'i', 0x3045: 'u', 0x3047: 'e', 0x3049: 'o',
    0x304B: 'ka', 0x304D: 'ki', 0x304F: 'ku', 0x3051: 'ke', 0x3053: 'ko',
    0x304C: 'ga', 0x304E: 'gi', 0x3050: 'gu', 0x3052: 'ge', 0x3054: 'go',
    0x3055: 'sa', 0x3057: 'shi', 0x3059: 'su', 0x305B: 'se', 0x305D: 'so',
    0x3056: 'za', 0x3058: 'ji', 0x305A: 'zu', 0x305C: 'ze', 0x305E: 'zo',
    0x305F: 'ta', 0x3061: 'chi', 0x3064: 'tsu', 0x3066: 'te', 0x3068: 'to',
    0x3060: 'da', 0x3062: 'ji', 0x3065: 'zu', 0x3067: 'de', 0x3069: 'do',
    0x306A: 'na', 0x306B: 'ni', 0x306C: 'nu', 0x306D: 'ne', 0x306E: 'no',
    0x306F: 'ha', 0x3072: 'hi', 0x3075: 'fu', 0x3078: 'he', 0x307B: 'ho',
    0x3070: 'ba', 0x3073: 'bi', 0x3076: 'bu', 0x3079: 'be', 0x307C: 'bo',
    0x3071: 'pa', 0x3074: 'pi', 0x3077: 'pu', 0x307A: 'pe', 0x307D: 'po',
    0x307E: 'ma', 0x307F: 'mi', 0x3080: 'mu', 0x3081: 'me', 0x3082: 'mo',
    0x3084: 'ya', 0x3086: 'yu', 0x3088: 'yo',
    0x3083: 'ya', 0x3085: 'yu', 0x3087: 'yo',
    0x3089: 'ra', 0x308A: 'ri', 0x308B: 'ru', 0x308C: 're', 0x308D: 'ro',
    0x308F: 'wa', 0x3092: 'o', 0x3093: 'n',
    0x308E: 'wa',
    0x3063: '',
    // Katakana
    0x30A2: 'a', 0x30A4: 'i', 0x30A6: 'u', 0x30A8: 'e', 0x30AA: 'o',
    0x30A1: 'a', 0x30A3: 'i', 0x30A5: 'u', 0x30A7: 'e', 0x30A9: 'o',
    0x30AB: 'ka', 0x30AD: 'ki', 0x30AF: 'ku', 0x30B1: 'ke', 0x30B3: 'ko',
    0x30AC: 'ga', 0x30AE: 'gi', 0x30B0: 'gu', 0x30B2: 'ge', 0x30B4: 'go',
    0x30B5: 'sa', 0x30B7: 'shi', 0x30B9: 'su', 0x30BB: 'se', 0x30BD: 'so',
    0x30B6: 'za', 0x30B8: 'ji', 0x30BA: 'zu', 0x30BC: 'ze', 0x30BE: 'zo',
    0x30BF: 'ta', 0x30C1: 'chi', 0x30C4: 'tsu', 0x30C6: 'te', 0x30C8: 'to',
    0x30C0: 'da', 0x30C2: 'ji', 0x30C5: 'zu', 0x30C7: 'de', 0x30C9: 'do',
    0x30CA: 'na', 0x30CB: 'ni', 0x30CC: 'nu', 0x30CD: 'ne', 0x30CE: 'no',
    0x30CF: 'ha', 0x30D2: 'hi', 0x30D5: 'fu', 0x30D8: 'he', 0x30DB: 'ho',
    0x30D0: 'ba', 0x30D3: 'bi', 0x30D6: 'bu', 0x30D9: 'be', 0x30DC: 'bo',
    0x30D1: 'pa', 0x30D4: 'pi', 0x30D7: 'pu', 0x30DA: 'pe', 0x30DD: 'po',
    0x30DE: 'ma', 0x30DF: 'mi', 0x30E0: 'mu', 0x30E1: 'me', 0x30E2: 'mo',
    0x30E4: 'ya', 0x30E6: 'yu', 0x30E8: 'yo',
    0x30E3: 'ya', 0x30E5: 'yu', 0x30E7: 'yo',
    0x30E9: 'ra', 0x30EA: 'ri', 0x30EB: 'ru', 0x30EC: 're', 0x30ED: 'ro',
    0x30EF: 'wa', 0x30F2: 'o', 0x30F3: 'n',
    0x30EE: 'wa',
    0x30C3: '',
  };

  static const Map<int, Map<int, String>> _kanaCombos = {
    // Hiragana yōon
    0x304D: {0x3083: 'kya', 0x3085: 'kyu', 0x3087: 'kyo'},
    0x304E: {0x3083: 'gya', 0x3085: 'gyu', 0x3087: 'gyo'},
    0x3057: {0x3083: 'sha', 0x3085: 'shu', 0x3087: 'sho'},
    0x3058: {0x3083: 'ja', 0x3085: 'ju', 0x3087: 'jo'},
    0x3061: {0x3083: 'cha', 0x3085: 'chu', 0x3087: 'cho'},
    0x3062: {0x3083: 'ja', 0x3085: 'ju', 0x3087: 'jo'},
    0x306B: {0x3083: 'nya', 0x3085: 'nyu', 0x3087: 'nyo'},
    0x3072: {0x3083: 'hya', 0x3085: 'hyu', 0x3087: 'hyo'},
    0x3073: {0x3083: 'bya', 0x3085: 'byu', 0x3087: 'byo'},
    0x3074: {0x3083: 'pya', 0x3085: 'pyu', 0x3087: 'pyo'},
    0x307F: {0x3083: 'mya', 0x3085: 'myu', 0x3087: 'myo'},
    0x308A: {0x3083: 'rya', 0x3085: 'ryu', 0x3087: 'ryo'},
    // Katakana yōon
    0x30AD: {0x30E3: 'kya', 0x30E5: 'kyu', 0x30E7: 'kyo'},
    0x30AE: {0x30E3: 'gya', 0x30E5: 'gyu', 0x30E7: 'gyo'},
    0x30B7: {0x30E3: 'sha', 0x30E5: 'shu', 0x30E7: 'sho'},
    0x30B8: {0x30E3: 'ja', 0x30E5: 'ju', 0x30E7: 'jo'},
    0x30C1: {0x30E3: 'cha', 0x30E5: 'chu', 0x30E7: 'cho'},
    0x30C2: {0x30E3: 'ja', 0x30E5: 'ju', 0x30E7: 'jo'},
    0x30CB: {0x30E3: 'nya', 0x30E5: 'nyu', 0x30E7: 'nyo'},
    0x30D2: {0x30E3: 'hya', 0x30E5: 'hyu', 0x30E7: 'hyo'},
    0x30D3: {0x30E3: 'bya', 0x30E5: 'byu', 0x30E7: 'byo'},
    0x30D4: {0x30E3: 'pya', 0x30E5: 'pyu', 0x30E7: 'pyo'},
    0x30DF: {0x30E3: 'mya', 0x30E5: 'myu', 0x30E7: 'myo'},
    0x30EA: {0x30E3: 'rya', 0x30E5: 'ryu', 0x30E7: 'ryo'},
  };
}

extension on int {
  bool get isHangulSyllable => this >= 0xAC00 && this <= 0xD7A3;
  bool get isKana => this >= 0x3040 && this <= 0x30FF;
  bool get isKanji => this >= 0x4E00 && this <= 0x9FFF;
}

/// One decoded Unicode scalar and its UTF-16 width at [index].
class Rune {
  final int value;
  final int length;

  const Rune._(this.value, this.length);

  factory Rune(String text, int index) {
    final codeUnit = text.codeUnitAt(index);
    if (codeUnit >= 0xD800 && codeUnit <= 0xDBFF && index + 1 < text.length) {
      final low = text.codeUnitAt(index + 1);
      if (low >= 0xDC00 && low <= 0xDFFF) {
        return Rune._(
          0x10000 + ((codeUnit - 0xD800) << 10) + (low - 0xDC00),
          2,
        );
      }
    }
    return Rune._(codeUnit, 1);
  }
}
