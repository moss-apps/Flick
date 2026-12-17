import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/features/settings/widgets/contributors_card.dart';
import 'package:flick/features/settings/widgets/settings_widgets.dart';

void main() {
  const contributors = <FlickContributor>[
    FlickContributor('Harleythetech'),
    FlickContributor('MagosVox'),
  ];

  testWidgets('contributor portraits reveal their username on tap', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const Scaffold(
          body: ContributorsCard(contributors: contributors),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(ContributorAvatar), findsNWidgets(contributors.length));

    await tester.tap(find.byType(ContributorAvatar).first);
    await tester.pump();

    expect(find.text('@Harleythetech'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Let the tooltip's show timer finish so the test does not leak a timer.
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('contributors card fills the available width', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const Scaffold(
          body: ContributorsCard(contributors: contributors),
        ),
      ),
    );
    await tester.pump();

    final screenWidth = tester.getSize(find.byType(Scaffold)).width;
    final cardWidth = tester.getSize(find.byType(SettingsCard)).width;
    expect(cardWidth, screenWidth);
  });
}
