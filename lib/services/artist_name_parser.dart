/// Separators Flick can use to recognise several artists in one credit.
///
/// Every separator except the semicolon is opt-in because artist names can
/// legitimately contain it (`Tyler, The Creator`, `AC/DC`, `Earth, Wind &
/// Fire`). Enabling a separator is a library-organisation choice; the stored
/// credit and the audio file are never changed.
enum ArtistSeparator {
  semicolon(';'),
  comma(','),
  featuring('feat.'),
  ampersand('&'),
  slash('/'),
  plus('+');

  const ArtistSeparator(this.label);

  final String label;

  static ArtistSeparator? fromName(String value) {
    for (final separator in values) {
      if (separator.name == value) return separator;
    }
    return null;
  }
}

/// User preferences for splitting multi-artist credits.
class ArtistSeparationSettings {
  final bool enabled;
  final Set<ArtistSeparator> separators;
  final List<String> customSeparators;

  /// Artist names that must never be split, even when they contain an enabled
  /// separator (for example `Tyler, The Creator`).
  final List<String> exceptions;

  const ArtistSeparationSettings({
    this.enabled = true,
    this.separators = const {ArtistSeparator.semicolon},
    this.customSeparators = const [],
    this.exceptions = const [],
  });

  ArtistSeparationSettings copyWith({
    bool? enabled,
    Set<ArtistSeparator>? separators,
    List<String>? customSeparators,
    List<String>? exceptions,
  }) {
    return ArtistSeparationSettings(
      enabled: enabled ?? this.enabled,
      separators: separators ?? this.separators,
      customSeparators: customSeparators ?? this.customSeparators,
      exceptions: exceptions ?? this.exceptions,
    );
  }

  /// Built-in separators enabled by default.
  static const defaults = ArtistSeparationSettings();

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ArtistSeparationSettings &&
        other.enabled == enabled &&
        _sameSet(other.separators, separators) &&
        _sameList(other.customSeparators, customSeparators) &&
        _sameList(other.exceptions, exceptions);
  }

  @override
  int get hashCode => Object.hash(
    enabled,
    Object.hashAllUnordered(separators),
    Object.hashAll(customSeparators),
    Object.hashAll(exceptions),
  );

  static bool _sameSet<T>(Set<T> a, Set<T> b) =>
      a.length == b.length && a.containsAll(b);

  static bool _sameList(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Splits display credits into individual artists using the current settings.
///
/// Compiles the separator and exception patterns once per settings change.
class ArtistNameParser {
  ArtistNameParser._(this._settings) {
    final literals = [
      for (final separator in _settings.separators)
        if (separator != ArtistSeparator.featuring) separator.label,
      ..._settings.customSeparators.map((value) => value.trim()),
    ]..sort((a, b) => b.length.compareTo(a.length));
    final wordSeparator = RegExp(
      r'^[\p{L}\p{N}][\p{L}\p{N}\s]*$',
      unicode: true,
    );
    final alternatives = [
      for (final literal in literals)
        if (literal.isNotEmpty)
          wordSeparator.hasMatch(literal)
              ? '(?<=\\s)${RegExp.escape(literal)}(?=\\s)'
              : RegExp.escape(literal),
      if (_settings.separators.contains(ArtistSeparator.featuring))
        r'(?<=\s)(?:feat\.?|ft\.?)(?=\s)',
    ];
    if (alternatives.isEmpty) return;

    final separatorPattern = alternatives.join('|');
    _separator = RegExp(separatorPattern, caseSensitive: false);
    final exceptions =
        _settings.exceptions
            .map((name) => name.trim())
            .where((name) => name.isNotEmpty)
            .toList()
          ..sort((a, b) => b.length.compareTo(a.length));
    if (exceptions.isNotEmpty) {
      final names = exceptions.map(RegExp.escape).join('|');
      // Protect complete names at the start of an artist credit. An exception
      // embedded in the middle of a name must not swallow a real separator.
      _exception = RegExp(
        '\\s*(?:$names)(?=\\s*(?:$separatorPattern|\$))',
        caseSensitive: false,
      );
    }
  }

  final ArtistSeparationSettings _settings;
  RegExp? _separator;
  RegExp? _exception;
  static ArtistNameParser _current = ArtistNameParser._(
    ArtistSeparationSettings.defaults,
  );

  static ArtistSeparationSettings get settings => _current._settings;

  static void configure(ArtistSeparationSettings settings) {
    if (settings != _current._settings) {
      _current = ArtistNameParser._(settings);
    }
  }

  /// Resolve the artists for one track.
  ///
  /// Native multi-value tags win over separator parsing: they are explicit
  /// metadata, not a heuristic. A single native value is still parsed because
  /// some containers expose a joined value as one tag.
  static List<String> resolve({
    required String artist,
    List<String> nativeArtists = const [],
    ArtistSeparationSettings? settings,
  }) {
    final parser = settings == null || settings == _current._settings
        ? _current
        : ArtistNameParser._(settings);
    return parser._resolve(artist, nativeArtists);
  }

  List<String> _resolve(String artist, List<String> nativeArtists) {
    final display = artist.trim();
    if (!_settings.enabled && display.isNotEmpty) return [display];

    final native = nativeArtists.where((name) => name.trim().isNotEmpty);
    // Decide whether the tag is multi-value before deduplication. Repeated
    // identical names can still contain a literal separator.
    if (!_settings.enabled || native.length > 1) return _clean(native);

    final subject = native.firstOrNull?.trim() ?? display;
    if (subject.isEmpty) return const [];
    final separator = _separator;
    if (separator == null) return [subject];

    final parts = <String>[];
    var start = 0;
    while (start < subject.length) {
      final protectedEnd = _exception?.matchAsPrefix(subject, start)?.end;
      final match = separator
          .allMatches(subject, protectedEnd ?? start)
          .firstOrNull;
      parts.add(subject.substring(start, match?.start));
      if (match == null) break;
      start = match.end;
    }

    final resolved = _clean(parts);
    return resolved.isEmpty ? [subject] : resolved;
  }

  static List<String> _clean(Iterable<String> values) {
    final seen = <String>{};
    final cleaned = <String>[];
    for (final value in values) {
      final trimmed = value.trim();
      if (trimmed.isNotEmpty && seen.add(trimmed.toLowerCase())) {
        cleaned.add(trimmed);
      }
    }
    return cleaned;
  }
}
