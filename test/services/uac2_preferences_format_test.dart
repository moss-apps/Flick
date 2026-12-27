import 'package:flutter_test/flutter_test.dart';
import 'package:flick/services/uac2_preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('only Direct USB defaults to Match source', () async {
    final prefs = Uac2PreferencesService();

    expect(
      await prefs.getFormatPreference(directUsb: true),
      Uac2FormatPreference.source,
    );
    expect(
      await prefs.getFormatPreference(),
      Uac2FormatPreference.highestQuality,
    );
  });

  test('explicit format preferences apply to both output paths', () async {
    final prefs = Uac2PreferencesService();

    for (final preference in Uac2FormatPreference.values) {
      await prefs.setFormatPreference(preference);
      expect(await prefs.getFormatPreference(), preference);
      expect(await prefs.getFormatPreference(directUsb: true), preference);
    }
  });

  test(
    'invalid saved format preference falls back to each path default',
    () async {
      SharedPreferences.setMockInitialValues({
        'uac2_format_preference': 'not-a-format',
      });
      final prefs = Uac2PreferencesService();

      expect(
        await prefs.getFormatPreference(directUsb: true),
        Uac2FormatPreference.source,
      );
      expect(
        await prefs.getFormatPreference(),
        Uac2FormatPreference.highestQuality,
      );
    },
  );
}
