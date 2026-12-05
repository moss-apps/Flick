import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/features/settings/screens/network_server_edit_screen.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/providers/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final copy = lookupFlickLocalizations(kFallbackLocale);

  Future<void> pumpScreen(
    WidgetTester tester, {
    Size size = const Size(411, 900),
    double textScale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    LocaleController.instance.bindLocale(kFallbackLocale);
    addTearDown(() => LocaleController.instance.bindLocale(kFallbackLocale));
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [currentSongProvider.overrideWithValue(null)],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          locale: kFallbackLocale,
          supportedLocales: kSupportedLocales,
          localizationsDelegates: kAppLocalizationsDelegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const NetworkServerEditScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('TIDAL shows the experimental tag and testing notice', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(find.text('EXPERIMENTAL'), findsOneWidget);
    expect(find.text(copy.tidalForTestingOnly), findsNothing);

    await tester.tap(find.text(copy.tidal));
    await tester.pumpAndSettle();

    expect(find.text('EXPERIMENTAL'), findsOneWidget);
    expect(find.text(copy.tidalForTestingOnly), findsOneWidget);
  });

  testWidgets('TIDAL notice fits a narrow screen at large text', (
    tester,
  ) async {
    await pumpScreen(tester, size: const Size(320, 800), textScale: 1.5);

    await tester.ensureVisible(find.text(copy.tidal));
    await tester.pumpAndSettle();
    await tester.tap(find.text(copy.tidal));
    await tester.pumpAndSettle();

    expect(find.text(copy.tidalForTestingOnly), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
