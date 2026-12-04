import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flick/features/settings/widgets/settings_widgets.dart';
import 'package:flick/widgets/common/flick_dialog.dart';
import 'package:flick/widgets/common/glass_bottom_sheet.dart';

Widget _host(Widget child, {required bool showOutlineBorders}) {
  return MaterialApp(
    theme: AppTheme.buildDarkTheme(showOutlineBorders: showOutlineBorders),
    home: Scaffold(body: child),
  );
}

Color? _firstBorderColor(WidgetTester tester, Finder root) {
  final container = tester.widget<Container>(
    find.descendant(of: root, matching: find.byType(Container)).first,
  );
  final decoration = container.decoration as BoxDecoration?;
  return decoration?.border?.top.color;
}

void main() {
  testWidgets('outline theme follows the app setting', (tester) async {
    var enabled = true;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.buildDarkTheme(showOutlineBorders: false),
        home: Builder(
          builder: (context) {
            enabled = context.showFlickOutlines;
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(enabled, isFalse);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.buildDarkTheme(),
        home: Builder(
          builder: (context) {
            enabled = context.showFlickOutlines;
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(enabled, isTrue);
  });

  testWidgets('theme surfaces paint transparent outlines when disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const FlickDialogSurface(child: SizedBox(width: 10, height: 10)),
        showOutlineBorders: false,
      ),
    );
    expect(
      _firstBorderColor(tester, find.byType(FlickDialogSurface)),
      Colors.transparent,
    );

    await tester.pumpWidget(
      _host(const SettingsCard(children: []), showOutlineBorders: false),
    );
    expect(
      _firstBorderColor(tester, find.byType(SettingsCard)),
      Colors.transparent,
    );
  });

  testWidgets('theme surfaces keep their outlines when enabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const FlickDialogSurface(child: SizedBox(width: 10, height: 10)),
        showOutlineBorders: true,
      ),
    );
    expect(
      _firstBorderColor(tester, find.byType(FlickDialogSurface)),
      isNot(Colors.transparent),
    );
  });

  testWidgets('bottom sheet decoration honors the setting', (tester) async {
    late BuildContext sheetContext;
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) {
            sheetContext = context;
            return const SizedBox.shrink();
          },
        ),
        showOutlineBorders: false,
      ),
    );
    expect(
      AppBottomSheetSurface.decorationFor(sheetContext).border?.top.color,
      Colors.transparent,
    );
  });
}
