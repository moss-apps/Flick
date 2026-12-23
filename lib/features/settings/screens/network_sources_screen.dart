import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/adaptive_color_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../data/database.dart';
import '../../../l10n/settings_l10n.dart';
import '../../../providers/network_server_provider.dart';
import '../../../providers/network_sync_provider.dart';
import '../../../providers/playlist_provider.dart';
import '../../../providers/songs_provider.dart';
import '../../../services/network_connection/connection_result.dart';
import '../../../services/network_sync/failure.dart';
import '../../../services/network_sync/network_sync_models.dart';
import '../widgets/network_connection_widgets.dart';
import '../widgets/network_protocol_meta.dart';
import '../widgets/network_sync_details_sheet.dart';
import '../widgets/network_sync_status.dart';
import '../widgets/settings_info_sheet.dart';
import '../widgets/settings_widgets.dart';
import 'network_discovery_screen.dart';
import 'network_server_detail_screen.dart';
import 'network_server_type_screen.dart';
import 'network_storage_screen.dart';

/// Manage configured network music servers (Subsonic, Jellyfin, WebDAV,
/// UPnP/DLNA, SMB).
class NetworkSourcesScreen extends ConsumerStatefulWidget {
  const NetworkSourcesScreen({super.key});

  @override
  ConsumerState<NetworkSourcesScreen> createState() =>
      _NetworkSourcesScreenState();
}

class _NetworkSourcesScreenState extends ConsumerState<NetworkSourcesScreen> {
  Future<void> _openAddServer() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const NetworkServerTypeScreen()),
    );
    if (changed == true && mounted) _refreshAll();
  }

  Future<void> _openDiscovery() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const NetworkDiscoveryScreen()),
    );
    if (changed == true && mounted) _refreshAll();
  }

  Future<void> _openServer(NetworkServerEntity server) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => NetworkServerDetailScreen(server: server),
      ),
    );
    if (mounted) _refreshAll();
  }

  void _refreshAll() {
    ref.invalidate(networkServersProvider);
    ref.invalidate(songsProvider);
    ref.invalidate(playlistsProvider);
    ref.invalidate(networkServerConnectionProvider);
    ref.invalidate(networkServerSummaryProvider);
  }

  void _checkConnections() {
    AppHaptics.tap();
    ref.invalidate(networkServerConnectionProvider);
  }

  @override
  Widget build(BuildContext context) {
    final serversAsync = ref.watch(networkServersProvider);
    final syncState = ref.watch(networkSyncProvider);
    final servers = [...?serversAsync.value]
      ..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));

    return SettingsScaffold(
      title: l10n.englishForFilipino.networkSources,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SettingsInfoBanner(
            warning: true,
            icon: LucideIcons.shieldAlert,
            title: l10n.networkPrivacyNoteTitle,
            subtitle: l10n.networkPrivacyNoteSubtitle,
            onTap: () => showSettingsInfoSheet(
              context,
              warning: true,
              icon: LucideIcons.shieldAlert,
              title: l10n.networkPrivacySheetTitle,
              intro: l10n.networkPrivacyIntro,
              sections: [
                SettingsInfoSection(
                  heading: l10n.networkCredentialsHeading,
                  body: l10n.networkCredentialsBody,
                ),
                SettingsInfoSection(
                  heading: l10n.networkLibraryHeading,
                  body: l10n.networkLibraryBody,
                ),
                SettingsInfoSection(
                  heading: l10n.networkHttpHeading,
                  body: l10n.networkHttpBody,
                ),
                SettingsInfoSection(
                  heading: l10n.networkRemovalHeading,
                  body: l10n.networkRemovalBody,
                ),
                SettingsInfoSection(
                  heading: l10n.networkBackupHeading,
                  body: l10n.networkBackupBody,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          if (serversAsync.isLoading && serversAsync.value == null)
            const Padding(
              padding: EdgeInsets.all(AppConstants.spacingXl),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (serversAsync.hasError && serversAsync.value == null)
            Padding(
              padding: const EdgeInsets.all(AppConstants.spacingLg),
              child: Text(
                l10n.networkSyncFailureUnknown,
                style: TextStyle(color: context.adaptiveTextTertiary),
              ),
            )
          else if (servers.isEmpty)
            _buildEmptyState(context)
          else ...[
            for (final server in servers) ...[
              _buildServerCard(context, server, syncState),
              const SizedBox(height: AppConstants.spacingMd),
            ],
            ActionButton(
              icon: LucideIcons.refreshCw,
              title: l10n.networkSyncSyncAll,
              subtitle: l10n.syncNow,
              onTap: () {
                AppHaptics.tap();
                ref.read(networkSyncProvider.notifier).syncAll();
              },
            ),
            const SizedBox(height: AppConstants.spacingSm),
            ActionButton(
              icon: LucideIcons.wifi,
              title: l10n.networkCheckConnections,
              subtitle: l10n.connectionStatus,
              onTap: _checkConnections,
            ),
            const SizedBox(height: AppConstants.spacingSm),
            ActionButton(
              icon: LucideIcons.plus,
              title: l10n.englishForFilipino.addServer,
              subtitle: l10n.connectAMusicServer,
              onTap: _openAddServer,
            ),
            const SizedBox(height: AppConstants.spacingSm),
            ActionButton(
              icon: LucideIcons.hardDrive,
              title: l10n.englishForFilipino.networkStorage,
              subtitle: l10n.englishForFilipino.manageDownloads,
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => const NetworkStorageScreen(),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingLg,
        vertical: AppConstants.spacingXxl,
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.glassBackground,
                shape: BoxShape.circle,
                border: Border.all(
                  color: context.flickOutlineColor(AppColors.glassBorder),
                ),
              ),
              child: Icon(
                LucideIcons.server,
                size: 32,
                color: context.adaptiveTextTertiary,
              ),
            ),
            const SizedBox(height: AppConstants.spacingLg),
            Text(
              l10n.noServersConnected,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: context.adaptiveTextPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppConstants.spacingXs),
            Text(
              l10n.connectASubsonicJellyfinWebdavUpnp,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.adaptiveTextTertiary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: AppConstants.spacingXl),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _openAddServer,
                icon: const Icon(LucideIcons.plus, size: 18),
                label: Text(l10n.addServer),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppConstants.spacingSm),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _openDiscovery,
                icon: const Icon(LucideIcons.radar, size: 18),
                label: Text(l10n.networkScanLocalNetwork),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildServerCard(
    BuildContext context,
    NetworkServerEntity server,
    NetworkSyncState syncState,
  ) {
    final job = syncState.jobFor(server.id);
    final active = job?.isActive ?? false;
    final running = job?.status == NetworkSyncStatus.running;
    final coordinator = ref.read(networkSyncProvider.notifier);
    final meta = networkProtocolMetaFor(l10n, server.protocol);
    final connectionAsync = ref.watch(
      networkServerConnectionProvider(server),
    );
    final checking = connectionAsync.isLoading && !connectionAsync.hasValue;
    final connection = connectionAsync.hasError
        ? NetworkConnectionResult(
            checkedAt: DateTime.now(),
            elapsed: Duration.zero,
            failureCode: NetworkSyncFailureCode.unknown,
            detail: l10n.networkSyncFailureUnknown,
          )
        : connectionAsync.value;
    final summaryAsync = ref.watch(networkServerSummaryProvider(server.id));
    final songCount = summaryAsync.value?.library.songs;

    return SettingsCard(
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _openServer(server),
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.spacingMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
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
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    server.label,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          color: context.adaptiveTextPrimary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                _ProtocolChip(server.protocol),
                              ],
                            ),
                            const SizedBox(height: 5),
                            NetworkConnectionBadge(
                              result: connection,
                              checking: checking,
                            ),
                          ],
                        ),
                      ),
                      if (!active)
                        IconButton(
                          tooltip: l10n.syncNow,
                          onPressed: () {
                            AppHaptics.tap();
                            coordinator.enqueue(server.id);
                          },
                          icon: Icon(
                            LucideIcons.refreshCw,
                            size: 18,
                            color: context.adaptiveTextSecondary,
                          ),
                        ),
                      if (active && running && job!.canCancel)
                        IconButton(
                          tooltip: l10n.cancel,
                          onPressed: () => coordinator.cancel(server.id),
                          icon: Icon(
                            LucideIcons.x,
                            size: 18,
                            color: context.adaptiveTextSecondary,
                          ),
                        ),
                      if (job != null)
                        IconButton(
                          tooltip: l10n.networkSyncDetails,
                          onPressed: () => showNetworkSyncDetailsSheet(
                            context,
                            server: server,
                          ),
                          icon: Icon(
                            LucideIcons.info,
                            size: 18,
                            color: context.adaptiveTextSecondary,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spacingSm),
                  if (job != null && active)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        NetworkSyncProgressSummary(job: job, compact: true),
                        if (job.status == NetworkSyncStatus.queued)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: job.canCancel
                                    ? () => coordinator.cancel(server.id)
                                    : null,
                                icon: const Icon(LucideIcons.x, size: 14),
                                label: Text(l10n.cancel),
                              ),
                            ),
                          ),
                      ],
                    )
                  else ...[
                    if (job != null)
                      _buildFinishedStatus(context, server, job),
                    _buildMetaRow(context, server, songCount),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFinishedStatus(
    BuildContext context,
    NetworkServerEntity server,
    NetworkSyncJobSnapshot job,
  ) {
    final coordinator = ref.read(networkSyncProvider.notifier);
    final color = networkSyncStatusColor(context, job.status);
    final failure = job.failureCode == null
        ? null
        : networkSyncFailureLabel(job.failureCode);
    final showRetry =
        job.status == NetworkSyncStatus.failed ||
        job.status == NetworkSyncStatus.partial ||
        job.status == NetworkSyncStatus.cancelled;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppConstants.spacingXs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(networkSyncStatusIcon(job.status), size: 14, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  networkSyncStatusLabel(job.status),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (failure != null)
                  Text(
                    failure,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.adaptiveTextTertiary,
                    ),
                  ),
              ],
            ),
          ),
          if (showRetry)
            TextButton.icon(
              onPressed: () => coordinator.retry(server.id),
              icon: const Icon(LucideIcons.refreshCw, size: 14),
              label: Text(l10n.retry),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 6),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMetaRow(
    BuildContext context,
    NetworkServerEntity server,
    int? songCount,
  ) {
    final synced = server.lastSyncedAt;
    final parts = <String>[
      if (songCount != null) l10n.song2(songCount),
      synced == null ? l10n.neverSynced : l10n.synced2(formatNetworkDate(synced)),
    ];
    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          margin: const EdgeInsets.only(right: 8),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: synced == null ? AppColors.textTertiary : AppColors.accent,
          ),
        ),
        Flexible(
          child: Text(
            parts.join('  ·  '),
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.adaptiveTextTertiary,
            ),
          ),
        ),
      ],
    );
  }
}

class _ProtocolChip extends StatelessWidget {
  const _ProtocolChip(this.protocol);

  final String protocol;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.glassBackgroundStrong,
        borderRadius: BorderRadius.circular(AppConstants.radiusXs),
        border: Border.all(
          color: context.flickOutlineColor(AppColors.glassBorder),
        ),
      ),
      child: Text(
        protocol.toUpperCase(),
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: context.adaptiveTextTertiary,
        ),
      ),
    );
  }
}
