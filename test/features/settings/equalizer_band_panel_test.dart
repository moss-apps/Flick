import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/features/settings/screens/equalizer_screen.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/providers/equalizer_provider.dart';
import 'package:flick/providers/player_provider.dart';

class _ParametricEqNotifier extends EqualizerNotifier {
  _ParametricEqNotifier({required this.enabled});

  final bool enabled;

  @override
  EqualizerState build() => EqualizerState.initial().copyWith(
    enabled: enabled,
    mode: EqMode.parametric,
  );
}

Widget _app({required bool enabled}) => ProviderScope(
  overrides: [
    equalizerProvider.overrideWith(
      () => _ParametricEqNotifier(enabled: enabled),
    ),
    currentSongProvider.overrideWithValue(null),
  ],
  child: MaterialApp(
    theme: AppTheme.darkTheme,
    locale: kFallbackLocale,
    supportedLocales: kSupportedLocales,
    localizationsDelegates: kAppLocalizationsDelegates,
    home: const Scaffold(
      body: EqualizerScreen(embedded: false, showBackButton: false),
    ),
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await (FontLoader('GoogleSansFlex')
          ..addFont(rootBundle.load('assets/fonts/GoogleSansFlex-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/GoogleSansFlex-Bold.ttf')))
        .load();
    await (FontLoader('packages/lucide_icons_flutter/Lucide')..addFont(
          rootBundle.load('packages/lucide_icons_flutter/assets/lucide.ttf'),
        ))
        .load();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpScreen(WidgetTester tester, {required bool enabled}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(700, 3200);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(_app(enabled: enabled));
    await tester.pumpAndSettle();
  }

  Future<void> tapFirstBandCard(WidgetTester tester) async {
    final card = find.byKey(const ValueKey('parametric-band-0'));
    expect(card, findsOneWidget);
    // Tap the band number in the card header, away from the knob.
    await tester.tap(find.descendant(of: card, matching: find.text('1')));
  }

  for (final enabled in [false, true]) {
    testWidgets('band detail panel opens without double-tap delay '
        '(EQ enabled: $enabled)', (tester) async {
      await pumpScreen(tester, enabled: enabled);
      expect(find.text('Frequency'), findsNothing);

      await tapFirstBandCard(tester);
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Frequency'), findsOneWidget);
    });
  }
}
