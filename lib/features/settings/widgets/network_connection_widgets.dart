import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/adaptive_color_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/settings_l10n.dart';
import '../../../services/network_connection/connection_result.dart';
import '../../../services/network_sync/failure.dart';
import 'network_sync_status.dart';

const Color networkConnectionWarningColor = Color(0xFFD4A030);
const Color networkConnectionErrorColor = Color(0xFFE05252);

String networkConnectionFailureText(
  NetworkConnectionResult? result, {
  String? fallback,
}) {
  if (result == null) return fallback ?? l10n.couldNotReachTheServer;
  final detail = result.detail?.trim();
  if (detail != null && detail.isNotEmpty) return detail;
  if (result.failureCode == null) return l10n.connectionOk;
  return networkSyncFailureLabel(result.failureCode!.name);
}

Color networkConnectionColor(
  BuildContext context,
  NetworkConnectionResult? result, {
  required bool checking,
}) {
  if (checking || result == null) return context.adaptiveTextTertiary;
  if (result.success) return AppColors.success;
  if (!result.reachable) return AppColors.error;
  return networkConnectionWarningColor;
}

String networkConnectionLabel(
  NetworkConnectionResult? result, {
  required bool checking,
}) {
  if (checking || result == null) return l10n.checking;
  if (result.success) return l10n.networkServerOnline;
  if (!result.reachable) return l10n.networkServerUnreachable;
  return l10n.networkServerNeedsAttention;
}

IconData networkConnectionIcon(
  NetworkConnectionResult? result, {
  required bool checking,
}) {
  if (checking || result == null) return LucideIcons.loaderCircle;
  if (result.success) return LucideIcons.wifi;
  if (!result.reachable) return LucideIcons.wifiOff;
  return LucideIcons.triangleAlert;
}

/// Compact connection health pill used on dashboard cards and headers.
class NetworkConnectionBadge extends StatelessWidget {
  const NetworkConnectionBadge({
    super.key,
    required this.result,
    this.checking = false,
  });

  final NetworkConnectionResult? result;
  final bool checking;

  @override
  Widget build(BuildContext context) {
    final color = networkConnectionColor(context, result, checking: checking);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppConstants.radiusRound),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (checking || result == null)
            SizedBox(
              width: 10,
              height: 10,
              child: CircularProgressIndicator(
                strokeWidth: 1.5,
                valueColor: AlwaysStoppedAnimation(color),
              ),
            )
          else
            Icon(
              networkConnectionIcon(result, checking: checking),
              size: 11,
              color: color,
            ),
          const SizedBox(width: 4),
          Text(
            networkConnectionLabel(result, checking: checking),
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

bool networkConnectionMatchesFailure(
  NetworkConnectionResult result,
  NetworkSyncFailureCode code,
) => result.failureCode == code;

String formatNetworkDate(DateTime date) {
  final local = date.toLocal();
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  return '${local.year}-$month-$day ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}

String formatNetworkBytes(int bytes) {
  if (bytes < 1024) return l10n.kb((bytes / 1024).toStringAsFixed(1));
  if (bytes < 1024 * 1024) {
    return l10n.kb((bytes / 1024).toStringAsFixed(1));
  }
  if (bytes < 1024 * 1024 * 1024) {
    return l10n.mb((bytes / (1024 * 1024)).toStringAsFixed(1));
  }
  return l10n.gb((bytes / (1024 * 1024 * 1024)).toStringAsFixed(2));
}

String formatDownloadProgressText({
  required int receivedBytes,
  required int totalBytes,
}) {
  if (totalBytes <= 0) return l10n.downloadInProgress;
  final received = receivedBytes.clamp(0, totalBytes);
  final percent = (received * 100) ~/ totalBytes;
  return '${l10n.downloadInProgress} · $percent% · '
      '${formatNetworkBytes(received)} / ${formatNetworkBytes(totalBytes)}';
}
