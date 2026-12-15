import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/features/settings/screens/app_info_settings_screen.dart';
import 'package:flick/features/settings/screens/usb_dac_compatibility_screen.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/providers/player_provider.dart';
import 'package:flick/providers/update_check_provider.dart';

class _OfflineUpdates extends UpdateCheckNotifier {
  @override
  UpdateCheckState build() => const UpdateCheckState();
}

void main() {
  testWidgets('App Info opens the DAC list and routes community reports', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    final messenger = tester.binding.defaultBinaryMessenger;
    final launches = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'launch');
      launches.add(call.arguments['url'] as String);
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final copy = lookupFlickLocalizations(kFallbackLocale);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentSongProvider.overrideWithValue(null),
          updateCheckProvider.overrideWith(_OfflineUpdates.new),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          locale: kFallbackLocale,
          localizationsDelegates: kAppLocalizationsDelegates,
          supportedLocales: kSupportedLocales,
          home: const AppInfoSettingsScreen(),
        ),
      ),
    );
    final compatibilityRow = find.text(copy.usbDacCompatibility);
    await tester.ensureVisible(compatibilityRow);
    await tester.tap(compatibilityRow);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(UsbDacCompatibilityScreen), findsOneWidget);

    const reportedModels = [
      'FiiO E10K-TC',
      'FiiO JadeAudio JA11',
      'Fosi Audio DS2 2024',
      'iBasso DC04U',
      'iFi hip-dac 3',
      'JCALLY JM45',
      'JCALLY JM6',
      'JCALLY JM7',
      'KT-Micro KT-384/32 HI-FI',
      'MoKo KM-HIFI-384KHZ',
      'MOONDROP Dawn Pro',
      'MOONDROP Dawn Pro 2',
      'MOONDROP ECHO-A',
      'SMSL SU-1',
      'TRN Black Pearl',
      'UGREEN CM720',
      'UGREEN CM721',
      'Yunji CS43198PRO',
    ];
    for (final model in reportedModels) {
      expect(find.text(model), findsOneWidget, reason: model);
    }
    expect(
      find.text('Stereo DoP (DSD64) on Nothing Phone (1)'),
      findsOneWidget,
    );
    expect(find.text('CX31993 DAC + MAX97220 amp'), findsOneWidget);
    expect(
      find.text(
        copy.usbDacCompatibilityReportedOn(
          'Samsung Galaxy A52s · Huawei P40 Pro',
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.text(copy.usbDacCompatibilityReportedOn('Redmi 12C · Android 14')),
      findsOneWidget,
    );
    expect(
      find.text(copy.usbDacCompatibilityReportedOn('Honor 70 · Android 14')),
      findsOneWidget,
    );
    expect(
      find.text(copy.usbDacCompatibilityReportedOn('OnePlus 15 · Android 17')),
      findsOneWidget,
    );
    expect(launches, isEmpty);

    expect(
      find.text(copy.usbDacCompatibilityShareResult.toUpperCase()),
      findsOneWidget,
    );
    expect(find.text(copy.usbDacCompatibilityMyDacWorks), findsNWidgets(2));
    expect(find.text(copy.usbDacCompatibilityMyDacDoesNotWork), findsOneWidget);

    for (final label in [
      copy.usbDacCompatibilityGitHubDiscussions,
      copy.discord,
      copy.usbDacCompatibilityGitHubIssues,
    ]) {
      final link = find.text(label);
      await tester.ensureVisible(link);
      await tester.tap(link);
      await tester.pump();
    }
    expect(launches, [
      'https://github.com/moss-apps/Flick/discussions',
      'https://discord.gg/5hgcrdnKY6',
      'https://github.com/moss-apps/Flick/issues/new/choose',
    ]);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
  });
}
