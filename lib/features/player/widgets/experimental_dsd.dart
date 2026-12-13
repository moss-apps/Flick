import 'dart:async';

import 'package:flutter/material.dart';

import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/models/song.dart';
import 'package:flick/services/experimental_dsd_service.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/widgets/common/flick_dialog.dart';
import 'package:flick/widgets/common/flick_snackbar.dart';

/// One-time warning for DSD1024/DSD2048, whose decoding is implemented but
/// has no hardware observation on record yet.
///
/// Set [confirmPlayback] when the dialog gates a playback request: the primary
/// action then reads "Play anyway" and the result is `true` only when the
/// listener chose to continue. The informational variant used from the signal
/// path returns `true` on dismissal.
Future<bool> showExperimentalDsdDialog(
  BuildContext context, {
  required String rateLabel,
  bool confirmPlayback = false,
}) {
  return showFlickDialog<bool>(
    context: context,
    barrierLabel: l10n.experimentalDsdTitle(rateLabel),
    builder: (dialogContext) => FlickDialog(
      title: l10n.experimentalDsdTitle(rateLabel),
      icon: Icons.science_rounded,
      iconColor: Colors.amber.shade400,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.experimentalDsdBody(rateLabel),
            style: TextStyle(color: AppColors.textSecondary, height: 1.45),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          Text(
            l10n.experimentalDsdSymptoms,
            style: TextStyle(color: AppColors.textSecondary, height: 1.45),
          ),
          if (confirmPlayback) ...[
            const SizedBox(height: AppConstants.spacingMd),
            Text(
              l10n.experimentalDsdOncePerResolution(rateLabel),
              style: TextStyle(
                color: AppColors.textTertiary,
                height: 1.45,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
      actions: confirmPlayback
          ? [
              FlickDialogButton(
                label: l10n.experimentalDsdCancel,
                onPressed: () => Navigator.of(dialogContext).pop(false),
              ),
              FlickDialogButton(
                label: l10n.experimentalDsdContinue,
                style: FlickDialogButtonStyle.primary,
                onPressed: () => Navigator.of(dialogContext).pop(true),
              ),
            ]
          : [
              FlickDialogButton(
                label: l10n.gotIt,
                style: FlickDialogButtonStyle.primary,
                onPressed: () => Navigator.of(dialogContext).pop(true),
              ),
            ],
    ),
  ).then((confirmed) => confirmed ?? false);
}

/// Small amber capsule that marks a DSD1024/DSD2048 source as experimental.
class ExperimentalDsdBadge extends StatelessWidget {
  final VoidCallback? onTap;
  final double fontSize;

  const ExperimentalDsdBadge({super.key, this.onTap, this.fontSize = 9});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: fontSize * 0.55,
          vertical: fontSize * 0.15,
        ),
        decoration: BoxDecoration(
          color: Colors.amber.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.science_rounded,
              size: fontSize + 1,
              color: Colors.amber.shade300,
            ),
            const SizedBox(width: 2),
            Text(
              l10n.experimentalDsdBadge,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'GoogleSansFlex',
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
                color: Colors.amber.shade300,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mounted once in the app shell. Gates the first playback of an experimental
/// DSD resolution behind a confirmation dialog and shows a non-blocking notice
/// when such a track starts from autoplay or a queue advance.
class ExperimentalDsdPrompt extends StatefulWidget {
  const ExperimentalDsdPrompt({super.key});

  @override
  State<ExperimentalDsdPrompt> createState() => _ExperimentalDsdPromptState();
}

class _ExperimentalDsdPromptState extends State<ExperimentalDsdPrompt> {
  final ExperimentalDsdService _service = ExperimentalDsdService();
  final Set<String> _shownNotices = <String>{};
  late final Future<bool> Function(Song song) _guard = _confirmPlayback;
  late final void Function(Song song) _notice = _showAutoPlayNotice;
  bool _dialogVisible = false;

  @override
  void initState() {
    super.initState();
    PlayerService.experimentalDsdPlaybackGuard = _guard;
    PlayerService.experimentalDsdAutoPlayNotice = _notice;
  }

  @override
  void dispose() {
    if (identical(PlayerService.experimentalDsdPlaybackGuard, _guard)) {
      PlayerService.experimentalDsdPlaybackGuard = null;
    }
    if (identical(PlayerService.experimentalDsdAutoPlayNotice, _notice)) {
      PlayerService.experimentalDsdAutoPlayNotice = null;
    }
    super.dispose();
  }

  Future<bool> _confirmPlayback(Song song) async {
    final tier = song.experimentalDsdTier;
    if (tier == null) return true;
    if (await _service.isAcknowledged(tier)) return true;
    if (!mounted || _dialogVisible) return false;

    _dialogVisible = true;
    try {
      final confirmed = await showExperimentalDsdDialog(
        context,
        rateLabel: tier,
        confirmPlayback: true,
      );
      if (!confirmed) return false;
      await _service.acknowledge(tier);
      return true;
    } finally {
      _dialogVisible = false;
    }
  }

  void _showAutoPlayNotice(Song song) {
    final tier = song.experimentalDsdTier;
    if (tier == null || !mounted) return;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) return;

    unawaited(() async {
      if (await _service.isAcknowledged(tier)) return;
      if (!mounted || !_shownNotices.add(tier)) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      if (messenger == null) return;
      messenger.showFlickSnackBar(
        SnackBar(
          content: Text(l10n.experimentalDsdAutoPlayNotice(tier)),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 8),
          action: SnackBarAction(
            label: l10n.experimentalDsdDetails,
            onPressed: () {
              if (!mounted) return;
              showExperimentalDsdDialog(
                context,
                rateLabel: tier,
                confirmPlayback: false,
              );
            },
          ),
        ),
      );
    }());
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
