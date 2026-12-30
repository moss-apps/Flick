import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/providers/providers.dart';
import 'package:flick/services/uac2_preferences_service.dart';

/// Volume only is an explicit opt-in: software attenuation changes samples,
/// so Bit Perfect must never silently fall back to it.
Future<bool> confirmAndEnableVolumeOnly(
  BuildContext context,
  WidgetRef ref,
) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.enableSoftwareVolumeTitle),
      content: Text(l10n.enableSoftwareVolumeMessage),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(l10n.enableSoftwareVolume),
        ),
      ],
    ),
  );
  if (confirmed != true) return false;
  final applied = await ref
      .read(playerServiceProvider)
      .applyUsbDacOutputMode(UsbDacOutputMode.directUsbVolumeOnly);
  for (final provider in [
    audioEnginePreferenceProvider,
    uac2BitPerfectEnabledProvider,
    uac2VolumeOnlyEnabledProvider,
    uac2ExclusiveDacModeProvider,
    killIsochronousUsbOnQuitProvider,
  ]) {
    ref.invalidate(provider);
  }
  return applied;
}
