// The streak popup's Taglish copy is screen-specific: the count label and both
// buttons stay English, while the message rotates through five supplied lines
// and one line that includes the current streak. These checks do not certify
// the Tagalog wording.
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/features/milestone/widgets/streak_popup.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/l10n/streak_greeting.dart';
import 'package:flick/widgets/common/flick_dialog.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

Future<void> _pumpStreak(
  WidgetTester tester, {
  required Locale locale,
  required int streak,
  VoidCallback? onDismiss,
  VoidCallback? onSnooze,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      locale: locale,
      supportedLocales: kSupportedLocales,
      localizationsDelegates: kAppLocalizationsDelegates,
      localeResolutionCallback: resolveAppLocale,
      builder: (context, child) {
        LocaleController.instance.bind(AppLocalizations.of(context));
        return child!;
      },
      home: const Scaffold(),
    ),
  );
  showFlickDialog<void>(
    context: tester.element(find.byType(Scaffold)),
    builder: (_) =>
        StreakPopup(streak: streak, onDismiss: onDismiss, onSnooze: onSnooze),
  );
  await tester.pump();
  // Fire the delayed pulse start so no timer is left pending at teardown.
  await tester.pump(const Duration(milliseconds: 1200));
}

Future<void> _disposeStreak(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

// The calendar can contain the same number; only the header is the streak count.
Finder _streakCount(int streak, String dayStreakLabel) => find.descendant(
  of: find.widgetWithText(Row, dayStreakLabel),
  matching: find.text('$streak'),
);

bool _isTaglishGreeting(String text) =>
    taglishStreakGreetings.contains(text) ||
    RegExp(r'^\d+ days na ha\? Keep it up!$').hasMatch(text);

String _visibleGreeting(WidgetTester tester) {
  final texts = tester
      .widgetList<Text>(find.byType(Text))
      .map((text) => text.data)
      .whereType<String>()
      .where(_isTaglishGreeting)
      .toList();
  expect(texts, hasLength(1));
  return texts.single;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    // Measure localized wrapping with the same font metrics as the app.
    await (FontLoader('GoogleSansFlex')
          ..addFont(rootBundle.load('assets/fonts/GoogleSansFlex-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/GoogleSansFlex-Bold.ttf')))
        .load();
  });

  test(
    'the five supplied Taglish streak greetings and day-count line are verbatim, random and documented',
    () {
      expect(taglishStreakGreetings, <String>[
        'Uy oh, may nagbabalik!',
        'Welcome back po. Tara music jam na ulit.',
        'Handa mo na earphones mo ulit. Hahaha.',
        'Hobby mo talaga music, maem?',
        'Share your music with?',
      ]);
      expect(
        taglishStreakDaysGreetingTemplate,
        '{days} days na ha? Keep it up!',
      );
      expect(taglishStreakDaysGreeting(12), '12 days na ha? Keep it up!');

      final seen = <String>{};
      final random = Random(7);
      for (var i = 0; i < 120; i++) {
        seen.add(randomTaglishStreakGreeting(8, random));
      }
      expect(seen, {...taglishStreakGreetings, taglishStreakDaysGreeting(8)});

      final review = File('docs/BAYBAYIN_REVIEW.md').readAsStringSync();
      for (final greeting in taglishStreakGreetings) {
        expect(review, contains('| $greeting | draft |'));
      }
      expect(
        review,
        contains('| $taglishStreakDaysGreetingTemplate | draft |'),
      );
    },
  );

  testWidgets(
    'Taglish keeps the count label and buttons English and rotates the message',
    (tester) async {
      addTearDown(() => LocaleController.instance.bindLocale(kFallbackLocale));
      final taglish = lookupFlickLocalizations(kFilipinoLocale);
      final english = lookupFlickLocalizations(kFallbackLocale);

      for (final streak in [1, 8, 99]) {
        await _pumpStreak(tester, locale: kFilipinoLocale, streak: streak);

        expect(_streakCount(streak, english.dayStreak), findsOneWidget);
        expect(find.text(english.dayStreak), findsOneWidget);
        expect(find.text(english.continueLabel), findsOneWidget);
        expect(find.text(english.donTShowAgainToday), findsOneWidget);

        expect(find.text(taglish.dayStreak), findsNothing);
        expect(find.text(taglish.continueLabel), findsNothing);
        expect(find.text(taglish.donTShowAgainToday), findsNothing);
        expect(find.text(taglish.welcomeBackLetSStartA), findsNothing);
        expect(find.text(taglish.keepItGoingOpenTomorrowTo), findsNothing);
        expect(find.text(taglish.aWeekAndCountingYourDedication), findsNothing);
        expect(find.text(taglish.incredibleOverAMonthOfDaily), findsNothing);

        expect(
          _visibleGreeting(tester),
          isIn([...taglishStreakGreetings, taglishStreakDaysGreeting(streak)]),
        );
        await _disposeStreak(tester);
      }
    },
  );

  testWidgets('English keeps its existing count label, message and buttons', (
    tester,
  ) async {
    addTearDown(() => LocaleController.instance.bindLocale(kFallbackLocale));
    final english = lookupFlickLocalizations(kFallbackLocale);

    await _pumpStreak(tester, locale: kFallbackLocale, streak: 1);

    expect(_streakCount(1, english.dayStreak), findsOneWidget);
    expect(find.text(english.dayStreak), findsOneWidget);
    expect(find.text(english.continueLabel), findsOneWidget);
    expect(find.text(english.donTShowAgainToday), findsOneWidget);
    expect(find.text(english.welcomeBackLetSStartA), findsOneWidget);
    expect(
      tester
          .widgetList<Text>(find.byType(Text))
          .map((text) => text.data)
          .whereType<String>()
          .where(_isTaglishGreeting),
      isEmpty,
    );

    await _disposeStreak(tester);
  });

  testWidgets('Chinese keeps its localized count label, message and buttons', (
    tester,
  ) async {
    addTearDown(() => LocaleController.instance.bindLocale(kFallbackLocale));
    final chinese = lookupFlickLocalizations(const Locale('zh', 'CN'));

    await _pumpStreak(tester, locale: const Locale('zh', 'CN'), streak: 1);

    expect(_streakCount(1, chinese.dayStreak), findsOneWidget);
    expect(find.text(chinese.dayStreak), findsOneWidget);
    expect(find.text(chinese.continueLabel), findsOneWidget);
    expect(find.text(chinese.donTShowAgainToday), findsOneWidget);
    expect(find.text(chinese.welcomeBackLetSStartA), findsOneWidget);
    expect(find.text('day streak'), findsNothing);

    await _disposeStreak(tester);
  });

  testWidgets('streak count is distinct from a matching calendar day', (
    tester,
  ) async {
    addTearDown(() => LocaleController.instance.bindLocale(kFallbackLocale));
    // Force the collision on every run, not just when a fixed count happens to
    // appear in the rolling calendar window.
    final streak = DateTime.now().day;

    for (final locale in [
      kFilipinoLocale,
      kFallbackLocale,
      const Locale('zh', 'CN'),
    ]) {
      final strings = lookupFlickLocalizations(locale).englishForFilipino;
      await _pumpStreak(tester, locale: locale, streak: streak);

      expect(find.text('$streak'), findsNWidgets(2));
      expect(_streakCount(streak, strings.dayStreak), findsOneWidget);

      await _disposeStreak(tester);
    }
  });

  for (final layout in [
    (
      name: 'very short landscape with a side cutout',
      size: const Size(496, 210),
      insets: const FakeViewPadding(left: 24, top: 24, bottom: 20),
      locale: const Locale('fr'),
      textScale: 1.0,
      wide: true,
    ),
    (
      name: 'very short landscape with enlarged French text',
      size: const Size(496, 210),
      insets: const FakeViewPadding(left: 24, top: 24, bottom: 20),
      locale: const Locale('fr'),
      textScale: 2.0,
      wide: true,
    ),
    (
      name: 'short landscape with a side cutout',
      size: const Size(544, 280),
      insets: const FakeViewPadding(left: 32, top: 24, bottom: 20),
      locale: kFilipinoLocale,
      textScale: 1.0,
      wide: true,
    ),
    (
      name: 'narrow landscape with enlarged French text',
      size: const Size(544, 280),
      insets: const FakeViewPadding(left: 32, top: 24, bottom: 20),
      locale: const Locale('fr'),
      textScale: 2.0,
      wide: true,
    ),
    (
      name: 'landscape with enlarged French text',
      size: const Size(640, 330),
      insets: const FakeViewPadding(top: 24, right: 32, bottom: 20),
      locale: const Locale('fr'),
      textScale: 2.0,
      wide: true,
    ),
    (
      name: 'small portrait with enlarged Spanish text',
      size: const Size(320, 480),
      insets: const FakeViewPadding(top: 24, bottom: 24),
      locale: const Locale('es'),
      textScale: 2.0,
      wide: false,
    ),
  ]) {
    testWidgets('${layout.name} fits the entire popup within the safe area', (
      tester,
    ) async {
      addTearDown(() => LocaleController.instance.bindLocale(kFallbackLocale));
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = layout.size;
      tester.view.padding = layout.insets;
      tester.platformDispatcher.textScaleFactorTestValue = layout.textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await _pumpStreak(tester, locale: layout.locale, streak: 123);

      final copy = lookupFlickLocalizations(layout.locale).englishForFilipino;
      final safeArea = Rect.fromLTRB(
        layout.insets.left,
        layout.insets.top,
        layout.size.width - layout.insets.right,
        layout.size.height - layout.insets.bottom,
      );
      final card = tester.getRect(find.byType(FlickDialogSurface));
      final continueButton = find.widgetWithText(
        FilledButton,
        copy.continueLabel,
      );
      final snoozeButton = find.widgetWithText(
        TextButton,
        copy.donTShowAgainToday,
      );
      final checks = find.byIcon(LucideIcons.check);
      final days = find.byWidgetPredicate((widget) {
        if (widget is! Text) return false;
        final day = int.tryParse(widget.data ?? '');
        return day != null && day >= 1 && day <= 31;
      });
      final greeting = layout.locale == kFilipinoLocale
          ? _visibleGreeting(tester)
          : copy.incredibleOverAMonthOfDaily;

      expect(tester.takeException(), isNull);
      expect(find.byType(Scrollable), findsNothing);
      expect(card.intersect(safeArea), card);
      expect(checks, findsNWidgets(7));
      expect(days, findsNWidgets(7));
      final streakCount = find.text('123');
      final greetingText = find.text(greeting);
      expect(streakCount, findsOneWidget);
      expect(greetingText, findsOneWidget);
      for (final element in [
        ...checks.evaluate(),
        ...days.evaluate(),
        streakCount.evaluate().single,
        greetingText.evaluate().single,
      ]) {
        final bounds = tester.getRect(
          find.byElementPredicate((e) => e == element),
        );
        expect(bounds.intersect(card), bounds);
      }
      for (final button in [continueButton, snoozeButton]) {
        final bounds = tester.getRect(button);
        expect(bounds.intersect(card), bounds);
        expect(bounds.height, greaterThanOrEqualTo(48));
        expect(button.hitTestable(), findsOneWidget);
      }
      if (layout.wide) {
        expect(
          tester.getRect(continueButton).topLeft.dx,
          greaterThan(tester.getRect(snoozeButton).topRight.dx),
        );
        expect(
          tester.getCenter(continueButton).dy,
          tester.getCenter(snoozeButton).dy,
        );
      } else {
        expect(
          tester.getRect(continueButton).bottom,
          lessThanOrEqualTo(tester.getRect(snoozeButton).top),
        );
      }
      await _disposeStreak(tester);
    });
  }

  testWidgets(
    'resizing an open streak popup preserves its greeting and actions',
    (tester) async {
      addTearDown(() => LocaleController.instance.bindLocale(kFallbackLocale));
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 740);
      addTearDown(tester.view.reset);
      var dismissed = false;
      var snoozed = false;
      final copy = lookupFlickLocalizations(kFallbackLocale);

      await _pumpStreak(
        tester,
        locale: kFilipinoLocale,
        streak: 8,
        onDismiss: () => dismissed = true,
      );
      final greeting = _visibleGreeting(tester);
      final portrait = tester.getSize(find.byType(FlickDialogSurface));

      tester.view.physicalSize = const Size(740, 390);
      await tester.pump();
      final landscape = tester.getSize(find.byType(FlickDialogSurface));
      expect(tester.takeException(), isNull);
      expect(landscape.width, greaterThan(portrait.width));
      expect(landscape.height, lessThan(portrait.height));
      expect(_visibleGreeting(tester), greeting);

      await tester.tap(find.text(copy.continueLabel));
      await tester.pumpAndSettle();
      expect(dismissed, isTrue);
      expect(find.byType(StreakPopup), findsNothing);

      await _pumpStreak(
        tester,
        locale: kFilipinoLocale,
        streak: 8,
        onSnooze: () => snoozed = true,
      );
      await tester.tap(find.text(copy.donTShowAgainToday));
      await tester.pumpAndSettle();
      expect(snoozed, isTrue);
      expect(find.byType(StreakPopup), findsNothing);
    },
  );
}
