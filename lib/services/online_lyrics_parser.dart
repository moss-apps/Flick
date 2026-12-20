import 'dart:math' as math;

import 'package:xml/xml.dart';

/// Normalized lyric payload returned by a remote lyrics source.
class ParsedOnlineLyrics {
  final String? syncedLyrics;
  final String? plainLyrics;

  const ParsedOnlineLyrics({this.syncedLyrics, this.plainLyrics});

  bool get isEmpty =>
      (syncedLyrics == null || syncedLyrics!.trim().isEmpty) &&
      (plainLyrics == null || plainLyrics!.trim().isEmpty);
}

/// Converts the formats returned by Better Lyrics into the enhanced LRC text
/// Flick already parses and renders.
class OnlineLyricsParser {
  static final RegExp _lineTimestampPattern = RegExp(
    r'\[\d{1,3}:\d{2}(?::\d{2})?(?:[.,]\d{1,3})?\]',
  );
  static final RegExp _enhancedTimestampPattern = RegExp(
    r'<\d{1,3}:\d{2}(?::\d{2})?(?:[.,]\d{1,3})?>',
  );
  static final RegExp _qrcTimestampPattern = RegExp(r'\[(\d+),(\d+)\]');
  static final RegExp _qrcPostfixTimestampPattern = RegExp(
    r'\(\s*(\d+)\s*,\s*(\d+)\s*\)',
  );
  static final RegExp _leadingLineTimestampPattern = RegExp(
    r'^\[\d{1,3}:\d{2}(?::\d{2})?(?:[.,]\d{1,3})?\]',
  );
  static final RegExp _metadataTagPattern = RegExp(r'^\[[a-zA-Z]+:.*\]$');

  static ParsedOnlineLyrics parseTtml(String raw) {
    final XmlDocument document;
    try {
      document = XmlDocument.parse(raw);
    } on XmlException {
      return const ParsedOnlineLyrics();
    }

    final lines = <_TimedLine>[];
    for (final paragraph in document.descendants.whereType<XmlElement>()) {
      if (paragraph.name.local.toLowerCase() != 'p') continue;

      final spans = paragraph.descendants
          .whereType<XmlElement>()
          .where((element) => element.name.local.toLowerCase() == 'span')
          .toList();
      final leafSpans = spans.where((span) {
        return !span.descendants.any(
          (child) =>
              child is XmlElement &&
              child.name.local.toLowerCase() == 'span' &&
              _parseTime(child.getAttribute('begin')) != null,
        );
      }).toList();

      final words = <_TimedWord>[];
      for (final span in leafSpans) {
        final begin = _parseTime(span.getAttribute('begin'));
        if (begin == null) continue;
        final text = _cleanText(span.innerText);
        if (text.isEmpty) continue;
        words.add(_TimedWord(begin, text));
      }

      final lineText = words.isEmpty
          ? _cleanText(paragraph.innerText)
          : _joinWordTexts(words);
      if (lineText.isEmpty) continue;

      final lineStart =
          _parseTime(paragraph.getAttribute('begin')) ??
          (words.isEmpty ? null : words.first.start);
      if (lineStart == null && words.isEmpty) {
        lines.add(_TimedLine(null, lineText, const []));
      } else {
        lines.add(_TimedLine(lineStart ?? words.first.start, lineText, words));
      }
    }

    if (lines.isEmpty) return const ParsedOnlineLyrics();
    return _fromTimedLines(lines);
  }

  static ParsedOnlineLyrics parseQrc(String raw) {
    final content = _extractQrcContent(raw);
    if (content == null || content.trim().isEmpty) {
      return const ParsedOnlineLyrics();
    }

    final normalized = content.replaceAll(r'\n', '\n').replaceAll(r'\r', '\r');
    final lines = <_TimedLine>[];
    for (final rawLine in normalized.split(RegExp(r'\r?\n'))) {
      if (_metadataTagPattern.hasMatch(rawLine.trim())) continue;

      var lineText = rawLine.trim();
      lineText = lineText
          .replaceFirst(_leadingLineTimestampPattern, '')
          .trimLeft();
      final leadingQrc = _qrcTimestampPattern.matchAsPrefix(lineText);
      if (leadingQrc != null &&
          _qrcPostfixTimestampPattern.hasMatch(lineText)) {
        // QQ's QRC line prefix is `[lineStart,lineDuration]`. The real word
        // timings follow each word, so drop the prefix before reading words.
        lineText = lineText.substring(leadingQrc.end).trimLeft();
      }

      final postfixMatches = _qrcPostfixTimestampPattern
          .allMatches(lineText)
          .toList();
      if (postfixMatches.isNotEmpty) {
        final line = _parseQrcPostfixLine(lineText, postfixMatches);
        if (line != null) lines.add(line);
        continue;
      }

      final matches = _qrcTimestampPattern.allMatches(lineText).toList();
      if (matches.isEmpty) {
        final text = _cleanText(lineText);
        if (text.isNotEmpty) lines.add(_TimedLine(null, text, const []));
        continue;
      }

      final line = _parseQrcPrefixLine(lineText, matches);
      if (line != null) lines.add(line);
    }

    if (lines.isEmpty) return const ParsedOnlineLyrics();
    return _fromTimedLines(lines);
  }

  static ParsedOnlineLyrics parseLrc(String raw) {
    final normalized = raw.replaceAll('\r\n', '\n').trim();
    if (normalized.isEmpty) return const ParsedOnlineLyrics();

    final hasTiming = normalized
        .split('\n')
        .any((line) => _lineTimestampPattern.hasMatch(line));
    final plain = normalized
        .split('\n')
        .where((line) => !_metadataTagPattern.hasMatch(line.trim()))
        .map(_stripTiming)
        .where((line) => line.isNotEmpty)
        .join('\n')
        .trim();
    if (!hasTiming) {
      return ParsedOnlineLyrics(plainLyrics: plain.isEmpty ? null : plain);
    }
    return ParsedOnlineLyrics(
      syncedLyrics: normalized,
      plainLyrics: plain.isEmpty ? null : plain,
    );
  }

  static _TimedLine? _parseQrcPrefixLine(
    String rawLine,
    List<RegExpMatch> matches,
  ) {
    final words = <_TimedWord>[];
    for (var i = 0; i < matches.length; i++) {
      final match = matches[i];
      final startMs = int.tryParse(match.group(1) ?? '');
      if (startMs == null) continue;
      final textStart = match.end;
      final textEnd = i + 1 < matches.length
          ? matches[i + 1].start
          : rawLine.length;
      final text = _cleanText(rawLine.substring(textStart, textEnd));
      if (text.isEmpty) continue;
      words.add(_TimedWord(Duration(milliseconds: startMs), text));
    }
    if (words.isEmpty) return null;
    return _TimedLine(words.first.start, _joinWordTexts(words), words);
  }

  /// QQ Music's QRC payload can attach `(start,duration)` after each word.
  static _TimedLine? _parseQrcPostfixLine(
    String rawLine,
    List<RegExpMatch> matches,
  ) {
    final words = <_TimedWord>[];
    var textStart = 0;
    for (final match in matches) {
      final text = _cleanText(rawLine.substring(textStart, match.start));
      final startMs = int.tryParse(match.group(1) ?? '');
      if (text.isNotEmpty && startMs != null) {
        words.add(_TimedWord(Duration(milliseconds: startMs), text));
      }
      textStart = match.end;
    }

    final trailing = _cleanText(rawLine.substring(textStart));
    final lastStartMs = int.tryParse(matches.last.group(1) ?? '');
    final lastDurationMs = int.tryParse(matches.last.group(2) ?? '');
    if (trailing.isNotEmpty && lastStartMs != null) {
      words.add(
        _TimedWord(
          Duration(milliseconds: lastStartMs + (lastDurationMs ?? 0)),
          trailing,
        ),
      );
    }

    if (words.isEmpty) return null;
    return _TimedLine(words.first.start, _joinWordTexts(words), words);
  }

  static String? _extractQrcContent(String raw) {
    final trimmed = raw.replaceFirst('\uFEFF', '').trim();
    if (trimmed.isEmpty) return null;

    // QQ's XML wrapper contains postfix QRC timings inside its LyricContent
    // attribute. Do not mistake those timings for a raw QRC payload.
    if (!trimmed.startsWith('<')) {
      final firstLine = trimmed.split(RegExp(r'\r?\n')).first;
      if (trimmed.startsWith('[') ||
          trimmed.startsWith('(') ||
          _qrcPostfixTimestampPattern.hasMatch(firstLine)) {
        return trimmed;
      }
      return null;
    }

    try {
      final document = XmlDocument.parse(trimmed);
      for (final element in document.descendants.whereType<XmlElement>()) {
        for (final attribute in element.attributes) {
          if (attribute.name.local.toLowerCase() == 'lyriccontent') {
            return attribute.value;
          }
        }
        for (final child in element.children) {
          if (child is XmlText && child.value.trim().isNotEmpty) {
            final value = child.value.trim();
            if (value.startsWith('[')) return value;
          }
        }
      }
    } on XmlException {
      return null;
    }
    return null;
  }

  static ParsedOnlineLyrics _fromTimedLines(List<_TimedLine> lines) {
    final synced = StringBuffer();
    final plain = StringBuffer();
    var hasTiming = false;
    for (final line in lines) {
      if (line.text.isEmpty) continue;
      if (line.start != null) {
        hasTiming = true;
        synced.write('[${_formatTimestamp(line.start!)}]');
      }
      if (line.words.isNotEmpty) {
        String? previousWord;
        for (final word in line.words) {
          if (previousWord != null && _needsSpace(previousWord, word.text)) {
            synced.write(' ');
          }
          synced.write('<${_formatTimestamp(word.start)}>${word.text}');
          previousWord = word.text;
        }
      } else {
        synced.write(line.text);
      }
      synced.writeln();
      if (plain.isNotEmpty) plain.writeln();
      plain.write(line.text);
    }

    final syncedText = synced.toString().trimRight();
    final plainText = plain.toString().trimRight();
    return ParsedOnlineLyrics(
      syncedLyrics: hasTiming && syncedText.isNotEmpty ? syncedText : null,
      plainLyrics: plainText.isEmpty ? null : plainText,
    );
  }

  static String _stripTiming(String line) {
    return line
        .replaceAll(_lineTimestampPattern, '')
        .replaceAll(_enhancedTimestampPattern, '')
        .trim();
  }

  static String _joinWordTexts(List<_TimedWord> words) {
    final buffer = StringBuffer();
    String? previousWord;
    for (final word in words) {
      if (previousWord != null && _needsSpace(previousWord, word.text)) {
        buffer.write(' ');
      }
      buffer.write(word.text);
      previousWord = word.text;
    }
    return buffer.toString().trim();
  }

  static bool _needsSpace(String previous, String next) {
    if (previous.isEmpty || next.isEmpty) return false;
    final last = previous.codeUnitAt(previous.length - 1);
    final first = next.codeUnitAt(0);
    if (_isWhitespace(last) || _isWhitespace(first)) return false;
    if (_isNoSpaceScript(last) || _isNoSpaceScript(first)) return false;
    if (_noSpaceBefore.contains(String.fromCharCode(first))) return false;
    if (_noSpaceAfter.contains(String.fromCharCode(last))) return false;
    return true;
  }

  static bool _isWhitespace(int codeUnit) {
    return codeUnit == 0x20 ||
        codeUnit == 0x09 ||
        codeUnit == 0x0A ||
        codeUnit == 0x0D;
  }

  static bool _isNoSpaceScript(int codeUnit) {
    return (codeUnit >= 0x2E80 && codeUnit <= 0x9FFF) ||
        (codeUnit >= 0xF900 && codeUnit <= 0xFAFF) ||
        (codeUnit >= 0x3040 && codeUnit <= 0x30FF) ||
        (codeUnit >= 0x20000 && codeUnit <= 0x2FA1F);
  }

  static const _noSpaceBefore = ",.;:!?%)]}，。、；：！？）》】」』'’";
  static const _noSpaceAfter = "([{（《【「『";

  static String _cleanText(String text) {
    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String _formatTimestamp(Duration duration) {
    final totalMs = math.max(0, duration.inMilliseconds);
    final minutes = totalMs ~/ 60000;
    final seconds = (totalMs % 60000) ~/ 1000;
    final centiseconds = (totalMs % 1000) ~/ 10;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}.'
        '${centiseconds.toString().padLeft(2, '0')}';
  }

  // Duration stores microseconds in a 64-bit int; values above this wrap.
  static const int _maxDurationMilliseconds = 9223372036854775;

  static Duration? _durationFromMilliseconds(double ms) {
    if (!ms.isFinite || ms < 0) return null;
    final milliseconds = ms.round();
    if (milliseconds > _maxDurationMilliseconds) return null;
    return Duration(milliseconds: milliseconds);
  }

  static Duration? _parseTime(String? value) {
    if (value == null) return null;
    final raw = value.trim().toLowerCase();
    if (raw.isEmpty) return null;

    if (raw.endsWith('ms')) {
      final amount = double.tryParse(raw.substring(0, raw.length - 2));
      return amount == null ? null : _durationFromMilliseconds(amount);
    }
    if (raw.endsWith('s')) {
      final amount = double.tryParse(raw.substring(0, raw.length - 1));
      return amount == null ? null : _durationFromMilliseconds(amount * 1000);
    }
    if (raw.endsWith('m')) {
      final amount = double.tryParse(raw.substring(0, raw.length - 1));
      return amount == null ? null : _durationFromMilliseconds(amount * 60000);
    }
    if (raw.endsWith('h')) {
      final amount = double.tryParse(raw.substring(0, raw.length - 1));
      return amount == null
          ? null
          : _durationFromMilliseconds(amount * 3600000);
    }

    final parts = raw.split(':');
    if (parts.length > 3) return null;
    final values = <double>[];
    for (final part in parts) {
      final parsed = double.tryParse(part.replaceAll(',', '.'));
      if (parsed == null || !parsed.isFinite || parsed < 0) return null;
      values.add(parsed);
    }
    if (values.isEmpty) return null;

    var seconds = 0.0;
    if (values.length == 3) {
      seconds = values[0] * 3600 + values[1] * 60 + values[2];
    } else if (values.length == 2) {
      seconds = values[0] * 60 + values[1];
    } else {
      seconds = values[0];
    }
    return _durationFromMilliseconds(seconds * 1000);
  }
}

class _TimedLine {
  final Duration? start;
  final String text;
  final List<_TimedWord> words;

  const _TimedLine(this.start, this.text, this.words);
}

class _TimedWord {
  final Duration start;
  final String text;

  const _TimedWord(this.start, this.text);
}
