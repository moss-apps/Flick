import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/features/library/widgets/library_source_selector.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/models/library_source.dart';
import 'package:flick/providers/providers.dart';
import 'package:flick/widgets/common/glass_bottom_sheet.dart';

void main() {
  testWidgets(
    'source selector and sheet stay English in Taglish on root route',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(430, 900);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final rootKey = GlobalKey<NavigatorState>();
      final nestedKey = GlobalKey<NavigatorState>();
      late ProviderContainer container;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            networkServersProvider.overrideWith((ref) async => []),
            librarySongCountProvider.overrideWith((ref) async => 4),
            librarySourceCountProvider.overrideWith(
              (ref, source) async => source is OnDevice ? 2 : 4,
            ),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              return MaterialApp(
                navigatorKey: rootKey,
                theme: AppTheme.darkTheme,
                locale: kFilipinoLocale,
                supportedLocales: kSupportedLocales,
                localizationsDelegates: kAppLocalizationsDelegates,
                localeResolutionCallback: resolveAppLocale,
                home: Navigator(
                  key: nestedKey,
                  onGenerateRoute: (_) => MaterialPageRoute<void>(
                    builder: (_) => const Scaffold(
                      body: SafeArea(child: LibrarySourceSelector()),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('All music'), findsOneWidget);
      expect(find.text('Lahat ng musika'), findsNothing);

      await tester.tap(find.text('All music'));
      await tester.pumpAndSettle();

      expect(find.byType(GlassBottomSheet), findsOneWidget);
      final sheetContext = tester.element(find.byType(GlassBottomSheet));
      expect(Navigator.of(sheetContext), rootKey.currentState);
      expect(ModalRoute.of(sheetContext)?.navigator, rootKey.currentState);
      expect(find.text('Source'), findsOneWidget);
      expect(find.text('On this device'), findsOneWidget);
      expect(find.text('Pinagmulan'), findsNothing);
      expect(find.text('Sa device na ito'), findsNothing);

      await tester.tap(find.text('On this device'));
      await tester.pumpAndSettle();
      expect(container.read(librarySourceProvider), const OnDevice());
      expect(find.byType(GlassBottomSheet), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
