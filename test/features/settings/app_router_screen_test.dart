import 'dart:convert';

import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/features/settings/screens/app_router_screen.dart';
import 'package:flick/features/settings/widgets/settings_widgets.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/providers/app_router_provider.dart';
import 'package:flick/providers/providers.dart';
import 'package:flick/services/app_preferences_service.dart';
import 'package:flick/services/app_router_service.dart';
import 'package:flick/services/uac2_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _channel = MethodChannel('flick/router-screen-test');
const _connectedDac = Uac2DeviceInfo(
  vendorId: 1,
  productId: 2,
  productName: 'USB Audio',
  manufacturer: 'DAC maker',
  deviceName: '/dev/usb/connected',
);

class _Preferences extends AppPreferencesNotifier {
  @override
  AppPreferences build() => const AppPreferences();
}

void main() {
  final copy = lookupFlickLocalizations(kFallbackLocale);
  late AppRouterService router;
  late Map<String, Object?> native;
  late List<String> calls;
  late List<String> clipboard;
  var clipboardFails = false;
  var apps = <Map<String, String>>[];

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    calls = [];
    clipboard = [];
    clipboardFails = false;
    apps = [];
    native = {'supported': true, 'phase': 'stopped', 'ownsUsb': false};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
          calls.add(call.method);
          if (call.method == 'listAppRouterApps') return apps;
          if (call.method == 'stopAppRouter') {
            native = {'supported': true, 'phase': 'stopped', 'ownsUsb': false};
          }
          return Map.of(native);
        });
    router = AppRouterService.forTesting(channel: _channel);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            if (clipboardFails) {
              throw PlatformException(code: 'CLIPBOARD_UNAVAILABLE');
            }
            clipboard.add((call.arguments as Map)['text'] as String);
          }
          return null;
        });
  });

  tearDown(() {
    router.dispose();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    Size size = const Size(411, 900),
    double textScale = 1,
    Locale locale = kFallbackLocale,
    List<Uac2DeviceInfo> devices = const [],
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    LocaleController.instance.bindLocale(locale);
    addTearDown(() => LocaleController.instance.bindLocale(kFallbackLocale));
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentSongProvider.overrideWithValue(null),
          appPreferencesProvider.overrideWith(_Preferences.new),
          appRouterServiceProvider.overrideWithValue(router),
          appRouterDevicesProvider.overrideWith((ref) async => devices),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          locale: locale,
          supportedLocales: kSupportedLocales,
          localizationsDelegates: kAppLocalizationsDelegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const AppRouterScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('starts off and enabling only exposes manual controls', (
    tester,
  ) async {
    final enable = find.widgetWithText(ToggleSetting, copy.appRouterEnable);
    final silence = find.widgetWithText(
      ToggleSetting,
      copy.appRouterSilencePhoneOutput,
    );
    await pumpScreen(tester);
    expect(tester.widget<ToggleSetting>(enable).value, isFalse);
    expect(find.text(copy.appRouterStart), findsNothing);
    expect(silence, findsNothing);
    expect(clipboard, isEmpty);
    await tester.tap(find.text(copy.appRouterEnable));
    await tester.pumpAndSettle();
    expect(tester.widget<ToggleSetting>(enable).value, isTrue);
    expect(find.text(copy.appRouterStart).hitTestable(), findsOneWidget);
    expect(find.text(copy.appRouterNoDacs), findsOneWidget);
    expect(tester.widget<ToggleSetting>(silence).value, isFalse);
    final start = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(start.onPressed, isNull);
    expect(calls.where((method) => method == 'startAppRouter'), isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'diagnostics are disabled before any session without starting capture',
    (tester) async {
      await pumpScreen(tester);
      final button = find.widgetWithText(
        OutlinedButton,
        copy.appRouterCopyDiagnostics,
      );
      await tester.ensureVisible(button);
      expect(tester.widget<OutlinedButton>(button).onPressed, isNull);
      expect(find.text(copy.appRouterDiagnosticsEmpty), findsOneWidget);
      expect(clipboard, isEmpty);
      expect(calls.every((method) => method == 'getAppRouterState'), isTrue);
    },
  );

  testWidgets(
    'last-session copy works while routing is disabled and refreshes first',
    (tester) async {
      native = {
        ...native,
        'diagnostics': {
          'lastSession': {
            'sourceLabel': 'Music',
            'elapsedMs': 60000,
            'underruns': 2,
            'droppedSamples': 8,
            'stopReason': 'usb_disconnected',
            'error': 'USB DAC disconnected.',
          },
        },
      };
      await pumpScreen(tester);
      expect(router.enabled.value, isFalse);
      expect(find.text(copy.appRouterDiagnosticsLast), findsOneWidget);
      expect(clipboard, isEmpty);
      native = {
        ...native,
        'diagnostics': {
          'lastSession': {
            'sourceLabel': 'Music',
            'elapsedMs': 60000,
            'underruns': 3,
            'droppedSamples': 8,
            'stopReason': 'usb_disconnected',
          },
        },
      };
      final before = calls.length;
      final button = find.widgetWithText(
        OutlinedButton,
        copy.appRouterCopyDiagnostics,
      );
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      final report = jsonDecode(clipboard.single) as Map;
      expect(report['currentSession'], isNull);
      expect(report['lastSession']['stopReason'], 'usb_disconnected');
      expect(report['lastSession']['underruns'], 3);
      expect(report['sourceFidelity'], 'unverified');
      expect(calls.skip(before), ['getAppRouterState']);
      expect(find.text(copy.appRouterDiagnosticsCopied), findsOneWidget);
      expect(router.blocksLocalPlayback, isFalse);
    },
  );

  testWidgets(
    'copying live and last diagnostics never stops an owned session',
    (tester) async {
      native = {
        ...native,
        'phase': 'capturing',
        'ownsUsb': true,
        'active': true,
        'diagnostics': {
          'currentSession': {
            'elapsedMs': 30000,
            'underruns': 2,
            'droppedSamples': 0,
          },
          'lastSession': {'stopReason': 'user_stop', 'elapsedMs': 10000},
        },
      };
      await pumpScreen(tester);
      expect(find.text(copy.appRouterDiagnosticsCurrent), findsOneWidget);
      expect(find.text(copy.appRouterDiagnosticsLast), findsOneWidget);
      final button = find.widgetWithText(
        OutlinedButton,
        copy.appRouterCopyDiagnostics,
      );
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      final report = jsonDecode(clipboard.single) as Map;
      expect(report['currentSession']['underruns'], 2);
      expect(report['lastSession']['stopReason'], 'user_stop');
      expect(router.blocksLocalPlayback, isTrue);
      expect(calls.every((method) => method == 'getAppRouterState'), isTrue);
    },
  );

  testWidgets('clipboard failure is shown without releasing the router', (
    tester,
  ) async {
    native = {
      ...native,
      'ownsUsb': true,
      'phase': 'capturing',
      'diagnostics': {
        'currentSession': {'elapsedMs': 1000},
      },
    };
    clipboardFails = true;
    await pumpScreen(tester);
    final button = find.widgetWithText(
      OutlinedButton,
      copy.appRouterCopyDiagnostics,
    );
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('CLIPBOARD_UNAVAILABLE'), findsOneWidget);
    expect(clipboard, isEmpty);
    expect(router.blocksLocalPlayback, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('old Android explains availability without an enable switch', (
    tester,
  ) async {
    native = {'supported': false};
    await pumpScreen(tester);
    expect(find.byType(ToggleSetting), findsNothing);
    expect(find.text(copy.appRouterUnavailable), findsOneWidget);
    expect(calls.where((method) => method == 'startAppRouter'), isEmpty);
  });

  testWidgets(
    'phone-output switch saves an opt-in without starting or muting',
    (tester) async {
      SharedPreferences.setMockInitialValues({'app_router_enabled': true});
      await pumpScreen(tester);
      final option = find.widgetWithText(
        ToggleSetting,
        copy.appRouterSilencePhoneOutput,
      );
      await tester.ensureVisible(option);
      await tester.tap(option);
      await tester.pumpAndSettle();
      expect(tester.widget<ToggleSetting>(option).value, isTrue);
      expect(
        (await SharedPreferences.getInstance()).getBool(
          'app_router_silence_phone_output',
        ),
        isTrue,
      );
      expect(find.text(copy.appRouterPhoneOutputSilenced), findsNothing);
      expect(calls.where((method) => method == 'startAppRouter'), isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  for (final (size, scale, locale) in [
    (const Size(320, 568), 1.0, kFallbackLocale),
    (const Size(320, 568), 2.0, const Locale('es')),
    (const Size(568, 320), 1.0, kFallbackLocale),
    (const Size(768, 1024), 1.8, const Locale('zh', 'CN')),
    (const Size(1024, 768), 1.0, kFallbackLocale),
  ]) {
    testWidgets('manual controls fit $size at $scale text scale ($locale)', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({'app_router_enabled': true});
      await pumpScreen(tester, size: size, textScale: scale, locale: locale);
      final labels = lookupFlickLocalizations(locale);
      final start = find.text(labels.appRouterStart);
      final help = find.text(labels.appRouterHowItWorks);
      expect(start.hitTestable(), findsOneWidget);
      final actionPosition = tester.getCenter(start);
      expect(find.text(labels.appRouterPermissions), findsNothing);
      await tester.ensureVisible(help);
      await tester.tap(help);
      await tester.pumpAndSettle();
      expect(find.text(labels.appRouterPermissions), findsOneWidget);
      expect(find.textContaining(labels.appRouterEchoWarning), findsOneWidget);
      expect(tester.takeException(), isNull);

      // The help is a bottom sheet now; dismissing it must not move Start.
      await tester.tapAt(const Offset(8, 8));
      await tester.pumpAndSettle();
      expect(start.hitTestable(), findsOneWidget);
      expect(tester.getCenter(start), actionPosition);
    });
  }

  for (final (size, scale) in [
    (const Size(320, 568), 2.0),
    (const Size(1024, 768), 1.8),
  ]) {
    testWidgets('live and last diagnostics fit $size at $scale text scale', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({'app_router_enabled': true});
      native = {
        ...native,
        'ownsUsb': true,
        'phase': 'capturing',
        'active': true,
        'dacSampleRate': 48000,
        'diagnostics': {
          'currentSession': {
            'elapsedMs': 3600000,
            'underruns': 123456,
            'droppedSamples': 34567890,
          },
          'lastSession': {
            'elapsedMs': 1800000,
            'error':
                'USB DAC disconnected. Start a new session after reconnecting.',
          },
        },
      };
      await pumpScreen(tester, size: size, textScale: scale);
      expect(find.text(copy.appRouterCapturing).hitTestable(), findsOneWidget);
      expect(find.text(copy.appRouterStop).hitTestable(), findsOneWidget);
      expect(find.text(copy.appRouterBufferFill(0)), findsNothing);
      final button = find.widgetWithText(
        OutlinedButton,
        copy.appRouterCopyDiagnostics,
      );
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);
      expect(find.text(copy.appRouterDiagnosticsCurrent), findsOneWidget);
      expect(find.text(copy.appRouterDiagnosticsLast), findsOneWidget);
      expect(clipboard, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('running session reports unverified capture and can stop', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'app_router_enabled': true});
    native = {
      'supported': true,
      'phase': 'capturing',
      'ownsUsb': true,
      'active': true,
      'sourceLabel': 'Music',
      'sourcePackage': 'org.example.music',
      'deviceName': '/dev/usb/dac',
      'dacSampleRate': 48000,
      'bufferFillMs': 100,
      'capturedSamples': 500000,
      'nonSilentSamples': 0,
      'phoneOutputSilenced': true,
      'diagnostics': {
        'currentSession': {
          'dacProduct': 'Active USB output',
          'nativeStatsAvailable': true,
        },
      },
    };
    await pumpScreen(tester, devices: [_connectedDac]);
    expect(find.text('Active USB output'), findsOneWidget);
    expect(find.text(_connectedDac.productName), findsNothing);
    expect(find.text(copy.appRouterSourceUnverified), findsOneWidget);
    expect(find.text(copy.bitPerfectVerified), findsNothing);
    expect(find.text(copy.appRouterNoAudio), findsOneWidget);
    expect(find.text(copy.appRouterDacRate(48000)), findsOneWidget);
    expect(find.text(copy.appRouterPhoneOutputSilenced), findsOneWidget);
    expect(find.text(copy.appRouterCapturing).hitTestable(), findsOneWidget);
    expect(find.text(copy.appRouterBufferFill(100)), findsOneWidget);
    expect(
      tester
          .widget<ToggleSetting>(
            find.widgetWithText(
              ToggleSetting,
              copy.appRouterSilencePhoneOutput,
            ),
          )
          .enabled,
      isFalse,
    );
    final stop = find.text(copy.appRouterStop);
    expect(stop.hitTestable(), findsOneWidget);
    native = {...native, 'active': false};
    await router.refresh();
    await tester.pumpAndSettle();
    expect(find.text(copy.appRouterCapturing), findsNothing);
    expect(find.text(copy.appRouterDacRate(48000)), findsNothing);
    expect(stop.hitTestable(), findsOneWidget);
    await tester.ensureVisible(find.text(copy.appRouterCopyDiagnostics));
    expect(stop.hitTestable(), findsOneWidget);
    await tester.tap(stop);
    await tester.pumpAndSettle();
    expect(router.blocksLocalPlayback, isFalse);
    expect(find.text(copy.appRouterPhoneOutputSilenced), findsNothing);
    expect(calls.where((method) => method == 'stopAppRouter'), hasLength(1));
    expect(calls.where((method) => method == 'startAppRouter'), isEmpty);
  });

  testWidgets(
    'app picker handles empty results and a small keyboard viewport',
    (tester) async {
      SharedPreferences.setMockInitialValues({'app_router_enabled': true});
      await pumpScreen(tester, size: const Size(320, 568), textScale: 1.5);
      await tester.ensureVisible(find.text(copy.appRouterChooseSource));
      await tester.tap(find.text(copy.appRouterChooseSource));
      await tester.pumpAndSettle();
      expect(find.text(copy.appRouterNoApps), findsOneWidget);
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      addTearDown(tester.view.resetViewInsets);
      await tester.tap(find.byType(TextField));
      await tester.enterText(find.byType(TextField), 'music');
      await tester.pumpAndSettle();
      expect(find.text(copy.appRouterNoApps), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('app picker filters by name or package', (tester) async {
    SharedPreferences.setMockInitialValues({'app_router_enabled': true});
    apps = [
      {'packageName': 'org.example.music', 'label': 'Music'},
      {'packageName': 'org.example.podcast', 'label': 'Podcasts'},
    ];
    await pumpScreen(tester);
    await tester.ensureVisible(find.text(copy.appRouterChooseSource));
    await tester.tap(find.text(copy.appRouterChooseSource));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'example.music');
    await tester.pumpAndSettle();
    expect(find.text('Music'), findsOneWidget);
    expect(find.text('Podcasts'), findsNothing);
    await tester.tap(find.text('Music'));
    await tester.pumpAndSettle();
    expect(find.text('Music'), findsOneWidget);
    expect(calls.where((method) => method == 'startAppRouter'), isEmpty);
  });

  testWidgets('choosing both route endpoints enables Start without routing', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'app_router_enabled': true});
    apps = [
      {'packageName': 'org.example.music', 'label': 'Music'},
    ];
    const otherDac = Uac2DeviceInfo(
      vendorId: 3,
      productId: 4,
      productName: 'Other DAC',
      manufacturer: 'Other maker',
      deviceName: '/dev/usb/other',
    );
    await pumpScreen(tester, devices: [_connectedDac, otherDac]);
    final start = find.widgetWithText(FilledButton, copy.appRouterStart);
    expect(tester.widget<FilledButton>(start).onPressed, isNull);
    await tester.tap(find.text(copy.appRouterChooseSource));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Music'));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(start).onPressed, isNull);
    await tester.tap(find.text(copy.appRouterChooseDac));
    await tester.pumpAndSettle();
    await tester.tap(find.text(otherDac.productName));
    await tester.pumpAndSettle();
    expect(start.hitTestable(), findsOneWidget);
    expect(tester.widget<FilledButton>(start).onPressed, isNotNull);
    expect(find.text(otherDac.productName), findsOneWidget);
    expect(find.text(copy.appRouterStartHint), findsOneWidget);
    expect(calls.where((method) => method == 'startAppRouter'), isEmpty);
  });
}
