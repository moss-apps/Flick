import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/data/database.dart';
import 'package:flick/features/library/widgets/library_source_selector.dart';
import 'package:flick/features/search/screens/search_screen.dart';
import 'package:flick/features/search/widgets/search_filter_chips.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/providers/app_preferences_provider.dart';
import 'package:flick/services/app_preferences_service.dart';
import 'package:flick/widgets/common/glass_search_bar.dart';

class _TestPreferences extends AppPreferencesNotifier {
  @override
  AppPreferences build() => const AppPreferences();
}

String _isarCorePath() {
  final override = Platform.environment['ISAR_CORE_LIB'];
  if (override != null) return override;

  final library = switch (Abi.current()) {
    Abi.linuxX64 => 'linux/libisar.so',
    Abi.macosX64 || Abi.macosArm64 => 'macos/libisar.dylib',
    Abi.windowsX64 => 'windows/libisar.dll',
    _ => throw UnsupportedError('Set ISAR_CORE_LIB for ${Abi.current()}'),
  };
  final config = File('.dart_tool/package_config.json').absolute;
  final packages = jsonDecode(config.readAsStringSync())['packages'] as List;
  final isarPackage = packages.firstWhere(
    (package) => package['name'] == 'isar_community_flutter_libs',
  );
  final packageRoot = Directory.fromUri(
    config.uri.resolve(isarPackage['rootUri'] as String),
  );
  return packageRoot.uri.resolve(library).toFilePath();
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  Directory? databaseDirectory;

  setUpAll(() async {
    await Isar.initializeIsarCore(libraries: {Abi.current(): _isarCorePath()});
    final directory = await Directory.systemTemp.createTemp('flick_search_ui');
    databaseDirectory = directory;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      pathProvider,
      (_) async => directory.path,
    );
    await Database.init();
  });

  tearDownAll(() async {
    await Database.close();
    binding.defaultBinaryMessenger.setMockMethodCallHandler(pathProvider, null);
    await databaseDirectory?.delete(recursive: true);
  });

  testWidgets(
    'search bar, source selector and filter chips share the same left inset',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(430, 900);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appPreferencesProvider.overrideWith(_TestPreferences.new),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            locale: kFallbackLocale,
            supportedLocales: kSupportedLocales,
            localizationsDelegates: kAppLocalizationsDelegates,
            home: const Scaffold(body: SearchScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final searchBarLeft = tester
          .getTopLeft(
            find
                .ancestor(
                  of: find.byType(GlassSearchBar),
                  matching: find.byType(Container),
                )
                .first,
          )
          .dx;
      final selectorLeft = tester
          .getTopLeft(
            find
                .descendant(
                  of: find.byType(LibrarySourceSelector),
                  matching: find.byType(InkWell),
                )
                .first,
          )
          .dx;
      final firstChipLeft = tester
          .getTopLeft(
            find
                .descendant(
                  of: find.byType(SearchFilterChips),
                  matching: find.byType(AnimatedContainer),
                )
                .first,
          )
          .dx;

      expect(searchBarLeft, AppConstants.spacingLg);
      expect(selectorLeft, searchBarLeft);
      expect(firstChipLeft, searchBarLeft);
    },
  );
}
