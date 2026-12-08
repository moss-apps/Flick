import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/core/utils/adaptive_layout.dart';
import 'package:flick/features/songs/screens/songs_screen.dart';
import 'package:flick/features/songs/widgets/orbit_scroll.dart';
import 'package:flick/features/songs/widgets/song_card.dart';
import 'package:flick/features/songs/widgets/song_fast_index_overlay.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/models/nav_bar_config.dart';
import 'package:flick/models/song.dart';
import 'package:flick/models/song_view_mode.dart';
import 'package:flick/providers/providers.dart';
import 'package:flick/services/app_preferences_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _songs = List.generate(
  40,
  (i) => Song(
    id: 'orbit-$i',
    title: 'Song ${i.toString().padLeft(2, '0')}',
    artist: 'Artist',
    duration: const Duration(minutes: 4),
    fileType: 'FLAC',
  ),
);

class _OrbitSongs extends SongsNotifier {
  @override
  Future<SongsState> build() async =>
      SongsState(songs: _songs, sortOption: SongSortOption.title);
}

class _OrbitPreferences extends AppPreferencesNotifier {
  @override
  AppPreferences build() => const AppPreferences(
    fastIndexEnabled: false,
    orbitShowPath: false,
    orbitShowGlow: false,
    orbitLandscapeItemSpacing: 0.22,
    orbitLandscapeDepth: 0.2,
  );

  void update({bool? path, double? depth}) {
    state = state.copyWith(orbitShowPath: path, orbitLandscapeDepth: depth);
  }
}

class _NavBarWithoutSearch extends NavBarConfigNotifier {
  @override
  NavBarConfig build() => const NavBarConfig(
    enabledButtons: [
      NavBarButton.menu,
      NavBarButton.songs,
      NavBarButton.settings,
    ],
  );
}

const _shotKey = ValueKey('orbit_viewport_screenshot');
const _screenshots = bool.fromEnvironment('ORBIT_VIEWPORT_SCREENSHOTS');

Future<Uint8List> _pixels(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_shotKey),
  );
  return (await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    try {
      if (_screenshots) {
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File('build/orbit_viewport_shots/$name.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(png!.buffer.asUint8List());
      }
      final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      return bytes!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }))!;
}

Future<ProviderContainer> _pumpScreen(
  WidgetTester tester,
  Size size, {
  double railWidth = AdaptiveLayout.navigationRailWidth,
  double bottomInset = 0,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        songsProvider.overrideWith(_OrbitSongs.new),
        appPreferencesProvider.overrideWith(_OrbitPreferences.new),
        navBarConfigProvider.overrideWith(_NavBarWithoutSearch.new),
        currentSongProvider.overrideWith((ref) => _songs[15]),
        isCastingProvider.overrideWith((ref) => false),
      ],
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        locale: kFallbackLocale,
        supportedLocales: kSupportedLocales,
        localizationsDelegates: kAppLocalizationsDelegates,
        home: Scaffold(
          backgroundColor: AppColors.background,
          body: RepaintBoundary(
            key: _shotKey,
            child: Stack(
              children: [
                const Positioned.fill(
                  child: ColoredBox(color: AppColors.background),
                ),
                Positioned.fill(
                  left: railWidth,
                  child: MediaQuery(
                    // Mirror the shell's content pane, including Android side
                    // safe areas and the full-height, clipped PageView.
                    data: MediaQueryData(
                      size: Size(size.width - railWidth, size.height),
                      padding: const EdgeInsets.only(left: 12, right: 20),
                    ),
                    child: PageView(
                      children: [
                        Padding(
                          padding: EdgeInsets.only(bottom: bottomInset),
                          child: RepaintBoundary(
                            child: SongsScreen(pathOverflowBottom: bottomInset),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(SongsScreen)));
}

int _paintedPixels(Uint8List pixels, int width, Rect area) {
  var count = 0;
  for (var y = area.top.ceil(); y < area.bottom.floor(); y++) {
    for (var x = area.left.ceil(); x < area.right.floor(); x++) {
      if (pixels[(y * width + x) * 4] > 11) count++;
    }
  }
  return count;
}

int _changedPixels(
  Uint8List before,
  Uint8List after,
  int width,
  Rect area,
) {
  var count = 0;
  for (var y = area.top.ceil(); y < area.bottom.floor(); y++) {
    for (var x = area.left.ceil(); x < area.right.floor(); x++) {
      final index = (y * width + x) * 4;
      for (var channel = 0; channel < 3; channel++) {
        if ((before[index + channel] - after[index + channel]).abs() > 2) {
          count++;
          break;
        }
      }
    }
  }
  return count;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final size in const [Size(900, 411), Size(1280, 800)]) {
    testWidgets('landscape cards and ribbon reach both edges at $size', (
      tester,
    ) async {
      final container = await _pumpScreen(tester, size);
      final prefs =
          container.read(appPreferencesProvider.notifier) as _OrbitPreferences;
      await prefs.setOrbitPortraitOnRight(true);
      await tester.pumpAndSettle();

      final orbit = find.byType(OrbitScroll);
      expect(tester.widget<OrbitScroll>(orbit).portraitOnRight, isFalse);
      final stage = tester.getRect(orbit);
      final width = size.width.toInt();
      final height = size.height.toInt();
      final cards = await _pixels(tester, '${width}_cards');

      // With the ribbon/glow disabled, these can only be card pixels. They
      // must survive outside both 28dp gutters, up to the page's real edges.
      expect(
        _paintedPixels(
          cards,
          width,
          Rect.fromLTRB(76, stage.top, stage.left + 27, height.toDouble()),
        ),
        greaterThan(20),
        reason: 'left cards must not stop at the gesture gutter',
      );
      expect(
        _paintedPixels(
          cards,
          width,
          Rect.fromLTRB(
            stage.right - 27,
            stage.top,
            width.toDouble(),
            height.toDouble(),
          ),
        ),
        greaterThan(20),
        reason: 'right cards must continue through the mini-player reservation',
      );

      // Shrink distant cards so they do not cover the rim at the screen edges.
      prefs.update(depth: 1);
      await tester.pumpAndSettle();
      final withoutPath = await _pixels(tester, '${width}_without_path');
      prefs.update(path: true);
      await tester.pumpAndSettle();
      final withPath = await _pixels(tester, '${width}_with_path');

      for (final x in [77, width - 2]) {
        var changed = 0;
        for (var y = stage.top.ceil(); y < height; y++) {
          final index = (y * width + x) * 4;
          if (withPath[index] > withoutPath[index] + 2) changed++;
        }
        expect(changed, greaterThan(3), reason: 'ribbon must reach x=$x');
      }
      expect(
        _changedPixels(
          withoutPath,
          withPath,
          width,
          Rect.fromLTRB(
            0,
            0,
            AdaptiveLayout.navigationRailWidth,
            height.toDouble(),
          ),
        ),
        0,
        reason: 'the ribbon must stay inside the Songs page',
      );
      expect(
        tester
            .widget<SongCard>(
              find.byWidgetPredicate((w) => w is SongCard && w.isSelected),
            )
            .song
            .id,
        'orbit-15',
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('portrait side mirrors custom reach and keeps the focused song', (
    tester,
  ) async {
    final container = await _pumpScreen(
      tester,
      const Size(411, 900),
      railWidth: 0,
    );
    final prefs = container.read(appPreferencesProvider.notifier);
    await prefs.setOrbitCenterOffsetRatio(-0.6);
    await tester.pumpAndSettle();

    final stage = tester.getRect(find.byType(OrbitScroll));
    final focus = find.byWidgetPredicate((w) => w is SongCard && w.isSelected);
    final neighbor = find.byWidgetPredicate(
      (w) => w is SongCard && w.song.id == 'orbit-16',
    );
    final leftFocus = tester.getCenter(focus);
    final leftNeighbor = tester.getCenter(neighbor);
    expect(leftNeighbor.dx, lessThan(leftFocus.dx));
    expect(leftFocus.dx, lessThan(stage.center.dx));

    await prefs.setOrbitPortraitOnRight(true);
    await tester.pumpAndSettle();

    expect(tester.widget<SongCard>(focus).song.id, 'orbit-15');
    expect(focus.hitTestable(), findsOneWidget);
    final rightFocus = tester.getCenter(focus);
    final rightNeighbor = tester.getCenter(neighbor);
    expect(rightFocus.dx + leftFocus.dx, closeTo(2 * stage.center.dx, 0.001));
    expect(
      rightNeighbor.dx + leftNeighbor.dx,
      closeTo(2 * stage.center.dx, 0.001),
    );
    expect(rightFocus.dy, closeTo(leftFocus.dy, 0.001));
    expect(rightNeighbor.dy, closeTo(leftNeighbor.dy, 0.001));
    expect(tester.takeException(), isNull);
  });

  testWidgets('right-side portrait fast index opens its bubble inward', (
    tester,
  ) async {
    final container = await _pumpScreen(
      tester,
      const Size(411, 900),
      railWidth: 0,
    );
    final prefs = container.read(appPreferencesProvider.notifier);
    await prefs.setFastIndexEnabled(true);
    await prefs.setFastIndexTimeoutSeconds(0);
    await tester.pumpAndSettle();

    final rail = find.byType(SongFastIndexOverlay);
    final stageCenter = tester.getCenter(find.byType(OrbitScroll)).dx;
    expect(tester.getRect(rail).left, greaterThan(stageCenter));

    await prefs.setOrbitPortraitOnRight(true);
    await tester.pumpAndSettle();

    final leftRail = tester.getRect(rail);
    expect(leftRail.right, lessThan(stageCenter));
    final labels = find.descendant(of: rail, matching: find.text('S'));
    final gesture = await tester.startGesture(tester.getCenter(labels));
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();

    expect(labels, findsNWidgets(2));
    expect(tester.getRect(labels.last).left, greaterThan(leftRail.right));
    await gesture.up();
    await tester.pumpAndSettle();

    final focus = find.byWidgetPredicate((w) => w is SongCard && w.isSelected);
    expect(tester.widget<SongCard>(focus).song.id, 'orbit-0');

    await container
        .read(songsViewModeProvider.notifier)
        .setMode(SongViewMode.list);
    await tester.pumpAndSettle();

    expect(tester.getRect(rail).left, greaterThan(stageCenter));
    expect(tester.takeException(), isNull);
  });

  testWidgets('portrait orbit paints behind the library header', (tester) async {
    final container = await _pumpScreen(
      tester,
      const Size(411, 900),
      railWidth: 0,
    );
    final prefs =
        container.read(appPreferencesProvider.notifier) as _OrbitPreferences;
    prefs.update(path: true);
    await tester.pumpAndSettle();

    final stage = tester.getRect(find.byType(OrbitScroll));
    final cardTops = [
      for (var i = 0; i < find.byType(SongCard).evaluate().length; i++)
        tester.getRect(find.byType(SongCard).at(i)).top,
    ];
    expect(
      cardTops.any((top) => top < stage.top),
      isTrue,
      reason: 'the top orbit card should paint into the header area',
    );

    final withPath = await _pixels(tester, 'portrait_overlap');
    prefs.update(path: false);
    await tester.pumpAndSettle();
    final withoutPath = await _pixels(tester, 'portrait_overlap_without_path');
    expect(
      _changedPixels(
        withoutPath,
        withPath,
        411,
        Rect.fromLTRB(0, 0, 411, stage.top),
      ),
      greaterThan(100),
      reason: 'the orbit path should be visible behind the header/search',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('portrait ribbon mirrors through the shell bottom inset', (
    tester,
  ) async {
    final container = await _pumpScreen(
      tester,
      const Size(800, 1280),
      railWidth: 0,
      bottomInset: 180,
    );
    final prefs = container.read(appPreferencesProvider.notifier);
    await prefs.setOrbitShowPath(true);

    const left = Rect.fromLTRB(0, 1101, 400, 1280);
    const right = Rect.fromLTRB(400, 1101, 800, 1280);
    for (final onRight in [false, true]) {
      await prefs.setOrbitPortraitOnRight(onRight);
      await tester.pumpAndSettle();

      final pixels = await _pixels(tester, 'portrait_bottom_overflow_$onRight');
      expect(
        _paintedPixels(pixels, 800, onRight ? right : left),
        greaterThan(100),
      );
      expect(_paintedPixels(pixels, 800, onRight ? left : right), 0);
    }
    expect(tester.takeException(), isNull);
  });
}
