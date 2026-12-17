import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/features/onboarding/screens/onboarding_screen.dart';
import 'package:flick/features/onboarding/widgets/onboarding_scan_progress.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/providers/onboarding_provider.dart';
import 'package:flick/providers/music_folder_import_provider.dart';
import 'package:flick/providers/songs_provider.dart';
import 'package:flick/providers/tutorial_provider.dart';
import 'package:flick/services/library_scanner_service.dart';

const _captureDirectory = String.fromEnvironment('FLICK_ONBOARDING_CAPTURES');
final _captureKey = GlobalKey();

class _Import extends MusicFolderImportNotifier {
  int choices = 0;
  int automaticDiscoveries = 0;

  @override
  MusicFolderImportState build() => const MusicFolderImportState();

  void show(MusicFolderImportState value) => state = value;

  @override
  Future<void> chooseFolder() async {
    choices++;
    state = MusicFolderImportState(
      status: MusicFolderImportStatus.scanning,
      folderName: 'Music',
      progress: ScanProgress(songsFound: 1, filesProcessed: 1, totalFiles: 3),
    );
  }

  @override
  Future<void> discoverAutomatically() async {
    automaticDiscoveries++;
    state = MusicFolderImportState(
      status: MusicFolderImportStatus.scanning,
      folderName: 'Automatic discovery',
      progress: ScanProgress(songsFound: 1, filesProcessed: 1, totalFiles: 3),
    );
  }

  @override
  void stop() {
    state = const MusicFolderImportState(
      status: MusicFolderImportStatus.cancelled,
    );
  }
}

/// The screen's copy is localized now, so the test reads the same `l10n` the
/// screen does instead of matching English literals. It used to assert
/// `find.text('Welcome to\nFlick Player')`, which both froze the copy in
/// English and made the screen untestable in any other locale.
Future<void> _pumpOnboarding(
  WidgetTester tester,
  Locale locale, {
  TextScaler textScaler = TextScaler.noScaling,
  bool disableAnimations = false,
  int songCount = 0,
  _Import? importer,
}) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        librarySongCountProvider.overrideWith((ref) async {
          final importState = ref.watch(musicFolderImportProvider);
          return importState.status == MusicFolderImportStatus.imported
              ? importState.progress?.songsFound ?? songCount
              : songCount;
        }),
        if (importer != null)
          musicFolderImportProvider.overrideWith(() => importer),
      ],
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: kSupportedLocales,
        locale: locale,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: textScaler,
            disableAnimations: disableAnimations,
          ),
          child: child!,
        ),
        home: RepaintBoundary(
          key: _captureKey,
          child: const OnboardingScreen(),
        ),
      ),
    ),
  );
  // The real entry flow resolves these preferences before showing this route.
  final container = ProviderScope.containerOf(
    tester.element(find.byType(OnboardingScreen)),
  );
  container.read(onboardingCompletedProvider);
  container.read(tutorialProvider);
  // Keep the initial entrance in progress for the motion-specific tests.
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> _capture(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    final boundary =
        _captureKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await Directory(_captureDirectory).create(recursive: true);
    await File(
      '$_captureDirectory/$name.png',
    ).writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

Future<void> _tapNext(WidgetTester tester, String label) async {
  final target = find.text(label);
  if (target.evaluate().isNotEmpty) {
    await tester.tap(target);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    return;
  }
  // The library page's footer actions choose a source instead of offering a
  // plain Next button, so advance the controller directly.
  final controller = tester.widget<PageView>(find.byType(PageView)).controller;
  if (controller != null) {
    controller.jumpToPage((controller.page?.round() ?? 0) + 1);
  }
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final display = FontLoader('GoogleSansFlex')
      ..addFont(rootBundle.load('assets/fonts/GoogleSansFlex-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/GoogleSansFlex-Bold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/GoogleSansFlex-Italic.ttf'))
      ..addFont(rootBundle.load('assets/fonts/GoogleSansFlex-BoldItalic.ttf'));
    final chinese = FontLoader('NotoSansSC')
      ..addFont(rootBundle.load('assets/fonts/NotoSansSC-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/NotoSansSC-Bold.ttf'));
    final tagalog = FontLoader('NotoSansTagalog')
      ..addFont(rootBundle.load('assets/fonts/NotoSansTagalog-Regular.ttf'));
    final icons = FontLoader('packages/lucide_icons_flutter/Lucide')
      ..addFont(
        rootBundle.load('packages/lucide_icons_flutter/assets/lucide.ttf'),
      );
    await Future.wait([
      display.load(),
      chinese.load(),
      tagalog.load(),
      icons.load(),
    ]);
  });
  tearDown(() => AppConstants.setAnimationsEnabled(true));

  for (final locale in const [Locale('en'), Locale('zh', 'CN')]) {
    final l10n = lookupAppLocalizations(locale);

    testWidgets('Next advances to the following page ($locale)', (
      tester,
    ) async {
      AppConstants.setAnimationsEnabled(true);
      await _pumpOnboarding(tester, locale);

      expect(find.text(l10n.onboardingWelcomeTitle), findsOneWidget);

      await _tapNext(tester, l10n.next);

      expect(find.text(l10n.onboardingLibraryTitle), findsOneWidget);
    });

    testWidgets('Next advances when animations are disabled ($locale)', (
      tester,
    ) async {
      AppConstants.setAnimationsEnabled(false);
      await _pumpOnboarding(tester, locale);

      expect(find.text(l10n.onboardingWelcomeTitle), findsOneWidget);

      await tester.tap(find.text(l10n.next));
      await tester.pump();

      expect(find.text(l10n.onboardingLibraryTitle), findsOneWidget);
    });

    testWidgets('every page and both buttons are in the active locale '
        '($locale)', (tester) async {
      AppConstants.setAnimationsEnabled(false);
      await _pumpOnboarding(tester, locale);

      final titles = <String>[
        l10n.onboardingWelcomeTitle,
        l10n.onboardingLibraryTitle,
        l10n.onboardingBrowseTitle,
        l10n.onboardingPlaybackTitle,
        l10n.onboardingReadyTitle,
      ];
      final bodies = <String>[
        l10n.onboardingWelcomeBody,
        l10n.onboardingLibraryBody,
        l10n.onboardingBrowseBody,
        l10n.onboardingPlaybackBody,
        l10n.onboardingReadyBody,
      ];

      for (var i = 0; i < titles.length; i++) {
        expect(
          find.text(titles[i]),
          findsOneWidget,
          reason: 'title of page $i',
        );
        expect(find.text(bodies[i]), findsOneWidget, reason: 'body of page $i');

        // The last page swaps the CTA, so check both states of the button.
        final onLastPage = i == titles.length - 1;
        expect(
          find.text(
            onLastPage
                ? l10n.onboardingShowMeAround
                : i == 1
                ? l10n.findMusicAutomatically
                : l10n.next,
          ),
          findsOneWidget,
        );

        if (!onLastPage) await _tapNext(tester, l10n.next);
      }
    });
  }

  testWidgets(
    'Taglish onboarding is English except the supplied welcome title',
    (tester) async {
      final en = lookupFlickLocalizations(kFallbackLocale);
      final tl = lookupFlickLocalizations(kFilipinoLocale);
      AppConstants.setAnimationsEnabled(false);
      await _pumpOnboarding(tester, kFilipinoLocale);

      const welcome = 'Kumusta! Greetings from Flick!';
      expect(tl.onboardingWelcomeTitle, welcome);
      final titles = [
        welcome,
        en.onboardingLibraryTitle,
        en.onboardingBrowseTitle,
        en.onboardingPlaybackTitle,
        en.onboardingReadyTitle,
      ];
      final bodies = [
        en.onboardingWelcomeBody,
        en.onboardingLibraryBody,
        en.onboardingBrowseBody,
        en.onboardingPlaybackBody,
        en.onboardingReadyBody,
      ];
      for (var i = 0; i < titles.length; i++) {
        expect(find.text(titles[i]), findsOneWidget);
        expect(find.text(bodies[i]), findsOneWidget);
        final isLastPage = i == titles.length - 1;
        expect(
          find.text(
            isLastPage
                ? en.onboardingShowMeAround
                : i == 1
                ? en.findMusicAutomatically
                : en.next,
          ),
          findsOneWidget,
        );
        expect(find.text(tl.skip), findsNothing);
        if (!isLastPage) {
          expect(find.text(en.skip), findsOneWidget);
          await _tapNext(tester, en.next);
        }
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('the onboarding copy is not left in English in zh', (
    tester,
  ) async {
    final en = lookupAppLocalizations(const Locale('en'));
    final zh = lookupAppLocalizations(const Locale('zh', 'CN'));

    // If a key were translated by copying the English value, the test above
    // would still pass in both locales -- these five pairs are the real guard.
    for (final pair in <List<String>>[
      [en.onboardingWelcomeTitle, zh.onboardingWelcomeTitle],
      [en.onboardingLibraryTitle, zh.onboardingLibraryTitle],
      [en.onboardingBrowseTitle, zh.onboardingBrowseTitle],
      [en.onboardingPlaybackTitle, zh.onboardingPlaybackTitle],
      [en.onboardingReadyTitle, zh.onboardingReadyTitle],
      [en.onboardingWelcomeBody, zh.onboardingWelcomeBody],
      [en.onboardingLibraryBody, zh.onboardingLibraryBody],
      [en.onboardingBrowseBody, zh.onboardingBrowseBody],
      [en.onboardingPlaybackBody, zh.onboardingPlaybackBody],
      [en.onboardingReadyBody, zh.onboardingReadyBody],
    ]) {
      expect(pair[1], isNot(pair[0]));
    }

    AppConstants.setAnimationsEnabled(false);
    await _pumpOnboarding(tester, const Locale('zh', 'CN'));
    expect(find.text(en.onboardingWelcomeTitle), findsNothing);
    expect(find.text('Skip'), findsNothing);
    expect(find.text('Next'), findsNothing);
  });

  testWidgets('swiping updates progress and can return to the welcome', (
    tester,
  ) async {
    await _pumpOnboarding(tester, const Locale('en'));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(PageView), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text('02 / 05'), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(600, 0));
    await tester.pumpAndSettle();
    expect(find.text('01 / 05'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'system reduced motion presents static art and jumps immediately',
    (tester) async {
      AppConstants.setAnimationsEnabled(true);
      await _pumpOnboarding(
        tester,
        const Locale('en'),
        disableAnimations: true,
      );
      await tester.pumpAndSettle();
      expect(tester.binding.transientCallbackCount, 0);

      await tester.tap(find.text('Next'));
      await tester.pump();
      expect(find.text('02 / 05'), findsOneWidget);
      // Material's tap feedback can still be settling; the page already jumped.
      await tester.pumpAndSettle();
      expect(tester.binding.transientCallbackCount, 0);
    },
  );

  testWidgets('Skip persists completion without starting a tutorial', (
    tester,
  ) async {
    await _pumpOnboarding(tester, const Locale('en'));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OnboardingScreen)),
    );
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(container.read(onboardingCompletedProvider), isTrue);
    expect(container.read(tutorialProvider).active, isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('onboarding_completed'), isTrue);
  });

  testWidgets('Show me around explicitly starts the empty-library guide', (
    tester,
  ) async {
    AppConstants.setAnimationsEnabled(false);
    await _pumpOnboarding(tester, const Locale('en'));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OnboardingScreen)),
    );
    for (var page = 0; page < 4; page++) {
      expect(container.read(onboardingCompletedProvider), isFalse);
      await _tapNext(tester, 'Next');
    }
    expect(find.text('Skip'), findsNothing);
    expect(find.text('05 / 05'), findsOneWidget);
    await tester.tap(find.text('Show me around'));
    await tester.pumpAndSettle();
    expect(container.read(onboardingCompletedProvider), isTrue);
    expect(container.read(tutorialProvider).active, isTrue);
    expect(container.read(tutorialProvider).step, TutorialStep.addMusic);
    expect(
      container.read(tutorialProvider).steps,
      isNot(contains(TutorialStep.welcome)),
    );
  });

  testWidgets('Explore Flick leaves the tour opt-in', (tester) async {
    AppConstants.setAnimationsEnabled(false);
    await _pumpOnboarding(tester, const Locale('en'));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OnboardingScreen)),
    );
    for (var page = 0; page < 4; page++) {
      await _tapNext(tester, 'Next');
    }
    await tester.tap(find.text('Explore Flick'));
    await tester.pumpAndSettle();
    expect(container.read(onboardingCompletedProvider), isTrue);
    expect(container.read(tutorialProvider).active, isFalse);
  });

  testWidgets('the automatic action starts one discovery and survives Next', (
    tester,
  ) async {
    final importer = _Import();
    await _pumpOnboarding(tester, const Locale('en'), importer: importer);
    await _tapNext(tester, 'Next');
    final automatic = find.widgetWithText(
      FilledButton,
      'Find music automatically',
    );
    expect(automatic.hitTestable(), findsOneWidget);
    expect(
      find.widgetWithText(TextButton, 'Choose folders').hitTestable(),
      findsOneWidget,
    );
    await tester.tap(automatic);
    await tester.pump();
    expect(importer.automaticDiscoveries, 1);
    expect(importer.choices, 0);
    expect(
      find.widgetWithText(TextButton, 'Stop').hitTestable(),
      findsOneWidget,
    );
    await _tapNext(tester, 'Next');
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OnboardingScreen)),
    );
    expect(container.read(musicFolderImportProvider).isBusy, isTrue);
    expect(find.text('1 of 3 files processed'), findsOneWidget);
    expect(importer.automaticDiscoveries, 1);
  });

  testWidgets('the secondary action chooses specific folders', (tester) async {
    final importer = _Import();
    await _pumpOnboarding(tester, const Locale('en'), importer: importer);
    await _tapNext(tester, 'Next');
    final chooseFolders = find.widgetWithText(TextButton, 'Choose folders');
    expect(chooseFolders.hitTestable(), findsOneWidget);
    await tester.tap(chooseFolders);
    await tester.pump();
    expect(importer.choices, 1);
    expect(importer.automaticDiscoveries, 0);
  });

  testWidgets('Start listening does not start a tour or play a song', (
    tester,
  ) async {
    await _pumpOnboarding(tester, const Locale('en'), songCount: 8);
    for (var page = 0; page < 4; page++) {
      await _tapNext(tester, 'Next');
    }
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OnboardingScreen)),
    );
    expect(find.text('8 songs in your library.'), findsOneWidget);
    await tester.tap(find.text('Start listening'));
    await tester.pumpAndSettle();
    expect(container.read(onboardingCompletedProvider), isTrue);
    expect(container.read(tutorialProvider).active, isFalse);
  });

  testWidgets('populated-library tour goes directly to finding music', (
    tester,
  ) async {
    await _pumpOnboarding(tester, const Locale('en'), songCount: 8);
    for (var page = 0; page < 4; page++) {
      await _tapNext(tester, 'Next');
    }
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OnboardingScreen)),
    );
    await tester.tap(find.text('Show me around'));
    await tester.pumpAndSettle();
    expect(container.read(tutorialProvider).step, TutorialStep.searchEntry);
  });

  testWidgets('completion pops onboarding when it was opened as a route', (
    tester,
  ) async {
    await _pumpOnboarding(tester, const Locale('en'));
    final navigator = Navigator.of(
      tester.element(find.byType(OnboardingScreen)),
    );
    navigator.push(
      MaterialPageRoute<void>(builder: (_) => const OnboardingScreen()),
    );
    await tester.pumpAndSettle();
    expect(navigator.canPop(), isTrue);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(navigator.canPop(), isFalse);
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  testWidgets('short windows scroll the copy without moving the action', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _pumpOnboarding(
      tester,
      const Locale('en'),
      textScaler: TextScaler.linear(2),
    );
    await tester.pumpAndSettle();
    expect(find.text('Scroll for more'), findsOneWidget);
    final scrollbar = tester.widget<RawScrollbar>(
      find
          .descendant(
            of: find.byType(PageView),
            matching: find.byType(RawScrollbar),
          )
          .first,
    );
    expect(scrollbar.thumbVisibility, isTrue);
    expect(scrollbar.trackVisibility, isTrue);
    final action = find.widgetWithText(FilledButton, 'Next');
    final before = tester.getRect(action);
    await tester.drag(
      find.byKey(const PageStorageKey('onboarding-poster-0')),
      const Offset(0, -1500),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Visibility>(
            find
                .ancestor(
                  of: find.text('Scroll for more'),
                  matching: find.byType(Visibility),
                )
                .first,
          )
          .visible,
      isFalse,
    );
    expect(tester.getRect(action), before);
    final body = lookupFlickLocalizations(
      const Locale('en'),
    ).onboardingWelcomeBody;
    final viewport = tester.getRect(
      find.byKey(const PageStorageKey('onboarding-poster-0')),
    );
    final bodyRect = tester.getRect(find.text(body));
    expect(bodyRect.overlaps(viewport), isTrue);
    expect(bodyRect.bottom, lessThanOrEqualTo(viewport.bottom));
    expect(tester.takeException(), isNull);
  });

  testWidgets('scan artwork follows real progress and completes as a check', (
    tester,
  ) async {
    final importer = _Import();
    await _pumpOnboarding(tester, const Locale('en'), importer: importer);
    await _tapNext(tester, 'Next');
    await tester.tap(
      find.widgetWithText(FilledButton, 'Find music automatically'),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(OnboardingScanProgress), findsOneWidget);
    expect(find.text('33%'), findsOneWidget);
    expect(find.text('1 of 3 files processed'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);

    for (var page = 1; page < 4; page++) {
      await _tapNext(tester, 'Next');
    }
    expect(find.byType(OnboardingScanProgress), findsOneWidget);
    expect(find.text('33%'), findsOneWidget);
    importer.show(
      MusicFolderImportState(
        status: MusicFolderImportStatus.imported,
        folderName: 'Music',
        progress: ScanProgress(
          songsFound: 3,
          totalFiles: 3,
          filesProcessed: 3,
          isComplete: true,
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('onboarding-scan-check')), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('3 songs found'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final locale in const [Locale('en'), Locale('tl')]) {
    testWidgets('enlarged headlines keep whole words with bundled fonts '
        '($locale)', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      AppConstants.setAnimationsEnabled(false);
      await _pumpOnboarding(tester, locale, textScaler: TextScaler.linear(2));
      final localized = lookupFlickLocalizations(locale);
      final l10n = localized.englishForFilipino;
      final titles = [
        localized.onboardingWelcomeTitle,
        l10n.onboardingLibraryTitle,
        l10n.onboardingBrowseTitle,
        l10n.onboardingPlaybackTitle,
        l10n.onboardingReadyTitle,
      ];
      for (var page = 0; page < titles.length; page++) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.text(titles[page]),
            matching: find.byType(RichText),
          ),
        );
        expect(paragraph.textScaler.scale(16), 32);
        for (final word in RegExp(r'\S+').allMatches(titles[page])) {
          final boxes = paragraph.getBoxesForSelection(
            TextSelection(baseOffset: word.start, extentOffset: word.end),
          );
          expect(boxes, isNotEmpty);
          expect(
            boxes.every((box) => (box.top - boxes.first.top).abs() < 1),
            isTrue,
            reason: '${word.group(0)} must stay on one line at 2x text',
          );
        }
        if (page < titles.length - 1) await _tapNext(tester, l10n.next);
      }
    });
  }

  for (final size in const [Size(320, 568), Size(800, 360), Size(800, 1280)]) {
    for (final locale in const [
      Locale('en'),
      Locale('zh', 'CN'),
      Locale('tl'),
      Locale('es'),
      Locale('fr'),
    ]) {
      testWidgets('all posters fit $size with 2x text ($locale)', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        AppConstants.setAnimationsEnabled(false);
        await _pumpOnboarding(tester, locale, textScaler: TextScaler.linear(2));
        final l10n = lookupFlickLocalizations(locale).englishForFilipino;
        for (var page = 0; page < 5; page++) {
          expect(tester.takeException(), isNull, reason: 'page $page');
          final action = find.widgetWithText(
            FilledButton,
            page == 4
                ? l10n.onboardingShowMeAround
                : page == 1
                ? l10n.findMusicAutomatically
                : l10n.next,
          );
          expect(action.hitTestable(), findsOneWidget);
          final rect = tester.getRect(action);
          expect(rect.height, greaterThanOrEqualTo(48));
          expect(rect.bottom, lessThanOrEqualTo(size.height));
          if (page < 4) await _tapNext(tester, l10n.next);
        }
      });
    }
  }

  if (_captureDirectory.isNotEmpty) {
    testWidgets('capture import and handoff at shipped layout classes', (
      tester,
    ) async {
      AppConstants.setAnimationsEnabled(false);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.devicePixelRatio = 1;
      for (final (name, size, locale, scale) in [
        ('phone', const Size(390, 844), const Locale('en'), 1.0),
        ('small', const Size(320, 568), const Locale('en'), 2.0),
        ('landscape', const Size(800, 360), const Locale('fr'), 2.0),
        ('tablet', const Size(800, 1280), const Locale('zh'), 1.0),
      ]) {
        tester.view.physicalSize = size;
        final importer = _Import();
        await _pumpOnboarding(
          tester,
          locale,
          textScaler: TextScaler.linear(scale),
          importer: importer,
        );
        final l10n = lookupFlickLocalizations(locale).englishForFilipino;
        await _tapNext(tester, l10n.next);
        await _capture(tester, '$name-library');
        await tester.tap(
          find.widgetWithText(FilledButton, l10n.findMusicAutomatically),
        );
        await tester.pumpAndSettle();
        await _capture(tester, '$name-scanning');
        for (var page = 1; page < 4; page++) {
          await _tapNext(tester, l10n.next);
        }
        await _capture(tester, '$name-ready-scanning');
        importer.show(
          MusicFolderImportState(
            status: MusicFolderImportStatus.imported,
            folderName: 'Music',
            progress: ScanProgress(
              songsFound: 3,
              filesProcessed: 3,
              totalFiles: 3,
              isComplete: true,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await _capture(tester, '$name-ready');
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });
  }
}
