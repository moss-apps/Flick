import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/adaptive_color_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../services/network_sync/failure.dart';
import '../../../services/network_sync/network_sync_models.dart';
import '../../../l10n/settings_l10n.dart';

String networkSyncStatusLabel(NetworkSyncStatus status) => switch (status) {
  NetworkSyncStatus.queued => l10n.networkSyncQueued,
  NetworkSyncStatus.running => l10n.networkSyncRunning,
  NetworkSyncStatus.success => l10n.networkSyncSuccess,
  NetworkSyncStatus.partial => l10n.networkSyncPartial,
  NetworkSyncStatus.failed => l10n.networkSyncFailed,
  NetworkSyncStatus.cancelled => l10n.networkSyncCancelled,
};

String networkSyncStageLabel(NetworkSyncStage stage) => switch (stage) {
  NetworkSyncStage.connecting => l10n.networkSyncStageConnecting,
  NetworkSyncStage.authenticating => l10n.networkSyncStageAuthenticating,
  NetworkSyncStage.discovering => l10n.networkSyncStageDiscovering,
  NetworkSyncStage.fetchingTracks => l10n.networkSyncStageFetchingTracks,
  NetworkSyncStage.fetchingPlaylists => l10n.networkSyncStageFetchingPlaylists,
  NetworkSyncStage.reconciling => l10n.networkSyncStageReconciling,
  NetworkSyncStage.finalizing => l10n.networkSyncStageFinalizing,
};

String networkSyncModeLabel(NetworkSyncMode mode) => switch (mode) {
  NetworkSyncMode.automatic => l10n.networkSyncModeAutomatic,
  NetworkSyncMode.full => l10n.networkSyncModeFull,
  NetworkSyncMode.incremental => l10n.networkSyncModeIncremental,
  NetworkSyncMode.playlistsOnly => l10n.networkSyncModePlaylistsOnly,
};

String networkSyncTriggerLabel(NetworkSyncTrigger trigger) => switch (trigger) {
  NetworkSyncTrigger.manual => l10n.networkSyncTriggerManual,
  NetworkSyncTrigger.scheduled => l10n.networkSyncTriggerScheduled,
  NetworkSyncTrigger.retry => l10n.networkSyncTriggerRetry,
  NetworkSyncTrigger.syncAll => l10n.networkSyncTriggerSyncAll,
  NetworkSyncTrigger.scopeChange => l10n.networkSyncTriggerScopeChange,
};

String? networkSyncReconciliationLabel(String? value) => switch (value) {
  'authoritativeInventory' => l10n.networkSyncReconciliationAuthoritative,
  'delta' => l10n.networkSyncReconciliationDelta,
  'unchanged' => l10n.networkSyncReconciliationUnchanged,
  _ => null,
};

String networkSyncFailureLabel(String? codeName) {
  final code = NetworkSyncFailureCode.parse(codeName);
  return switch (code) {
    NetworkSyncFailureCode.auth => l10n.networkSyncFailureAuth,
    NetworkSyncFailureCode.permissionDenied =>
      l10n.networkSyncFailurePermissionDenied,
    NetworkSyncFailureCode.unreachable => l10n.networkSyncFailureUnreachable,
    NetworkSyncFailureCode.timeout => l10n.networkSyncFailureTimeout,
    NetworkSyncFailureCode.rateLimited => l10n.networkSyncFailureRateLimited,
    NetworkSyncFailureCode.serverError => l10n.networkSyncFailureServerError,
    NetworkSyncFailureCode.invalidResponse =>
      l10n.networkSyncFailureInvalidResponse,
    NetworkSyncFailureCode.incompleteTraversal =>
      l10n.networkSyncFailureIncomplete,
    NetworkSyncFailureCode.storage => l10n.networkSyncFailureStorage,
    NetworkSyncFailureCode.configurationChanged =>
      l10n.networkSyncFailureConfigurationChanged,
    NetworkSyncFailureCode.interrupted => l10n.networkSyncFailureInterrupted,
    NetworkSyncFailureCode.emptyLibrary => l10n.networkSyncFailureEmptyLibrary,
    NetworkSyncFailureCode.unknown => l10n.networkSyncFailureUnknown,
  };
}

Color networkSyncStatusColor(BuildContext context, NetworkSyncStatus status) {
  return switch (status) {
    NetworkSyncStatus.queued => context.adaptiveTextTertiary,
    NetworkSyncStatus.running => context.adaptiveAccent,
    NetworkSyncStatus.success => AppColors.accent,
    NetworkSyncStatus.partial => const Color(0xFFE0A030),
    NetworkSyncStatus.failed => const Color(0xFFE05252),
    NetworkSyncStatus.cancelled => context.adaptiveTextTertiary,
  };
}

IconData networkSyncStatusIcon(NetworkSyncStatus status) => switch (status) {
  NetworkSyncStatus.queued => LucideIcons.clock,
  NetworkSyncStatus.running => LucideIcons.refreshCw,
  NetworkSyncStatus.success => LucideIcons.checkCircle2,
  NetworkSyncStatus.partial => LucideIcons.alertCircle,
  NetworkSyncStatus.failed => LucideIcons.xCircle,
  NetworkSyncStatus.cancelled => LucideIcons.ban,
};

class NetworkSyncStatusChip extends StatelessWidget {
  const NetworkSyncStatusChip({super.key, required this.status});

  final NetworkSyncStatus status;

  @override
  Widget build(BuildContext context) {
    final color = networkSyncStatusColor(context, status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppConstants.radiusXs),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(networkSyncStatusIcon(status), size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            networkSyncStatusLabel(status),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact inline progress summary used both in the Settings row and the
/// floating overlay card. Unknown totals render an indeterminate bar.
class NetworkSyncProgressSummary extends StatelessWidget {
  const NetworkSyncProgressSummary({
    super.key,
    required this.job,
    this.compact = false,
  });

  final NetworkSyncJobSnapshot job;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final accent = context.adaptiveAccent;
    final total = job.totalItems;
    final processed = job.itemsProcessed;
    final showCount = job.status == NetworkSyncStatus.running && total > 0;
    final stageText = job.status == NetworkSyncStatus.running
        ? networkSyncStageLabel(job.stage)
        : job.status == NetworkSyncStatus.queued
        ? l10n.networkSyncQueued
        : networkSyncStatusLabel(job.status);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (job.status == NetworkSyncStatus.running)
              SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(
                  strokeWidth: 1.5,
                  valueColor: AlwaysStoppedAnimation(accent),
                ),
              )
            else
              Icon(
                networkSyncStatusIcon(job.status),
                size: 13,
                color: networkSyncStatusColor(context, job.status),
              ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                stageText,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: job.status == NetworkSyncStatus.running
                      ? accent
                      : context.adaptiveTextSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (showCount)
              Text(
                l10n.networkSyncProgressCount(processed, total),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.adaptiveTextTertiary,
                ),
              )
            else if (job.status == NetworkSyncStatus.running && processed > 0)
              Text(
                l10n.networkSyncItemsProcessed(processed),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.adaptiveTextTertiary,
                ),
              ),
          ],
        ),
        if (job.currentItem != null && job.currentItem!.isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            job.currentItem!,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.adaptiveTextTertiary,
            ),
          ),
        ],
        if (job.status == NetworkSyncStatus.running) ...[
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppConstants.radiusRound),
            child: LinearProgressIndicator(
              value: total > 0
                  ? (processed / total).clamp(0.0, 1.0).toDouble()
                  : null,
              minHeight: compact ? 3 : 4,
              backgroundColor: AppColors.glassBackground,
              valueColor: AlwaysStoppedAnimation(accent),
            ),
          ),
        ],
        if (job.songsProcessed > 0) ...[
          const SizedBox(height: 4),
          Text(
            l10n.networkSyncSongsCount(job.songsProcessed),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.adaptiveTextTertiary,
            ),
          ),
        ],
      ],
    );
  }
}
