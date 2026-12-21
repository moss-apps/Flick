import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/adaptive_color_provider.dart';
import '../../../core/theme/flick_outline.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/database.dart';
import '../../../l10n/settings_l10n.dart';
import '../../../providers/network_sync_provider.dart';
import '../../../services/network_sync/failure.dart';
import 'network_sync_status.dart';
import '../screens/network_server_edit_screen.dart';

Future<void> showNetworkSyncDetailsSheet(
  BuildContext context, {
  required NetworkServerEntity server,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _NetworkSyncDetailsSheet(server: server),
  );
}

class _NetworkSyncDetailsSheet extends ConsumerWidget {
  const _NetworkSyncDetailsSheet({required this.server});

  final NetworkServerEntity server;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final job = ref.watch(
      networkSyncProvider.select((state) => state.jobFor(server.id)),
    );
    final coordinator = ref.read(networkSyncProvider.notifier);
    final status = job?.status;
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
                      l10n.networkSyncDetails,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: context.adaptiveTextPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (status != null) NetworkSyncStatusChip(status: status),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(LucideIcons.x, size: 18),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spacingSm),
              _DetailRow(
                label: l10n.networkSyncServerLabel,
                value: server.label,
              ),
              Text(
                server.baseUrl,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.adaptiveTextTertiary,
                ),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              if (job == null)
                Text(
                  l10n.neverSynced,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.adaptiveTextSecondary,
                  ),
                )
              else ...[
                NetworkSyncProgressSummary(job: job),
                const SizedBox(height: AppConstants.spacingMd),
                _DetailRow(
                  label: l10n.networkSyncMode,
                  value: networkSyncModeLabel(job.mode),
                ),
                _DetailRow(
                  label: l10n.networkSyncStage,
                  value: networkSyncStageLabel(job.stage),
                ),
                _DetailRow(
                  label: l10n.networkSyncLastAttempt,
                  value: _formatDate(job.finishedAt ?? job.updatedAt ?? job.queuedAt),
                ),
                if (job.songsFound > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: AppConstants.spacingXs),
                    child: Text(
                      l10n.songsFound(job.songsFound),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                  ),
                if (job.failureCode != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppConstants.spacingSm),
                    child: Text(
                      NetworkSyncFailureCode.parse(job.failureCode) ==
                              NetworkSyncFailureCode.auth
                          ? l10n.credentialsRejectedByReEnterThe(server.label)
                          : l10n.syncFailed(
                              networkSyncFailureLabel(job.failureCode),
                            ),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: const Color(0xFFE05252),
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: AppConstants.spacingLg),
              Wrap(
                spacing: AppConstants.spacingSm,
                runSpacing: AppConstants.spacingSm,
                children: [
                  if (job != null && job.canCancel)
                    OutlinedButton.icon(
                      onPressed: () => coordinator.cancel(server.id),
                      icon: const Icon(LucideIcons.x, size: 16),
                      label: Text(l10n.cancel),
                    ),
                  if (job != null && !job.status.isActive)
                    FilledButton.icon(
                      onPressed: () => coordinator.retry(server.id),
                      icon: const Icon(LucideIcons.refreshCw, size: 16),
                      label: Text(l10n.retry),
                    ),
                  if (job == null || !job.status.isActive)
                    OutlinedButton.icon(
                      onPressed: () => coordinator.enqueue(server.id),
                      icon: const Icon(LucideIcons.download, size: 16),
                      label: Text(l10n.syncNow),
                    ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push<bool>(
                        MaterialPageRoute(
                          builder: (_) =>
                              NetworkServerEditScreen(server: server),
                        ),
                      );
                    },
                    icon: const Icon(LucideIcons.pencil, size: 16),
                    label: Text(
                      job != null &&
                              NetworkSyncFailureCode.parse(job.failureCode) ==
                                  NetworkSyncFailureCode.auth
                          ? l10n.englishForFilipino.fix
                          : l10n.editCredentials,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '${local.year}-$month-$day ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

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
