import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/features/settings/widgets/discord_presence_settings_tile.dart';
import 'package:flick/features/settings/widgets/settings_widgets.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final copy = lookupFlickLocalizations(const Locale('en'));

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocaleController.instance.bindLocale(const Locale('en'));
  });

  Future<void> pumpTile(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(body: DiscordPresenceSettingsTile()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('tapping the Discord row opens instructions without toggling', (
    tester,
  ) async {
    await pumpTile(tester);

    expect(
      tester.widget<CustomSwitch>(find.byType(CustomSwitch)).value,
      isFalse,
    );

    await tester.tap(find.text(copy.discordRichPresence));
    await tester.pumpAndSettle();

    expect(find.text(copy.discordPresenceSheetIntro), findsOneWidget);
    expect(find.text(copy.discordPresenceSetupHeading), findsOneWidget);
    expect(find.text(copy.discordPresenceSetupBody), findsOneWidget);
    expect(find.text(copy.discordPresenceHowItWorksHeading), findsOneWidget);
    expect(find.text(copy.discordPresenceHowItWorksBody), findsOneWidget);
    expect(find.text(copy.discordPresencePrivacyHeading), findsOneWidget);
    expect(find.text(copy.integrationsDiscordBody), findsOneWidget);
    expect(find.text(copy.discordPresenceDocsHeading), findsOneWidget);
    expect(find.text(copy.discordPresenceDocsMobileLabel), findsOneWidget);
    expect(find.text(copy.discordPresenceDocsPresenceLabel), findsOneWidget);
    expect(find.text(copy.discordPresenceDocsReleasesLabel), findsOneWidget);
    expect(
      tester.widget<CustomSwitch>(find.byType(CustomSwitch)).value,
      isFalse,
    );
  });

  testWidgets('the switch still toggles the preference', (tester) async {
    await pumpTile(tester);

    await tester.tap(find.byType(CustomSwitch));
    await tester.pumpAndSettle();

    expect(
      tester.widget<CustomSwitch>(find.byType(CustomSwitch)).value,
      isTrue,
    );
    expect(find.text(copy.discordPresenceHowItWorksHeading), findsNothing);
  });
}
