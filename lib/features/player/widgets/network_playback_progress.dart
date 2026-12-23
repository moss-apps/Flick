import 'package:flutter/material.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/utils/responsive.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/services/remote_source_service.dart';

/// Player-side indicator for network fallback downloads and stream startup.
///
/// Offline download queue progress deliberately never uses this widget: it is
/// driven only by playback's own transfer notifier and loading state.
class NetworkPlaybackProgress extends StatelessWidget {
  final PlayerService playerService;
  final bool compact;

  const NetworkPlaybackProgress({
    super.key,
    required this.playerService,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ValueListenableBuilder<double?>(
        valueListenable: RemoteSourceService.instance.downloadProgressNotifier,
        builder: (context, progress, _) {
          return ValueListenableBuilder<bool>(
            valueListenable: playerService.isNetworkLoadingNotifier,
            builder: (context, loading, _) {
              if (progress == null && !loading) {
                return const SizedBox.shrink();
              }
              final percent = progress == null
                  ? null
                  : (progress.clamp(0.0, 1.0) * 100).round();
              return Padding(
                padding: EdgeInsets.only(
                  top: compact ? 2 : 6,
                  bottom: compact ? 2 : 8,
                  left: compact ? 0 : 4,
                  right: compact ? 0 : 4,
                ),
                child: Semantics(
                  container: true,
                  label: context.l10n.downloadInProgress,
                  value: percent == null ? null : '$percent%',
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LinearProgressIndicator(
                        value: progress,
                        minHeight: compact ? 2 : 3,
                        backgroundColor: AppColors.glassBorder,
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      if (!compact && percent != null) ...[
                        const SizedBox(height: 5),
                        Text(
                          '${context.l10n.downloadInProgress} · $percent%',
                          style: TextStyle(
                            fontFamily: 'GoogleSansFlex',
                            fontSize: context.responsiveText(11.0),
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
