import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flick/models/volume_safety_notice.dart';
import 'package:flick/providers/player_provider.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/widgets/uac2/volume_safety_notice_host.dart';

class _FakePlayerService extends Fake implements PlayerService {
  @override
  final ValueNotifier<VolumeSafetyNotice?> volumeSafetyNoticeNotifier =
      ValueNotifier(null);
}

const _noticeA = VolumeSafetyNotice(
  deviceKey: 'wired:a',
  deviceLabel: 'USB-C Earphones',
  previousVolume: 1.0,
  targetVolume: 0.25,
  usesSoftwareCurve: true,
);

const _noticeB = VolumeSafetyNotice(
  deviceKey: 'usb:b',
  deviceLabel: 'Test DAC',
  previousVolume: 1.0,
  targetVolume: 0.4,
  usesSoftwareCurve: false,
);

Widget _app(PlayerService player) {
  return ProviderScope(
    overrides: [playerServiceProvider.overrideWithValue(player)],
    child: MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: const Scaffold(body: VolumeSafetyNoticeHost()),
    ),
  );
}

Future<void> _openSheet(WidgetTester tester) async {
  // Coalescing delay, modal transition, then the percentage countdown.
  await tester.pump(const Duration(milliseconds: 1600));
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pump(const Duration(milliseconds: 1000));
}

void main() {
  testWidgets('shows the latest of two rapid notices only', (tester) async {
    final player = _FakePlayerService();
    addTearDown(player.volumeSafetyNoticeNotifier.dispose);
    await tester.pumpWidget(_app(player));

    player.volumeSafetyNoticeNotifier.value = _noticeA;
    await tester.pump(const Duration(milliseconds: 400));
    player.volumeSafetyNoticeNotifier.value = _noticeB;

    await _openSheet(tester);

    expect(find.text('Volume lowered for your safety'), findsOneWidget);
    expect(find.text('40%'), findsOneWidget);
    expect(find.text('25%'), findsNothing);

    await tester.tap(find.text('Got it'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Got it'), findsNothing);
    expect(player.volumeSafetyNoticeNotifier.value, isNull);
  });

  testWidgets('shows a notice emitted before the host mounts', (tester) async {
    final player = _FakePlayerService();
    addTearDown(player.volumeSafetyNoticeNotifier.dispose);
    player.volumeSafetyNoticeNotifier.value = _noticeA;

    await tester.pumpWidget(_app(player));
    await _openSheet(tester);

    expect(find.text('25%'), findsOneWidget);
    expect(find.text('-30.0 dB'), findsOneWidget);

    await tester.tap(find.text('Got it'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(player.volumeSafetyNoticeNotifier.value, isNull);
  });
}
