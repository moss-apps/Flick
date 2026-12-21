import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/adaptive_color_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../l10n/settings_l10n.dart';
import '../widgets/network_protocol_meta.dart';
import '../widgets/settings_widgets.dart';
import 'network_discovery_screen.dart';
import 'network_server_edit_screen.dart';

/// First step of the guided add-server flow: choose how the server is
/// accessed, scan the LAN, or continue manually.
class NetworkServerTypeScreen extends StatelessWidget {
  const NetworkServerTypeScreen({super.key});

  Future<void> _openEditor(BuildContext context, String protocol) async {
    AppHaptics.tap();
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => NetworkServerEditScreen(initialProtocol: protocol),
      ),
    );
    if (saved == true && context.mounted) Navigator.of(context).pop(true);
  }

  Future<void> _openDiscovery(BuildContext context) async {
    AppHaptics.tap();
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const NetworkDiscoveryScreen()),
    );
    if (saved == true && context.mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final protocols = networkProtocolsFor(l10n);
    return SettingsScaffold(
      title: l10n.englishForFilipino.addServer,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(
              left: AppConstants.spacingXs,
              right: AppConstants.spacingXs,
              bottom: AppConstants.spacingMd,
            ),
            child: Text(
              l10n.networkChooseServerTypeSubtitle,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.adaptiveTextTertiary,
                height: 1.4,
              ),
            ),
          ),
          SettingsSectionHeader(l10n.networkChooseServerType),
          SettingsCard(
            children: [
              for (var i = 0; i < protocols.length; i++) ...[
                if (i > 0) const SettingsDivider(),
                _ProtocolChoiceRow(
                  meta: protocols[i],
                  onTap: () => _openEditor(context, protocols[i].id),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppConstants.spacingLg),
          ActionButton(
            icon: LucideIcons.radar,
            title: l10n.networkScanLocalNetwork,
            subtitle: l10n.networkScanHint,
            onTap: () => _openDiscovery(context),
          ),
        ],
      ),
    );
  }
}

class _ProtocolChoiceRow extends StatelessWidget {
  const _ProtocolChoiceRow({required this.meta, required this.onTap});

  final NetworkProtocolMeta meta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingLg),
          child: Row(
            children: [
              ColoredSettingsIcon(
                icon: meta.icon,
                asset: meta.logoAsset,
                backgroundColor: AppColors.glassBackgroundStrong,
                iconColor: context.adaptiveTextSecondary,
              ),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meta.label,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: context.adaptiveTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      meta.subtitle,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                LucideIcons.chevronRight,
                size: 20,
                color: context.adaptiveTextTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
