import 'dart:async';
import 'package:flick/widgets/common/flick_snackbar.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flick/models/audio_engine_type.dart';
import 'package:flick/providers/player_provider.dart';
import 'package:flick/providers/uac2_provider.dart';
import 'package:flick/services/uac2_preferences_service.dart';
import 'package:flick/services/uac2_service.dart';
import 'package:flick/l10n/l10n.dart';

/// Pure gate: auto-engage only for an external USB route in a live state when
/// the user hasn't opted out, the device isn't declined, and bits aren't
/// already flowing through the direct path.
bool shouldAutoEngageDirectUsb(
  Uac2DeviceStatus status, {
  required bool bitPerfectEnabled,
  required bool isochronousEngineSelected,
  required bool autoEngageEnabled,
  required bool deviceDeclined,
}) {
  if (!autoEngageEnabled || deviceDeclined) return false;
  if (bitPerfectEnabled && isochronousEngineSelected) return false;
  if (status.routeType != Uac2RouteType.externalUsb &&
      !status.isExternalRoute) {
    return false;
  }
  return switch (status.state) {
    Uac2State.connected || Uac2State.prewarming || Uac2State.streaming => true,
    _ => false,
  };
}

/// True while an external USB route is enumerated in a live state.
bool isLiveExternalUsbRoute(Uac2DeviceStatus status) {
  final external =
      status.routeType == Uac2RouteType.externalUsb || status.isExternalRoute;
  if (!external) return false;
  return switch (status.state) {
    Uac2State.connected || Uac2State.prewarming || Uac2State.streaming => true,
    _ => false,
  };
}

/// Stable per-device identity so auto-engage and declines are per DAC.
String usbDevicePromptKey(Uac2DeviceInfo device) =>
    '${device.vendorId}:${device.productId}:${device.serial ?? device.deviceName}';

/// Interactive USB output-mode prompts only run while Flick is in front.
/// A null state while the binding is starting up is treated as foreground.
bool canPromptForUsbOutputMode(AppLifecycleState? state) =>
    state == null || state == AppLifecycleState.resumed;

/// Auto-engages Bit-perfect (USB DAC) when a USB DAC is attached, so the
/// exclusive path wins by default instead of silently staying on Android's
/// mixer. Renders nothing; mount once in the shell. Per-device declines are
/// persisted, and the switch offers Undo.
class UsbBitPerfectPrompt extends ConsumerStatefulWidget {
  const UsbBitPerfectPrompt({super.key});

  @override
  ConsumerState<UsbBitPerfectPrompt> createState() =>
      _UsbBitPerfectPromptState();
}

class _UsbBitPerfectPromptState extends ConsumerState<UsbBitPerfectPrompt>
    with WidgetsBindingObserver {
  final Set<String> _handledDevices = {};
  final Set<String> _fallbackNoticeShown = {};
  Timer? _restoreTimer;
  String? _engagedDeviceKey;
  AudioEnginePreference? _previousEnginePreference;
  bool _previousBitPerfectEnabled = false;
  bool _previousVolumeOnlyEnabled = false;
  bool _engageInFlight = false;
  bool _autoEngageEvaluationInFlight = false;
  bool _autoEngageEvaluationQueued = false;
  bool _restoreInFlight = false;
  AppLifecycleState? _lifecycleState;

  bool get _canPromptInForeground =>
      canPromptForUsbOutputMode(_lifecycleState);

  @override
  void initState() {
    super.initState();
    _lifecycleState = WidgetsBinding.instance.lifecycleState;
    WidgetsBinding.instance.addObserver(this);
    ref.listenManual(
      uac2DeviceStatusProvider,
      (_, next) => unawaited(_onStatusChanged(next)),
      fireImmediately: true,
    );
    ref.listenManual(
      currentPlaybackModeProvider,
      (_, next) => unawaited(_onPlaybackModeChanged(next)),
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _restoreTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycleState = state;
    if (state != AppLifecycleState.resumed || !mounted) return;
    final status = ref.read(uac2DeviceStatusProvider);
    if (status != null) unawaited(_onStatusChanged(status));
  }

  Future<void> _onStatusChanged(Uac2DeviceStatus? status) async {
    if (!mounted) return;
    final engagedKey = _engagedDeviceKey;
    if (engagedKey == null) {
      if (status != null) await _maybeAutoEngage(status);
      return;
    }

    if (status != null && isLiveExternalUsbRoute(status)) {
      if (usbDevicePromptKey(status.device) == engagedKey) {
        // Same DAC still live: keep the direct path.
        _restoreTimer?.cancel();
        _restoreTimer = null;
        return;
      }
      // Different DAC: put the previous engine back, then evaluate the new one.
      _restoreTimer?.cancel();
      _restoreTimer = null;
      await _restorePreviousEngine();
      if (mounted) await _maybeAutoEngage(status);
      return;
    }

    if (status != null &&
        (status.routeType == Uac2RouteType.externalUsb ||
            status.isExternalRoute)) {
      // Still enumerated, just re-negotiating (idle/error/prewarming gap):
      // wait instead of thrashing the engine.
      return;
    }

    // Route flickers while detaching; restore the user's engine after a short
    // grace period unless the DAC comes back.
    _restoreTimer?.cancel();
    _restoreTimer = Timer(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      unawaited(_restorePreviousEngine());
    });
  }

  Future<void> _maybeAutoEngage(Uac2DeviceStatus status) async {
    if (_autoEngageEvaluationInFlight) {
      _autoEngageEvaluationQueued = true;
      return;
    }
    _autoEngageEvaluationInFlight = true;
    try {
      await _maybeAutoEngageInternal(status);
    } finally {
      _autoEngageEvaluationInFlight = false;
      if (_autoEngageEvaluationQueued && mounted) {
        _autoEngageEvaluationQueued = false;
        final latest = ref.read(uac2DeviceStatusProvider);
        if (latest != null) unawaited(_maybeAutoEngage(latest));
      }
    }
  }

  Future<void> _maybeAutoEngageInternal(Uac2DeviceStatus status) async {
    if (_engageInFlight || _engagedDeviceKey != null || !mounted) return;
    if (!isLiveExternalUsbRoute(status)) return;
    final preferences = ref.read(uac2PreferencesServiceProvider);
    final autoEngage = await preferences.getAutoEngageUsbDacEnabled();
    if (!autoEngage) return;

    final promptKey = usbDevicePromptKey(status.device);
    if (_handledDevices.contains(promptKey)) return;

    final engine = await preferences.getAudioEnginePreference();
    final uac2Service = ref.read(uac2ServiceProvider);
    final bitPerfect = uac2Service.isBitPerfectEnabledSync;
    final volumeOnly = uac2Service.isVolumeOnlyEnabledSync;
    final declined = (await preferences.getDeclinedUsbDevices()).contains(
      promptKey,
    );
    if (declined) return;

    final rememberedMode = await preferences.getUsbDacOutputMode(promptKey);
    if (rememberedMode != null) {
      final alreadyApplied =
          (rememberedMode == UsbDacOutputMode.androidShared &&
              engine == AudioEnginePreference.exoPlayer &&
              !bitPerfect) ||
          (rememberedMode == UsbDacOutputMode.directUsbDsp &&
              engine == AudioEnginePreference.isochronousUsb &&
              !bitPerfect &&
              !volumeOnly) ||
          (rememberedMode == UsbDacOutputMode.directUsbVolumeOnly &&
              engine == AudioEnginePreference.isochronousUsb &&
              !bitPerfect &&
              volumeOnly) ||
          (rememberedMode == UsbDacOutputMode.directUsbBitPerfect &&
              engine == AudioEnginePreference.isochronousUsb &&
              bitPerfect &&
              !volumeOnly);
      if (alreadyApplied) {
        _handledDevices.add(promptKey);
        return;
      }
      if (!mounted) return;
      _handledDevices.add(promptKey);
      _engagedDeviceKey = promptKey;
      _previousEnginePreference = engine;
      _previousBitPerfectEnabled = bitPerfect;
      _previousVolumeOnlyEnabled = volumeOnly;
      _engageInFlight = true;
      try {
        final applied = await ref
            .read(playerServiceProvider)
            .applyUsbDacOutputMode(rememberedMode);
        _invalidateEngineProviders();
        if (!mounted) return;
        _showEngagedSnackBar(status, promptKey, applied, rememberedMode);
      } catch (e) {
        debugPrint('[USB] Applying remembered DAC mode failed: $e');
        _engagedDeviceKey = null;
        _previousEnginePreference = null;
        _previousBitPerfectEnabled = false;
        _previousVolumeOnlyEnabled = false;
      } finally {
        _engageInFlight = false;
      }
      return;
    }

    if (!shouldAutoEngageDirectUsb(
      status,
      bitPerfectEnabled: bitPerfect,
      isochronousEngineSelected: engine == AudioEnginePreference.isochronousUsb,
      autoEngageEnabled: autoEngage,
      deviceDeclined: declined,
    )) {
      return;
    }
    if (!mounted) return;
    // Never pop the mode chooser from the background. The status listener
    // re-evaluates on resume, and nothing is marked handled until the user
    // actually answers the prompt.
    if (!_canPromptInForeground) return;
    final latestStatus = ref.read(uac2DeviceStatusProvider);
    if (latestStatus == null ||
        !isLiveExternalUsbRoute(latestStatus) ||
        usbDevicePromptKey(latestStatus.device) != promptKey) {
      return;
    }

    _engageInFlight = true;
    final mode = await _showOutputModePrompt(latestStatus);
    if (!mounted) {
      _engageInFlight = false;
      return;
    }
    final statusAfterPrompt = ref.read(uac2DeviceStatusProvider);
    if (statusAfterPrompt == null ||
        !isLiveExternalUsbRoute(statusAfterPrompt) ||
        usbDevicePromptKey(statusAfterPrompt.device) != promptKey) {
      _engageInFlight = false;
      return;
    }
    _handledDevices.add(promptKey);
    if (mode == null) {
      _engageInFlight = false;
      await preferences.addDeclinedUsbDevice(promptKey);
      return;
    }
    _engagedDeviceKey = promptKey;
    _previousEnginePreference = engine;
    _previousBitPerfectEnabled = bitPerfect;
    _previousVolumeOnlyEnabled = volumeOnly;
    try {
      await preferences.setUsbDacOutputMode(promptKey, mode);
      final applied = await ref
          .read(playerServiceProvider)
          .applyUsbDacOutputMode(mode);
      _invalidateEngineProviders();
      if (!mounted) return;
      _showEngagedSnackBar(statusAfterPrompt, promptKey, applied, mode);
    } catch (e) {
      debugPrint('[USB] Auto-engage direct USB failed: $e');
      _engagedDeviceKey = null;
      _previousEnginePreference = null;
      _previousBitPerfectEnabled = false;
      _previousVolumeOnlyEnabled = false;
    } finally {
      _engageInFlight = false;
    }
  }

  Future<UsbDacOutputMode?> _showOutputModePrompt(Uac2DeviceStatus status) {
    return showDialog<UsbDacOutputMode>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.usbDacChooseOutputTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.usbDacChooseOutputMessage(status.device.productName),
              style: Theme.of(dialogContext).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            _modeOption(
              dialogContext,
              icon: Icons.smartphone_rounded,
              title: l10n.usbDacAndroidShared,
              subtitle: l10n.usbDacAndroidSharedSubtitle,
              mode: UsbDacOutputMode.androidShared,
            ),
            _modeOption(
              dialogContext,
              icon: Icons.tune_rounded,
              title: l10n.usbDacDirectDsp,
              subtitle: l10n.usbDacDirectDspSubtitle,
              mode: UsbDacOutputMode.directUsbDsp,
            ),
            _modeOption(
              dialogContext,
              icon: Icons.volume_up_rounded,
              title: l10n.usbDacDirectVolumeOnly,
              subtitle: l10n.usbDacDirectVolumeOnlySubtitle,
              mode: UsbDacOutputMode.directUsbVolumeOnly,
            ),
            _modeOption(
              dialogContext,
              icon: Icons.high_quality_rounded,
              title: l10n.usbDacDirectBitPerfect,
              subtitle: l10n.usbDacDirectBitPerfectSubtitle,
              mode: UsbDacOutputMode.directUsbBitPerfect,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.notNow),
          ),
        ],
      ),
    );
  }

  Widget _modeOption(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required UsbDacOutputMode mode,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      onTap: () => Navigator.of(context).pop(mode),
    );
  }

  Future<void> _restorePreviousEngine() async {
    if (_restoreInFlight) return;
    final promptKey = _engagedDeviceKey;
    final previousEngine = _previousEnginePreference;
    final previousBitPerfect = _previousBitPerfectEnabled;
    final previousVolumeOnly = _previousVolumeOnlyEnabled;
    _engagedDeviceKey = null;
    _previousEnginePreference = null;
    _previousBitPerfectEnabled = false;
    _previousVolumeOnlyEnabled = false;
    if (promptKey == null || previousEngine == null) return;
    _handledDevices.remove(promptKey);

    _restoreInFlight = true;
    try {
      final service = ref.read(uac2ServiceProvider);
      if (service.isBitPerfectEnabledSync != previousBitPerfect) {
        await service.setBitPerfectEnabled(previousBitPerfect);
      }
      if (service.isVolumeOnlyEnabledSync != previousVolumeOnly) {
        await service.setVolumeOnlyEnabled(previousVolumeOnly);
      }
      final preferences = ref.read(uac2PreferencesServiceProvider);
      final current = await preferences.getAudioEnginePreference();
      if (current == AudioEnginePreference.isochronousUsb &&
          previousEngine != AudioEnginePreference.isochronousUsb) {
        await ref
            .read(playerServiceProvider)
            .setAudioEnginePreference(previousEngine);
      }
      _invalidateEngineProviders();
    } catch (e) {
      debugPrint('[USB] Failed to restore previous engine: $e');
    } finally {
      _restoreInFlight = false;
    }
  }

  Future<void> _declineAutoEngage(String promptKey) async {
    _restoreTimer?.cancel();
    _restoreTimer = null;
    final preferences = ref.read(uac2PreferencesServiceProvider);
    await preferences.addDeclinedUsbDevice(promptKey);
    await preferences.clearUsbDacOutputMode(promptKey);
    await _restorePreviousEngine();
  }

  Future<void> _onPlaybackModeChanged(AudioEngineType mode) async {
    final key = _engagedDeviceKey;
    if (key == null || mode != AudioEngineType.normalAndroid) return;
    if (_fallbackNoticeShown.contains(key)) return;
    final status = ref.read(uac2DeviceStatusProvider);
    if (status == null || !isLiveExternalUsbRoute(status)) return;
    final preferences = ref.read(uac2PreferencesServiceProvider);
    if (await preferences.getAudioEnginePreference() !=
        AudioEnginePreference.isochronousUsb) {
      // The user deliberately moved off the direct engine.
      return;
    }
    if (!mounted) return;
    _fallbackNoticeShown.add(key);
    _showFallbackSnackBar();
  }

  Future<void> _retryDirectUsb() async {
    final messenger = ScaffoldMessenger.of(context);
    final recovered = await ref
        .read(playerServiceProvider)
        .retryDirectUsbForCurrentDevice();
    if (!mounted) return;
    messenger
      .showFlickSnackBar(
        SnackBar(
          content: Text(
            recovered
                ? l10n.englishForFilipino.exclusiveUsbBitPerfectReEngaged
                : l10n.englishForFilipino.exclusiveUsbIsStillUnavailableCheck,
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  String _outputModeLabel(UsbDacOutputMode mode) {
    return switch (mode) {
      UsbDacOutputMode.androidShared => l10n.usbDacAndroidShared,
      UsbDacOutputMode.directUsbDsp => l10n.usbDacDirectDsp,
      UsbDacOutputMode.directUsbVolumeOnly => l10n.usbDacDirectVolumeOnly,
      UsbDacOutputMode.directUsbBitPerfect => l10n.usbDacDirectBitPerfect,
    };
  }

  void _showEngagedSnackBar(
    Uac2DeviceStatus status,
    String promptKey,
    bool applied,
    UsbDacOutputMode mode,
  ) {
    final modeLabel = _outputModeLabel(mode);
    ScaffoldMessenger.of(context)
      .showFlickSnackBar(
        SnackBar(
          content: Text(
            applied
                ? l10n.usbDacOutputModeApplied(
                    modeLabel,
                    status.device.productName,
                  )
                : l10n.usbDacOutputModeFailed(
                    modeLabel,
                    status.device.productName,
                  ),
          ),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: l10n.englishForFilipino.undo,
            onPressed: () => unawaited(_declineAutoEngage(promptKey)),
          ),
        ),
      );
  }

  void _showFallbackSnackBar() {
    ScaffoldMessenger.of(context)
      .showFlickSnackBar(
        SnackBar(
          content: Text(
            l10n.englishForFilipino.exclusiveUsbDroppedToTheAndroid,
          ),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 8),
          action: SnackBarAction(
            label: l10n.englishForFilipino.retry,
            onPressed: () => unawaited(_retryDirectUsb()),
          ),
        ),
      );
  }

  void _invalidateEngineProviders() {
    ref.invalidate(audioEnginePreferenceProvider);
    ref.invalidate(uac2BitPerfectEnabledProvider);
    ref.invalidate(uac2VolumeOnlyEnabledProvider);
    ref.invalidate(uac2ExclusiveDacModeProvider);
    ref.invalidate(killIsochronousUsbOnQuitProvider);
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
