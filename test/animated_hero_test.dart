import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flick/widgets/common/animated_album_art.dart';
import 'package:flick/widgets/common/scroll_fade_wrapper.dart';

void main() {
  testWidgets('ScrollFadeWrapper fades child as scroll offset grows', (
    tester,
  ) async {
    final controller = ScrollController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              ListView(
                controller: controller,
                children: const [SizedBox(height: 2000)],
              ),
              ScrollFadeWrapper(
                scrollController: controller,
                fadeDistance: 100,
                child: const Text('hero'),
              ),
            ],
          ),
        ),
      ),
    );

    Opacity opacity = tester.widget(find.byType(Opacity));
    expect(opacity.opacity, 1.0);

    controller.jumpTo(50);
    await tester.pump();
    opacity = tester.widget(find.byType(Opacity));
    expect(opacity.opacity, 0.5);

    controller.jumpTo(200);
    await tester.pump();
    opacity = tester.widget(find.byType(Opacity));
    expect(opacity.opacity, 0.0);
  });

  testWidgets('AnimatedAlbumArt builds and ticks without error', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: AnimatedAlbumArt(dominantColor: Colors.red)),
      ),
    );
    expect(find.byType(AnimatedAlbumArt), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('AnimatedAlbumArt isolates and throttles Ken Burns updates', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox.square(
            dimension: 200,
            child: AnimatedAlbumArt(dominantColor: Colors.red),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(
      find.descendant(
        of: find.byType(AnimatedAlbumArt),
        matching: find.byType(RepaintBoundary),
      ),
      findsAtLeastNWidgets(2),
    );

    final scales = <double>{};
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      final transform = tester.widget<Transform>(
        find.descendant(
          of: find.byType(AnimatedAlbumArt),
          matching: find.byType(Transform),
        ),
      );
      scales.add(transform.transform.getMaxScaleOnAxis());
    }

    // A slow 18s pan does not need one repaint per display frame. Over ~1s
    // this should update around 15 times, not 60.
    expect(scales.length, inInclusiveRange(5, 20));
  });
}
