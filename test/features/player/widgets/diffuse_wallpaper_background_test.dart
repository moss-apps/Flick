import 'package:flick/core/rendering/adaptive_rendering_scope.dart';
import 'package:flick/features/player/widgets/diffuse_wallpaper_background.dart';
import 'package:flick/models/adaptive_rendering_policy.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _channel = MethodChannel('com.mossapps.flick/diffuse_wallpaper');
const _fallbackKey = ValueKey('local-fluid');

Widget _background({
  bool reduceMotion = false,
  AdaptiveRenderingPolicy? policy,
}) {
  final background = MediaQuery(
    data: MediaQueryData(devicePixelRatio: 3, disableAnimations: reduceMotion),
    child: const Center(
      child: SizedBox(
        width: 200,
        height: 400,
        child: DiffuseWallpaperBackground(
          fallback: ColoredBox(key: _fallbackKey, color: Colors.black),
        ),
      ),
    ),
  );
  if (policy == null) return background;
  return AdaptiveRenderingScope(policy: policy, child: background);
}

void main() {
  testWidgets(
    'uses Diffuse after a frame and returns to Fluid on stream loss',
    (tester) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(_channel, (call) async {
        calls.add(call);
        return call.method == 'start' ? true : null;
      });

      await tester.pumpWidget(_background());
      expect(find.byKey(_fallbackKey), findsOneWidget);
      final start = calls.single;
      final request = start.arguments['request'];
      expect(start.method, 'start');
      expect(start.arguments, {
        'request': request,
        'width': 540,
        'height': 1080,
      });

      Future<void> reportTexture(int? textureId) async {
        await messenger.handlePlatformMessage(
          _channel.name,
          _channel.codec.encodeMethodCall(
            MethodCall('textureChanged', {
              'request': request,
              'textureId': textureId,
            }),
          ),
          null,
        );
        await tester.pump();
      }

      await reportTexture(42);
      expect(tester.widget<Texture>(find.byType(Texture)).textureId, 42);
      expect(find.byKey(_fallbackKey), findsNothing);

      await reportTexture(null);
      expect(find.byType(Texture), findsNothing);
      expect(find.byKey(_fallbackKey), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(calls.last.method, 'stop');
      expect(calls.last.arguments, {'request': request});
    },
  );

  testWidgets('stops with reduced motion and ignores an old stream reply', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      return call.method == 'start' ? true : null;
    });

    await tester.pumpWidget(_background(reduceMotion: true));
    expect(calls, isEmpty);

    await tester.pumpWidget(_background());
    final previous = calls.single.arguments['request'];
    await tester.pumpWidget(_background(reduceMotion: true));
    expect(calls.last.method, 'stop');
    await tester.pumpWidget(_background());
    expect(calls.last.method, 'start');
    expect(calls.last.arguments['request'], isNot(previous));

    await messenger.handlePlatformMessage(
      _channel.name,
      _channel.codec.encodeMethodCall(
        MethodCall('textureChanged', {'request': previous, 'textureId': 42}),
      ),
      null,
    );
    await tester.pump();
    expect(find.byType(Texture), findsNothing);
    expect(find.byKey(_fallbackKey), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('battery saver keeps the static fallback and stops the stream', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      return call.method == 'start' ? true : null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));

    final saver = AdaptiveRenderingPolicy.fromBatterySaver(true);
    await tester.pumpWidget(_background(policy: saver));
    expect(calls, isEmpty);
    expect(find.byType(Texture), findsNothing);
    expect(find.byKey(_fallbackKey), findsOneWidget);

    await tester.pumpWidget(_background());
    expect(calls.single.method, 'start');
    expect(find.byKey(_fallbackKey), findsOneWidget);

    await tester.pumpWidget(_background(policy: saver));
    expect(calls.last.method, 'stop');
    expect(find.byType(Texture), findsNothing);
    expect(find.byKey(_fallbackKey), findsOneWidget);

    await tester.pumpWidget(_background());
    expect(calls.last.method, 'start');
    await tester.pumpWidget(const SizedBox.shrink());
    expect(calls.last.method, 'stop');
  });
}
