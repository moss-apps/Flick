import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flick/features/player/widgets/diffuse_install_sheet.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/providers/diffuse_wallpaper_provider.dart';
import 'package:flick/services/diffuse_wallpaper_service.dart';

class _PromptHarness extends StatelessWidget {
  const _PromptHarness();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () => ensureDiffuseForFluidBackground(context),
          child: const Text('fluid'),
        ),
      ),
    );
  }
}

Widget _app() {
  return ProviderScope(
    overrides: [diffusePosterUrlProvider.overrideWith((ref) async => null)],
    child: const MaterialApp(home: _PromptHarness()),
  );
}

void _mockAvailability(Object? Function(MethodCall call) handler) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(DiffuseWallpaperService.channel, (call) async {
        return handler(call);
      });
}

void main() {
  setUp(() => LocaleController.instance.bindLocale(const Locale('en')));
  tearDown(() {
    LocaleController.instance.bindLocale(kFallbackLocale);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(DiffuseWallpaperService.channel, null);
  });

  testWidgets('shows the install prompt every time Diffuse is missing', (
    tester,
  ) async {
    _mockAvailability((call) => call.method == 'isAvailable' ? false : null);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('fluid'));
    await tester.pumpAndSettle();
    expect(find.text('Get Diffuse for fluid backgrounds'), findsOneWidget);

    await tester.ensureVisible(find.text('Not now'));
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(find.text('Get Diffuse for fluid backgrounds'), findsNothing);

    await tester.tap(find.text('fluid'));
    await tester.pumpAndSettle();
    expect(find.text('Get Diffuse for fluid backgrounds'), findsOneWidget);
  });

  testWidgets('waits for the availability check before prompting', (
    tester,
  ) async {
    final availability = Completer<bool>();
    _mockAvailability(
      (call) => call.method == 'isAvailable' ? availability.future : null,
    );
    await tester.pumpWidget(_app());
    await tester.pump();

    await tester.tap(find.text('fluid'));
    await tester.pump();
    expect(find.text('Get Diffuse for fluid backgrounds'), findsNothing);

    availability.complete(false);
    await tester.pumpAndSettle();
    expect(find.text('Get Diffuse for fluid backgrounds'), findsOneWidget);
  });

  testWidgets('does not prompt when Diffuse is available', (tester) async {
    _mockAvailability((call) => call.method == 'isAvailable' ? true : null);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('fluid'));
    await tester.pumpAndSettle();
    expect(find.text('Get Diffuse for fluid backgrounds'), findsNothing);
  });
}
