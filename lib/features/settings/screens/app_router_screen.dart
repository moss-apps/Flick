import 'package:flutter/material.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/utils/app_haptics.dart';
import 'package:flick/core/utils/responsive.dart';
import 'package:flick/features/settings/widgets/settings_info_sheet.dart';
import 'package:flick/features/settings/widgets/settings_widgets.dart';
import 'package:flick/l10n/settings_l10n.dart';
import 'package:flick/models/app_router_diagnostics.dart';
import 'package:flick/providers/app_router_provider.dart';
import 'package:flick/providers/player_provider.dart';
import 'package:flick/services/app_router_service.dart';
import 'package:flick/services/tv_listening_service.dart';
import 'package:flick/services/uac2_preferences_service.dart';
import 'package:flick/services/uac2_service.dart';
import 'package:flick/widgets/common/flick_snackbar.dart';

const double _contentWidth = 704;
const _sheetConstraints = BoxConstraints(maxWidth: 560);
const _touchTarget = Size(48, 48);

String _message(Object error) =>
    error is PlatformException ? error.message ?? error.code : error.toString();

class AppRouterScreen extends ConsumerStatefulWidget {
  const AppRouterScreen({super.key});

  @override
  ConsumerState<AppRouterScreen> createState() => _AppRouterScreenState();
}

class _AppRouterScreenState extends ConsumerState<AppRouterScreen> {
  late final AppRouterService _router;
  bool _loading = true;
  bool _saving = false;
  bool _requestingStart = false;
  bool _requestingStop = false;
  bool _copyingDiagnostics = false;
  int _startGeneration = 0;
  String? _error;
  AppRouterSource? _source;
  String? _deviceName;

  @override
  void initState() {
    super.initState();
    _router = ref.read(appRouterServiceProvider);
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await _router.initialize();
      await _router.refresh();
      final state = _router.status.value;
      if (state.sourcePackage != null) {
        _source = AppRouterSource(
          packageName: state.sourcePackage!,
          label: state.sourceLabel ?? state.sourcePackage!,
        );
      }
      _deviceName = state.deviceName;
    } catch (error) {
      _error = _message(error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _setEnabled(bool enabled) async {
    if (!enabled) ++_startGeneration;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _router.setEnabled(enabled);
    } catch (error) {
      if (mounted) setState(() => _error = _message(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickSource() async {
    final sources = _router.listSources();
    final selected = await showModalBottomSheet<AppRouterSource>(
      context: context,
      constraints: _sheetConstraints,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _SourcePicker(
        sources: sources,
        selectedPackage: _source?.packageName,
      ),
    );
    if (selected != null && mounted) setState(() => _source = selected);
  }

  Future<void> _setSilencePhoneOutput(bool value) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _router.setSilencePhoneOutput(value);
    } catch (error) {
      if (mounted) setState(() => _error = _message(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickDevice(
    List<Uac2DeviceInfo> devices,
    String? selectedName,
  ) async {
    final selected = await showModalBottomSheet<Uac2DeviceInfo>(
      context: context,
      constraints: _sheetConstraints,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => SafeArea(
        top: false,
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: AppConstants.spacingSm),
          children: [
            _PickerTitle(l10n.appRouterChooseDac),
            for (final device in devices)
              _PickerOption(
                title: device.productName,
                subtitle: device.manufacturer,
                selected: device.deviceName == selectedName,
                onTap: () => Navigator.of(context).pop(device),
              ),
          ],
        ),
      ),
    );
    if (selected != null && mounted) {
      setState(() => _deviceName = selected.deviceName);
    }
  }

  Future<void> _start(Uac2DeviceInfo device) async {
    final generation = ++_startGeneration;
    final source = _source;
    if (source == null) return;
    setState(() {
      _requestingStart = true;
      _error = null;
    });
    try {
      if (TvListeningService.instance.blocksLocalPlayback) {
        throw StateError(l10n.appRouterStopTvListening);
      }
      // Android calls this "microphone" permission, but this path only creates
      // an AudioPlaybackCapture AudioRecord, never a microphone source.
      if (!await Permission.microphone.request().isGranted) {
        throw StateError(l10n.appRouterPermissionDenied);
      }
      if (!mounted ||
          generation != _startGeneration ||
          !_router.enabled.value) {
        return;
      }
      final name = device.deviceName!;
      if (!await Uac2Service.instance.requestPermission(name)) {
        throw StateError(l10n.appRouterPermissionDenied);
      }
      final volume = await Uac2PreferencesService()
          .getUsbVolumeSettingsForDevice(device);
      if (!mounted ||
          generation != _startGeneration ||
          !_router.enabled.value) {
        return;
      }
      await _router.start(
        source: source,
        deviceName: name,
        hardwareVolume:
            volume.hardware ?? Uac2PreferencesService.defaultUsbDacVolume,
        prepareLocalPlayback: ref
            .read(playerServiceProvider)
            .prepareForAppRouter,
      );
    } catch (error) {
      if (mounted) setState(() => _error = _message(error));
    } finally {
      if (mounted) setState(() => _requestingStart = false);
    }
  }

  Future<void> _stop() async {
    if (_requestingStop) return;
    ++_startGeneration;
    setState(() {
      _requestingStop = true;
      _error = null;
    });
    try {
      await _router.stop();
    } catch (error) {
      if (mounted) setState(() => _error = _message(error));
    } finally {
      if (mounted) setState(() => _requestingStop = false);
    }
  }

  Future<void> _copyDiagnostics() async {
    setState(() => _copyingDiagnostics = true);
    try {
      await _router.refresh();
      final diagnostics = _router.status.value.diagnostics;
      if (!diagnostics.hasSessions) return;
      await Clipboard.setData(ClipboardData(text: diagnostics.toReport()));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showFlickSnackBar(
        SnackBar(content: Text(l10n.appRouterDiagnosticsCopied)),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showFlickSnackBar(SnackBar(content: Text(_message(error))));
      }
    } finally {
      if (mounted) setState(() => _copyingDiagnostics = false);
    }
  }

  @override
  void dispose() {
    ++_startGeneration; // A dismissed permission prompt must not start a session.
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return SettingsScaffold(
        title: l10n.appRouterTitle,
        body: const LinearProgressIndicator(),
      );
    }
    return ListenableBuilder(
      listenable: Listenable.merge([
        _router.enabled,
        _router.silencePhoneOutput,
        _router.status,
        _router.blocksPlayback,
      ]),
      builder: (context, _) => _buildSettings(context),
    );
  }

  Widget _buildSettings(BuildContext context) {
    final state = _router.status.value;
    final enabled = _router.enabled.value;
    final stopping = _requestingStop || state.phase == 'stopping';
    final busy = _router.blocksLocalPlayback || _requestingStart || stopping;
    final showRoute = busy || (enabled && state.supported);
    final choices = showRoute
        ? ref.watch(appRouterDevicesProvider)
        : const AsyncData(<Uac2DeviceInfo>[]);
    final devices = (choices.asData?.value ?? [])
        .where((device) => device.deviceName != null)
        .toList();
    final device =
        devices
            .where(
              (device) =>
                  device.deviceName ==
                  (state.ownsUsb ? state.deviceName : _deviceName),
            )
            .firstOrNull ??
        (!state.ownsUsb && devices.length == 1 ? devices.single : null);
    final sourceLabel = state.ownsUsb
        ? state.sourceLabel ?? state.sourcePackage
        : _source?.label;
    final dacLabel =
        (state.ownsUsb ? state.diagnostics.currentSession?.dacProduct : null) ??
        device?.productName;
    final canEdit = !busy && !_saving;
    final error = _error ?? state.error;
    final text = Theme.of(context).textTheme;
    final caption = text.bodyMedium?.copyWith(
      color: context.adaptiveTextTertiary,
    );
    final sectionHint = text.bodySmall?.copyWith(
      color: context.adaptiveTextTertiary,
    );
    return SettingsScaffold(
      title: l10n.appRouterTitle,
      footer: showRoute
          ? _RouterFooter(
              busy: busy,
              onPressed: busy
                  ? (stopping || _saving ? null : _stop)
                  : (_source != null && device != null && canEdit
                        ? () => _start(device)
                        : null),
            )
          : null,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _contentWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!showRoute) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.spacingXs,
                  ),
                  child: Text(l10n.appRouterSubtitle, style: caption),
                ),
                const SizedBox(height: AppConstants.spacingLg),
              ],
              if (showRoute) ...[
                SettingsSectionHeader(
                  l10n.appRouterRoutingSection,
                  sectionId: 'app-router-routing',
                ),
                _RoutePanel(
                  state: state,
                  checkingPermissions: _requestingStart,
                  stopping: stopping,
                  refreshAction: busy
                      ? null
                      : IconButton(
                          tooltip: l10n.appRouterRefresh,
                          onPressed: choices.isLoading || _saving
                              ? null
                              : () => ref.invalidate(appRouterDevicesProvider),
                          icon: const Icon(LucideIcons.refreshCw, size: 20),
                        ),
                  source: _RouteEndpoint(
                    icon: LucideIcons.music2,
                    label: l10n.appRouterSource,
                    value: sourceLabel,
                    placeholder: state.ownsUsb
                        ? l10n.signalNotReported
                        : l10n.appRouterChooseSource,
                    onTap: canEdit ? _pickSource : null,
                  ),
                  output: _RouteEndpoint(
                    icon: LucideIcons.usb,
                    label: l10n.appRouterDac,
                    value: dacLabel,
                    placeholder: state.ownsUsb
                        ? l10n.signalNotReported
                        : l10n.appRouterChooseDac,
                    onTap: canEdit && devices.isNotEmpty
                        ? () => _pickDevice(devices, device?.deviceName)
                        : null,
                  ),
                  deviceStatus: busy
                      ? null
                      : choices.isLoading
                      ? const LinearProgressIndicator()
                      : choices.hasError
                      ? _RouteMessage(_message(choices.error!), error: true)
                      : devices.isEmpty
                      ? _RouteMessage(l10n.appRouterNoDacs)
                      : null,
                ),
                const SizedBox(height: AppConstants.spacingLg),
              ],
              if (error != null) ...[
                _RouteMessage(error, error: true),
                const SizedBox(height: AppConstants.spacingMd),
              ],
              if (showRoute &&
                  canEdit &&
                  _source != null &&
                  device != null) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.spacingXs,
                  ),
                  child: Text(l10n.appRouterStartHint, style: sectionHint),
                ),
                const SizedBox(height: AppConstants.spacingMd),
              ],
              if (state.supported) ...[
                SettingsSectionHeader(
                  l10n.appRouterOptionsSection,
                  sectionId: 'app-router-options',
                  tag: l10n.experimental,
                ),
                SettingsCard(
                  children: [
                    ToggleSetting(
                      icon: LucideIcons.route,
                      title: l10n.appRouterEnable,
                      subtitle: l10n.appRouterEnableHint,
                      value: enabled,
                      enabled: !_saving && !stopping,
                      onChanged: _setEnabled,
                    ),
                    if (showRoute) ...[
                      const SettingsDivider(),
                      ToggleSetting(
                        icon: LucideIcons.volumeX,
                        title: l10n.appRouterSilencePhoneOutput,
                        subtitle: l10n.appRouterPhoneOutputSummary,
                        value: _router.silencePhoneOutput.value,
                        enabled: canEdit,
                        onChanged: _setSilencePhoneOutput,
                      ),
                    ],
                  ],
                ),
              ] else ...[
                SettingsSectionHeader(
                  l10n.appRouterOptionsSection,
                  sectionId: 'app-router-options',
                ),
                SettingsCard(
                  children: [
                    InfoSetting(
                      icon: LucideIcons.route,
                      title: l10n.appRouterTitle,
                      subtitle: l10n.appRouterUnavailable,
                    ),
                  ],
                ),
              ],
              if (state.supported || state.diagnostics.hasSessions) ...[
                const SizedBox(height: AppConstants.spacingLg),
                SettingsSectionHeader(
                  l10n.appRouterDiagnosticsTitle,
                  sectionId: 'app-router-diagnostics',
                ),
                _SessionDiagnostics(
                  state: state,
                  onCopy: _copyingDiagnostics || !state.diagnostics.hasSessions
                      ? null
                      : _copyDiagnostics,
                ),
              ],
              const SizedBox(height: AppConstants.spacingLg),
              const _RouterHelp(),
            ],
          ),
        ),
      ),
    );
  }
}

class _RouterFooter extends StatelessWidget {
  const _RouterFooter({required this.busy, required this.onPressed});

  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(
        AppConstants.spacingMd,
        AppConstants.spacingSm,
        AppConstants.spacingMd,
        AppConstants.spacingMd,
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _contentWidth),
          child: SizedBox(
            width: double.infinity,
            child: busy
                ? OutlinedButton.icon(
                    onPressed: onPressed,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      backgroundColor: AppColors.surface.withValues(alpha: 0.9),
                      foregroundColor: AppColors.textPrimary,
                      side: BorderSide(
                        color: context.flickOutlineColor(
                          AppColors.glassBorderStrong,
                        ),
                      ),
                      shape: const StadiumBorder(),
                      elevation: 6,
                      shadowColor: Colors.black.withValues(alpha: 0.45),
                    ),
                    icon: const Icon(LucideIcons.square, size: 18),
                    label: Text(l10n.appRouterStop),
                  )
                : FilledButton.icon(
                    onPressed: onPressed,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      backgroundColor: AppColors.accentLight,
                      foregroundColor: AppColors.background,
                      disabledBackgroundColor: AppColors.surfaceLight
                          .withValues(alpha: 0.7),
                      disabledForegroundColor: AppColors.textTertiary,
                      shape: const StadiumBorder(),
                      elevation: 6,
                      shadowColor: Colors.black.withValues(alpha: 0.45),
                    ),
                    icon: const Icon(LucideIcons.play, size: 18),
                    label: Text(l10n.appRouterStart),
                  ),
          ),
        ),
      ),
    );
  }
}

class _RoutePanel extends StatelessWidget {
  const _RoutePanel({
    required this.state,
    required this.checkingPermissions,
    required this.stopping,
    required this.source,
    required this.output,
    this.refreshAction,
    this.deviceStatus,
  });

  final AppRouterStatus state;
  final bool checkingPermissions;
  final bool stopping;
  final Widget source;
  final Widget output;
  final Widget? refreshAction;
  final Widget? deviceStatus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final waiting = switch (state.phase) {
      _ when stopping => l10n.appRouterStopping,
      'preparing' => l10n.appRouterPreparing,
      'awaitingConsent' => l10n.appRouterConsent,
      'starting' => l10n.appRouterStarting,
      _ when checkingPermissions && !state.ownsUsb =>
        l10n.appRouterCheckingPermissions,
      _ => null,
    };
    final (phase, statusIcon, statusColor) = switch (state.phase) {
      _ when waiting != null => (
        waiting,
        LucideIcons.loaderCircle,
        AppColors.textSecondary,
      ),
      'capturing' when state.active => (
        l10n.appRouterCapturing,
        LucideIcons.audioLines,
        AppColors.success,
      ),
      'error' => (
        l10n.appRouterFailed,
        LucideIcons.circleAlert,
        theme.colorScheme.error,
      ),
      _ => (l10n.appRouterStopped, LucideIcons.circle, AppColors.textSecondary),
    };
    return SettingsCard(
      children: [
        Padding(
          padding: const EdgeInsets.all(AppConstants.spacingLg),
          child: Row(
            children: [
              Container(
                width: context.scaleSize(AppConstants.containerSizeMd),
                height: context.scaleSize(AppConstants.containerSizeMd),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.glassBackgroundStrong,
                  borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                ),
                child: Icon(
                  statusIcon,
                  color: statusColor,
                  size: context.responsiveIcon(AppConstants.iconSizeLg),
                ),
              ),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      liveRegion: true,
                      child: Text(phase, style: theme.textTheme.titleMedium),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.appRouterSubtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              ?refreshAction,
            ],
          ),
        ),
        const SettingsDivider(),
        source,
        const SettingsDivider(),
        output,
        ?deviceStatus,
        const SettingsDivider(),
        _CaptureDetails(state: state),
        if (state.active &&
            state.capturedSamples >= 480000 &&
            state.nonSilentSamples == 0) ...[
          const SettingsDivider(),
          _RouteMessage(l10n.appRouterNoAudio),
        ],
      ],
    );
  }
}

class _CaptureDetails extends StatelessWidget {
  const _CaptureDetails({required this.state});

  final AppRouterStatus state;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final detailStyle = text.bodySmall?.copyWith(
      color: context.adaptiveTextTertiary,
    );
    return Padding(
      padding: const EdgeInsets.all(AppConstants.spacingLg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: context.scaleSize(AppConstants.containerSizeMd),
            height: context.scaleSize(AppConstants.containerSizeMd),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.glassBackgroundStrong,
              borderRadius: BorderRadius.circular(AppConstants.radiusSm),
            ),
            child: Icon(
              LucideIcons.audioLines,
              color: context.adaptiveTextSecondary,
              size: context.responsiveIcon(AppConstants.iconSizeLg),
            ),
          ),
          const SizedBox(width: AppConstants.spacingMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.appRouterFormat, style: text.titleMedium),
                const SizedBox(height: 2),
                Text(
                  l10n.appRouterSourceUnverified,
                  style: text.bodyMedium?.copyWith(
                    color: context.adaptiveTextTertiary,
                  ),
                ),
                if (state.active && state.dacSampleRate > 0) ...[
                  const SizedBox(height: AppConstants.spacingXxs),
                  Text(
                    l10n.appRouterDacRate(state.dacSampleRate),
                    style: detailStyle,
                  ),
                ],
                if (state.phoneOutputSilenced) ...[
                  const SizedBox(height: AppConstants.spacingXxs),
                  Text(l10n.appRouterPhoneOutputSilenced, style: detailStyle),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RouteEndpoint extends StatelessWidget {
  const _RouteEndpoint({
    required this.icon,
    required this.label,
    required this.value,
    required this.placeholder,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String? value;
  final String placeholder;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap == null
            ? null
            : () {
                AppHaptics.tap();
                onTap!();
              },
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingLg),
          child: Row(
            children: [
              Container(
                width: context.scaleSize(AppConstants.containerSizeMd),
                height: context.scaleSize(AppConstants.containerSizeMd),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.glassBackgroundStrong,
                  borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                ),
                child: Icon(
                  icon,
                  size: context.responsiveIcon(AppConstants.iconSizeLg),
                  color: onTap == null
                      ? context.adaptiveTextTertiary
                      : context.adaptiveTextSecondary,
                ),
              ),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: text.titleMedium?.copyWith(
                        color: onTap == null
                            ? context.adaptiveTextTertiary
                            : context.adaptiveTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value ?? placeholder,
                      style: text.bodyMedium?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null)
                Icon(
                  LucideIcons.chevronRight,
                  size: 20,
                  color: context.adaptiveTextTertiary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RouteMessage extends StatelessWidget {
  const _RouteMessage(this.message, {this.error = false});

  final String message;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = error ? theme.colorScheme.error : AppColors.textSecondary;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingMd,
        vertical: AppConstants.spacingSm,
      ),
      child: Semantics(
        liveRegion: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              error ? LucideIcons.circleAlert : LucideIcons.info,
              color: color,
              size: 18,
            ),
            const SizedBox(width: AppConstants.spacingXs),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RouterHelp extends StatelessWidget {
  const _RouterHelp();

  void _open(BuildContext context) {
    showSettingsInfoSheet(
      context,
      icon: LucideIcons.route,
      title: l10n.appRouterHowItWorks,
      intro: l10n.appRouterPermissions,
      sections: [
        SettingsInfoSection(body: l10n.appRouterAfterStart),
        SettingsInfoSection(
          heading: l10n.appRouterEchoTitle,
          body:
              '${l10n.appRouterEchoWarning}\n\n'
              '${l10n.appRouterSilencePhoneOutputHint}',
        ),
        SettingsInfoSection(body: l10n.appRouterCaptureExplanation),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        onTap: () => _open(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.spacingSm,
            vertical: AppConstants.spacingSm,
          ),
          child: Row(
            children: [
              const Icon(
                LucideIcons.info,
                size: 20,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: AppConstants.spacingSm),
              Expanded(
                child: Text(
                  l10n.appRouterHowItWorks,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              const Icon(
                LucideIcons.chevronRight,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SessionDiagnostics extends StatelessWidget {
  const _SessionDiagnostics({required this.state, required this.onCopy});

  final AppRouterStatus state;
  final VoidCallback? onCopy;

  @override
  Widget build(BuildContext context) {
    final diagnostics = state.diagnostics;
    final text = Theme.of(context).textTheme;
    final caption = text.bodySmall?.copyWith(
      color: context.adaptiveTextTertiary,
    );
    return SettingsCard(
      children: [
        if (diagnostics.currentSession case final session?) ...[
          _DiagnosticSession(
            icon: LucideIcons.activity,
            title: l10n.appRouterDiagnosticsCurrent,
            session: session,
            buffer: state.active && session.nativeStatsAvailable
                ? state.bufferFillMs
                : null,
          ),
          if (diagnostics.lastSession != null) const SettingsDivider(),
        ],
        if (diagnostics.lastSession case final session?)
          _DiagnosticSession(
            icon: LucideIcons.history,
            title: l10n.appRouterDiagnosticsLast,
            session: session,
          ),
        if (diagnostics.hasSessions) const SettingsDivider(),
        Padding(
          padding: const EdgeInsets.all(AppConstants.spacingLg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                diagnostics.hasSessions
                    ? l10n.appRouterDiagnosticsHint
                    : l10n.appRouterDiagnosticsEmpty,
                style: caption,
              ),
              const SizedBox(height: AppConstants.spacingMd),
              OutlinedButton.icon(
                onPressed: onCopy,
                style: OutlinedButton.styleFrom(minimumSize: _touchTarget),
                icon: const Icon(LucideIcons.copy, size: 18),
                label: Text(l10n.appRouterCopyDiagnostics),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DiagnosticSession extends StatelessWidget {
  const _DiagnosticSession({
    required this.icon,
    required this.title,
    required this.session,
    this.buffer,
  });

  final IconData icon;
  final String title;
  final AppRouterSessionDiagnostics session;
  final int? buffer;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final caption = text.bodyMedium?.copyWith(
      color: context.adaptiveTextTertiary,
    );
    return Padding(
      padding: const EdgeInsets.all(AppConstants.spacingLg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: context.scaleSize(AppConstants.containerSizeMd),
            height: context.scaleSize(AppConstants.containerSizeMd),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.glassBackgroundStrong,
              borderRadius: BorderRadius.circular(AppConstants.radiusSm),
            ),
            child: Icon(
              icon,
              color: context.adaptiveTextSecondary,
              size: context.responsiveIcon(AppConstants.iconSizeLg),
            ),
          ),
          const SizedBox(width: AppConstants.spacingMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleMedium),
                const SizedBox(height: 2),
                Text(
                  l10n.appRouterDiagnosticsSummary(
                    session.elapsedMs ~/ 1000,
                    session.underruns?.toString() ?? l10n.signalNotReported,
                    session.droppedSamples?.toString() ??
                        l10n.signalNotReported,
                  ),
                  style: caption,
                ),
                if (buffer case final fill?)
                  Text(l10n.appRouterBufferFill(fill), style: caption),
                if (session.error case final error?)
                  Padding(
                    padding: const EdgeInsets.only(
                      top: AppConstants.spacingXxs,
                    ),
                    child: Text(
                      error,
                      style: text.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SourcePicker extends StatefulWidget {
  const _SourcePicker({required this.sources, this.selectedPackage});
  final Future<List<AppRouterSource>> sources;
  final String? selectedPackage;

  @override
  State<_SourcePicker> createState() => _SourcePickerState();
}

class _SourcePickerState extends State<_SourcePicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.7,
          ),
          child: FutureBuilder(
            future: widget.sources,
            builder: (context, snapshot) {
              final sources = (snapshot.data ?? [])
                  .where(
                    (source) => '${source.label} ${source.packageName}'
                        .toLowerCase()
                        .contains(_query),
                  )
                  .toList();
              return ListView.builder(
                shrinkWrap: true,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.only(bottom: AppConstants.spacingSm),
                itemCount: sources.isEmpty ? 2 : sources.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _PickerTitle(l10n.appRouterChooseSource),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppConstants.spacingMd,
                            0,
                            AppConstants.spacingMd,
                            AppConstants.spacingXs,
                          ),
                          child: TextField(
                            decoration: InputDecoration(
                              labelText: l10n.appRouterSearchApps,
                              prefixIcon: const Icon(
                                LucideIcons.search,
                                size: 20,
                              ),
                              filled: true,
                              fillColor: AppColors.glassBackground,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  AppConstants.radiusMd,
                                ),
                              ),
                            ),
                            onChanged: (value) => setState(
                              () => _query = value.trim().toLowerCase(),
                            ),
                          ),
                        ),
                      ],
                    );
                  }
                  if (snapshot.hasError) {
                    return _RouteMessage(
                      _message(snapshot.error!),
                      error: true,
                    );
                  }
                  if (!snapshot.hasData) return const LinearProgressIndicator();
                  if (sources.isEmpty) {
                    return _RouteMessage(l10n.appRouterNoApps);
                  }
                  final source = sources[index - 1];
                  return _PickerOption(
                    title: source.label,
                    subtitle: source.packageName,
                    selected: source.packageName == widget.selectedPackage,
                    onTap: () => Navigator.of(context).pop(source),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PickerTitle extends StatelessWidget {
  const _PickerTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppConstants.spacingMd,
      0,
      AppConstants.spacingMd,
      AppConstants.spacingSm,
    ),
    child: Semantics(
      header: true,
      child: Text(title, style: Theme.of(context).textTheme.titleLarge),
    ),
  );
}

class _PickerOption extends StatelessWidget {
  const _PickerOption({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(title),
    subtitle: Text(
      subtitle,
      style: const TextStyle(color: AppColors.textSecondary),
    ),
    selected: selected,
    selectedTileColor: AppColors.glassBackground,
    trailing: selected ? const Icon(LucideIcons.check, size: 20) : null,
    onTap: onTap,
  );
}
