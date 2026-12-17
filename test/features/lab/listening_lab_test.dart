import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/features/lab/screens/listening_lab_screen.dart';
import 'package:flick/features/settings/data/settings_search.dart';
import 'package:flick/features/settings/data/settings_search_catalog.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/models/song.dart';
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

final _song = Song(
  id: 'song-1',
  title: 'Test Track',
  artist: 'Test Artist',
  duration: const Duration(minutes: 3),
  fileType: 'FLAC',
  sampleRate: 96000,
  bitDepth: 24,
  filePath: '/music/test-track.flac',
);

Slider _sliderInside(WidgetTester tester, String key) {
  return tester.widget<Slider>(
    find.descendant(
      of: find.byKey(ValueKey(key)),
      matching: find.byType(Slider),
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

  test('settings search finds Listening Lab and its comparison terms', () {
    LocaleController.instance.bind(en);
    final results = searchSettings('abx', buildSettingsSearchCatalog());
    expect(results.any((result) => result.page.id == 'listening_lab'), isTrue);
    final blind = searchSettings('blind', buildSettingsSearchCatalog());
    expect(blind.any((result) => result.page.id == 'listening_lab'), isTrue);
    final song = searchSettings(
      'song experiment',
      buildSettingsSearchCatalog(),
    );
    expect(song.any((result) => result.page.id == 'listening_lab'), isTrue);
  });

  test('listening lab copy stays neutral in English and Chinese', () {
    expect(en.listeningLab, 'Listening Lab');
    expect(zh.listeningLab, '聆听实验室');
    expect(zh.labIntro, contains('中立'));
    expect(zh.labLoudnessMatched('40'), contains('响度'));
    expect(zh.labResultNoStrong, contains('证明'));
    expect(zh.labResultNote, contains('不会保存分数'));
    expect(en.labTrialLabel(3, 10), contains('3'));
    expect(en.labResultIdentified(7, 10), contains('7'));
    expect(zh.labSeconds(15), contains('15'));
    expect(en.labSubtitle.toLowerCase(), isNot(contains('audiophile')));
    expect(en.labResultNoStrong.toLowerCase(), isNot(contains('tone deaf')));
  });

  testWidgets('renders setup with disabled prepare until a song is chosen', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(411, 2400);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _host(const Locale('en'), const ListeningLabScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text(en.listeningLab), findsOneWidget);
    expect(find.text(en.labIntro), findsOneWidget);
    expect(find.text(en.labModeSong), findsOneWidget);
    expect(find.text(en.labModeVersions), findsOneWidget);
    expect(find.text(en.labChooseSong), findsOneWidget);
    expect(find.text(en.labPrepare), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, en.labPrepare),
    );
    expect(button.onPressed, isNull);

    final slider = _sliderInside(tester, 'lab-length-slider');
    expect(slider.min, 5);
    expect(slider.max, 60);
    expect(slider.divisions, 55);
    expect(slider.value, 15);
    expect(find.text(en.labSeconds(15)), findsOneWidget);

    slider.onChanged!(30);
    await tester.pump();
    expect(find.text(en.labSeconds(30)), findsOneWidget);
    expect(_sliderInside(tester, 'lab-length-slider').value, 30);
  });

  testWidgets('setup reflows without losing the selected excerpt', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _host(const Locale('en'), ListeningLabScreen(initialSong: _song)),
    );
    await tester.pumpAndSettle();

    final experiment = find.byKey(const ValueKey('lab-experiment-loudness'));
    final start = find.byKey(const ValueKey('lab-start-slider'));
    expect(
      tester.getTopLeft(start).dy,
      greaterThan(tester.getBottomLeft(experiment).dy),
    );
    _sliderInside(tester, 'lab-length-slider').onChanged!(30);
    await tester.pump();

    tester.view.physicalSize = const Size(1024, 768);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(start).dx,
      greaterThan(tester.getTopRight(experiment).dx),
    );
    expect(_sliderInside(tester, 'lab-length-slider').value, 30);
  });

  testWidgets('offers experiments adapted to the chosen song', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(411, 3200);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _host(const Locale('en'), ListeningLabScreen(initialSong: _song)),
    );
    await tester.pumpAndSettle();

    expect(find.text(_song.title), findsOneWidget);
    expect(find.text(en.labExperimentLossy), findsOneWidget);
    expect(find.text(en.labBitrate.toUpperCase()), findsOneWidget);
    expect(find.text(en.labKbps(128)), findsOneWidget);

    final startSlider = _sliderInside(tester, 'lab-start-slider');
    expect(startSlider.min, 0);
    expect(startSlider.max, 165);
    expect(startSlider.value, 0);

    final length = _sliderInside(tester, 'lab-length-slider');
    length.onChanged!(30);
    await tester.pump();
    expect(_sliderInside(tester, 'lab-start-slider').max, 150);

    final bitDepthRow = tester.widget<InkWell>(
      find.byKey(const ValueKey('lab-experiment-bitDepth')),
    );
    bitDepthRow.onTap!();
    await tester.pumpAndSettle();
    expect(find.text(en.labBitDepthSetting.toUpperCase()), findsOneWidget);
    expect(find.text(en.labBits(16)), findsOneWidget);

    final lossyRow = tester.widget<InkWell>(
      find.byKey(const ValueKey('lab-experiment-lossy')),
    );
    lossyRow.onTap!();
    await tester.pumpAndSettle();
    expect(find.text(en.labKbps(128)), findsOneWidget);
  });

  testWidgets('shows versions mode with library and device options', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(411, 2400);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _host(const Locale('en'), const ListeningLabScreen()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('lab-mode-versions')));
    await tester.pumpAndSettle();

    expect(find.text(en.labFileA), findsOneWidget);
    expect(find.text(en.labFileB), findsOneWidget);
    expect(find.text(en.labUseLibrary), findsNWidgets(2));
    expect(find.text(en.labStartSeconds), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, en.labPrepare),
    );
    expect(button.onPressed, isNull);

    final length = _sliderInside(tester, 'lab-length-slider');
    expect(length.min, 5);
    expect(length.max, 60);
  });

  testWidgets('renders Chinese setup copy under the Chinese locale', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(411, 2400);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _host(const Locale('zh', 'CN'), const ListeningLabScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text(zh.listeningLab), findsOneWidget);
    expect(find.text(zh.labIntro), findsOneWidget);
    expect(find.text(zh.labPrepare), findsOneWidget);
    expect(find.text(en.labPrepare), findsNothing);
  });

  testWidgets('uses English copy role under Taglish', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(411, 2400);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_host(kFilipinoLocale, const ListeningLabScreen()));
    await tester.pumpAndSettle();

    expect(find.text(en.listeningLab), findsOneWidget);
    expect(find.text(en.labPrepare), findsOneWidget);
    expect(find.text(zh.labPrepare), findsNothing);
  });
}
