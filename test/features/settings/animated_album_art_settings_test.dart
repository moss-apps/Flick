import 'dart:async';

import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/features/settings/screens/ui_customization_settings_screen.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/providers/battery_saver_provider.dart';
import 'package:flick/providers/player_provider.dart';
import 'package:flick/services/battery_saver_system_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSystemBatterySaverService extends BatterySaverSystemService {
  bool powerSaveMode = false;
  final controller = StreamController<bool>.broadcast();

  @override
  Future<bool> isPowerSaveMode() async => powerSaveMode;

  @override
  Stream<bool> watchPowerSaveMode() {
    return Stream<bool>.multi((listener) {
      listener.add(powerSaveMode);
      final subscription = controller.stream.listen(listener.add);
      listener.onCancel = subscription.cancel;
    });
  }
}

Widget _host(Widget child, {required _FakeSystemBatterySaverService system}) {
  return ProviderScope(
    overrides: [
      currentSongProvider.overrideWithValue(null),
      batterySaverSystemServiceProvider.overrideWithValue(system),
    ],
    child: MaterialApp(
      theme: AppTheme.darkTheme,
      locale: kFallbackLocale,
      supportedLocales: kSupportedLocales,
      localizationsDelegates: kAppLocalizationsDelegates,
      localeResolutionCallback: resolveAppLocale,
      home: Scaffold(body: child),
    ),
  );
}

void _setTallView(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(800, 3000);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('artwork section hosts the animated art option and persists it', (
    tester,
  ) async {
    _setTallView(tester);
    final en = lookupFlickLocalizations(kFallbackLocale);
    final system = _FakeSystemBatterySaverService();
    addTearDown(system.controller.close);

    await tester.pumpWidget(
      _host(const UiCustomizationSettingsScreen(), system: system),
    );
    await tester.pumpAndSettle();

    expect(find.text(en.artwork.toUpperCase()), findsOneWidget);
    expect(find.text(en.animatedAlbumArt), findsOneWidget);
    expect(find.text(en.appleMusicMotionArtOnAlbums), findsOneWidget);

    var prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('album_animated_art'), isNull);

    await tester.tap(find.text(en.animatedAlbumArt));
    await tester.pumpAndSettle();

    prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('album_animated_art'), isTrue);

    await tester.tap(find.text(en.animatedAlbumArt));
    await tester.pumpAndSettle();
    prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('album_animated_art'), isFalse);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
  });
}
