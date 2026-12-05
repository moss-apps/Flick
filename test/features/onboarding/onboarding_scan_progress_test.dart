import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/features/onboarding/widgets/onboarding_action_highlight.dart';
import 'package:flick/features/onboarding/widgets/onboarding_scan_progress.dart';
import 'package:flick/features/recap/widgets/replay_style.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/providers/music_folder_import_provider.dart';
import 'package:flick/services/library_scanner_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(
  Widget child, {
  bool reducedMotion = false,
  double textScale = 1,
  Locale locale = const Locale('en'),
}) => MaterialApp(
  theme: AppTheme.darkTheme,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: locale,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      disableAnimations: reducedMotion,
      textScaler: TextScaler.linear(textScale),
    ),
    child: child!,
  ),
  home: Scaffold(
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: child,
    ),
  ),
);

Widget _progress(MusicFolderImportState state, {bool active = true}) =>
    OnboardingScanProgress(
      importState: state,
      active: active,
      foreground: ReplayStyle.paper,
      accent: ReplayStyle.acid,
    );

CustomPaint _check(WidgetTester tester) => tester.widget<CustomPaint>(
  find.byKey(const ValueKey('onboarding-scan-check')),
);

double _checkLength(CustomPainter painter) {
  final canvas = TestRecordingCanvas();
  painter.paint(canvas, const Size.square(200));
  final path =
      canvas.invocations
              .singleWhere((call) => call.invocation.memberName == #drawPath)
              .invocation
              .positionalArguments
              .first
          as Path;
  return path.computeMetrics().fold(0.0, (sum, metric) => sum + metric.length);
}

void main() {
  tearDown(() => AppConstants.setAnimationsEnabled(true));

  testWidgets('known totals use real percent with a lighter scan counter', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        _progress(
          MusicFolderImportState(
            status: MusicFolderImportStatus.scanning,
            progress: ScanProgress(
              songsFound: 2,
              filesProcessed: 3,
              totalFiles: 4,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final percent = tester.widget<Text>(find.text('75%'));
    final counter = tester.widget<Text>(find.text('3 of 4 files processed'));
    expect(percent.style?.fontWeight, FontWeight.w700);
    expect(counter.style?.fontWeight, FontWeight.w400);
    expect(find.text('2 songs found'), findsOneWidget);
    expect(
      tester
          .widget<CircularProgressIndicator>(
            find.byType(CircularProgressIndicator),
          )
          .value,
      .75,
    );
    expect(find.byKey(const ValueKey('onboarding-scan-check')), findsNothing);
  });

  testWidgets('discovery never invents a percentage or total', (tester) async {
    await tester.pumpWidget(
      _host(
        _progress(
          MusicFolderImportState(
            status: MusicFolderImportStatus.scanning,
            progress: ScanProgress(songsFound: 4, totalFiles: 0),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('—'), findsOneWidget);
    expect(find.text('4 songs found'), findsOneWidget);
    expect(
      tester
          .widget<CircularProgressIndicator>(
            find.byType(CircularProgressIndicator),
          )
          .value,
      isNull,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('artwork does not reset percent or relabel its work as songs', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        _progress(
          MusicFolderImportState(
            status: MusicFolderImportStatus.scanning,
            progress: ScanProgress(
              songsFound: 8,
              filesProcessed: 1,
              totalFiles: 20,
              phase: 'Loading artwork',
            ),
            scanProgress: ScanProgress(
              songsFound: 8,
              filesProcessed: 10,
              totalFiles: 10,
              isComplete: true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('10 of 10 files processed'), findsOneWidget);
    expect(find.text('8 songs found'), findsOneWidget);
    expect(find.text('Loading artwork'), findsOneWidget);
    expect(find.text('5%'), findsNothing);
    expect(find.byKey(const ValueKey('onboarding-scan-check')), findsNothing);
  });

  testWidgets('completion draws the check once instead of looping', (
    tester,
  ) async {
    final state = MusicFolderImportState(
      status: MusicFolderImportStatus.imported,
      progress: ScanProgress(
        songsFound: 3,
        filesProcessed: 3,
        totalFiles: 3,
        isComplete: true,
      ),
    );
    await tester.pumpWidget(_host(_progress(state)));
    final initial = _checkLength(_check(tester).painter!);
    await tester.pump(const Duration(milliseconds: 160));
    final middle = _checkLength(_check(tester).painter!);
    await tester.pumpAndSettle();
    final finished = _checkLength(_check(tester).painter!);
    expect(initial, 0);
    expect(middle, greaterThan(initial));
    expect(finished, greaterThan(middle));
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pumpWidget(_host(_progress(state)));
    expect(_checkLength(_check(tester).painter!), finished);
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
  });

  for (final reduced in [false, true]) {
    testWidgets(
      'inactive/reduced motion settles progress (reduced: $reduced)',
      (tester) async {
        await tester.pumpWidget(
          _host(
            _progress(
              const MusicFolderImportState(
                status: MusicFolderImportStatus.scanning,
              ),
              active: reduced,
            ),
            reducedMotion: reduced,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.binding.transientCallbackCount, 0);
        await tester.pumpWidget(
          _host(
            _progress(
              const MusicFolderImportState(
                status: MusicFolderImportStatus.imported,
              ),
              active: reduced,
            ),
            reducedMotion: reduced,
          ),
        );
        expect(_checkLength(_check(tester).painter!), greaterThan(0));
        await tester.pumpAndSettle();
        expect(tester.binding.transientCallbackCount, 0);
      },
    );
  }

  testWidgets('cancelled and unavailable scans never get a success check', (
    tester,
  ) async {
    for (final status in [
      MusicFolderImportStatus.stopping,
      MusicFolderImportStatus.cancelled,
      MusicFolderImportStatus.failed,
      MusicFolderImportStatus.unavailable,
    ]) {
      await tester.pumpWidget(
        _host(
          _progress(
            MusicFolderImportState(
              status: status,
              progress: ScanProgress(
                songsFound: 2,
                filesProcessed: 2,
                totalFiles: 3,
                isComplete: true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('onboarding-scan-check')), findsNothing);
    }
  });

  testWidgets('localized scan states fit small windows at 2x text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final locale in [const Locale('fr'), const Locale('zh')]) {
      for (final status in [
        MusicFolderImportStatus.scanning,
        MusicFolderImportStatus.imported,
      ]) {
        await tester.pumpWidget(
          _host(
            _progress(
              MusicFolderImportState(
                status: status,
                progress: ScanProgress(
                  songsFound: 1234,
                  filesProcessed: 1234,
                  totalFiles: 1234,
                ),
              ),
            ),
            locale: locale,
            textScale: 2,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('folder highlight is finite and stops on action', (tester) async {
    Widget highlight(bool active) => _host(
      OnboardingActionHighlight(
        active: active,
        color: ReplayStyle.acid,
        child: FilledButton(onPressed: () {}, child: const Text('Choose')),
      ),
    );
    await tester.pumpWidget(highlight(true));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await tester.pumpWidget(highlight(false));
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pumpWidget(highlight(true));
    final canvas = TestRecordingCanvas();
    tester
        .widget<CustomPaint>(
          find
              .descendant(
                of: find.byType(OnboardingActionHighlight),
                matching: find.byType(CustomPaint),
              )
              .first,
        )
        .foregroundPainter!
        .paint(canvas, const Size(200, 56));
    expect(canvas.invocations, isEmpty);
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(highlight(true));
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('folder highlight respects system and app reduced motion', (
    tester,
  ) async {
    for (final disableInApp in [false, true]) {
      AppConstants.setAnimationsEnabled(!disableInApp);
      await tester.pumpWidget(
        _host(
          OnboardingActionHighlight(
            active: true,
            color: ReplayStyle.acid,
            child: FilledButton(onPressed: () {}, child: const Text('Choose')),
          ),
          reducedMotion: !disableInApp,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
}
