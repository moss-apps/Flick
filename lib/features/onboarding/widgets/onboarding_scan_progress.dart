import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/features/recap/widgets/replay_style.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/providers/music_folder_import_provider.dart';

/// Real scan counters replace the poster artwork; success draws a check once.
class OnboardingScanProgress extends StatefulWidget {
  const OnboardingScanProgress({
    super.key,
    required this.importState,
    required this.active,
    required this.foreground,
    required this.accent,
  });

  final MusicFolderImportState importState;
  final bool active;
  final Color foreground;
  final Color accent;

  @override
  State<OnboardingScanProgress> createState() => _OnboardingScanProgressState();
}

class _OnboardingScanProgressState extends State<OnboardingScanProgress>
    with SingleTickerProviderStateMixin {
  late final _completion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );

  bool get _completed =>
      widget.importState.status == MusicFolderImportStatus.imported ||
      widget.importState.status == MusicFolderImportStatus.empty;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateCompletion();
  }

  @override
  void didUpdateWidget(OnboardingScanProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateCompletion();
  }

  void _updateCompletion() {
    if (!_completed) {
      _completion.value = 0;
    } else if (!widget.active ||
        ReplayStyle.duration(context) == Duration.zero) {
      _completion.value = 1;
    } else if (!_completion.isAnimating && _completion.value == 0) {
      _completion.forward();
    }
  }

  @override
  void dispose() {
    _completion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.importState;
    // Artwork enrichment has its own work total, not a new song-scan total.
    final progress = state.scanProgress ?? state.progress;
    final l10n = context.l10n.englishForFilipino;
    final reducedMotion = ReplayStyle.duration(context) == Duration.zero;
    final knownTotal = progress != null && progress.totalFiles > 0;
    final fraction = _completed
        ? 1.0
        : knownTotal
        ? progress.progressFraction
        : null;
    final percent = fraction != null
        ? NumberFormat.percentPattern(l10n.localeName).format(fraction)
        : '—';
    final found = l10n.musicImportFound(progress?.songsFound ?? 0);
    final counter = knownTotal
        ? l10n.musicImportProcessed(
            progress.filesProcessed,
            progress.totalFiles,
          )
        : found;
    final textStyle = TextStyle(
      fontFamily: 'GoogleSansFlex',
      fontFamilyFallback: AppTheme.fontFamilyFallback,
      color: widget.foreground,
      fontSize: 15,
      fontWeight: FontWeight.w400,
      height: 1.4,
    );

    return Semantics(
      label: _completed ? l10n.scanComplete : l10n.scanProgress,
      value: _completed
          ? found
          : knownTotal
          ? '$percent, $counter, $found'
          : found,
      liveRegion: _completed,
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final diameter = math.min(
              constraints.maxWidth,
              math.max(
                (constraints.maxWidth * .65).clamp(180.0, 248.0).toDouble(),
                MediaQuery.textScalerOf(context).scale(36) * 3.6,
              ),
            );
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox.square(
                    dimension: diameter,
                    child: AnimatedBuilder(
                      animation: _completion,
                      builder: (context, _) {
                        final check = Curves.easeOutCubic.transform(
                          _completion.value,
                        );
                        return Stack(
                          fit: StackFit.expand,
                          children: [
                            TickerMode(
                              enabled: widget.active && !reducedMotion,
                              child: TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0, end: fraction ?? .25),
                                duration: ReplayStyle.duration(context),
                                curve: Curves.easeOutCubic,
                                builder: (context, value, _) =>
                                    CircularProgressIndicator(
                                      value: fraction == null && !reducedMotion
                                          ? null
                                          : value,
                                      color: widget.accent,
                                      backgroundColor: widget.foreground
                                          .withValues(alpha: .18),
                                      strokeWidth: 6,
                                      strokeCap: StrokeCap.round,
                                    ),
                              ),
                            ),
                            Center(
                              child: Opacity(
                                opacity: (1 - check * 3).clamp(0, 1),
                                child: Text(
                                  percent,
                                  style: textStyle.copyWith(
                                    fontSize: 36,
                                    fontWeight: FontWeight.w700,
                                    height: 1,
                                  ),
                                ),
                              ),
                            ),
                            if (_completed)
                              CustomPaint(
                                key: const ValueKey('onboarding-scan-check'),
                                painter: _CheckPainter(
                                  color: widget.accent,
                                  progress: ((check - .25) / .75).clamp(0, 1),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _completed ? found : counter,
                    textAlign: TextAlign.center,
                    style: textStyle.copyWith(
                      color: widget.foreground.withValues(alpha: .8),
                    ),
                  ),
                  if (knownTotal && !_completed) ...[
                    const SizedBox(height: 4),
                    Text(
                      found,
                      textAlign: TextAlign.center,
                      style: textStyle.copyWith(
                        color: widget.foreground.withValues(alpha: .8),
                      ),
                    ),
                  ],
                  if (progress?.availableTracks != null &&
                      progress!.availableTracks! > 0 &&
                      !_completed) ...[
                    const SizedBox(height: 4),
                    Text(
                      l10n.scanTracksAvailable(progress.availableTracks!),
                      textAlign: TextAlign.center,
                      style: textStyle.copyWith(
                        color: widget.foreground.withValues(alpha: .8),
                      ),
                    ),
                  ],
                  if (progress?.metadataTotal != null &&
                      progress!.metadataTotal! > 0 &&
                      !_completed) ...[
                    const SizedBox(height: 4),
                    Text(
                      l10n.scanMetadataProgress(
                        progress.metadataProcessed ?? 0,
                        progress.metadataTotal!,
                      ),
                      textAlign: TextAlign.center,
                      style: textStyle.copyWith(
                        color: widget.foreground.withValues(alpha: .8),
                      ),
                    ),
                  ],
                  if (progress?.cueTrackCount != null &&
                      progress!.cueTrackCount! > 0 &&
                      !_completed) ...[
                    const SizedBox(height: 4),
                    Text(
                      l10n.scanCueTracksFound(progress.cueTrackCount!),
                      textAlign: TextAlign.center,
                      style: textStyle.copyWith(
                        color: widget.foreground.withValues(alpha: .8),
                      ),
                    ),
                  ],
                  if (state.scanProgress != null && !_completed) ...[
                    const SizedBox(height: 8),
                    Text(
                      l10n.loadingArtwork,
                      textAlign: TextAlign.center,
                      style: textStyle,
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  const _CheckPainter({required this.color, required this.progress});

  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * .30, size.height * .50)
      ..lineTo(size.width * .44, size.height * .64)
      ..lineTo(size.width * .71, size.height * .35);
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * progress),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter oldDelegate) =>
      color != oldDelegate.color || progress != oldDelegate.progress;
}
