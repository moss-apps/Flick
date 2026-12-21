import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/adaptive_color_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../l10n/settings_l10n.dart';
import '../../../services/network_discovery/network_discovery_service.dart';
import '../widgets/network_protocol_meta.dart';
import '../widgets/settings_widgets.dart';
import 'network_server_edit_screen.dart';
import 'network_server_type_screen.dart';

/// User-initiated LAN scan. Discovered devices are suggestions only; setup
/// still goes through the normal credential/endpoint editor.
class NetworkDiscoveryScreen extends StatefulWidget {
  const NetworkDiscoveryScreen({super.key, this.service});

  final NetworkDiscoveryService? service;

  @override
  State<NetworkDiscoveryScreen> createState() => _NetworkDiscoveryScreenState();
}

class _NetworkDiscoveryScreenState extends State<NetworkDiscoveryScreen> {
  late final NetworkDiscoveryService _service;
  bool _discovering = true;
  List<NetworkDiscoveredServer> _servers = const [];

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? NetworkDiscoveryService();
    _scan();
  }

  Future<void> _scan() async {
    if (mounted) {
      setState(() {
        _discovering = true;
        _servers = const [];
      });
    }
    List<NetworkDiscoveredServer> found;
    try {
      found = await _service.discover();
    } catch (_) {
      found = const [];
    }
    if (!mounted) return;
    setState(() {
      _discovering = false;
      _servers = found;
    });
  }

  Future<void> _openServer(NetworkDiscoveredServer server) async {
    AppHaptics.tap();
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => NetworkServerEditScreen(
          initialProtocol: server.protocol,
          initialLabel: server.name,
          initialBaseUrl: server.endpoint,
        ),
      ),
    );
    if (saved == true && mounted) Navigator.of(context).pop(true);
  }

  Future<void> _manualSetup() async {
    AppHaptics.tap();
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const NetworkServerTypeScreen()),
    );
    if (saved == true && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return SettingsScaffold(
      title: l10n.englishForFilipino.networkScanLocalNetwork,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_discovering)
            Padding(
              padding: const EdgeInsets.symmetric(
                vertical: AppConstants.spacingXxl,
              ),
              child: Center(
                child: Column(
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: AppConstants.spacingLg),
                    Text(
                      l10n.searchingTheLocalNetwork,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: context.adaptiveTextPrimary,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingXs),
                    Text(
                      l10n.networkScanHint,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.adaptiveTextTertiary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (_servers.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(
                vertical: AppConstants.spacingXl,
              ),
              child: Center(
                child: Column(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: AppColors.glassBackground,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        LucideIcons.radar,
                        size: 30,
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingLg),
                    Text(
                      l10n.networkNoServersFound,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: context.adaptiveTextPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingXs),
                    Text(
                      l10n.networkNoServersFoundSubtitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.adaptiveTextTertiary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingLg),
                    Text(
                      l10n.networkScanHint,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextTertiary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            Padding(
              padding: const EdgeInsets.only(
                left: AppConstants.spacingXs,
                bottom: AppConstants.spacingSm,
              ),
              child: Text(
                l10n.networkDiscoveryTapToContinue,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.adaptiveTextTertiary,
                ),
              ),
            ),
            SettingsCard(
              children: [
                for (var i = 0; i < _servers.length; i++) ...[
                  if (i > 0) const SettingsDivider(),
                  _DiscoveredServerRow(
                    server: _servers[i],
                    onTap: () => _openServer(_servers[i]),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: AppConstants.spacingLg),
          ActionButton(
            icon: LucideIcons.refreshCw,
            title: l10n.scanAgain,
            subtitle: l10n.networkScanHint,
            onTap: _discovering ? null : _scan,
          ),
          const SizedBox(height: AppConstants.spacingSm),
          ActionButton(
            icon: LucideIcons.pencil,
            title: l10n.networkManualSetup,
            subtitle: l10n.networkChooseServerType,
            onTap: _discovering ? null : _manualSetup,
          ),
        ],
      ),
    );
  }
}

class _DiscoveredServerRow extends StatelessWidget {
  const _DiscoveredServerRow({required this.server, required this.onTap});

  final NetworkDiscoveredServer server;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final meta = networkProtocolMetaFor(l10n, server.protocol);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingLg),
          child: Row(
            children: [
              SettingsIcon(
                icon: meta.icon,
                asset: meta.logoAsset,
                color: context.adaptiveTextSecondary,
              ),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      server.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: context.adaptiveTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      server.endpoint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      meta.label,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.adaptiveTextSecondary,
                        fontWeight: FontWeight.w600,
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
