import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/features/insights/data/insights_data.dart';
import 'package:flick/features/insights/screens/insights_screen.dart';
import 'package:flick/features/settings/data/settings_search.dart';
import 'package:flick/features/settings/data/settings_search_catalog.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/providers/player_provider.dart';

Widget _host(Locale locale, Widget child) {
  return ProviderScope(
    overrides: [currentSongProvider.overrideWithValue(null)],
    child: MaterialApp(
      theme: AppTheme.darkTheme,
      locale: locale,
      supportedLocales: kSupportedLocales,
      localizationsDelegates: kAppLocalizationsDelegates,
      localeResolutionCallback: resolveAppLocale,
      builder: (context, child) {
        LocaleController.instance.bind(AppLocalizations.of(context));
        return child!;
      },
      home: child,
    ),
  );
}

void main() {
  final en = lookupFlickLocalizations(const Locale('en'));
  final zh = lookupFlickLocalizations(const Locale('zh', 'CN'));

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await (FontLoader('GoogleSansFlex')
          ..addFont(rootBundle.load('assets/fonts/GoogleSansFlex-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/GoogleSansFlex-Bold.ttf')))
        .load();
    await (FontLoader('NotoSansSC')
          ..addFont(rootBundle.load('assets/fonts/NotoSansSC-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/NotoSansSC-Bold.ttf')))
        .load();
    await (FontLoader('packages/lucide_icons_flutter/Lucide')..addFont(
          rootBundle.load('packages/lucide_icons_flutter/assets/lucide.ttf'),
        ))
        .load();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  tearDown(() {
    LocaleController.instance.value = null;
    LocaleController.instance.bindLocale(kFallbackLocale);
  });

  test('ships ten unique, complete, neutral topics in English and Chinese', () {
    expect(kInsightTopics, hasLength(10));
    expect(kInsightTopics.map((t) => t.id).toSet(), hasLength(10));
    for (final topic in kInsightTopics) {
      expect(insightTopicById(topic.id), same(topic));
      final enTexts = [
        topic.title(en),
        topic.shortAnswer(en),
        topic.howItWorks(en),
        topic.inPractice(en),
        topic.evidence(en),
      ];
      final zhTexts = [
        topic.title(zh),
        topic.shortAnswer(zh),
        topic.howItWorks(zh),
        topic.inPractice(zh),
        topic.evidence(zh),
      ];
      for (var i = 0; i < enTexts.length; i++) {
        expect(enTexts[i].trim(), isNotEmpty);
        expect(zhTexts[i].trim(), isNotEmpty);
        expect(zhTexts[i], isNot(enTexts[i]));
        expect(
          RegExp(r'[\u4e00-\u9fff]').hasMatch(zhTexts[i]),
          isTrue,
          reason: '${topic.id} entry $i is not Chinese',
        );
      }
    }

    final allEnglish = kInsightTopics
        .map(
          (t) => [
            t.title(en),
            t.shortAnswer(en),
            t.howItWorks(en),
            t.inPractice(en),
            t.evidence(en),
          ].join(' '),
        )
        .join(' ');
    for (final phrase in [
      'bit-perfect verified',
      'audiophile-grade',
      'pure sound',
      'High Quality Engine',
      'ruin your',
    ]) {
      expect(
        allEnglish.toLowerCase(),
        isNot(contains(phrase.toLowerCase())),
        reason: 'fear or marketing phrasing: $phrase',
      );
    }

    final bitPerfect = kInsightTopics.singleWhere((t) => t.id == 'bit_perfect');
    expect(bitPerfect.howItWorks(en), contains('does not measure'));
    expect(bitPerfect.shortAnswer(en), contains('Passing checks'));
    expect(bitPerfect.evidence(en), contains('external device'));
    expect(bitPerfect.shortAnswer(zh), contains('位完美'));
  });

  test('settings search finds Flick Insights and its topics', () {
    LocaleController.instance.bind(en);
    final results = searchSettings('lossless', buildSettingsSearchCatalog());
    expect(results.any((result) => result.page.id == 'flick_insights'), isTrue);
  });

  testWidgets('lists topics and opens the four-section detail page', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(411, 2400);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_host(const Locale('en'), const InsightsScreen()));
    await tester.pumpAndSettle();

    expect(find.text(en.flickInsights), findsOneWidget);
    expect(find.text(en.insightsIntro), findsOneWidget);
    for (final topic in kInsightTopics) {
      expect(find.text(topic.title(en)), findsOneWidget);
    }

    await tester.tap(find.text(en.insightLosslessTitle));
    await tester.pumpAndSettle();

    expect(find.text(en.insightLosslessTitle), findsOneWidget);
    for (final heading in [
      en.insightShortAnswer,
      en.insightHowItWorks,
      en.insightInPractice,
      en.insightEvidence,
    ]) {
      expect(find.text(heading.toUpperCase()), findsOneWidget);
    }
    expect(find.text(en.insightLosslessShort), findsOneWidget);
    expect(find.text(en.insightLosslessEvidence), findsOneWidget);
  });

  testWidgets('renders Chinese copy under the Chinese locale', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(411, 2400);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _host(const Locale('zh', 'CN'), const InsightsScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text(zh.flickInsights), findsOneWidget);
    expect(find.text(zh.insightsIntro), findsOneWidget);
    expect(find.text(zh.insightLosslessTitle), findsOneWidget);
    expect(find.text(en.insightLosslessTitle), findsNothing);
  });

  testWidgets('uses English copy role under Taglish', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(411, 2400);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_host(kFilipinoLocale, const InsightsScreen()));
    await tester.pumpAndSettle();

    expect(find.text(en.flickInsights), findsOneWidget);
    expect(find.text(en.flickInsightsSubtitle), findsNothing);
    expect(find.text(en.insightLosslessTitle), findsOneWidget);
    expect(find.text(zh.insightLosslessTitle), findsNothing);
  });
}
