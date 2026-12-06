import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/models/volume_safety_notice.dart';
import 'package:flick/widgets/uac2/hearing_safety_sheet.dart';

const _softwareNotice = VolumeSafetyNotice(
  deviceKey: 'wired:test',
  deviceLabel: 'USB-C Earphones',
  previousVolume: 1.0,
  targetVolume: 0.25,
  usesSoftwareCurve: true,
);

const _hardwareNotice = VolumeSafetyNotice(
  deviceKey: 'usb:test',
  deviceLabel: 'Test DAC',
  previousVolume: 1.0,
  targetVolume: 0.4,
  usesSoftwareCurve: false,
);

Widget _app({
  required VolumeSafetyNotice notice,
  required bool disableAnimations,
}) {
  return MaterialApp(
    theme: ThemeData.dark(useMaterial3: true),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(disableAnimations: disableAnimations),
      child: child!,
    ),
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => HearingSafetySheet.show(context, notice),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('shows the target level and software dB', (tester) async {
    await tester.pumpWidget(
      _app(notice: _softwareNotice, disableAnimations: false),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 1000));

    expect(find.text('Volume lowered for your safety'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);
    expect(find.text('-30.0 dB'), findsOneWidget);
    expect(find.textContaining('You can raise it anytime'), findsOneWidget);
    expect(find.text('Got it'), findsOneWidget);

    await tester.tap(find.text('Got it'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Got it'), findsNothing);
  });

  testWidgets('hardware notices omit the software dB readout', (tester) async {
    await tester.pumpWidget(
      _app(notice: _hardwareNotice, disableAnimations: true),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('40%'), findsOneWidget);
    expect(find.textContaining(' dB'), findsNothing);
    expect(find.textContaining('You can raise it anytime'), findsOneWidget);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(find.text('Got it'), findsNothing);
  });

  testWidgets('reduced motion leaves no repeating animation', (tester) async {
    await tester.pumpWidget(
      _app(notice: _softwareNotice, disableAnimations: true),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('25%'), findsOneWidget);
    // pumpAndSettle succeeded, so the art is not scheduling endless frames.
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(find.text('25%'), findsNothing);
  });

  testWidgets('Filipino UI shows the English safety copy', (tester) async {
    LocaleController.instance.bindLocale(kFilipinoLocale);
    addTearDown(() => LocaleController.instance.bindLocale(kFallbackLocale));

    await tester.pumpWidget(
      _app(notice: _softwareNotice, disableAnimations: true),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Volume lowered for your safety'), findsOneWidget);
    expect(find.text('Got it'), findsOneWidget);
    expect(
      find.text('Binaba ang volume para sa iyong kaligtasan'),
      findsNothing,
    );

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
  });
}
