import 'dart:async';
import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flick/app/app.dart';
import 'package:flick/core/utils/navigation_helper.dart';
import 'package:flick/data/database.dart';
import 'package:flick/features/player/screens/full_player_screen.dart';
import 'package:flick/features/player/widgets/album_art_box.dart';
import 'package:flick/features/player/widgets/ambient_background.dart';
import 'package:flick/features/player/widgets/line_seek_bar.dart';
import 'package:flick/features/player/widgets/player_action_button_row.dart';
import 'package:flick/features/player/widgets/player_controls.dart';
import 'package:flick/features/player/widgets/song_stage_carousel.dart';
import 'package:flick/features/player/widgets/waveform_seek_bar.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/models/immersive_background_style.dart';
import 'package:flick/models/progress_bar_style.dart';
import 'package:flick/models/song.dart';
import 'package:flick/providers/app_preferences_provider.dart';
import 'package:flick/providers/connectivity_provider.dart';
import 'package:flick/providers/equalizer_provider.dart';
import 'package:flick/providers/onboarding_provider.dart';
import 'package:flick/providers/progress_bar_style_provider.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/services/widget_sync_service.dart';
import 'package:flick/widgets/common/artwork_image_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestEqualizer extends EqualizerNotifier {
  @override
  EqualizerState build() => EqualizerState.initial();
}

class _CompletedOnboarding extends OnboardingCompletedNotifier {
  @override
  bool build() => true;
}

class _OfflineConnectivity extends ConnectivityNotifier {
  @override
  ConnectivityStatus build() => ConnectivityStatus.offline;
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  Directory? databaseDirectory;

  setUpAll(() async {
    await Isar.initializeIsarCore(libraries: {Abi.current(): _isarCorePath()});
    final directory = await Directory.systemTemp.createTemp('flick_player_ui');
    databaseDirectory = directory;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      pathProvider,
      (_) async => directory.path,
    );
    await Database.init();
  });

  tearDownAll(() async {
    // The app's widget sync can still be reading the library after the tests
    // finish. Let those reads complete before closing Isar.
    await WidgetSyncService.instance.waitForPendingWrites();
    await Database.close();
    binding.defaultBinaryMessenger.setMockMethodCallHandler(pathProvider, null);
    await databaseDirectory?.delete(recursive: true);
  });

  testWidgets('main shell opens the library without a provider error', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'nav_bar_buttons': 'menu,equalizer,songs,settings,search',
      'streak_popup_snoozed_until': 99991231,
    });
    const homeWidget = MethodChannel('home_widget');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(homeWidget, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(homeWidget, null));
    await tester.runAsync(() async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            connectivityProvider.overrideWith(_OfflineConnectivity.new),
            equalizerProvider.overrideWith(_TestEqualizer.new),
            onboardingCompletedProvider.overrideWith(_CompletedOnboarding.new),
          ],
          child: const FlickPlayerApp(),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Your Library'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  testWidgets('main shell opens the saved startup tab', (tester) async {
    SharedPreferences.setMockInitialValues({
      'nav_bar_buttons': 'menu,equalizer,albums,songs,settings,search',
      'nav_bar_startup_tab': 'albums',
      'streak_popup_snoozed_until': 99991231,
    });
    const homeWidget = MethodChannel('home_widget');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(homeWidget, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(homeWidget, null));
    await tester.runAsync(() async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            connectivityProvider.overrideWith(_OfflineConnectivity.new),
            equalizerProvider.overrideWith(_TestEqualizer.new),
            onboardingCompletedProvider.overrideWith(_CompletedOnboarding.new),
          ],
          child: const FlickPlayerApp(),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Albums'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  testWidgets('full player reopens with the current song selected', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    // Allow the real library reads started by the player to finish.
    await tester.runAsync(() async {
      final player = PlayerService();
      player.currentSongNotifier.value = const Song(
        id: 'selected-song',
        title: 'Selected track',
        artist: 'Test artist',
        duration: Duration(minutes: 3),
        fileType: 'FLAC',
      );
      final navigator = GlobalKey<NavigatorState>();
      final home = GlobalKey();
      try {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              navigatorKey: navigator,
              locale: kFallbackLocale,
              localizationsDelegates: kAppLocalizationsDelegates,
              home: SizedBox.shrink(key: home),
            ),
          ),
        );

        for (var opening = 0; opening < 2; opening++) {
          unawaited(
            NavigationHelper.navigateToFullPlayer(
              home.currentContext!,
              heroTag: 'widget_now_playing',
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('Selected track'), findsAtLeastNWidgets(1));
          final playerState = tester.state(find.byType(FullPlayerScreen));
          unawaited(
            navigator.currentState!.push<void>(
              MaterialPageRoute(
                builder: (_) => const SizedBox(key: Key('queue')),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('queue')), findsOneWidget);
          await NavigationHelper.navigateToFullPlayer(
            home.currentContext!,
            heroTag: 'widget_now_playing',
            revealExisting: true,
          );
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('queue')), findsNothing);
          expect(
            tester.state(find.byType(FullPlayerScreen)),
            same(playerState),
          );
          navigator.currentState!.pop();
          await tester.pumpAndSettle();
        }
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        player.currentSongNotifier.value = null;
      }
    });
  });

  testWidgets('short landscape artwork card pins and aligns playback', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'player_screen_mode': 'artwork_card',
      'progress_bar_style': 'line',
    });
    const insets = FakeViewPadding(left: 16, top: 24, right: 8, bottom: 20);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(900, 392);
    tester.view.padding = insets;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.runAsync(() async {
      const song = Song(
        id: 'landscape-track',
        title: 'A long title for the landscape artwork card',
        artist: 'Test artist',
        album: 'Test album',
        duration: Duration(minutes: 2, seconds: 34),
        fileType: 'FLAC',
        resolution: '16-bit / 44.1kHz / 927kbps',
      );
      final player = PlayerService();
      final oldPosition = player.positionNotifier.value;
      player.currentSongNotifier.value = song;
      player.positionNotifier.value = const Duration(minutes: 1, seconds: 49);
      final home = GlobalKey();
      try {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              locale: kFallbackLocale,
              localizationsDelegates: kAppLocalizationsDelegates,
              home: SizedBox.shrink(key: home),
            ),
          ),
        );
        unawaited(
          NavigationHelper.navigateToFullPlayer(
            home.currentContext!,
            heroTag: 'widget_now_playing',
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final controls = find.byType(PlayerControls);
        final artwork = find.byType(AlbumArtBox);
        final close = find.widgetWithIcon(IconButton, LucideIcons.chevronDown);
        final overflow = find.widgetWithIcon(IconButton, Icons.more_vert);
        final nowPlaying = find.text('Now Playing');
        final elapsed = find.text('01:49');
        final total = find.text('02:34');

        Rect paintedTrack(Finder seekBar) => tester.getRect(
          find.descendant(
            of: seekBar,
            matching: find.byWidgetPredicate(
              (widget) => widget is CustomPaint && widget.painter != null,
            ),
          ),
        );

        void expectStackedTimeline(Finder seekBar) {
          final track = paintedTrack(seekBar);
          final elapsedRect = tester.getRect(elapsed);
          final totalRect = tester.getRect(total);
          expect(elapsedRect.top, greaterThanOrEqualTo(track.bottom));
          expect(totalRect.top, greaterThanOrEqualTo(track.bottom));
          expect(elapsedRect.right, lessThan(totalRect.left));
        }

        final artworkRect = tester.getRect(artwork);
        expect(artworkRect.height, greaterThan(300));
        expect(tester.getRect(close).top, insets.top);
        expect(artworkRect.top, lessThan(tester.getRect(close).bottom));
        expect(tester.getRect(close).left, greaterThan(artworkRect.right));
        expect(tester.getRect(nowPlaying).left, greaterThan(artworkRect.right));
        expect(tester.getRect(overflow).left, greaterThan(artworkRect.right));
        expect(tester.getRect(controls).bottom, 392 - insets.bottom - 8);
        final line = find.byType(LineSeekBar);
        expectStackedTimeline(line);
        expect(
          tester.getRect(find.byType(PlayerActionButtonRow)).bottom,
          lessThan(tester.getRect(line).top),
        );

        final previous = tester.getRect(
          find.widgetWithIcon(IconButton, LucideIcons.skipBack),
        );
        final play = tester.getRect(
          find.widgetWithIcon(IconButton, LucideIcons.play),
        );
        final next = tester.getRect(
          find.widgetWithIcon(IconButton, LucideIcons.skipForward),
        );
        expect(previous.size, const Size(48, 48));
        expect(play.left - previous.right, greaterThan(8));
        expect(next.left - play.right, greaterThan(8));

        final title = find.text(song.title);
        final centeredTitle = tester.getRect(title);
        final actionRow = find.byType(PlayerActionButtonRow);
        final centeredActions = tester.getRect(actionRow);
        final providers = ProviderScope.containerOf(home.currentContext!);
        await providers
            .read(appPreferencesProvider.notifier)
            .setArtworkCardVerticalOffset(24);
        await tester.pumpAndSettle();
        expect(tester.getRect(title).top, closeTo(centeredTitle.top + 24, 0.5));
        expect(
          tester.getRect(actionRow).top,
          closeTo(centeredActions.top + 24, 0.5),
        );
        await providers
            .read(appPreferencesProvider.notifier)
            .setArtworkCardVerticalOffset(0);
        await tester.pumpAndSettle();
        expect(tester.getRect(title).top, closeTo(centeredTitle.top, 0.5));

        tester.view.physicalSize = const Size(544, 280);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        await providers
            .read(progressBarStyleProvider.notifier)
            .setStyle(ProgressBarStyle.waveform);
        await tester.pumpAndSettle();
        final waveform = find.byType(WaveformSeekBar);
        expectStackedTimeline(waveform);
        expect(
          find.byKey(const ValueKey('landscape-player-details')),
          findsNothing,
        );
        expect(tester.getRect(controls).bottom, 280 - insets.bottom - 8);
        expect(tester.takeException(), isNull);

        tester.platformDispatcher.clearTextScaleFactorTestValue();
        tester.view.physicalSize = const Size(1280, 650);
        await tester.pumpAndSettle();
        expect(
          tester.getRect(close).left,
          lessThan(tester.getRect(artwork).left),
        );
        expect(
          tester.getRect(close).bottom,
          lessThan(tester.getRect(artwork).top),
        );
        expect(
          tester.getRect(total).top,
          greaterThan(tester.getRect(waveform).bottom),
        );
        expect(tester.takeException(), isNull);
      } finally {
        final navigator = Navigator.of(home.currentContext!);
        if (navigator.canPop()) {
          navigator.pop();
          await tester.pumpAndSettle();
        }
        await tester.pumpWidget(const SizedBox.shrink());
        player.currentSongNotifier.value = null;
        player.positionNotifier.value = oldPosition;
      }
    });
  });

  testWidgets('short landscape immersive fits the right-pane composition', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    for (final channel in [
      const MethodChannel('com.mossapps.flick/cast_events'),
      const MethodChannel('com.mossapps.flick/bluetooth_events'),
    ]) {
      messenger.setMockMethodCallHandler(channel, (_) async => null);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    }
    SharedPreferences.setMockInitialValues({
      'player_screen_mode': 'immersive',
      'progress_bar_style': 'line',
      'album_animated_art': false,
    });
    const pixelRatio = 1.6;
    const insets = EdgeInsets.fromLTRB(8, 24, 8, 16);
    tester.view.devicePixelRatio = pixelRatio;
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.padding = FakeViewPadding(
      left: insets.left * pixelRatio,
      top: insets.top * pixelRatio,
      right: insets.right * pixelRatio,
      bottom: insets.bottom * pixelRatio,
    );
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.runAsync(() async {
      final cover = await _writeContrastCover(databaseDirectory!);
      final song = Song(
        id: 'immersive-landscape-track',
        title: 'Giorgio By Moroder',
        artist: 'Daft Punk',
        duration: const Duration(minutes: 9, seconds: 4),
        fileType: 'DSF',
        sampleRate: 5644800,
        albumArt: cover,
      );
      final player = PlayerService();
      final oldPosition = player.positionNotifier.value;
      player.currentSongNotifier.value = song;
      player.positionNotifier.value = Duration.zero;
      final home = GlobalKey();
      const capture = ValueKey('immersive-landscape-capture');
      try {
        await tester.pumpWidget(
          RepaintBoundary(
            key: capture,
            child: ProviderScope(
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                locale: kFallbackLocale,
                localizationsDelegates: kAppLocalizationsDelegates,
                home: SizedBox.shrink(key: home),
              ),
            ),
          ),
        );
        await precacheImage(
          BoundedArtworkImage(path: cover, maxWidth: 1280, maxHeight: 720),
          home.currentContext!,
        );
        unawaited(
          NavigationHelper.navigateToFullPlayer(
            home.currentContext!,
            heroTag: 'widget_now_playing',
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final controls = find.byType(PlayerControls);
        final stageFinder = find.byType(SongStageCarousel);
        final close = find.widgetWithIcon(IconButton, LucideIcons.chevronDown);

        final providers = ProviderScope.containerOf(home.currentContext!);
        final prefs = providers.read(appPreferencesProvider.notifier);
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(capture),
        );
        final paneStart = tester.getRect(close).left;
        await _expectSmoothImmersiveFade(boundary, paneStart, pixelRatio);
        // Warm the same blurred artwork the player will blend into the cover.
        expect(await loadSharedBlurredArtwork(song), isNotNull);
        await prefs.setImmersiveBackgroundStyle(
          ImmersiveBackgroundStyle.blurGradient.storageValue,
        );
        await tester.pumpAndSettle();
        await _expectSmoothImmersiveFade(
          boundary,
          paneStart,
          pixelRatio,
          expectBlur: true,
        );

        final stage = tester.getRect(stageFinder);
        final overflow = find.widgetWithIcon(IconButton, Icons.more_vert);
        final nowPlaying = find.text('Now Playing');
        final title = find.text(song.title);
        final artist = find.text(song.artist);
        final elapsed = find.text('00:00');
        final total = find.text('09:04');

        Rect paintedTrack(Finder seekBar) => tester.getRect(
          find.descendant(
            of: seekBar,
            matching: find.byWidgetPredicate(
              (widget) => widget is CustomPaint && widget.painter != null,
            ),
          ),
        );

        void expectStackedTimeline(Finder seekBar) {
          final track = paintedTrack(seekBar);
          expect(
            tester.getRect(elapsed).top,
            greaterThanOrEqualTo(track.bottom),
          );
          expect(tester.getRect(total).top, greaterThanOrEqualTo(track.bottom));
          expect(
            tester.getRect(elapsed).right,
            lessThan(tester.getRect(total).left),
          );
        }

        // Short immersive side layouts keep the whole header in the right
        // pane, above the identity, so the left art backdrop stays clear.
        expect(tester.getRect(close).top, closeTo(insets.top, 0.01));
        expect(tester.getRect(close).left, greaterThan(stage.right));
        expect(tester.getRect(nowPlaying).left, greaterThan(stage.right));
        expect(tester.getRect(overflow).left, greaterThan(stage.right));
        expect(tester.getRect(title).left, greaterThan(stage.right));
        expect(tester.getRect(artist).left, greaterThan(stage.right));
        expect(
          find.byKey(const ValueKey('landscape-player-details')),
          findsNothing,
        );

        final line = find.byType(LineSeekBar);
        expectStackedTimeline(line);
        expect(
          tester.getRect(find.byType(PlayerActionButtonRow)).bottom,
          lessThan(tester.getRect(line).top),
        );
        expect(
          tester.getRect(controls).bottom,
          closeTo(450 - insets.bottom - 8, 0.01),
        );

        final previous = tester.getRect(
          find.widgetWithIcon(IconButton, LucideIcons.skipBack),
        );
        final play = tester.getRect(
          find.widgetWithIcon(IconButton, LucideIcons.play),
        );
        final next = tester.getRect(
          find.widgetWithIcon(IconButton, LucideIcons.skipForward),
        );
        expect(previous.size, const Size(48, 48));
        expect(play.left - previous.right, greaterThan(8));
        expect(next.left - play.right, greaterThan(8));

        final immersiveTitleTop = tester.getRect(title).top;
        await providers
            .read(appPreferencesProvider.notifier)
            .setArtworkCardVerticalOffset(24);
        await tester.pumpAndSettle();
        // The artwork card's content-placement preference must not move the
        // immersive identity; immersive keeps its own text placement.
        expect(tester.getRect(title).top, closeTo(immersiveTitleTop, 0.5));
        await providers
            .read(appPreferencesProvider.notifier)
            .setArtworkCardVerticalOffset(0);
        await tester.pumpAndSettle();

        tester.view.physicalSize = const Size(544, 280) * pixelRatio;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        await providers
            .read(progressBarStyleProvider.notifier)
            .setStyle(ProgressBarStyle.waveform);
        await tester.pumpAndSettle();
        final waveform = find.byType(WaveformSeekBar);
        expectStackedTimeline(waveform);
        expect(
          find.byKey(const ValueKey('landscape-player-details')),
          findsNothing,
        );
        expect(
          tester.getRect(controls).bottom,
          closeTo(280 - insets.bottom - 8, 0.01),
        );
        expect(tester.takeException(), isNull);

        tester.platformDispatcher.clearTextScaleFactorTestValue();
        tester.view.physicalSize = const Size(1280, 650) * pixelRatio;
        await tester.pumpAndSettle();
        final wideStage = tester.getRect(stageFinder);
        expect(tester.getRect(close).left, lessThan(wideStage.left));
        expect(tester.getRect(close).bottom, lessThan(wideStage.top));
        expect(
          find.byKey(const ValueKey('landscape-player-details')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      } finally {
        final navigator = Navigator.of(home.currentContext!);
        if (navigator.canPop()) {
          navigator.pop();
          await tester.pumpAndSettle();
        }
        await tester.pumpWidget(const SizedBox.shrink());
        player.currentSongNotifier.value = null;
        player.positionNotifier.value = oldPosition;
      }
    });
  });
}

Future<String> _writeContrastCover(Directory directory) async {
  final recorder = ui.PictureRecorder();
  // A stripe with its own center seam makes any remaining sharp artwork
  // visible through the blur. The lower scanline samples outside the stripe.
  Canvas(recorder)
    ..drawColor(Colors.white, BlendMode.src)
    ..drawRect(
      const Rect.fromLTWH(0, 32, 80, 5),
      Paint()..color = const Color(0xFF555555),
    )
    ..drawRect(
      const Rect.fromLTWH(80, 32, 80, 5),
      Paint()..color = const Color(0xFFDDDDDD),
    );
  final picture = recorder.endRecording();
  final image = await picture.toImage(160, 160);
  picture.dispose();
  try {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('${directory.path}/immersive-cover.png');
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    return file.path;
  } finally {
    image.dispose();
  }
}

Future<void> _expectSmoothImmersiveFade(
  RenderRepaintBoundary boundary,
  double paneStart,
  double pixelRatio, {
  bool expectBlur = false,
}) async {
  final image = await boundary.toImage(pixelRatio: pixelRatio);
  try {
    final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    // Sample above the chrome, where only the cover and scrim are painted.
    int redAt(int x, {int y = 18}) =>
        data.getUint8(4 * ((y * pixelRatio).round() * image.width + x));

    final pane = (paneStart * pixelRatio).round();
    final left = redAt(8);
    expect(left, greaterThan(225));
    expect(left - redAt(pane - 8), greaterThan(20));
    expect(redAt(image.width - 8), lessThan(left - 100));
    for (final y in expectBlur ? const [18, 4] : const [18]) {
      for (var x = image.width ~/ 4; x < image.width * 3 ~/ 4; x++) {
        expect(
          (redAt(x, y: y) - redAt(x - 1, y: y)).abs(),
          lessThanOrEqualTo(6),
          reason: 'Unexpected brightness jump at x=$x, y=$y',
        );
      }
    }
    if (expectBlur) {
      int detailAt(int x) => (redAt(x) - redAt(x, y: 4)).abs();

      final leftDetail = detailAt(8);
      expect(leftDetail, greaterThan(100));
      expect(
        detailAt(pane - (image.width * 0.12).round()),
        inInclusiveRange(25, leftDetail * 0.75),
      );
      expect(detailAt(pane), lessThan(20));
    }
  } finally {
    image.dispose();
  }
}

String _isarCorePath() {
  final override = Platform.environment['ISAR_CORE_LIB'];
  if (override != null) return override;

  final library = switch (Abi.current()) {
    Abi.linuxX64 => 'linux/libisar.so',
    Abi.macosX64 || Abi.macosArm64 => 'macos/libisar.dylib',
    Abi.windowsX64 => 'windows/libisar.dll',
    _ => throw UnsupportedError('Set ISAR_CORE_LIB for ${Abi.current()}'),
  };
  final config = File('.dart_tool/package_config.json').absolute;
  final packages = jsonDecode(config.readAsStringSync())['packages'] as List;
  final isarPackage = packages.firstWhere(
    (package) => package['name'] == 'isar_community_flutter_libs',
  );
  final packageRoot = Directory.fromUri(
    config.uri.resolve(isarPackage['rootUri'] as String),
  );
  return packageRoot.uri.resolve(library).toFilePath();
}
