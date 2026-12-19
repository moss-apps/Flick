import 'package:flick/core/rendering/adaptive_rendering_scope.dart';
import 'package:flick/features/player/widgets/karaoke_lyric_line.dart';
import 'package:flick/models/adaptive_rendering_policy.dart';
import 'package:flick/services/lyrics_service.dart';
import 'package:flick/services/player_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakePlayerService extends Fake implements PlayerService {
  @override
  final ValueNotifier<bool> isPlayingNotifier = ValueNotifier(false);

  @override
  final ValueNotifier<Duration> positionNotifier = ValueNotifier(Duration.zero);
}

Widget _app({
  required PlayerService player,
  required LyricsData lyrics,
  required KaraokeEffect effect,
  AdaptiveRenderingPolicy? policy,
}) {
  final app = MaterialApp(
    home: Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: SizedBox(
          width: 320,
          child: KaraokeLyricLine(
            playerService: player,
            lyricsService: LyricsService(),
            lyrics: lyrics,
            lineIndex: 0,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
            sungColor: Colors.white,
            unsungColor: Colors.white38,
            effect: effect,
          ),
        ),
      ),
    ),
  );
  if (policy == null) return app;
  return AdaptiveRenderingScope(policy: policy, child: app);
}

void main() {
  final lyrics = LyricsService().parseLyricsText(
    '[00:10.00]Hello wide world\n[00:14.00]Next line\n',
  );

  testWidgets('renders both karaoke effects without overflowing', (
    tester,
  ) async {
    final player = _FakePlayerService();
    addTearDown(player.isPlayingNotifier.dispose);
    addTearDown(player.positionNotifier.dispose);
    player.positionNotifier.value = const Duration(seconds: 10);

    for (final effect in KaraokeEffect.values) {
      await tester.pumpWidget(
        _app(player: player, lyrics: lyrics, effect: effect),
      );
      await tester.pump();

      expect(
        find.descendant(
          of: find.byType(KaraokeLyricLine),
          matching: find.byType(CustomPaint),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('switches effect on an existing line without resetting state', (
    tester,
  ) async {
    final player = _FakePlayerService();
    addTearDown(player.isPlayingNotifier.dispose);
    addTearDown(player.positionNotifier.dispose);
    player.positionNotifier.value = const Duration(seconds: 11);

    await tester.pumpWidget(
      _app(player: player, lyrics: lyrics, effect: KaraokeEffect.sweep),
    );
    await tester.pump();
    final elementBefore = tester.element(find.byType(KaraokeLyricLine));

    await tester.pumpWidget(
      _app(player: player, lyrics: lyrics, effect: KaraokeEffect.wordByWord),
    );
    await tester.pump();

    expect(tester.element(find.byType(KaraokeLyricLine)), same(elementBefore));
    expect(tester.takeException(), isNull);
  });

  testWidgets('ticker advances playback and disposes cleanly', (tester) async {
    final player = _FakePlayerService();
    addTearDown(player.isPlayingNotifier.dispose);
    addTearDown(player.positionNotifier.dispose);
    player.positionNotifier.value = const Duration(seconds: 10);

    await tester.pumpWidget(
      _app(player: player, lyrics: lyrics, effect: KaraokeEffect.sweep),
    );
    await tester.pump();

    player.isPlayingNotifier.value = true;
    await tester.pump();
    player.positionNotifier.value = const Duration(
      seconds: 10,
      milliseconds: 100,
    );
    await tester.pump(const Duration(milliseconds: 16));
    player.positionNotifier.value = const Duration(
      seconds: 10,
      milliseconds: 116,
    );
    await tester.pump(const Duration(milliseconds: 16));

    expect(tester.takeException(), isNull);

    player.isPlayingNotifier.value = false;
    await tester.pump();
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'battery saver shows a static highlighted line without a ticker',
    (tester) async {
      final player = _FakePlayerService();
      addTearDown(player.isPlayingNotifier.dispose);
      addTearDown(player.positionNotifier.dispose);
      player.positionNotifier.value = const Duration(seconds: 10);
      player.isPlayingNotifier.value = true;

      await tester.pumpWidget(
        _app(
          player: player,
          lyrics: lyrics,
          effect: KaraokeEffect.sweep,
          policy: AdaptiveRenderingPolicy.fromBatterySaver(true),
        ),
      );
      await tester.pump();

      expect(
        find.descendant(
          of: find.byType(KaraokeLyricLine),
          matching: find.byType(CustomPaint),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(KaraokeLyricLine),
          matching: find.text('Hello wide world'),
        ),
        findsOneWidget,
      );
      expect(tester.binding.transientCallbackCount, 0);

      player.positionNotifier.value = const Duration(seconds: 12);
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.transientCallbackCount, 0);
      expect(tester.takeException(), isNull);
    },
  );
}
