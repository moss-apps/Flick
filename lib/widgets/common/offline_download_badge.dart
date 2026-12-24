import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/theme/adaptive_color_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../data/database.dart';
import '../../l10n/english_l10n.dart';
import '../../models/song.dart';
import '../../providers/offline_download_provider.dart';

/// Compact permanent-download indicator for a network track.
///
/// Reads the shared offline snapshot keyed by `(remoteServerId, remoteId)`, so
/// screen-owned [Song] snapshots never go stale and dense lists never issue
/// per-row Isar queries. Temporary streaming cache tracks show nothing.
class OfflineDownloadBadge extends ConsumerWidget {
  const OfflineDownloadBadge({
    super.key,
    required this.song,
    this.iconSize = 14,
    this.onDarkBackground = false,
    this.enabled = true,
    this.iconOnly = true,
  });

  final Song song;
  final double iconSize;
  final bool onDarkBackground;
  final bool enabled;
  final bool iconOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!enabled) return const SizedBox.shrink();
    final key = offlineKeyForSong(song);
    if (key == null) return const SizedBox.shrink();
    final badge = ref.watch(offlineBadgeStateProvider(key));
    if (badge.status == OfflineBadgeStatus.none) {
      return const SizedBox.shrink();
    }
    final l = context.l10n;
    final baseLabel = switch (badge.status) {
      OfflineBadgeStatus.queued => l.downloadQueued,
      OfflineBadgeStatus.downloading => l.downloadInProgress,
      OfflineBadgeStatus.downloaded => l.librarySourceDownloaded,
      OfflineBadgeStatus.updateAvailable => l.offlineUpdateAvailable,
      OfflineBadgeStatus.sourceMissing => l.offlineServerCopyMissing,
      OfflineBadgeStatus.storageUnavailable => l.offlineStorageUnavailable,
      OfflineBadgeStatus.none => '',
    };
    final label =
        badge.status == OfflineBadgeStatus.downloading && badge.percent != null
        ? '$baseLabel (${badge.percent}%)'
        : baseLabel;
    final color = switch (badge.status) {
      OfflineBadgeStatus.downloaded => AppColors.success,
      OfflineBadgeStatus.updateAvailable => AppColors.milestoneGold,
      OfflineBadgeStatus.sourceMissing ||
      OfflineBadgeStatus.storageUnavailable => AppColors.error,
      _ => onDarkBackground ? Colors.white70 : context.adaptiveTextSecondary,
    };
    final Widget icon = switch (badge.status) {
      OfflineBadgeStatus.queued => Icon(
        LucideIcons.clock,
        size: iconSize,
        color: color,
      ),
      OfflineBadgeStatus.downloading => SizedBox(
        width: iconSize,
        height: iconSize,
        child: CircularProgressIndicator(
          value: badge.percent == null ? null : badge.percent! / 100,
          strokeWidth: 1.8,
          color: color,
          backgroundColor: color.withValues(alpha: 0.2),
        ),
      ),
      OfflineBadgeStatus.downloaded => Icon(
        LucideIcons.circleCheck,
        size: iconSize,
        color: color,
      ),
      OfflineBadgeStatus.updateAvailable => Icon(
        LucideIcons.refreshCw,
        size: iconSize,
        color: color,
      ),
      OfflineBadgeStatus.sourceMissing => Icon(
        LucideIcons.alertTriangle,
        size: iconSize,
        color: color,
      ),
      OfflineBadgeStatus.storageUnavailable => Icon(
        LucideIcons.hardDrive,
        size: iconSize,
        color: color,
      ),
      OfflineBadgeStatus.none => const SizedBox.shrink(),
    };
    final content = iconOnly
        ? icon
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon,
              const SizedBox(width: 4),
              Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: color),
              ),
            ],
          );
    return Semantics(
      label: label,
      container: true,
      child: Tooltip(message: label, child: content),
    );
  }
}

/// Compact "X of Y downloaded" summary for an album or playlist.
///
/// Uses the same watched offline maps as the per-track badge, so no per-row
/// database query is issued while scrolling.
class OfflineDownloadSummaryLabel extends ConsumerWidget {
  const OfflineDownloadSummaryLabel({super.key, required this.songs});

  final List<Song> songs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows =
        ref.watch(offlineDownloadRowsProvider).value ??
        const <String, OfflineDownloadEntity>{};
    final jobs =
        ref.watch(offlineDownloadJobsProvider).value ??
        const <String, OfflineDownloadJobEntity>{};
    final summary = summarizeOfflineSongs(songs, rows, jobs);
    final interesting =
        summary.downloaded > 0 ||
        summary.active > 0 ||
        summary.hasUpdates ||
        summary.hasMissingSource ||
        summary.hasUnavailable;
    if (summary.total == 0 || !interesting) return const SizedBox.shrink();
    final l10n = context.l10n;
    final label = l10n.offlineDownloadedOfTotal(
      summary.downloaded,
      summary.total,
    );
    return Semantics(
      label: label,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            summary.isComplete ? LucideIcons.circleCheck : LucideIcons.download,
            size: 14,
            color: summary.isComplete
                ? AppColors.success
                : context.adaptiveTextTertiary,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.adaptiveTextTertiary,
            ),
          ),
        ],
      ),
    );
  }
}
