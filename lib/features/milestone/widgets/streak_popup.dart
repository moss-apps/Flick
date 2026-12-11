import 'package:flick/widgets/common/flick_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../services/milestone_service.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/l10n/streak_greeting.dart';

/// Launch-day streak popup. Shows a rolling 7-day window of containers; the
/// trailing [streak] days are "checked" and animate in with a staggered
/// scale + checkmark reveal, while today's container gently pulses.
///
/// The streak is a contiguous run ending today (see `MilestoneService`), so
/// the active days in the window are simply the last `streak` columns.
class StreakPopup extends StatefulWidget {
  const StreakPopup({
    super.key,
    required this.streak,
    this.onDismiss,
    this.onSnooze,
  });

  final int streak;
  final VoidCallback? onDismiss;
  final VoidCallback? onSnooze;

  @override
  State<StreakPopup> createState() => _StreakPopupState();
}

class _StreakPopupState extends State<StreakPopup>
    with TickerProviderStateMixin {
  static const _window = 7;

  late final AnimationController _reveal;
  late final AnimationController _pulse;
  late final AnimationController _flame;

  /// One greeting per opening. Kept for English and Chinese too, but only
  /// shown when the copy role is Filipino.
  late final String _taglishGreeting;

  @override
  void initState() {
    super.initState();
    _taglishGreeting = randomTaglishStreakGreeting(widget.streak);
    _reveal = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _flame = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _reveal.forward();
    _flame.repeat(reverse: true);
    // Only pulse once the today cell has revealed.
    Future<void>.delayed(const Duration(milliseconds: 900), () {
      if (mounted) _pulse.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _reveal.dispose();
    _pulse.dispose();
    _flame.dispose();
    super.dispose();
  }

  /// Tier accent (bronze/silver/gold) once a streak tier is met, else the
  /// neutral app accent — keeps short streaks monochrome.
  Color get _tierColor =>
      MilestoneCategory.dayStreak.tierColorFor(widget.streak) ??
      AppColors.accent;

  /// How many streak tiers are met (0–3). Scales highlight intensity.
  int get _tierCount => MilestoneCategory.dayStreak.tierCountFor(widget.streak);

  /// Index in the 7-day window of the cell representing today (rightmost).
  int get _todayIndex => _window - 1;

  /// A cell is checked if it falls within the trailing [streak] days. Today
  /// is always checked (activity is recorded on launch before this popup).
  bool _isChecked(int index) {
    final activeCount = widget.streak.clamp(0, _window);
    return index >= _window - activeCount;
  }

  String get _motivationalMessage {
    if (l10n.isFilipino) return _taglishGreeting;
    final s = widget.streak;
    if (s <= 1) return l10n.welcomeBackLetSStartA;
    if (s < 7) return l10n.keepItGoingOpenTomorrowTo;
    if (s < 30) return l10n.aWeekAndCountingYourDedication;
    return l10n.incredibleOverAMonthOfDaily;
  }

  /// The surface can only use the screen minus the dialog's 40/24 inset.
  static const _dialogHorizontalInset = 40.0;
  static const _dialogVerticalInset = 24.0;

  /// Below these heights the full celebration stack stops fitting a single
  /// screen, so the popup condenses (and, in landscape, splits in two columns).
  static const _compactHeight = 560.0;
  static const _tightHeight = 320.0;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final landscape = media.size.width > media.size.height;
    final availableWidth = media.size.width - _dialogHorizontalInset * 2;
    final availableHeight = media.size.height - _dialogVerticalInset * 2;
    final compact = availableHeight < _compactHeight;
    final tight = availableHeight < _tightHeight;

    final surfaceWidth = availableWidth < (landscape ? 520.0 : 340.0)
        ? availableWidth
        : (landscape ? 520.0 : 340.0);

    final EdgeInsets padding;
    if (tight) {
      padding = const EdgeInsets.all(AppConstants.spacingSm);
    } else if (compact) {
      padding = const EdgeInsets.all(AppConstants.spacingMd);
    } else {
      padding = const EdgeInsets.fromLTRB(
        AppConstants.spacingLg,
        AppConstants.spacingXl,
        AppConstants.spacingLg,
        AppConstants.spacingLg,
      );
    }

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: _dialogHorizontalInset,
        vertical: _dialogVerticalInset,
      ),
      // The celebration card is not scrollable, so cap runaway text scaling
      // to keep the day grid, message and actions on one screen.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: compact ? 1.2 : 1.3,
        child: FlickDialogSurface(
          width: surfaceWidth,
          padding: padding,
          child: landscape
              ? _buildWideLayout(context, compact: compact, tight: tight)
              : _buildTallLayout(context, compact: compact),
        ),
      ),
    );
  }

  Widget _buildTallLayout(BuildContext context, {required bool compact}) {
    final gap = compact ? AppConstants.spacingSm : AppConstants.spacingLg;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!compact) ...[
          Center(child: _buildFlameIcon()),
          const SizedBox(height: AppConstants.spacingLg),
        ],
        _buildHeader(context, compact: compact),
        SizedBox(
          height: compact ? AppConstants.spacingSm : AppConstants.spacingXl,
        ),
        _buildDayRow(compact: compact),
        SizedBox(height: gap),
        _buildMessage(context, compact: compact),
        SizedBox(height: gap),
        _buildContinueButton(context, compact: compact),
        const SizedBox(height: AppConstants.spacingXs),
        _buildSnoozeButton(context, compact: compact),
      ],
    );
  }

  /// Landscape phones are too short for the stacked card: put the streak
  /// identity and day grid on the left, the message and actions on the right.
  Widget _buildWideLayout(
    BuildContext context, {
    required bool compact,
    required bool tight,
  }) {
    final gap = tight ? AppConstants.spacingXs : AppConstants.spacingMd;
    // Keep the split as a Flex so the header stays the only Row grouping the
    // streak count and its label.
    return Flex(
      direction: Axis.horizontal,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 210,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!compact) ...[
                Center(child: _buildFlameIcon()),
                const SizedBox(height: AppConstants.spacingMd),
              ],
              _buildHeader(context, compact: compact),
              SizedBox(height: gap),
              _buildDayRow(compact: compact),
            ],
          ),
        ),
        SizedBox(width: gap),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildMessage(context, compact: compact),
              SizedBox(height: gap),
              _buildActionRow(context, compact: compact, tight: tight),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFlameIcon() {
    return AnimatedBuilder(
      animation: _flame,
      builder: (context, child) {
        // Glow amplitude and spread climb with each met streak tier.
        final glow = 0.08 + (0.04 + 0.05 * _tierCount) * _flame.value;
        final scale = 1.0 + 0.04 * _flame.value;
        final blur = 20.0 + 10.0 * _tierCount;
        return Transform.scale(
          scale: scale,
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _tierColor.withValues(alpha: 0.08),
              border: Border.all(
                color: _tierColor.withValues(alpha: 0.2),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: _tierColor.withValues(alpha: glow),
                  blurRadius: blur,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Icon(LucideIcons.flame, size: 30, color: _tierColor),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, {required bool compact}) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          '${widget.streak}',
          style: (compact ? textTheme.headlineLarge : textTheme.displayLarge)
              ?.copyWith(
                fontSize: compact ? 30 : null,
                fontWeight: FontWeight.w700,
                // Highlight the count in the tier color once a streak tier
                // is met; plain white below that.
                color: _tierCount > 0 ? _tierColor : AppColors.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
        ),
        const SizedBox(width: AppConstants.spacingSm),
        Flexible(
          child: Text(
            l10n.englishForFilipino.dayStreak,
            style: (compact ? textTheme.titleSmall : textTheme.titleMedium)
                ?.copyWith(
                  fontSize: compact ? 11.5 : null,
                  color: AppColors.textSecondary,
                ),
          ),
        ),
      ],
    );
  }

  Widget _buildDayRow({required bool compact}) {
    final now = DateTime.now();
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(_window, (i) {
        final day = now.subtract(Duration(days: _window - 1 - i));
        final checked = _isChecked(i);
        final isToday = i == _todayIndex;
        return _DayCell(
          letter: MaterialLocalizations.of(
            context,
          ).narrowWeekdays[day.weekday % 7],
          dayNumber: day.day,
          checked: checked,
          isToday: isToday,
          color: _tierColor,
          glowTier: _tierCount,
          reveal: _reveal,
          revealStart: _revealStartFor(i),
          pulse: isToday ? _pulse : null,
          compact: compact,
        );
      }),
    );
  }

  /// Stagger each checked cell, oldest active first, leaving the unchecked
  /// cells out of the reveal (they render instantly in their dim state).
  double _revealStartFor(int index) {
    if (!_isChecked(index)) return 1.0;
    final activeIndex = index - (_window - widget.streak.clamp(0, _window));
    const perCell = 0.11;
    final start = activeIndex * perCell;
    return start.clamp(0.0, 0.85);
  }

  Widget _buildMessage(BuildContext context, {required bool compact}) {
    return Text(
      _motivationalMessage,
      textAlign: TextAlign.center,
      style:
          (compact
                  ? Theme.of(context).textTheme.bodySmall
                  : Theme.of(context).textTheme.bodyMedium)
              ?.copyWith(
                color: AppColors.textSecondary,
                height: compact ? 1.3 : 1.4,
              ),
    );
  }

  Widget _buildActionRow(
    BuildContext context, {
    required bool compact,
    required bool tight,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: _buildSnoozeButton(context, compact: compact, tight: tight),
        ),
        SizedBox(
          width: tight ? AppConstants.spacingXs : AppConstants.spacingSm,
        ),
        Expanded(child: _buildContinueButton(context, compact: compact)),
      ],
    );
  }

  Widget _buildContinueButton(BuildContext context, {required bool compact}) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: () {
          Navigator.of(context).pop();
          widget.onDismiss?.call();
        },
        style: FilledButton.styleFrom(
          backgroundColor: _tierColor,
          foregroundColor: AppColors.background,
          minimumSize: const Size(0, 48),
          padding: EdgeInsets.symmetric(
            horizontal: AppConstants.spacingSm,
            vertical: compact ? AppConstants.spacingXs : AppConstants.spacingMd,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          ),
        ),
        child: Text(
          l10n.englishForFilipino.continueLabel,
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _buildSnoozeButton(
    BuildContext context, {
    required bool compact,
    bool tight = false,
  }) {
    return TextButton(
      onPressed: () {
        Navigator.of(context).pop();
        widget.onSnooze?.call();
      },
      style: TextButton.styleFrom(
        padding: EdgeInsets.symmetric(
          horizontal: tight ? 4 : AppConstants.spacingXs,
          vertical: tight ? 2 : AppConstants.spacingXs,
        ),
        minimumSize: const Size(0, 48),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        l10n.englishForFilipino.donTShowAgainToday,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: AppColors.textTertiary,
          fontSize: tight ? 10.5 : (compact ? 11.5 : 12),
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.letter,
    required this.dayNumber,
    required this.checked,
    required this.isToday,
    required this.color,
    required this.glowTier,
    required this.reveal,
    required this.revealStart,
    required this.compact,
    this.pulse,
  });

  final String letter;
  final int dayNumber;
  final bool checked;
  final bool isToday;
  final Color color;
  final int glowTier;
  final AnimationController reveal;
  final double revealStart;
  final bool compact;
  final AnimationController? pulse;

  @override
  Widget build(BuildContext context) {
    final boxSize = compact ? 28.0 : 34.0;
    final labelFontSize = compact ? 9.0 : 11.0;
    final labelGap = compact ? 2.0 : AppConstants.spacingXs;
    final iconSize = compact ? 16.0 : 18.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          letter,
          style: TextStyle(
            fontSize: labelFontSize,
            fontWeight: FontWeight.w600,
            color: isToday ? AppColors.textPrimary : AppColors.textTertiary,
          ),
        ),
        SizedBox(height: labelGap),
        SizedBox(
          width: boxSize,
          height: boxSize,
          child: _buildBox(context, iconSize),
        ),
        SizedBox(height: labelGap),
        Text(
          '$dayNumber',
          style: TextStyle(
            fontSize: labelFontSize,
            color: isToday ? AppColors.textSecondary : AppColors.textTertiary,
          ),
        ),
      ],
    );
  }

  Widget _buildBox(BuildContext context, double iconSize) {
    if (!checked) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.glassBackground,
          borderRadius: BorderRadius.circular(AppConstants.radiusSm),
          border: Border.all(
            color: context.flickOutlineColor(AppColors.glassBorder),
            width: 1,
          ),
        ),
      );
    }

    final revealCurve = CurvedAnimation(
      parent: reveal,
      curve: Interval(
        revealStart,
        (revealStart + 0.18).clamp(0.0, 1.0),
        curve: Curves.easeOutBack,
      ),
    );
    final checkFade = CurvedAnimation(
      parent: reveal,
      curve: Interval(
        (revealStart + 0.04).clamp(0.0, 1.0),
        (revealStart + 0.16).clamp(0.0, 1.0),
        curve: Curves.easeOutCubic,
      ),
    );

    Widget box = AnimatedBuilder(
      animation: reveal,
      builder: (context, _) {
        final scale = revealCurve.value.clamp(0.001, double.infinity);
        return Transform.scale(
          scale: scale,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppConstants.radiusSm),
              border: Border.all(
                color: Color.lerp(
                  color,
                  Colors.white,
                  0.25,
                )!.withValues(alpha: 0.6),
                width: 1,
              ),
              boxShadow: isToday
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.25 + 0.05 * glowTier),
                        blurRadius: 12 + 2.0 * glowTier,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: FadeTransition(
                opacity: checkFade,
                child: Icon(
                  LucideIcons.check,
                  size: iconSize,
                  color: AppColors.background,
                ),
              ),
            ),
          ),
        );
      },
    );

    if (pulse != null) {
      box = AnimatedBuilder(
        animation: pulse!,
        builder: (context, child) {
          final p = 1.0 + 0.06 * pulse!.value;
          return Transform.scale(scale: p, child: child);
        },
        child: box,
      );
    }

    return box;
  }
}
