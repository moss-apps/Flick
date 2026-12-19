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
  _FakeSystemBatterySaverService(this.powerSaveMode);

  bool powerSaveMode;
  final controller = StreamController<bool>.broadcast();

  void emit(bool value) {
    powerSaveMode = value;
    controller.add(value);
  }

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
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('battery saver setting applies and persists all modes', (
    tester,
  ) async {
    _setTallView(tester);
    final en = lookupFlickLocalizations(kFallbackLocale);
    final system = _FakeSystemBatterySaverService(false);
    addTearDown(system.controller.close);

    await tester.pumpWidget(
      _host(const UiCustomizationSettingsScreen(), system: system),
    );
    await tester.pumpAndSettle();

    expect(find.text(en.batterySaver.toUpperCase()), findsOneWidget);
    expect(find.byKey(const ValueKey('batterySaverFollowSystem')), findsOneWidget);
    expect(find.byKey(const ValueKey('batterySaverAlwaysOn')), findsOneWidget);
    expect(find.byKey(const ValueKey('batterySaverOff')), findsOneWidget);
    expect(find.text(en.batterySaverInactiveStatus), findsOneWidget);
    expect(find.textContaining(en.batterySaverSystemOff), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('batterySaverAlwaysOn')));
    await tester.pumpAndSettle();
    expect(find.text(en.batterySaverActiveStatus), findsOneWidget);
    var prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('battery_saver_mode'), 'always_on');

    await tester.tap(find.byKey(const ValueKey('batterySaverOff')));
    await tester.pumpAndSettle();
    expect(find.text(en.batterySaverInactiveStatus), findsOneWidget);
    prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('battery_saver_mode'), 'off');

    await tester.tap(find.byKey(const ValueKey('batterySaverFollowSystem')));
    await tester.pumpAndSettle();
    expect(find.text(en.batterySaverInactiveStatus), findsOneWidget);
    prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('battery_saver_mode'), 'follow_system');

    system.emit(true);
    await tester.pump();
    await tester.pump();
    expect(find.text(en.batterySaverActiveStatus), findsOneWidget);
    expect(find.textContaining(en.batterySaverSystemOn), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
  });
}
