import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:flick/services/artist_name_parser.dart';

/// Persists multi-artist preferences. Changes only affect library grouping;
/// they never rewrite audio files.
class ArtistSeparationPreferencesService {
  static const _settingsKey = 'artist_separation_settings';

  Future<ArtistSeparationSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.get(_settingsKey);
    Map<String, dynamic>? settings;
    if (saved is String) {
      try {
        final decoded = jsonDecode(saved);
        if (decoded is Map<String, dynamic>) settings = decoded;
      } on FormatException {
        // Fall back to the previous preferences or defaults.
      }
    }

    List<String>? readList(String key, String legacyKey) {
      final values = settings?[key] ?? prefs.get(legacyKey);
      return values is List ? values.whereType<String>().toList() : null;
    }

    final separatorNames = readList(
      'separators',
      'artist_separation_separators',
    );
    final enabled =
        settings?['enabled'] ?? prefs.get('artist_separation_enabled');
    return ArtistSeparationSettings(
      enabled: enabled is bool ? enabled : true,
      separators:
          separatorNames
              ?.map(ArtistSeparator.fromName)
              .whereType<ArtistSeparator>()
              .toSet() ??
          ArtistSeparationSettings.defaults.separators,
      customSeparators:
          readList('customSeparators', 'artist_separation_custom_separators') ??
          const [],
      exceptions:
          readList('exceptions', 'artist_separation_exceptions') ?? const [],
    );
  }

  Future<void> save(ArtistSeparationSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _settingsKey,
      jsonEncode({
        'enabled': settings.enabled,
        'separators': settings.separators
            .map((separator) => separator.name)
            .toList(),
        'customSeparators': settings.customSeparators,
        'exceptions': settings.exceptions,
      }),
    );
  }
}
