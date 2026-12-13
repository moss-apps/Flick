import 'package:flick/services/artist_name_parser.dart';
import 'package:flick/services/artist_separation_preferences_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ArtistSeparationPreferencesService', () {
    test('fresh install defaults to semicolon grouping', () async {
      SharedPreferences.setMockInitialValues({});

      final settings = await ArtistSeparationPreferencesService().load();

      expect(settings.enabled, isTrue);
      expect(settings.separators, {ArtistSeparator.semicolon});
      expect(settings.customSeparators, isEmpty);
      expect(settings.exceptions, isEmpty);
    });

    test('saved choices survive a reload', () async {
      SharedPreferences.setMockInitialValues({});
      final service = ArtistSeparationPreferencesService();
      final saved = ArtistSeparationSettings.defaults.copyWith(
        enabled: false,
        separators: {ArtistSeparator.comma, ArtistSeparator.featuring},
        customSeparators: [' with '],
        exceptions: ['Tyler, The Creator'],
      );

      await service.save(saved);

      final restored = await service.load();
      expect(restored, saved);
    });

    test('unknown separator names are ignored', () async {
      SharedPreferences.setMockInitialValues({
        'artist_separation_separators': ['semicolon', 'not-a-separator'],
      });

      final settings = await ArtistSeparationPreferencesService().load();

      expect(settings.separators, {ArtistSeparator.semicolon});
    });

    test('invalid saved field types do not block startup', () async {
      SharedPreferences.setMockInitialValues({
        'artist_separation_settings':
            '{"enabled":"false","separators":5,"exceptions":[9,"AC/DC"]}',
      });

      final settings = await ArtistSeparationPreferencesService().load();

      expect(settings.enabled, isTrue);
      expect(settings.separators, {ArtistSeparator.semicolon});
      expect(settings.exceptions, ['AC/DC']);
    });
  });
}
