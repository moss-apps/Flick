import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/adaptive_color_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../data/database.dart';
import '../../../l10n/settings_l10n.dart';
import '../../../providers/network_server_provider.dart';
import '../../../providers/favorites_provider.dart';
import '../../../providers/library_source_provider.dart';
import '../../../providers/network_sync_provider.dart';
import '../../../providers/playlist_provider.dart';
import '../../../providers/songs_provider.dart';
import '../../../services/favorites_service.dart';
import '../../../services/network_connection/connection_result.dart';
import '../../../services/network_metadata_enrichment_service.dart';
import '../../../services/network_playback_reporting_service.dart';
import '../../../services/network_sync/failure.dart';
import '../../../services/network_sync/network_sync_models.dart';
import '../../../services/sources/network_source_service.dart';
import '../../../widgets/common/flick_dialog.dart';
import '../widgets/network_connection_widgets.dart';
import '../widgets/network_protocol_meta.dart';
import '../widgets/network_sync_details_sheet.dart';
import '../widgets/network_sync_schedule_section.dart';
import '../widgets/network_sync_status.dart';
import '../widgets/settings_widgets.dart';
import 'network_connection_diagnostics_screen.dart';
import 'network_server_browse_screen.dart';
import 'network_server_edit_screen.dart';
import 'network_storage_screen.dart';
import 'network_sync_history_screen.dart';

/// Per-server management hub: connection health, library/storage summaries,
/// sync controls, diagnostics, and safe removal.
class NetworkServerDetailScreen extends ConsumerStatefulWidget {
  const NetworkServerDetailScreen({super.key, required this.server});

  final NetworkServerEntity server;

  @override
  ConsumerState<NetworkServerDetailScreen> createState() =>
      _NetworkServerDetailScreenState();
}

class _NetworkServerDetailScreenState
    extends ConsumerState<NetworkServerDetailScreen> {
  late NetworkServerEntity _server = widget.server;
  bool _removing = false;
  bool _favoriteSync = false;
  bool _reporting = false;
  bool _metadataEnrichment = false;
  bool _integrationLoading = true;

  bool get _supportsAccountFeatures =>
      _server.protocol == NetworkProtocol.subsonic ||
      _server.protocol == NetworkProtocol.jellyfin;

  bool get _supportsEnrichment =>
      _server.protocol == NetworkProtocol.smb ||
      _server.protocol == NetworkProtocol.webdav;

  @override
  void initState() {
    super.initState();
    unawaited(_loadIntegrationSettings());
  }

  Future<void> _loadIntegrationSettings() async {
    final favorites = FavoritesService();
    final reporting = NetworkPlaybackReportingService();
    final enabled = await favorites.isServerFavoriteSyncEnabled(_server.id);
    final report = await reporting.isServerReportingEnabled(_server.id);
    final enrichment = _supportsEnrichment
        ? await NetworkMetadataEnrichmentService.instance.isServerEnabled(
            _server.id,
          )
        : false;
    if (!mounted) return;
    setState(() {
      _favoriteSync = enabled;
      _reporting = report;
      _metadataEnrichment = enrichment;
      _integrationLoading = false;
    });
  }

  Future<void> _toggleMetadataEnrichment(bool value) async {
    setState(() => _metadataEnrichment = value);
    await NetworkMetadataEnrichmentService.instance.setServerEnabled(
      _server.id,
      value,
    );
  }

  Future<void> _toggleFavoriteSync(bool value) async {
    setState(() => _favoriteSync = value);
    try {
      await FavoritesService().setServerFavoriteSyncEnabled(
        _server.id,
        value,
        server: _server,
      );
      if (mounted) ref.invalidate(favoritesProvider);
    } catch (_) {
      // Enabling may fail offline: keep the switch on and queue local changes
      // for the next successful sync.
    }
  }

  Future<void> _toggleReporting(bool value) async {
    setState(() => _reporting = value);
    await NetworkPlaybackReportingService().setServerReportingEnabled(
      _server.id,
      value,
    );
  }

  void _invalidateAll() {
    ref.invalidate(networkServersProvider);
    ref.invalidate(songsProvider);
    ref.invalidate(playlistsProvider);
    ref.invalidate(networkServerConnectionProvider);
    ref.invalidate(networkServerSummaryProvider);
  }

  Future<void> _reloadServer() async {
    final updated = await Database.networkServers.get(_server.id);
    if (!mounted) return;
    if (updated != null) setState(() => _server = updated);
  }

  Future<void> _browse() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => NetworkServerBrowseScreen(server: _server),
      ),
    );
  }

  Future<void> _edit() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => NetworkServerEditScreen(server: _server),
      ),
    );
    if (changed == true && mounted) {
      _invalidateAll();
      await _reloadServer();
      _invalidateAll();
    }
  }

  Future<void> _diagnostics() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => NetworkConnectionDiagnosticsScreen(server: _server),
      ),
    );
  }

  Future<void> _remove() async {
    if (_removing) return;
    AppHaptics.tap();
    final confirmed = await FlickDialogs.confirm(
      context,
      title: l10n.removeServer,
      message: l10n.deleteAndAllSongsAndPlaylists(_server.label),
      confirmLabel: l10n.delete,
      destructive: true,
    );
    if (!confirmed || !mounted || _removing) return;
    setState(() => _removing = true);
    try {
      await ref
          .read(networkServerManagementServiceProvider)
          .removeServer(
            _server,
            prepareRemoval: ref
                .read(networkSyncProvider.notifier)
                .prepareServerRemoval,
          );
    } catch (_) {
      if (mounted) {
        setState(() => _removing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.networkServerRemovalFailed)),
        );
      }
      return;
    }
    ref.read(librarySourceProvider.notifier).handleServerRemoved(_server.id);
    _invalidateAll();
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final meta = networkProtocolMetaFor(l10n, _server.protocol);
    final connectionAsync = ref.watch(networkServerConnectionProvider(_server));
    final checking = connectionAsync.isLoading && !connectionAsync.hasValue;
    final connection = connectionAsync.hasError
        ? NetworkConnectionResult(
            checkedAt: DateTime.now(),
            elapsed: Duration.zero,
            failureCode: NetworkSyncFailureCode.unknown,
            detail: l10n.networkSyncFailureUnknown,
          )
        : connectionAsync.value;
    final summaryAsync = ref.watch(networkServerSummaryProvider(_server.id));
    final syncState = ref.watch(networkSyncProvider);
    final job = syncState.jobFor(_server.id);
    final coordinator = ref.read(networkSyncProvider.notifier);
    final lastSynced = _server.lastSyncedAt;
    final supportsPlaylists =
        _server.protocol == NetworkProtocol.subsonic ||
        _server.protocol == NetworkProtocol.jellyfin;

    return SettingsScaffold(
      title: _server.label,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SettingsCard(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppConstants.spacingLg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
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
                                _server.label,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(
                                      color: context.adaptiveTextPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                              const SizedBox(height: 3),
                              Wrap(
                                spacing: AppConstants.spacingSm,
                                runSpacing: AppConstants.spacingXs,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    meta.label,
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: context.adaptiveTextSecondary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                  NetworkConnectionBadge(
                                    result: connection,
                                    checking: checking,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    Text(
                      _server.baseUrl,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                    if (connection != null && !connection.success) ...[
                      const SizedBox(height: AppConstants.spacingXs),
                      Text(
                        networkConnectionFailureText(connection),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: networkConnectionErrorColor,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingLg),
          SettingsSectionHeader(l10n.connection),
          SettingsCard(
            children: [
              ActionButton(
                icon: LucideIcons.library,
                title: l10n.networkBrowseLibrary,
                subtitle: summaryAsync.value == null
                    ? l10n.library
                    : l10n.song2(summaryAsync.value!.library.songs),
                onTap: _browse,
              ),
              const SettingsDivider(),
              ActionButton(
                icon: LucideIcons.refreshCw,
                title: l10n.syncNow,
                subtitle: lastSynced == null
                    ? l10n.neverSynced
                    : l10n.synced2(formatNetworkDate(lastSynced)),
                onTap: () {
                  AppHaptics.tap();
                  coordinator.enqueue(_server.id);
                },
              ),
              const SettingsDivider(),
              ActionButton(
                icon: LucideIcons.refreshCcw,
                title: l10n.fullRescan,
                subtitle: l10n.fullRescanSubtitle,
                onTap: () {
                  AppHaptics.tap();
                  coordinator.enqueue(_server.id, mode: NetworkSyncMode.full);
                },
              ),
              const SettingsDivider(),
              ActionButton(
                icon: LucideIcons.folderCog,
                title: l10n.networkBrowseChooseSync,
                subtitle: l10n.networkBrowseScopeTitle,
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => NetworkServerBrowseScreen(
                      server: _server,
                      initialTabOnServer: true,
                    ),
                  ),
                ),
              ),
              if (supportsPlaylists) ...[
                const SettingsDivider(),
                ActionButton(
                  icon: LucideIcons.listMusic,
                  title: l10n.syncServerPlaylists,
                  subtitle: l10n.networkSyncModePlaylistsOnly,
                  onTap: () {
                    AppHaptics.tap();
                    coordinator.syncPlaylists(_server.id);
                  },
                ),
              ],
            ],
          ),
          const SizedBox(height: AppConstants.spacingLg),
          SettingsSectionHeader(l10n.library),
          SettingsCard(
            children: [
              if (summaryAsync.isLoading && summaryAsync.value == null)
                const Padding(
                  padding: EdgeInsets.all(AppConstants.spacingLg),
                  child: Center(child: LinearProgressIndicator()),
                )
              else if (summaryAsync.hasError && summaryAsync.value == null)
                Padding(
                  padding: const EdgeInsets.all(AppConstants.spacingLg),
                  child: Text(
                    l10n.networkSyncFailureUnknown,
                    style: TextStyle(color: context.adaptiveTextTertiary),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.spacingSm,
                    vertical: AppConstants.spacingLg,
                  ),
                  child: Row(
                    children: [
                      _SummaryMetric(
                        value: summaryAsync.value?.library.albums ?? 0,
                        label: l10n.albums,
                      ),
                      _SummaryMetric(
                        value: summaryAsync.value?.library.artists ?? 0,
                        label: l10n.artists,
                      ),
                      _SummaryMetric(
                        value: summaryAsync.value?.library.songs ?? 0,
                        label: l10n.networkSongsLabel,
                      ),
                      _SummaryMetric(
                        value: summaryAsync.value?.library.folders ?? 0,
                        label: l10n.folders,
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingLg),
          SettingsSectionHeader(l10n.storage),
          SettingsCard(
            children: [
              InfoSetting(
                icon: LucideIcons.database,
                title: l10n.networkCachedAudio,
                subtitle: summaryAsync.value == null
                    ? formatNetworkBytes(0)
                    : formatNetworkBytes(
                        summaryAsync.value!.storage.cachedBytes,
                      ),
              ),
              const SettingsDivider(),
              InfoSetting(
                icon: LucideIcons.download,
                title: l10n.networkPermanentDownloads,
                subtitle:
                    summaryAsync.value == null ||
                        summaryAsync.value!.storage.permanentBytes == 0
                    ? l10n.networkNoOfflineDownloads
                    : formatNetworkBytes(
                        summaryAsync.value!.storage.permanentBytes,
                      ),
              ),
              const SettingsDivider(),
              ActionButton(
                icon: LucideIcons.hardDrive,
                title: l10n.networkStorage,
                subtitle: l10n.manageDownloads,
                onTap: () async {
                  await Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => const NetworkStorageScreen(),
                    ),
                  );
                  if (mounted) _invalidateAll();
                },
              ),
            ],
          ),
          if (_supportsAccountFeatures || _supportsEnrichment) ...[
            const SizedBox(height: AppConstants.spacingLg),
            SettingsSectionHeader(l10n.serverIntegration),
            SettingsCard(
              children: [
                if (_supportsAccountFeatures) ...[
                  _IntegrationSwitchTile(
                    icon: LucideIcons.heart,
                    title: l10n.syncFavorites,
                    subtitle: l10n.syncFavoritesSubtitle,
                    value: _favoriteSync,
                    enabled: !_integrationLoading,
                    onChanged: _toggleFavoriteSync,
                  ),
                  const SettingsDivider(),
                  _IntegrationSwitchTile(
                    icon: LucideIcons.activity,
                    title: l10n.reportPlayback,
                    subtitle: l10n.reportPlaybackSubtitle,
                    value: _reporting,
                    enabled: !_integrationLoading,
                    onChanged: _toggleReporting,
                  ),
                ],
                if (_supportsEnrichment)
                  _IntegrationSwitchTile(
                    icon: LucideIcons.tags,
                    title: l10n.metadataEnrichment,
                    subtitle: l10n.metadataEnrichmentSubtitle,
                    value: _metadataEnrichment,
                    enabled: !_integrationLoading,
                    onChanged: _toggleMetadataEnrichment,
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppConstants.spacingLg),
          NetworkSyncScheduleSection(server: _server),
          const SizedBox(height: AppConstants.spacingLg),
          SettingsSectionHeader(l10n.networkSyncSettings),
          SettingsCard(
            children: [
              if (job != null) ...[
                InfoSetting(
                  icon: networkSyncStatusIcon(job.status),
                  title: l10n.status,
                  subtitle: job.failureCode == null
                      ? networkSyncStatusLabel(job.status)
                      : '${networkSyncStatusLabel(job.status)} · ${networkSyncFailureLabel(job.failureCode)}',
                ),
                if (job.isActive) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppConstants.spacingLg,
                      0,
                      AppConstants.spacingLg,
                      AppConstants.spacingMd,
                    ),
                    child: NetworkSyncProgressSummary(job: job, compact: true),
                  ),
                  if (job.status == NetworkSyncStatus.running && job.canCancel)
                    Padding(
                      padding: const EdgeInsets.only(
                        bottom: AppConstants.spacingSm,
                      ),
                      child: Center(
                        child: TextButton.icon(
                          onPressed: () => coordinator.cancel(_server.id),
                          icon: const Icon(LucideIcons.x, size: 14),
                          label: Text(l10n.cancel),
                        ),
                      ),
                    ),
                ],
                const SettingsDivider(),
                ActionButton(
                  icon: LucideIcons.info,
                  title: l10n.networkSyncDetails,
                  subtitle: l10n.networkSyncMode,
                  onTap: () =>
                      showNetworkSyncDetailsSheet(context, server: _server),
                ),
                const SettingsDivider(),
              ],
              ActionButton(
                icon: LucideIcons.stethoscope,
                title: l10n.networkConnectionDiagnostics,
                subtitle: l10n.networkCheckConnectionsSubtitle,
                onTap: _diagnostics,
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingLg),
          NetworkSyncHistorySection(server: _server),
          const SizedBox(height: AppConstants.spacingLg),
          SettingsSectionHeader(l10n.editServer),
          SettingsCard(
            children: [
              ActionButton(
                icon: LucideIcons.pencil,
                title: l10n.editServer,
                subtitle: _server.baseUrl,
                onTap: _edit,
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingLg),
          Center(
            child: TextButton.icon(
              onPressed: _removing ? null : _remove,
              icon: _removing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(LucideIcons.trash2, size: 16),
              label: Text(l10n.removeServer2),
              style: TextButton.styleFrom(
                foregroundColor: networkConnectionErrorColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IntegrationSwitchTile extends StatelessWidget {
  const _IntegrationSwitchTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppConstants.spacingLg),
      child: Row(
        children: [
          SettingsIcon(icon: icon, color: context.adaptiveTextSecondary),
          const SizedBox(width: AppConstants.spacingMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: context.adaptiveTextPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.adaptiveTextTertiary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppConstants.spacingSm),
          IgnorePointer(
            ignoring: !enabled,
            child: Opacity(
              opacity: enabled ? 1 : 0.5,
              child: CustomSwitch(value: value, onChanged: onChanged),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            '$value',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: context.adaptiveTextPrimary,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.adaptiveTextTertiary,
            ),
          ),
        ],
      ),
    );
  }
}
