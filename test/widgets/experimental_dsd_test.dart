import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flick/features/player/widgets/experimental_dsd.dart';

void main() {
  testWidgets('confirmation dialog gates playback on Play anyway', (
    tester,
  ) async {
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showExperimentalDsdDialog(
                context,
                rateLabel: 'DSD2048',
                confirmPlayback: true,
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Experimental DSD2048 playback'), findsOneWidget);

    await tester.tap(find.text('Play anyway'));
    await tester.pumpAndSettle();

    expect(result, isTrue);
  });

  testWidgets('cancelling leaves playback unconfirmed', (tester) async {
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showExperimentalDsdDialog(
                context,
                rateLabel: 'DSD1024',
                confirmPlayback: true,
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(result, isFalse);
  });

  testWidgets('informational dialog acknowledges with Got it', (tester) async {
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showExperimentalDsdDialog(
                context,
                rateLabel: 'DSD2048',
                confirmPlayback: false,
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Play anyway'), findsNothing);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();

    expect(result, isTrue);
  });
}
