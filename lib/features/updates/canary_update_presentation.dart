import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:flick/l10n/generated/app_localizations.dart';
import 'package:flick/providers/canary_update_provider.dart';

enum CanaryUpdateAction { update, retry, cancel, allowInstalls, none }

class CanaryUpdatePresentation {
  const CanaryUpdatePresentation({
    required this.message,
    required this.actionLabel,
    required this.action,
    required this.actionIcon,
    required this.showProgress,
    required this.progress,
  });

  final String message;
  final String? actionLabel;
  final CanaryUpdateAction action;
  final IconData? actionIcon;
  final bool showProgress;
  final double? progress;
}

CanaryUpdatePresentation buildCanaryUpdatePresentation({
  required AppLocalizations l10n,
  required CanaryUpdateState state,
}) {
  switch (state.phase) {
    case CanaryUpdatePhase.idle:
      return CanaryUpdatePresentation(
        message: l10n.canaryUpdateSubtitle,
        actionLabel: l10n.update,
        action: CanaryUpdateAction.update,
        actionIcon: LucideIcons.download,
        showProgress: false,
        progress: null,
      );
    case CanaryUpdatePhase.downloading:
      final progress = state.progress;
      return CanaryUpdatePresentation(
        message: progress != null
            ? l10n.canaryUpdateDownloadingPercent((progress * 100).round())
            : l10n.canaryUpdateDownloading,
        actionLabel: l10n.cancel,
        action: CanaryUpdateAction.cancel,
        actionIcon: LucideIcons.x,
        showProgress: true,
        progress: progress,
      );
    case CanaryUpdatePhase.verifying:
      return CanaryUpdatePresentation(
        message: l10n.canaryUpdateVerifying,
        actionLabel: null,
        action: CanaryUpdateAction.none,
        actionIcon: null,
        showProgress: true,
        progress: null,
      );
    case CanaryUpdatePhase.permissionRequired:
      return CanaryUpdatePresentation(
        message: l10n.canaryUpdatePermissionRequired,
        actionLabel: l10n.canaryUpdateAllowInstalls,
        action: CanaryUpdateAction.allowInstalls,
        actionIcon: LucideIcons.settings,
        showProgress: false,
        progress: null,
      );
    case CanaryUpdatePhase.installing:
      return CanaryUpdatePresentation(
        message: l10n.canaryUpdateInstalling,
        actionLabel: null,
        action: CanaryUpdateAction.none,
        actionIcon: null,
        showProgress: false,
        progress: null,
      );
    case CanaryUpdatePhase.failed:
      return CanaryUpdatePresentation(
        message: state.errorMessage ?? l10n.canaryUpdateFailed,
        actionLabel: l10n.retry,
        action: CanaryUpdateAction.retry,
        actionIcon: LucideIcons.refreshCw,
        showProgress: false,
        progress: null,
      );
    case CanaryUpdatePhase.installed:
      return CanaryUpdatePresentation(
        message: l10n.canaryUpdateInstalled,
        actionLabel: null,
        action: CanaryUpdateAction.none,
        actionIcon: LucideIcons.circleCheck,
        showProgress: false,
        progress: null,
      );
  }
}
