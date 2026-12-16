import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/features/player/widgets/player_layout_sheet.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/models/player_layout_profile.dart';
import 'package:flick/models/player_screen_mode.dart';
import 'package:flick/models/song.dart';
import 'package:flick/providers/app_preferences_provider.dart';
import 'package:flick/providers/player_provider.dart';
import 'package:flick/services/player_service.dart';

class _FakePlayerService extends Fake implements PlayerService {
  @override
  final ValueNotifier<Song?> currentSongNotifier = ValueNotifier(null);
}

Widget _host(Widget child) => ProviderScope(
  overrides: [currentSongProvider.overrideWithValue(null)],
  child: MaterialApp(
    theme: AppTheme.darkTheme,
    locale: kFallbackLocale,
    supportedLocales: kSupportedLocales,
    localizationsDelegates: kAppLocalizationsDelegates,
    builder: (context, widget) {
      LocaleController.instance.bind(AppLocalizations.of(context));
      return widget!;
    },
    home: Scaffold(body: child),
  ),
);

double _sheetOpacity(WidgetTester tester) {
  return tester
      .widget<Opacity>(
        find.byKey(const ValueKey('player_layout_sheet_opacity')),
      )
      .opacity;
}

double _barrierAlpha(WidgetTester tester) {
  final barrier = tester.widget<AnimatedModalBarrier>(
    find.byType(AnimatedModalBarrier),
  );
  return barrier.color.value!.a;
}

final _activeCard = find.byKey(const ValueKey('player_layout_active_slider'));
final _actionSpacingSlider = find.byKey(
  const ValueKey('player_layout_slider_Action spacing'),
);

void _expectCompactSpotlight(WidgetTester tester, Finder slider) {
  final liveSlider = tester.getRect(slider);
  final highlightedSlider = find.descendant(
    of: _activeCard,
    matching: find.byType(Slider),
  );
  final spotlightSlider = tester.getRect(highlightedSlider);
  expect(
    (spotlightSlider.topLeft - liveSlider.topLeft).distance,
    lessThan(0.01),
  );
  expect(
    (spotlightSlider.bottomRight - liveSlider.bottomRight).distance,
    lessThan(0.01),
  );
  final card = tester.getRect(_activeCard);
  final label = find.descendant(
    of: _activeCard,
    matching: find.text('Action spacing'),
  );
  expect(card.left, closeTo(liveSlider.left - 12, 0.01));
  expect(card.right, closeTo(liveSlider.right + 12, 0.01));
  expect(card.top, closeTo(tester.getTopLeft(label).dy - 12, 0.01));
  expect(card.bottom, closeTo(liveSlider.bottom + 8, 0.01));
  expect(find.byType(PlayerLayoutSheet), findsOneWidget);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  tearDown(() => LocaleController.instance.bindLocale(kFallbackLocale));

  testWidgets('dragging a slider fades the sheet and spotlights the control', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final adjustmentEvents = <bool>[];
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => PlayerLayoutSheet.show(
              context,
              playerService: _FakePlayerService(),
              currentMode: PlayerScreenMode.artworkCard,
              onModeChanged: (_) async {},
              song: null,
              onAdjustmentActiveChanged: adjustmentEvents.add,
            ),
            child: const Text('Open player layout'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open player layout'));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(PlayerLayoutSheet)),
    );
    PlayerLayoutProfile profile() => container
        .read(appPreferencesProvider)
        .playerLayoutProfileFor(
          PlayerScreenMode.artworkCard,
          PlayerLayoutOrientation.portrait,
        );
    final initialActionSpacing = profile().actionSpacing;
    final slider = _actionSpacingSlider;
    await Scrollable.ensureVisible(tester.element(slider), alignment: 0.5);
    await tester.pumpAndSettle();

    expect(_sheetOpacity(tester), 1.0);
    expect(_barrierAlpha(tester), greaterThan(0.1));
    expect(_activeCard, findsNothing);
    expect(adjustmentEvents, isEmpty);

    final gesture = await tester.startGesture(tester.getCenter(slider));
    await gesture.moveBy(const Offset(60, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    _expectCompactSpotlight(tester, slider);
    expect(_sheetOpacity(tester), closeTo(0.12, 0.01));
    expect(_barrierAlpha(tester), lessThan(0.01));
    expect(adjustmentEvents, [true]);
    expect(profile().actionSpacing, greaterThan(initialActionSpacing));

    await gesture.up();
    await tester.pump(const Duration(milliseconds: 300));
    expect(_activeCard, findsOneWidget);
    expect(_sheetOpacity(tester), closeTo(0.12, 0.01));
    expect(adjustmentEvents, [true]);

    // Grabbing the slider again during the restoration delay keeps the live
    // adjustment mode active instead of fading the control away mid-drag.
    final secondGesture = await tester.startGesture(tester.getCenter(slider));
    await secondGesture.moveBy(const Offset(20, 0));
    await tester.pump(const Duration(milliseconds: 200));
    expect(_activeCard, findsOneWidget);
    expect(_sheetOpacity(tester), closeTo(0.12, 0.01));
    expect(adjustmentEvents, [true]);

    await secondGesture.up();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(_activeCard, findsNothing);
    expect(_sheetOpacity(tester), 1.0);
    expect(_barrierAlpha(tester), greaterThan(0.1));
    expect(adjustmentEvents, [true, false]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('closing the sheet while adjusting reports the mode ended', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(844, 390);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final adjustmentEvents = <bool>[];
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => PlayerLayoutSheet.show(
              context,
              playerService: _FakePlayerService(),
              currentMode: PlayerScreenMode.artworkCard,
              onModeChanged: (_) async {},
              song: null,
              onAdjustmentActiveChanged: adjustmentEvents.add,
            ),
            child: const Text('Open player layout'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open player layout'));
    await tester.pumpAndSettle();

    final slider = _actionSpacingSlider;
    await Scrollable.ensureVisible(tester.element(slider), alignment: 0.5);
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(tester.getCenter(slider));
    await gesture.moveBy(const Offset(30, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(adjustmentEvents, [true]);
    _expectCompactSpotlight(tester, slider);

    Navigator.of(tester.element(find.byType(PlayerLayoutSheet))).pop();
    await tester.pumpAndSettle();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(adjustmentEvents, [true, false]);
    expect(find.byType(PlayerLayoutSheet), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
