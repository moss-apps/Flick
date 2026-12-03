import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:flick/features/settings/widgets/settings_widgets.dart';
import 'package:flick/l10n/settings_l10n.dart';
import 'package:flick/providers/discord_presence_provider.dart';
import 'package:flick/widgets/common/brand_icon.dart';

/// Opt-in toggle for publishing playback to the user's Discord profile.
class DiscordPresenceSettingsTile extends ConsumerWidget {
  const DiscordPresenceSettingsTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(discordPresenceEnabledProvider);
    return ToggleSetting(
      icon: LucideIcons.headphones,
      iconAsset: BrandAssets.discord,
      title: l10n.discordRichPresence,
      subtitle: l10n.discordRichPresenceSubtitle,
      value: enabled,
      onChanged: (value) {
        ref.read(discordPresenceEnabledProvider.notifier).setEnabled(value);
      },
    );
  }
}
