import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/services/library_scanner_service.dart';
import 'package:flick/services/scan_session_controller.dart';
import 'package:flick/widgets/common/vinyl_record.dart';

/// Full-screen scan/preload progress surface shared by Library Settings and
/// folder import flows. Owns only presentation state (vinyl spin, elapsed
/// timer); stream/session ownership stays with the caller.
class ScanProgressDashboard extends StatefulWidget {
  const ScanProgressDashboard({
    super.key,
    required this.progress,
    required this.folderName,
    required this.onMinimize,
    required this.onCancel,
  });

  final ScanProgress? progress;
  final String folderName;
  final VoidCallback onMinimize;
  final VoidCallback onCancel;

  @override
  State<ScanProgressDashboard> createState() => _ScanProgressDashboardState();
}

class _ScanProgressDashboardState extends State<ScanProgressDashboard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _vinylController;
  final Stopwatch _stopwatch = Stopwatch();
  Timer? _elapsedTimer;
  final ValueNotifier<Duration> _elapsedNotifier = ValueNotifier(Duration.zero);

  @override
  void initState() {
    super.initState();
    _vinylController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat();
    _stopwatch.start();
    _elapsedTimer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      _elapsedNotifier.value = _stopwatch.elapsed;
    });
  }

  @override
  void dispose() {
    _elapsedTimer?.cancel();
    _elapsedNotifier.dispose();
    _stopwatch.stop();
    _vinylController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final progress = widget.progress;
    final folderName = widget.folderName;
    final fraction = progress?.progressFraction ?? 0;
    final bgRunning = progress?.backgroundTasksRunning ?? false;
    final displayFraction = bgRunning ? 1.0 : fraction;
    final totalFiles = progress?.totalFiles ?? 0;
    final loadingArtwork = progress?.phase == 'Loading artwork';
    final enrichmentRunning =
        !loadingArtwork && (progress?.isEnrichmentRunning ?? false);
    final tracksAvailable = progress?.tracksAvailable ?? 0;
    // Every file is accounted for but the stream has not sent its completion
    // event yet: keep telling the user something is still happening.
    final finishingUp =
        !bgRunning &&
        !loadingArtwork &&
        totalFiles > 0 &&
        (progress?.filesProcessed ?? 0) >= totalFiles &&
        progress?.isComplete != true;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingXl,
        vertical: AppConstants.spacingLg,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 200,
                  height: 200,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size(200, 200),
                        painter: _ProgressRingPainter(
                          fraction: displayFraction,
                        ),
                      ),
                      AnimatedBuilder(
                        animation: _vinylController,
                        builder: (context, child) {
                          return Transform.rotate(
                            angle: _vinylController.value * 2 * math.pi,
                            child: child,
                          );
                        },
                        child: const VinylRecord(size: 120),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppConstants.spacingXl),
                Text(
                  progress?.currentFolder ?? folderName,
                  style: const TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppConstants.spacingSm),
                _buildPhaseRow(
                  l10n,
                  finishingUp
                      ? l10n.finishingUp
                      : loadingArtwork
                      ? l10n.loadingArtwork2
                      : enrichmentRunning
                      ? l10n.finishingMetadataEnrichment
                      : progress?.phase,
                  bgRunning,
                ),
                const SizedBox(height: AppConstants.spacingLg),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppConstants.radiusRound),
                  child: LinearProgressIndicator(
                    value: totalFiles > 0 ? displayFraction : null,
                    backgroundColor: AppColors.glassBackground,
                    valueColor: const AlwaysStoppedAnimation(AppColors.accent),
                    minHeight: 6,
                  ),
                ),
                const SizedBox(height: AppConstants.spacingXs),
                Text(
                  loadingArtwork
                      ? totalFiles > 0
                            ? l10n.covers(
                                progress?.filesProcessed ?? 0,
                                totalFiles,
                              )
                            : l10n.loadingArtwork2
                      : totalFiles > 0
                      ? l10n.files(progress?.filesProcessed ?? 0, totalFiles)
                      : (progress?.filesProcessed ?? 0) > 0
                      ? l10n.filesChecked(progress!.filesProcessed)
                      : l10n.countingFiles,
                  style: const TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontSize: 12,
                    color: AppColors.textTertiary,
                  ),
                ),
                if (tracksAvailable > 0) ...[
                  const SizedBox(height: AppConstants.spacingXs),
                  Text(
                    loadingArtwork || enrichmentRunning
                        ? l10n.scanTracksAvailableEnriching(tracksAvailable)
                        : l10n.scanTracksAvailable(tracksAvailable),
                    key: const ValueKey('scan-tracks-available'),
                    style: const TextStyle(
                      fontFamily: 'GoogleSansFlex',
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                if (progress?.metadataTotal != null &&
                    progress!.metadataTotal! > 0) ...[
                  const SizedBox(height: AppConstants.spacingXs),
                  Text(
                    l10n.scanMetadataProgress(
                      progress.metadataProcessed ?? 0,
                      progress.metadataTotal!,
                    ),
                    key: const ValueKey('scan-metadata-progress'),
                    style: const TextStyle(
                      fontFamily: 'GoogleSansFlex',
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                if (progress?.cueTrackCount != null &&
                    progress!.cueTrackCount! > 0) ...[
                  const SizedBox(height: AppConstants.spacingXs),
                  Text(
                    l10n.scanCueTracksFound(progress.cueTrackCount!),
                    key: const ValueKey('scan-cue-tracks'),
                    style: const TextStyle(
                      fontFamily: 'GoogleSansFlex',
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                if (progress?.folders != null &&
                    progress!.folders!.length > 1) ...[
                  const SizedBox(height: AppConstants.spacingMd),
                  Text(
                    l10n.folderOf(
                      progress.foldersCompleted ?? 0,
                      progress.foldersTotal ?? progress.folders!.length,
                    ),
                    style: const TextStyle(
                      fontFamily: 'GoogleSansFlex',
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppConstants.spacingSm),
                  ...progress.folders!.map(
                    (folder) => _buildFolderProgressRow(l10n, folder),
                  ),
                ],
                const SizedBox(height: AppConstants.spacingLg),
                _buildStatRow(context, [
                  _buildScanStat(
                    l10n.newLabel,
                    '${progress?.newSongs ?? 0}',
                    LucideIcons.plus,
                  ),
                  _buildScanStat(
                    l10n.mod,
                    '${progress?.modifiedSongs ?? 0}',
                    LucideIcons.refreshCw,
                  ),
                  _buildScanStat(
                    l10n.del,
                    '${progress?.deletedSongs ?? 0}',
                    LucideIcons.trash2,
                  ),
                ]),
                const SizedBox(height: AppConstants.spacingMd),
                ValueListenableBuilder<Duration>(
                  valueListenable: _elapsedNotifier,
                  builder: (context, elapsed, _) {
                    return _buildStatRow(context, [
                      _buildScanStat(
                        l10n.time,
                        _formatDuration(elapsed),
                        LucideIcons.timer,
                      ),
                      _buildScanStat(
                        l10n.rate,
                        _formatRate(progress?.filesProcessed ?? 0, elapsed),
                        LucideIcons.gauge,
                      ),
                      _buildScanStat(
                        l10n.engine,
                        progress?.scanEngine ?? '—',
                        LucideIcons.cpu,
                      ),
                    ]);
                  },
                ),
                const SizedBox(height: AppConstants.spacingXl),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: widget.onMinimize,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.textSecondary,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text(
                          l10n.minimize,
                          style: const TextStyle(
                            fontFamily: 'GoogleSansFlex',
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppConstants.spacingMd),
                    Expanded(
                      child: TextButton(
                        onPressed: () {
                          if (loadingArtwork &&
                              ScanSessionController
                                  .instance
                                  .postProcessing
                                  .value) {
                            // Covers keep resolving in the background; just
                            // stop waiting on them.
                            ScanSessionController.instance.requestSkip();
                            return;
                          }
                          widget.onCancel();
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.textSecondary,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text(
                          loadingArtwork &&
                                  ScanSessionController
                                      .instance
                                      .postProcessing
                                      .value
                              ? l10n.skip
                              : l10n.cancel,
                          style: const TextStyle(
                            fontFamily: 'GoogleSansFlex',
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFolderProgressRow(
    AppLocalizations l10n,
    FolderScanProgress folder,
  ) {
    final status = folder.unavailable
        ? l10n.unavailable2
        : folder.totalFiles > 0
        ? '${folder.filesProcessed}/${folder.totalFiles}'
        : folder.isComplete
        ? l10n.done
        : l10n.checking;

    return Padding(
      padding: const EdgeInsets.only(top: AppConstants.spacingXs),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              folder.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'GoogleSansFlex',
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: AppConstants.spacingSm),
          Expanded(
            flex: 4,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppConstants.radiusRound),
              child: LinearProgressIndicator(
                value: folder.totalFiles > 0 ? folder.progressFraction : null,
                backgroundColor: AppColors.glassBackground,
                valueColor: const AlwaysStoppedAnimation(AppColors.accent),
                minHeight: 4,
              ),
            ),
          ),
          const SizedBox(width: AppConstants.spacingSm),
          SizedBox(
            width: 76,
            child: Text(
              status,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontFamily: 'GoogleSansFlex',
                fontSize: 11,
                color: AppColors.textTertiary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhaseRow(AppLocalizations l10n, String? phase, bool bgRunning) {
    final text = bgRunning
        ? l10n.finishingMetadataEnrichment
        : (phase ?? l10n.initializing);
    if (bgRunning) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(
              strokeWidth: 1.5,
              valueColor: AlwaysStoppedAnimation(AppColors.accent),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              fontFamily: 'GoogleSansFlex',
              fontSize: 13,
              color: AppColors.accent,
            ),
          ),
        ],
      );
    }
    return AnimatedBuilder(
      animation: _vinylController,
      builder: (context, _) {
        final v = _vinylController.value;
        final pulse = v < 0.5 ? v * 2 : 2 - v * 2;
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Opacity(
              opacity: 0.3 + 0.7 * pulse,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              text,
              style: const TextStyle(
                fontFamily: 'GoogleSansFlex',
                fontSize: 13,
                color: AppColors.accent,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatRow(BuildContext context, List<Widget> stats) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      decoration: BoxDecoration(
        color: AppColors.glassBackground,
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        border: Border.all(
          color: context.flickOutlineColor(AppColors.glassBorder),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (int i = 0; i < stats.length; i++) ...[
            if (i > 0)
              Container(width: 1, height: 40, color: AppColors.glassBorder),
            stats[i],
          ],
        ],
      ),
    );
  }

  Widget _buildScanStat(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: AppColors.textSecondary, size: 20),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'GoogleSansFlex',
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'GoogleSansFlex',
            fontSize: 12,
            color: AppColors.textTertiary,
          ),
        ),
      ],
    );
  }

  String _formatDuration(Duration d) {
    if (d.inMinutes > 0) {
      return '${d.inMinutes}:${(d.inSeconds.remainder(60)).toString().padLeft(2, '0')}';
    }
    return '${d.inSeconds}s';
  }

  String _formatRate(int count, Duration elapsed) {
    final secs = elapsed.inSeconds;
    if (secs < 1) return '—';
    final rate = count / secs;
    return rate < 10 ? '${rate.toStringAsFixed(1)}/s' : '${rate.round()}/s';
  }
}

/// Shown when a scan cannot read its folder(s); existing songs stay listed.
class ScanUnavailableState extends StatelessWidget {
  const ScanUnavailableState({
    super.key,
    required this.progress,
    required this.folderName,
    required this.onDone,
  });

  final ScanProgress progress;
  final String folderName;
  final VoidCallback onDone;

  List<(String, String)> _unavailableFolders(AppLocalizations l10n) {
    final folders = progress.folders;
    if (folders != null) {
      return [
        for (final folder in folders)
          if (folder.unavailable)
            (
              folder.displayName,
              folder.unavailableMessage ??
                  folder.issue?.message ??
                  _disconnectedScanMessage(l10n, folder.displayName),
            ),
      ];
    }
    final name = progress.currentFolder ?? folderName;
    return [
      (
        name,
        progress.unavailableMessage ??
            progress.primaryIssue?.message ??
            _disconnectedScanMessage(l10n, name),
      ),
    ];
  }

  String _disconnectedScanMessage(AppLocalizations l10n, String name) =>
      '${l10n.usbStorageNotConnected}\n'
      '${l10n.isOfflineRetainedSongsStillListed(name)}';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.spacingXl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              LucideIcons.folderOpen,
              size: 64,
              color: AppColors.textTertiary,
            ),
            const SizedBox(height: AppConstants.spacingLg),
            Text(
              l10n.unavailable2,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'GoogleSansFlex',
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            for (final (name, message) in _unavailableFolders(l10n))
              Padding(
                padding: const EdgeInsets.only(top: AppConstants.spacingMd),
                child: Column(
                  children: [
                    Text(
                      name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: AppConstants.spacingXs),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'GoogleSansFlex',
                        fontSize: 13,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppConstants.spacingXl),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onDone,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  ),
                ),
                child: Text(
                  l10n.done,
                  style: const TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  final double fraction;

  _ProgressRingPainter({required this.fraction});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 8;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, paint..color = AppColors.glassBorder);

    if (fraction > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        fraction * 2 * math.pi,
        false,
        paint..color = AppColors.accent,
      );
    }
  }

  @override
  bool shouldRepaint(_ProgressRingPainter old) => old.fraction != fraction;
}
