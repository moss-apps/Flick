import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flick/features/player/widgets/landscape_player_layout.dart';

void main() {
  for (final size in const [Size(496, 210), Size(850, 300), Size(1280, 650)]) {
    for (final artwork in [false, true]) {
      testWidgets(
        '$size artwork=$artwork keeps identity and playback together',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = size;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: LandscapePlayerLayout(
                  artworkCard: artwork,
                  stage: const ColoredBox(
                    key: ValueKey('stage'),
                    color: Colors.blue,
                  ),
                  identity: const SizedBox(
                    key: ValueKey('identity'),
                    height: 56,
                    child: Text('Title and artist'),
                  ),
                  actions: const SizedBox(height: 48, child: Text('Actions')),
                  playback: const SizedBox(
                    key: ValueKey('playback'),
                    height: 80,
                    child: Text('Playback'),
                  ),
                ),
              ),
            ),
          );
          final identity = tester.getRect(
            find.byKey(const ValueKey('identity')),
          );
          final playback = tester.getRect(
            find.byKey(const ValueKey('playback')),
          );
          // Artwork-card details keep a little extra breathing room above
          // playback, so allow a slightly larger gap than immersive mode.
          expect(playback.top - identity.bottom, lessThanOrEqualTo(100));
          expect(playback.bottom, lessThanOrEqualTo(size.height));
          if (artwork) {
            expect(
              tester.getSize(find.byKey(const ValueKey('stage'))).width,
              lessThanOrEqualTo(400),
            );
            // The artwork card is a single non-scrolling composition.
            expect(
              find.byKey(const ValueKey('landscape-player-details')),
              findsNothing,
            );
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('artwork card scales tall details instead of scrolling', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(496, 210);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LandscapePlayerLayout(
            artworkCard: true,
            stage: const ColoredBox(key: ValueKey('stage'), color: Colors.blue),
            identity: const SizedBox(
              key: ValueKey('identity'),
              height: 180,
              child: Text('Title, artist, album and file details'),
            ),
            actions: const SizedBox(height: 48, child: Text('Actions')),
            playback: const SizedBox(
              key: ValueKey('playback'),
              height: 100,
              child: Text('Playback'),
            ),
          ),
        ),
      ),
    );
    final identity = tester.getRect(find.byKey(const ValueKey('identity')));
    final actions = tester.getRect(find.text('Actions'));
    final playback = tester.getRect(find.byKey(const ValueKey('playback')));

    expect(
      find.byKey(const ValueKey('landscape-player-details')),
      findsNothing,
    );
    expect(identity.top, greaterThanOrEqualTo(0));
    expect(actions.bottom, lessThanOrEqualTo(playback.top));
    expect(playback.bottom, lessThanOrEqualTo(210));
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact immersive fits tall details instead of scrolling', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(640, 330);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LandscapePlayerLayout(
            compactHeader: const SizedBox(
              key: ValueKey('header'),
              height: 48,
              child: Text('Header'),
            ),
            stage: const ColoredBox(key: ValueKey('stage'), color: Colors.blue),
            identity: const SizedBox(
              key: ValueKey('identity'),
              height: 180,
              child: Text('Long immersive title and artist'),
            ),
            actions: const SizedBox(height: 48, child: Text('Actions')),
            playback: const SizedBox(
              key: ValueKey('playback'),
              height: 80,
              child: Text('Playback'),
            ),
          ),
        ),
      ),
    );
    final header = tester.getRect(find.byKey(const ValueKey('header')));
    final identity = tester.getRect(find.byKey(const ValueKey('identity')));
    final actions = tester.getRect(find.text('Actions'));
    final playback = tester.getRect(find.byKey(const ValueKey('playback')));

    expect(
      find.byKey(const ValueKey('landscape-player-details')),
      findsNothing,
    );
    expect(header.bottom, lessThanOrEqualTo(identity.top));
    expect(identity.top, greaterThanOrEqualTo(0));
    expect(actions.bottom, lessThanOrEqualTo(playback.top));
    expect(playback.bottom, lessThanOrEqualTo(330));
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact immersive reports the pane density', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(850, 400);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LandscapePlayerLayout(
            compactHeader: const SizedBox(height: 48, child: Text('Header')),
            stage: const SizedBox.expand(),
            identity: Builder(
              builder: (context) => Text(
                LandscapeDetailsScope.of(context).name,
                key: const ValueKey('density'),
              ),
            ),
            playback: const SizedBox(key: ValueKey('playback'), height: 80),
          ),
        ),
      ),
    );

    expect(find.text('compact'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('artwork card reports a density that matches the pane height', (
    tester,
  ) async {
    Future<void> pumpAt(Size size) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LandscapePlayerLayout(
              artworkCard: true,
              stage: const SizedBox.expand(),
              identity: Builder(
                builder: (context) => Text(
                  LandscapeDetailsScope.of(context).name,
                  key: const ValueKey('density'),
                ),
              ),
              playback: const SizedBox(key: ValueKey('playback'), height: 80),
            ),
          ),
        ),
      );
    }

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpAt(const Size(496, 210));
    expect(find.text('tight'), findsOneWidget);

    await pumpAt(const Size(850, 300));
    expect(find.text('tight'), findsOneWidget);

    await pumpAt(const Size(1280, 650));
    expect(find.text('roomy'), findsOneWidget);
  });

  testWidgets('compact landscape pins actions above playback', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(914, 411);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final artwork in [false, true]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LandscapePlayerLayout(
              artworkCard: artwork,
              compactHeader: const SizedBox(
                key: ValueKey('header'),
                height: 48,
                child: Text('Header'),
              ),
              stage: const ColoredBox(color: Colors.blue),
              identity: const SizedBox(
                key: ValueKey('identity'),
                height: 56,
                child: Text('Title and artist'),
              ),
              actions: const SizedBox(
                key: ValueKey('actions'),
                height: 48,
                child: Text('Actions'),
              ),
              playback: const SizedBox(
                key: ValueKey('playback'),
                height: 100,
                child: Text('Playback'),
              ),
            ),
          ),
        ),
      );

      final header = tester.getRect(find.byKey(const ValueKey('header')));
      final identity = tester.getRect(find.byKey(const ValueKey('identity')));
      final actions = tester.getRect(find.byKey(const ValueKey('actions')));
      final playback = tester.getRect(find.byKey(const ValueKey('playback')));

      // The quick actions should hug the playback block while the identity
      // keeps its position above them.
      expect(playback.top - actions.bottom, closeTo(10, 0.01));
      expect(actions.top, greaterThan(411 / 2));
      expect(header.bottom, lessThanOrEqualTo(identity.top));
      expect(identity.bottom, lessThanOrEqualTo(actions.top));
      expect(playback.bottom, lessThanOrEqualTo(411));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('compact artwork card moves details with content placement', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(850, 400);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var taps = 0;
    Future<void> pump(double offset) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LandscapePlayerLayout(
              artworkCard: true,
              compactHeader: const SizedBox(height: 48, child: Text('Header')),
              contentOffset: offset,
              stage: const ColoredBox(color: Colors.blue),
              identity: GestureDetector(
                key: const ValueKey('identity'),
                onTap: () => taps++,
                child: const SizedBox(
                  height: 56,
                  child: Text('Title and artist'),
                ),
              ),
              actions: const SizedBox(height: 48, child: Text('Actions')),
              playback: const SizedBox(
                key: ValueKey('playback'),
                height: 80,
                child: Text('Playback'),
              ),
            ),
          ),
        ),
      );
    }

    await pump(0);
    final restingIdentity = tester.getRect(
      find.byKey(const ValueKey('identity')),
    );
    final restingActions = tester.getRect(find.text('Actions'));
    final playback = tester.getRect(find.byKey(const ValueKey('playback')));

    await pump(12);
    final loweredIdentity = tester.getRect(
      find.byKey(const ValueKey('identity')),
    );
    final loweredActions = tester.getRect(find.text('Actions'));
    expect(loweredIdentity.top - restingIdentity.top, closeTo(12, 0.01));
    expect(loweredActions.top, restingActions.top);
    expect(tester.getRect(find.byKey(const ValueKey('playback'))), playback);
    await tester.tap(find.byKey(const ValueKey('identity')));
    expect(taps, 1);

    await pump(-12);
    final raisedIdentity = tester.getRect(
      find.byKey(const ValueKey('identity')),
    );
    expect(raisedIdentity.top - restingIdentity.top, closeTo(-12, 0.01));
    expect(tester.takeException(), isNull);
  });

  testWidgets('large immersive details scroll without displacing playback', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(640, 240);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LandscapePlayerLayout(
            lyricsMode: true,
            stage: const Text('Lyrics'),
            identity: Text(List.filled(30, 'A long song title').join('\n')),
            playback: const SizedBox(
              key: ValueKey('playback'),
              height: 100,
              child: Text('Playback'),
            ),
          ),
        ),
      ),
    );
    expect(
      tester.getRect(find.byKey(const ValueKey('playback'))).bottom,
      lessThanOrEqualTo(240),
    );
    await tester.drag(
      find.byKey(const ValueKey('landscape-player-details')),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
