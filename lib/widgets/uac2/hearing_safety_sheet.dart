import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flick/core/utils/volume_curve.dart';
import 'package:flick/l10n/english_l10n.dart';
import 'package:flick/models/volume_safety_notice.dart';
import 'package:flick/widgets/common/glass_bottom_sheet.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// One-time glass sheet explaining that a newly connected wired output made
/// Flick lower the playback level for hearing safety.
class HearingSafetySheet extends StatelessWidget {
  const HearingSafetySheet({super.key, required this.notice});

  final VolumeSafetyNotice notice;

  static Future<void> show(BuildContext context, VolumeSafetyNotice notice) {
    return showModalBottomSheet<void>(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (_) => HearingSafetySheet(notice: notice),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final percent = (notice.targetVolume * 100).round();
    final db = notice.usesSoftwareCurve
        ? formatSoftwareVolumeDb(notice.targetVolume)
        : null;
    final body = db == null
        ? l10n.hearingSafetyBodyPercent(percent)
        : l10n.hearingSafetyBodyPercentDb(percent, db);

    return AppBottomSheetSurface(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.spacingLg,
        AppConstants.spacingSm,
        AppConstants.spacingLg,
        AppConstants.spacingLg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.textTertiary,
              borderRadius: BorderRadius.circular(AppConstants.radiusRound),
            ),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          _HearingSafetyArt(reduceMotion: reduceMotion),
          const SizedBox(height: AppConstants.spacingSm),
          ExcludeSemantics(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(
                begin: notice.previousVolume,
                end: notice.targetVolume,
              ),
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => Text(
                '${(value * 100).round()}%',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          if (db != null) ...[
            const SizedBox(height: AppConstants.spacingXs),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(AppConstants.radiusRound),
                border: Border.all(
                  color: context.flickOutlineColor(AppColors.glassBorder),
                ),
              ),
              child: Text(
                '$db dB',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
          const SizedBox(height: AppConstants.spacingMd),
          Semantics(
            header: true,
            child: Text(
              l10n.hearingSafetyTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spacingXs),
          Text(
            body,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.background,
                padding: const EdgeInsets.symmetric(
                  vertical: AppConstants.spacingSm,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                ),
              ),
              child: Text(l10n.hearingSafetyGotIt),
            ),
          ),
        ],
      ),
    );
  }
}

class _HearingSafetyArt extends StatefulWidget {
  const _HearingSafetyArt({required this.reduceMotion});

  final bool reduceMotion;

  @override
  State<_HearingSafetyArt> createState() => _HearingSafetyArtState();
}

class _HearingSafetyArtState extends State<_HearingSafetyArt>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void initState() {
    super.initState();
    if (!widget.reduceMotion) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant _HearingSafetyArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = widget.reduceMotion;
    return SizedBox(
      width: 132,
      height: 132,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final progress = reduceMotion ? 0.35 : _controller.value;
          return CustomPaint(
            painter: _HearingSafetyWavesPainter(progress: progress),
            child: Center(
              child: Transform.scale(
                scale: reduceMotion
                    ? 1.0
                    : 1.0 + 0.02 * math.sin(progress * math.pi * 2),
                child: child,
              ),
            ),
          );
        },
        child: Container(
          width: 92,
          height: 92,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.accent.withValues(alpha: 0.08),
            border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
          ),
          child: const Icon(LucideIcons.ear, size: 44, color: AppColors.accent),
        ),
      ),
    );
  }
}

/// Three staggered arcs opening to the right, like sound leaving the ear.
class _HearingSafetyWavesPainter extends CustomPainter {
  const _HearingSafetyWavesPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final innerRadius = size.shortestSide * 0.36;
    final outerRadius = size.shortestSide * 0.5;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final t = (progress + i / 3) % 1.0;
      final radius = innerRadius + (outerRadius - innerRadius) * t;
      paint.color = AppColors.accent.withValues(alpha: (1.0 - t) * 0.35);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 3,
        math.pi * 2 / 3,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HearingSafetyWavesPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
