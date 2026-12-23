import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar_community/isar.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/adaptive_color_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../data/database.dart';
import '../../../l10n/settings_l10n.dart';

import '../../../services/network_cache_service.dart';
import '../../../services/network_storage_preferences.dart';
import '../../../services/network_storage_service.dart';
import '../../../services/offline_download_manager.dart';
import '../../../services/offline_download_repository.dart';
import '../../../widgets/common/flick_dialog.dart';
import '../../../widgets/common/flick_snackbar.dart';
import '../widgets/network_connection_widgets.dart';
import '../widgets/settings_widgets.dart';
import 'network_server_detail_screen.dart';

class NetworkStorageScreen extends ConsumerStatefulWidget {
  const NetworkStorageScreen({super.key});

  @override
  ConsumerState<NetworkStorageScreen> createState() =>
      _NetworkStorageScreenState();
}

class _NetworkStorageScreenState extends ConsumerState<NetworkStorageScreen> {
  final _cache = NetworkCacheService();
  final _offline = OfflineDownloadRepository();
  final _manager = OfflineDownloadManager.instance;

  int _cacheBytes = 0;
  int _cacheFiles = 0;
  int _offlineBytes = 0;
  int _offlineFiles = 0;
  int _offlineUnavailableFiles = 0;
  int _waitingDownloads = 0;
  List<NetworkServerEntity> _servers = const [];
  List<OfflineStorageVolume> _volumes = const [];
  List<OfflineDownloadEntity> _flaggedDownloads = const [];
  final Map<int, ({int cache, int permanent})> _serverUsage = {};
  bool _loading = true;
  bool _clearing = false;
  late final StreamSubscription<void> _downloadChanges;

  @override
  void initState() {
    super.initState();
    _manager.addListener(_onManagerChanged);
    _waitingDownloads = _countWaitingDownloads();
    _downloadChanges = OfflineDownloadManager.changes.stream.listen(
      (_) => unawaited(_load()),
    );
    _load();
  }

  @override
  void dispose() {
    _manager.removeListener(_onManagerChanged);
    unawaited(_downloadChanges.cancel());
    super.dispose();
  }

  int _countWaitingDownloads() =>
      _manager.jobs.where((job) => job.status.startsWith('waiting_')).length;

  void _onManagerChanged() {
    if (!mounted) return;
    final waiting = _countWaitingDownloads();
    if (waiting != _waitingDownloads) {
      setState(() => _waitingDownloads = waiting);
    }
  }

  String get _manageDownloadsSubtitle {
    final jobs = _manager.jobs;
    final running = jobs.where((job) => job.status == 'running').firstOrNull;
    if (running != null) {
      final progress = _manager.progress[running.identityKey];
      return formatDownloadProgressText(
        receivedBytes: progress?.receivedBytes ?? running.receivedBytes,
        totalBytes: progress?.totalBytes ?? running.totalBytes,
      );
    }
    return '${l10n.downloadQueue} · ${jobs.length}';
  }

  Future<void> _load() async {
    try {
      final cache = await _cache.usageTotal();
      final offline = await _offline.usageTotal();
      final rows = await _offline.listAll();
      final flagged = rows
          .where(
            (row) =>
                row.available && (row.updateAvailable || row.sourceMissing),
          )
          .toList();
      final servers = Database.isOpen
          ? await Database.networkServers.where().findAll()
          : <NetworkServerEntity>[];
      final volumes = await NetworkStorageService.instance.listVolumes();
      final usage = <int, ({int cache, int permanent})>{};
      for (final server in servers) {
        final c = await _cache.usageForServer(server.id);
        final p = await _offline.usageForServer(server.id);
        usage[server.id] = (cache: c.bytes, permanent: p.bytes);
      }
      if (!mounted) return;
      setState(() {
        _cacheBytes = cache.bytes;
        _cacheFiles = cache.files;
        _offlineBytes = offline.bytes;
        _offlineFiles = offline.files;
        _offlineUnavailableFiles = offline.unavailableFiles;
        _waitingDownloads = _countWaitingDownloads();
        _servers = servers;
        _volumes = volumes;
        _flaggedDownloads = flagged;
        _serverUsage
          ..clear()
          ..addAll(usage);
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _volumeLabel(OfflineStorageVolume volume) {
    if (volume.isInternal) return l10n.internalStorage;
    return volume.label.isEmpty
        ? l10n.sdCardStorage
        : '${l10n.sdCardStorage} (${volume.label})';
  }

  OfflineStorageVolume? get _selectedVolume {
    final preferred = NetworkStoragePreferences.preferredVolumeId;
    if (preferred != null) {
      for (final volume in _volumes) {
        if (volume.id == preferred) return volume;
      }
      return null;
    }
    for (final volume in _volumes) {
      if (volume.isInternal) return volume;
    }
    return _volumes.isEmpty ? null : _volumes.first;
  }

  Future<void> _pickVolume() async {
    if (_volumes.isEmpty) return;
    final picked = await showModalBottomSheet<OfflineStorageVolume>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppConstants.spacingLg),
              child: Text(
                l10n.downloadLocation,
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
            ),
            for (final volume in _volumes)
              ListTile(
                leading: Icon(
                  volume.isInternal
                      ? LucideIcons.smartphone
                      : LucideIcons.hardDrive,
                ),
                title: Text(_volumeLabel(volume)),
                subtitle: Text(
                  '${formatNetworkBytes(volume.availableBytes)} · '
                  '${l10n.availableSpace}',
                ),
                trailing: _selectedVolume?.id == volume.id
                    ? const Icon(LucideIcons.check)
                    : null,
                onTap: () => Navigator.of(sheetContext).pop(volume),
              ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    await NetworkStoragePreferences.setPreferredVolumeId(
      picked.isInternal ? null : picked.id,
    );
    await _load();
  }

  Future<void> _pickCacheLimit() async {
    const choices = <int>[
      512 * 1024 * 1024,
      1024 * 1024 * 1024,
      2 * 1024 * 1024 * 1024,
      5 * 1024 * 1024 * 1024,
      10 * 1024 * 1024 * 1024,
      20 * 1024 * 1024 * 1024,
    ];
    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppConstants.spacingLg),
              child: Text(
                l10n.cacheLimit,
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
            ),
            for (final choice in choices)
              ListTile(
                title: Text(formatNetworkBytes(choice)),
                trailing: NetworkStoragePreferences.cacheLimitBytes == choice
                    ? const Icon(LucideIcons.check)
                    : null,
                onTap: () => Navigator.of(sheetContext).pop(choice),
              ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    await NetworkStoragePreferences.setCacheLimitBytes(picked);
    await _load();
  }

  Future<void> _clearCache() async {
    if (_clearing) return;
    final confirmed = await FlickDialogs.confirm(
      context,
      title: l10n.clearCacheConfirmTitle,
      message: l10n.clearCacheConfirmBody,
      confirmLabel: l10n.clearCache,
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    setState(() => _clearing = true);
    try {
      await _cache.clearAll();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showFlickSnackBar(SnackBar(content: Text(l10n.clearedCache)));
      }
    } finally {
      if (mounted) setState(() => _clearing = false);
      await _load();
    }
  }

  Future<void> _openQueue() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const NetworkDownloadManagerScreen()),
    );
    await _load();
  }

  Future<void> _refreshDownloadRow(OfflineDownloadEntity row) async {
    await _manager.enqueueTrack(_offline.toSong(row));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showFlickSnackBar(SnackBar(content: Text(l10n.downloadQueued)));
  }

  Future<void> _refreshAvailableUpdates() async {
    final rows = _flaggedDownloads
        .where(
          (row) => row.available && row.updateAvailable && !row.sourceMissing,
        )
        .toList();
    for (final row in rows) {
      await _manager.enqueueTrack(_offline.toSong(row));
    }
    if (!mounted || rows.isEmpty) return;
    ScaffoldMessenger.of(
      context,
    ).showFlickSnackBar(SnackBar(content: Text(l10n.downloadQueued)));
  }

  Future<void> _removeFlaggedDownload(OfflineDownloadEntity row) async {
    final confirmed = await FlickDialogs.confirm(
      context,
      title: l10n.removeDownloadConfirmTitle,
      message: l10n.removeDownloadConfirmBody,
      confirmLabel: l10n.removeDownload,
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    await _manager.removeTrackDownload(_offline.toSong(row));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showFlickSnackBar(SnackBar(content: Text(l10n.downloadRemoved)));
    await _load();
  }

  String _rowTitle(OfflineDownloadEntity row) {
    try {
      final title = _offline.toSong(row).title;
      return title.isEmpty ? l10n.downloadedMusic : title;
    } catch (_) {
      return l10n.downloadedMusic;
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedVolume = _selectedVolume;
    final usedVolume = selectedVolume;
    return SettingsScaffold(
      title: l10n.networkStorage,
      body: _loading
          ? const Padding(
              padding: EdgeInsets.all(AppConstants.spacingXxl),
              child: Center(child: CircularProgressIndicator()),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SettingsSectionHeader(l10n.offlineDownloadsSection),
                SettingsCard(
                  children: [
                    InfoSetting(
                      icon: LucideIcons.download,
                      title: l10n.downloadedMusic,
                      subtitle:
                          '${formatNetworkBytes(_offlineBytes)} · '
                          '${l10n.song2(_offlineFiles)}',
                    ),
                    if (_offlineUnavailableFiles > 0) ...[
                      const SettingsDivider(),
                      InfoSetting(
                        icon: LucideIcons.hardDrive,
                        title: l10n.offlineStorageUnavailable,
                        subtitle: l10n.networkStorageUnavailableFiles(
                          _offlineUnavailableFiles,
                        ),
                      ),
                    ],
                    const SettingsDivider(),
                    ActionButton(
                      icon: LucideIcons.folder,
                      title: l10n.downloadLocation,
                      subtitle: usedVolume == null
                          ? l10n.networkStorageNoVolume
                          : '${_volumeLabel(usedVolume)} · '
                                '${formatNetworkBytes(usedVolume.availableBytes)} '
                                '${l10n.availableSpace}',
                      onTap: _pickVolume,
                    ),
                    const SettingsDivider(),
                    ListenableBuilder(
                      listenable: _manager,
                      builder: (context, _) => ActionButton(
                        icon: LucideIcons.listMusic,
                        title: l10n.manageDownloads,
                        subtitle: _manageDownloadsSubtitle,
                        onTap: _openQueue,
                      ),
                    ),
                    if (_waitingDownloads > 0) ...[
                      const SettingsDivider(),
                      InfoSetting(
                        icon: LucideIcons.hourglass,
                        title: l10n.manageDownloads,
                        subtitle: l10n.networkStorageWaitingJobs,
                      ),
                    ],
                    const SettingsDivider(),
                    _StorageNote(
                      icon: LucideIcons.folderSymlink,
                      text: l10n.networkStorageChangeLocationNote,
                    ),
                    const SettingsDivider(),
                    _StorageNote(
                      icon: LucideIcons.shieldCheck,
                      text: l10n.networkStorageReserveNote,
                    ),
                  ],
                ),
                if (_flaggedDownloads.isNotEmpty) ...[
                  const SizedBox(height: AppConstants.spacingLg),
                  SettingsSectionHeader(l10n.networkStorageFlaggedDownloads),
                  SettingsCard(
                    children: [
                      if (_flaggedDownloads.any(
                        (row) =>
                            row.available &&
                            row.updateAvailable &&
                            !row.sourceMissing,
                      )) ...[
                        _StorageNote(
                          icon: LucideIcons.refreshCw,
                          text: l10n.networkStorageUpdateAvailableHint,
                        ),
                        const SettingsDivider(),
                        ActionButton(
                          icon: LucideIcons.refreshCw,
                          title: l10n.networkStorageRefreshDownloads,
                          subtitle: l10n.downloadQueued,
                          onTap: _refreshAvailableUpdates,
                        ),
                        const SettingsDivider(),
                      ],
                      if (_flaggedDownloads.any(
                        (row) => row.available && row.sourceMissing,
                      )) ...[
                        _StorageNote(
                          icon: LucideIcons.alertTriangle,
                          text: l10n.networkStorageSourceMissingHint,
                        ),
                        const SettingsDivider(),
                      ],
                      for (var i = 0; i < _flaggedDownloads.length; i++) ...[
                        if (i > 0) const SettingsDivider(),
                        _FlaggedDownloadTile(
                          title: _rowTitle(_flaggedDownloads[i]),
                          updateAvailable:
                              _flaggedDownloads[i].available &&
                              _flaggedDownloads[i].updateAvailable &&
                              !_flaggedDownloads[i].sourceMissing,
                          sourceMissing: _flaggedDownloads[i].sourceMissing,
                          onRefresh:
                              _flaggedDownloads[i].available &&
                                  _flaggedDownloads[i].updateAvailable &&
                                  !_flaggedDownloads[i].sourceMissing
                              ? () => unawaited(
                                  _refreshDownloadRow(_flaggedDownloads[i]),
                                )
                              : null,
                          onRemove: () => unawaited(
                            _removeFlaggedDownload(_flaggedDownloads[i]),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
                const SizedBox(height: AppConstants.spacingLg),
                SettingsSectionHeader(l10n.streamingCache),
                SettingsCard(
                  children: [
                    InfoSetting(
                      icon: LucideIcons.hardDrive,
                      title: l10n.cacheUsage,
                      subtitle:
                          '${formatNetworkBytes(_cacheBytes)} · '
                          '${l10n.song2(_cacheFiles)}',
                    ),
                    const SettingsDivider(),
                    ActionButton(
                      icon: LucideIcons.gauge,
                      title: l10n.cacheLimit,
                      subtitle: formatNetworkBytes(
                        NetworkStoragePreferences.cacheLimitBytes,
                      ),
                      onTap: _pickCacheLimit,
                    ),
                    const SettingsDivider(),
                    ActionButton(
                      icon: LucideIcons.trash2,
                      title: l10n.clearCache,
                      subtitle: l10n.clearCacheConfirmBody,
                      onTap: _clearing ? null : _clearCache,
                    ),
                    const SettingsDivider(),
                    _StorageNote(
                      icon: LucideIcons.info,
                      text: l10n.networkStorageCacheNote,
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.spacingLg),
                SettingsSectionHeader(l10n.networkPreferences),
                SettingsCard(
                  children: [
                    ToggleSetting(
                      icon: LucideIcons.wifi,
                      title: l10n.downloadWifiOnly,
                      subtitle: l10n.downloadWifiOnlySubtitle,
                      value: NetworkStoragePreferences.wifiOnlyDownloads,
                      onChanged: (value) async {
                        await NetworkStoragePreferences.setWifiOnlyDownloads(
                          value,
                        );
                        setState(() {});
                      },
                    ),
                    const SettingsDivider(),
                    ToggleSetting(
                      icon: LucideIcons.radio,
                      title: l10n.prefetchWifiOnly,
                      subtitle: l10n.prefetchWifiOnlySubtitle,
                      value: NetworkStoragePreferences.wifiOnlyPrefetch,
                      onChanged: (value) async {
                        await NetworkStoragePreferences.setWifiOnlyPrefetch(
                          value,
                        );
                        setState(() {});
                      },
                    ),
                  ],
                ),
                if (_servers.isNotEmpty) ...[
                  const SizedBox(height: AppConstants.spacingLg),
                  SettingsSectionHeader(l10n.storageByServer),
                  SettingsCard(
                    children: [
                      for (var i = 0; i < _servers.length; i++) ...[
                        if (i > 0) const SettingsDivider(),
                        ActionButton(
                          icon: LucideIcons.server,
                          title: _servers[i].label,
                          subtitle:
                              '${l10n.streamingCache}: '
                              '${formatNetworkBytes(_serverUsage[_servers[i].id]?.cache ?? 0)}'
                              ' · ${l10n.networkPermanentDownloads}: '
                              '${formatNetworkBytes(_serverUsage[_servers[i].id]?.permanent ?? 0)}',
                          onTap: () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) => NetworkServerDetailScreen(
                                server: _servers[i],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
                const SizedBox(height: AppConstants.spacingXxl),
              ],
            ),
    );
  }
}

class NetworkDownloadManagerScreen extends StatefulWidget {
  const NetworkDownloadManagerScreen({super.key});

  @override
  State<NetworkDownloadManagerScreen> createState() =>
      _NetworkDownloadManagerScreenState();
}

class _NetworkDownloadManagerScreenState
    extends State<NetworkDownloadManagerScreen> {
  final _manager = OfflineDownloadManager.instance;

  @override
  void initState() {
    super.initState();
    _manager.addListener(_changed);
  }

  @override
  void dispose() {
    _manager.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  String _title(String metadataJson) {
    try {
      final map = jsonDecode(metadataJson) as Map;
      return map['title']?.toString() ?? '';
    } catch (_) {
      return '';
    }
  }

  String _statusLabel(OfflineDownloadJobEntity job) {
    return switch (job.status) {
      'waiting_wifi' => l10n.waitingForWifi,
      'waiting_storage' => l10n.waitingForStorage,
      'waiting_sd' => l10n.waitingForSdCard,
      'failed' => l10n.failedDownloads,
      'running' => l10n.downloadInProgress,
      _ => l10n.downloadQueued,
    };
  }

  @override
  Widget build(BuildContext context) {
    final jobs = _manager.jobs;
    return SettingsScaffold(
      title: l10n.downloadQueue,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (jobs.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppConstants.spacingXxl),
              child: Center(
                child: Text(
                  l10n.networkNoOfflineDownloads,
                  style: TextStyle(color: context.adaptiveTextTertiary),
                ),
              ),
            )
          else
            SettingsCard(
              children: [
                for (var i = 0; i < jobs.length; i++) ...[
                  if (i > 0) const SettingsDivider(),
                  _buildJobTile(context, jobs[i]),
                ],
              ],
            ),
          if (jobs.any(
            (j) => j.status == 'failed' || j.status == 'paused',
          )) ...[
            const SizedBox(height: AppConstants.spacingSm),
            ActionButton(
              icon: LucideIcons.trash2,
              title: l10n.clearQueue,
              subtitle: l10n.failedDownloads,
              onTap: () async {
                await _manager.clearFailed();
                if (mounted) setState(() {});
              },
            ),
          ],
          const SizedBox(height: AppConstants.spacingXxl),
        ],
      ),
    );
  }

  Widget _buildJobTile(BuildContext context, OfflineDownloadJobEntity job) {
    final progress = _manager.progress[job.identityKey];
    final receivedBytes = progress?.receivedBytes ?? job.receivedBytes;
    final totalBytes = progress?.totalBytes ?? job.totalBytes;
    final fraction = totalBytes > 0
        ? (receivedBytes / totalBytes).clamp(0.0, 1.0)
        : null;
    final statusLabel = job.status == 'running'
        ? formatDownloadProgressText(
            receivedBytes: receivedBytes,
            totalBytes: totalBytes,
          )
        : _statusLabel(job);
    final failed = job.status == 'failed';
    final canRetry =
        failed ||
        job.status == 'paused' ||
        job.status == 'waiting_storage' ||
        job.status == 'waiting_sd' ||
        job.status == 'waiting_wifi';
    return Padding(
      padding: const EdgeInsets.all(AppConstants.spacingLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SettingsIcon(
                icon: failed ? LucideIcons.alertCircle : LucideIcons.download,
              ),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _title(job.metadataJson),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      statusLabel,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              if (canRetry)
                IconButton(
                  tooltip: l10n.retry,
                  icon: const Icon(LucideIcons.refreshCw, size: 18),
                  onPressed: () async {
                    AppHaptics.tap();
                    await _manager.retry(job.identityKey);
                  },
                ),
              IconButton(
                tooltip: l10n.cancel,
                icon: const Icon(LucideIcons.x, size: 18),
                onPressed: () async {
                  AppHaptics.tap();
                  await _manager.cancel(job.identityKey);
                },
              ),
            ],
          ),
          if (job.status == 'running') ...[
            const SizedBox(height: AppConstants.spacingSm),
            LinearProgressIndicator(value: fraction),
          ],
        ],
      ),
    );
  }
}

class _StorageNote extends StatelessWidget {
  const _StorageNote({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppConstants.spacingLg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: context.adaptiveTextTertiary),
          const SizedBox(width: AppConstants.spacingSm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.adaptiveTextTertiary,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FlaggedDownloadTile extends StatelessWidget {
  const _FlaggedDownloadTile({
    required this.title,
    required this.updateAvailable,
    required this.sourceMissing,
    required this.onRefresh,
    required this.onRemove,
  });

  final String title;
  final bool updateAvailable;
  final bool sourceMissing;
  final VoidCallback? onRefresh;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final status = sourceMissing
        ? l10n.offlineServerCopyMissing
        : l10n.offlineUpdateAvailable;
    return Padding(
      padding: const EdgeInsets.all(AppConstants.spacingLg),
      child: Row(
        children: [
          SettingsIcon(
            icon: sourceMissing
                ? LucideIcons.alertTriangle
                : LucideIcons.refreshCw,
            color: sourceMissing ? AppColors.error : AppColors.milestoneGold,
          ),
          const SizedBox(width: AppConstants.spacingMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: context.adaptiveTextPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  status,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.adaptiveTextTertiary,
                  ),
                ),
              ],
            ),
          ),
          if (updateAvailable && onRefresh != null)
            IconButton(
              tooltip: l10n.networkStorageRefreshDownloads,
              icon: const Icon(LucideIcons.refreshCw, size: 18),
              onPressed: onRefresh,
            ),
          IconButton(
            tooltip: l10n.removeDownload,
            icon: const Icon(LucideIcons.trash2, size: 18),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}
