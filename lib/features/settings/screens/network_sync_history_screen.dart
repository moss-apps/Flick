import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/adaptive_color_provider.dart';
import '../../../core/theme/flick_outline.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../data/database.dart';
import '../../../data/repositories/network_sync_repository.dart';
import '../../../data/repositories/network_sync_schedule_repository.dart';
import '../../../l10n/settings_l10n.dart';
import '../../../providers/network_server_provider.dart';
import '../../../providers/network_sync_provider.dart';
import '../../../services/network_sync/failure.dart';
import '../../../services/network_sync/network_sync_models.dart';
import '../../../services/network_sync/network_sync_scheduler.dart';
import '../../../widgets/common/flick_dialog.dart';
import '../../../widgets/common/flick_snackbar.dart';
import '../widgets/network_connection_widgets.dart';
import '../widgets/network_sync_status.dart';
import '../widgets/settings_widgets.dart';
import 'network_connection_diagnostics_screen.dart';
import 'network_server_browse_screen.dart';
import 'network_server_edit_screen.dart';
import 'network_storage_screen.dart';

NetworkSyncRepository get _historyRepository =>
    NetworkSyncRepository(isar: Database.instance);

/// Compact recent history for the server management hub.
class NetworkSyncHistorySection extends StatefulWidget {
  const NetworkSyncHistorySection({super.key, required this.server});

  final NetworkServerEntity server;

  @override
  State<NetworkSyncHistorySection> createState() =>
      _NetworkSyncHistorySectionState();
}

class _NetworkSyncHistorySectionState extends State<NetworkSyncHistorySection> {
  List<NetworkSyncHistoryEntity> _entries = const [];
  StreamSubscription<List<NetworkSyncHistoryEntity>>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = _historyRepository.watchHistory(widget.server.id).listen((
      entries,
    ) {
      if (mounted) setState(() => _entries = entries);
    });
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  Future<void> _openAll() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => NetworkSyncHistoryScreen(server: widget.server),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recent = _entries.take(3).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsSectionHeader(l10n.networkSyncHistory),
        SettingsCard(
          children: [
            if (recent.isEmpty)
              Padding(
                padding: const EdgeInsets.all(AppConstants.spacingLg),
                child: Text(
                  l10n.networkSyncHistoryEmpty,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.adaptiveTextTertiary,
                  ),
                ),
              )
            else
              for (var i = 0; i < recent.length; i++) ...[
                if (i > 0) const SettingsDivider(),
                _HistoryTile(
                  entry: recent[i],
                  onTap: () => showNetworkSyncHistoryDetailsSheet(
                    context,
                    server: widget.server,
                    entry: recent[i],
                  ),
                ),
              ],
            const SettingsDivider(),
            ActionButton(
              icon: LucideIcons.history,
              title: l10n.networkSyncHistoryViewAll,
              subtitle: l10n.networkSyncHistorySubtitle,
              onTap: _openAll,
            ),
            if (_entries.isNotEmpty) ...[
              const SettingsDivider(),
              ActionButton(
                icon: LucideIcons.trash2,
                title: l10n.networkSyncHistoryClear,
                subtitle: l10n.networkSyncHistorySubtitle,
                onTap: () => clearNetworkSyncHistory(context, widget.server.id),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

Future<void> clearNetworkSyncHistory(BuildContext context, int serverId) async {
  final confirmed = await FlickDialogs.confirm(
    context,
    title: l10n.networkSyncHistoryClear,
    message: l10n.networkSyncHistoryClearConfirm,
    confirmLabel: l10n.networkSyncHistoryClear,
    destructive: true,
  );
  if (confirmed != true) return;
  await _historyRepository.clearHistory(serverId);
  if (context.mounted) {
    ScaffoldMessenger.of(context).showFlickSnackBar(
      SnackBar(content: Text(l10n.networkSyncHistoryCleared)),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.entry, required this.onTap});

  final NetworkSyncHistoryEntity entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = NetworkSyncStatus.parse(entry.status);
    final trigger = NetworkSyncTrigger.parse(entry.trigger);
    final failure = entry.failureCode == null
        ? null
        : networkSyncFailureLabel(entry.failureCode);
    final subtitle = failure == null
        ? '${networkSyncTriggerLabel(trigger)} · '
              '${formatNetworkDate(entry.finishedAt)}'
        : '${networkSyncTriggerLabel(trigger)} · $failure';
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          AppHaptics.tap();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingLg),
          child: Row(
            children: [
              SettingsIcon(
                icon: networkSyncStatusIcon(status),
                color: networkSyncStatusColor(context, status),
              ),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.networkSyncHistoryRunTitle(entry.generation),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: context.adaptiveTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppConstants.spacingSm),
              NetworkSyncStatusChip(status: status),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full sync history list for one server.
class NetworkSyncHistoryScreen extends StatefulWidget {
  const NetworkSyncHistoryScreen({super.key, required this.server});

  final NetworkServerEntity server;

  @override
  State<NetworkSyncHistoryScreen> createState() =>
      _NetworkSyncHistoryScreenState();
}

class _NetworkSyncHistoryScreenState extends State<NetworkSyncHistoryScreen> {
  List<NetworkSyncHistoryEntity> _entries = const [];
  StreamSubscription<List<NetworkSyncHistoryEntity>>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = _historyRepository.watchHistory(widget.server.id).listen((
      entries,
    ) {
      if (mounted) setState(() => _entries = entries);
    });
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SettingsScaffold(
      title: l10n.networkSyncHistory,
      actions: [
        if (_entries.isNotEmpty)
          IconButton(
            tooltip: l10n.networkSyncHistoryClear,
            onPressed: () => clearNetworkSyncHistory(context, widget.server.id),
            icon: Icon(
              LucideIcons.trash2,
              color: context.adaptiveTextSecondary,
            ),
          ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SettingsSectionHeader(widget.server.label),
          if (_entries.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppConstants.spacingXxl),
              child: Center(
                child: Text(
                  l10n.networkSyncHistoryEmpty,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.adaptiveTextTertiary,
                  ),
                ),
              ),
            )
          else
            SettingsCard(
              children: [
                for (var i = 0; i < _entries.length; i++) ...[
                  if (i > 0) const SettingsDivider(),
                  _HistoryTile(
                    entry: _entries[i],
                    onTap: () => showNetworkSyncHistoryDetailsSheet(
                      context,
                      server: widget.server,
                      entry: _entries[i],
                    ),
                  ),
                ],
              ],
            ),
          const SizedBox(height: AppConstants.spacingXxl),
        ],
      ),
    );
  }
}

Future<void> showNetworkSyncHistoryDetailsSheet(
  BuildContext context, {
  required NetworkServerEntity server,
  required NetworkSyncHistoryEntity entry,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) =>
        _NetworkSyncHistoryDetailsSheet(server: server, entry: entry),
  );
}

class _NetworkSyncHistoryDetailsSheet extends ConsumerWidget {
  const _NetworkSyncHistoryDetailsSheet({
    required this.server,
    required this.entry,
  });

  final NetworkServerEntity server;
  final NetworkSyncHistoryEntity entry;

  Future<NetworkServerEntity> _latestServer() async =>
      await Database.networkServers.get(server.id) ?? server;

  Future<void> _openDiagnostics(BuildContext context, WidgetRef ref) async {
    final latest = await _latestServer();
    if (!context.mounted) return;
    ref.invalidate(networkServerConnectionProvider(latest));
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => NetworkConnectionDiagnosticsScreen(server: latest),
      ),
    );
  }

  Future<void> _openBrowse(BuildContext context) async {
    final latest = await _latestServer();
    if (!context.mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            NetworkServerBrowseScreen(server: latest, initialTabOnServer: true),
      ),
    );
  }

  Future<void> _openStorage(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const NetworkStorageScreen()),
    );
  }

  Future<void> _retry(BuildContext context, WidgetRef ref) async {
    final latest = await _latestServer();
    if (!context.mounted) return;
    await ref
        .read(networkSyncProvider.notifier)
        .enqueue(latest.id, trigger: NetworkSyncTrigger.retry);
  }

  Future<void> _editCredentials(BuildContext context, WidgetRef ref) async {
    final latest = await _latestServer();
    if (!context.mounted) return;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => NetworkServerEditScreen(server: latest),
      ),
    );
    if (changed != true || !context.mounted) return;
    final updated = await _latestServer();
    if (!context.mounted) return;
    ref.invalidate(networkServerConnectionProvider(updated));
    final schedule = await NetworkSyncScheduleRepository(
      isar: Database.instance,
    ).getSchedule(updated.id);
    if (!context.mounted) return;
    final canResume =
        schedule?.enabled == true && schedule?.suspensionReason != null;
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppConstants.spacingLg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spacingLg,
                ),
                child: Text(
                  l10n.networkSyncCredentialsUpdatedMessage,
                  style: Theme.of(sheetContext).textTheme.bodyMedium,
                ),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              ListTile(
                leading: const Icon(LucideIcons.refreshCw),
                title: Text(l10n.networkSyncActionRetrySync),
                onTap: () => Navigator.of(sheetContext).pop('retry'),
              ),
              if (canResume)
                ListTile(
                  leading: const Icon(LucideIcons.play),
                  title: Text(l10n.networkAutoSyncResume),
                  onTap: () => Navigator.of(sheetContext).pop('resume'),
                ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted) return;
    if (action == 'retry') {
      await ref
          .read(networkSyncProvider.notifier)
          .enqueue(updated.id, trigger: NetworkSyncTrigger.retry);
    } else if (action == 'resume') {
      await NetworkSyncScheduleRepository(
        isar: Database.instance,
      ).resume(updated.id);
      await NetworkSyncScheduler.instance.notifySchedulesChanged();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = NetworkSyncStatus.parse(entry.status);
    final trigger = NetworkSyncTrigger.parse(entry.trigger);
    final requestedMode = NetworkSyncMode.parse(entry.requestedMode);
    final effectiveMode = entry.mode == null
        ? null
        : NetworkSyncMode.parse(entry.mode);
    final reconciliation = networkSyncReconciliationLabel(entry.reconciliation);
    final failureCode = entry.failureCode == null
        ? null
        : NetworkSyncFailureCode.parse(entry.failureCode);
    final failureLabel = failureCode == null
        ? null
        : networkSyncFailureLabel(entry.failureCode);
    final showCounters =
        entry.committed ||
        status == NetworkSyncStatus.partial ||
        entry.songsFound > 0 ||
        entry.songsProcessed > 0 ||
        entry.songsAdded + entry.songsUpdated + entry.songsRemoved > 0;

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(AppConstants.spacingSm),
        padding: const EdgeInsets.all(AppConstants.spacingLg),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          border: Border.all(
            color: context.flickOutlineColor(AppColors.glassBorder),
          ),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.networkSyncHistoryRunTitle(entry.generation),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: context.adaptiveTextPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  NetworkSyncStatusChip(status: status),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(LucideIcons.x, size: 18),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spacingSm),
              _HistoryDetailRow(
                label: l10n.networkSyncHistoryTrigger,
                value: networkSyncTriggerLabel(trigger),
              ),
              _HistoryDetailRow(
                label: l10n.networkSyncHistoryProtocol,
                value: entry.protocol,
              ),
              _HistoryDetailRow(
                label: l10n.networkSyncHistoryRequestedMode,
                value: networkSyncModeLabel(requestedMode),
              ),
              if (effectiveMode != null)
                _HistoryDetailRow(
                  label: l10n.networkSyncHistoryEffectiveMode,
                  value: networkSyncModeLabel(effectiveMode),
                ),
              if (reconciliation != null)
                _HistoryDetailRow(
                  label: l10n.networkSyncHistoryReconciliation,
                  value: reconciliation,
                ),
              _HistoryDetailRow(
                label: l10n.status,
                value: entry.committed
                    ? l10n.networkSyncHistoryCommitted
                    : l10n.networkSyncHistoryNotCommitted,
              ),
              _HistoryDetailRow(
                label: l10n.networkSyncHistoryFinishedAt,
                value: formatNetworkDate(entry.finishedAt),
              ),
              if (entry.startedAt != null)
                _HistoryDetailRow(
                  label: l10n.networkSyncHistoryDuration,
                  value: l10n.networkSyncHistoryDurationValue(
                    (entry.durationMs / 1000).round(),
                  ),
                ),
              if (showCounters) ...[
                const SizedBox(height: AppConstants.spacingSm),
                Text(
                  l10n.networkSyncHistoryCounters,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: context.adaptiveTextTertiary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppConstants.spacingXs),
                Text(
                  l10n.networkSyncHistoryChanges(
                    entry.songsAdded,
                    entry.songsUpdated,
                    entry.songsRemoved,
                  ),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.adaptiveTextSecondary,
                  ),
                ),
                if (entry.songsFound > 0 || entry.songsProcessed > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      '${l10n.songsFound(entry.songsFound)} · '
                      '${l10n.networkSyncSongsCount(entry.songsProcessed)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                  ),
                if (entry.retryCount > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      l10n.networkSyncHistoryRetries(entry.retryCount),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                  ),
              ],
              if (failureCode != null && failureLabel != null) ...[
                const SizedBox(height: AppConstants.spacingMd),
                Text(
                  l10n.syncFailed(failureLabel),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFFE05252),
                  ),
                ),
              ],
              const SizedBox(height: AppConstants.spacingLg),
              Wrap(
                spacing: AppConstants.spacingSm,
                runSpacing: AppConstants.spacingSm,
                children: _buildActions(context, ref, failureCode, status),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildActions(
    BuildContext context,
    WidgetRef ref,
    NetworkSyncFailureCode? failureCode,
    NetworkSyncStatus status,
  ) {
    final actions = <Widget>[];
    void addOutlined(IconData icon, String label, VoidCallback onPressed) {
      actions.add(
        OutlinedButton.icon(
          onPressed: onPressed,
          icon: Icon(icon, size: 16),
          label: Text(label),
        ),
      );
    }

    void addFilled(IconData icon, String label, VoidCallback onPressed) {
      actions.add(
        FilledButton.icon(
          onPressed: onPressed,
          icon: Icon(icon, size: 16),
          label: Text(label),
        ),
      );
    }

    if (failureCode == NetworkSyncFailureCode.auth) {
      addFilled(
        LucideIcons.pencil,
        l10n.networkSyncActionUpdateCredentials,
        () => unawaited(_editCredentials(context, ref)),
      );
      addOutlined(
        LucideIcons.stethoscope,
        l10n.networkSyncActionTestConnection,
        () => unawaited(_openDiagnostics(context, ref)),
      );
    } else if (failureCode == NetworkSyncFailureCode.permissionDenied) {
      addFilled(
        LucideIcons.library,
        l10n.networkSyncActionCheckAccess,
        () => unawaited(_openBrowse(context)),
      );
      addOutlined(
        LucideIcons.stethoscope,
        l10n.networkSyncActionRunDiagnostics,
        () => unawaited(_openDiagnostics(context, ref)),
      );
    } else if (failureCode == NetworkSyncFailureCode.invalidResponse ||
        failureCode == NetworkSyncFailureCode.incompleteTraversal ||
        failureCode == NetworkSyncFailureCode.configurationChanged) {
      addFilled(
        LucideIcons.stethoscope,
        l10n.networkSyncActionRunDiagnostics,
        () => unawaited(_openDiagnostics(context, ref)),
      );
    } else if (failureCode == NetworkSyncFailureCode.storage) {
      addFilled(
        LucideIcons.hardDrive,
        l10n.networkSyncActionManageStorage,
        () => unawaited(_openStorage(context)),
      );
    } else if (failureCode == NetworkSyncFailureCode.emptyLibrary) {
      addFilled(
        LucideIcons.library,
        l10n.networkSyncActionReviewLibrary,
        () => unawaited(_openBrowse(context)),
      );
    } else if (failureCode == NetworkSyncFailureCode.interrupted ||
        failureCode == NetworkSyncFailureCode.unreachable ||
        failureCode == NetworkSyncFailureCode.timeout ||
        failureCode == NetworkSyncFailureCode.rateLimited ||
        failureCode == NetworkSyncFailureCode.serverError ||
        failureCode == NetworkSyncFailureCode.unknown ||
        status == NetworkSyncStatus.cancelled) {
      addFilled(
        LucideIcons.refreshCw,
        l10n.networkSyncActionRetrySync,
        () => unawaited(_retry(context, ref)),
      );
      if (failureCode == NetworkSyncFailureCode.unknown) {
        addOutlined(
          LucideIcons.stethoscope,
          l10n.networkSyncActionRunDiagnostics,
          () => unawaited(_openDiagnostics(context, ref)),
        );
      }
    }
    return actions;
  }
}

class _HistoryDetailRow extends StatelessWidget {
  const _HistoryDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.adaptiveTextTertiary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.adaptiveTextSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
