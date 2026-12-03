import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:flick/features/settings/widgets/settings_info_sheet.dart';
import 'package:flick/features/settings/widgets/settings_widgets.dart';
import 'package:flick/l10n/settings_l10n.dart';
import 'package:flick/providers/discord_presence_provider.dart';
import 'package:flick/widgets/common/brand_icon.dart';

const _discordMobileDocsUrl =
    'https://docs.discord.com/developers/discord-social-sdk/core-concepts/mobile';
const _discordPresenceDocsUrl =
    'https://docs.discord.com/developers/discord-social-sdk/development-guides/setting-rich-presence#rich-presence-without-authentication';
const _discordReleaseNotesUrl =
    'https://discord.com/developers/docs/social-sdk/release_notes.html';

/// Opt-in toggle for publishing playback to the user's Discord profile.
class DiscordPresenceSettingsTile extends ConsumerWidget {
  const DiscordPresenceSettingsTile({super.key});

  void _showInstructions(BuildContext context) {
    showSettingsInfoSheet(
      context,
      icon: LucideIcons.headphones,
      title: l10n.discordRichPresence,
      intro: l10n.discordPresenceSheetIntro,
      sections: [
        SettingsInfoSection(
          heading: l10n.discordPresenceSetupHeading,
          body: l10n.discordPresenceSetupBody,
        ),
        SettingsInfoSection(
          heading: l10n.discordPresenceHowItWorksHeading,
          body: l10n.discordPresenceHowItWorksBody,
        ),
        SettingsInfoSection(
          heading: l10n.discordPresencePrivacyHeading,
          body: l10n.integrationsDiscordBody,
        ),
      ],
      linksHeading: l10n.discordPresenceDocsHeading,
      links: [
        SettingsInfoLink(
          label: l10n.discordPresenceDocsMobileLabel,
          url: _discordMobileDocsUrl,
        ),
        SettingsInfoLink(
          label: l10n.discordPresenceDocsPresenceLabel,
          url: _discordPresenceDocsUrl,
        ),
        SettingsInfoLink(
          label: l10n.discordPresenceDocsReleasesLabel,
          url: _discordReleaseNotesUrl,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(discordPresenceEnabledProvider);
    return ToggleSetting(
      icon: LucideIcons.headphones,
      iconAsset: BrandAssets.discord,
      title: l10n.discordRichPresence,
      subtitle: l10n.discordRichPresenceSubtitle,
      value: enabled,
      onTap: () => _showInstructions(context),
      onChanged: (value) {
        ref.read(discordPresenceEnabledProvider.notifier).setEnabled(value);
      },
    );
  }
}
