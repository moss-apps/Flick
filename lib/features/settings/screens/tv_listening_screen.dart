import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/features/settings/widgets/settings_widgets.dart';
import 'package:flick/l10n/settings_l10n.dart';
import 'package:flick/providers/app_router_provider.dart';
import 'package:flick/providers/player_provider.dart';
import 'package:flick/providers/tv_listening_provider.dart';
import 'package:flick/services/android_audio_device_service.dart';
import 'package:flick/services/tv_listening_service.dart';
import 'package:flick/widgets/common/flick_snackbar.dart';

const double _contentWidth = 704;

String _message(Object error) {
  if (error is TvListeningStartException) return l10n.tvListeningStartFailed;
  if (error is PlatformException) return error.message ?? error.code;
  return error.toString();
}

class TvListeningScreen extends ConsumerStatefulWidget {
  const TvListeningScreen({super.key});

  @override
  ConsumerState<TvListeningScreen> createState() => _TvListeningScreenState();
}

class _TvListeningScreenState extends ConsumerState<TvListeningScreen> {
  late final TvListeningService _service;
  bool _loading = true;
  bool _busy = false;
  bool _refreshing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = ref.read(tvListeningServiceProvider);
    AndroidAudioDeviceService.instance.deviceInfoNotifier.addListener(
      _onOutputChanged,
    );
    _initialize();
  }

  @override
  void dispose() {
    AndroidAudioDeviceService.instance.deviceInfoNotifier.removeListener(
      _onOutputChanged,
    );
    super.dispose();
  }

  void _onOutputChanged() => unawaited(_service.refresh());

  Future<void> _initialize() async {
    try {
      await _service.refresh();
    } catch (error) {
      _error = _message(error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() {
      _refreshing = true;
      _error = null;
    });
    try {
      await _service.refresh();
    } catch (error) {
      if (mounted) setState(() => _error = _message(error));
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _start() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final router = ref.read(appRouterServiceProvider);
      final player = ref.read(playerServiceProvider);
      await _service.start(
        prepareLocalPlayback: () async {
          await router.initialize();
          if (router.blocksLocalPlayback) {
            throw StateError(l10n.tvListeningStopAppRouter);
          }
          await player.prepareForTvListening();
        },
      );
    } catch (error) {
      if (mounted) setState(() => _error = _message(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stop() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _service.stop();
    } catch (error) {
      if (mounted) setState(() => _error = _message(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copy(String value) async {
    if (value.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showFlickSnackBar(SnackBar(content: Text(l10n.tvListeningCopied)));
  }

  String _phaseLabel(TvListeningStatus status) {
    switch (status.phase) {
      case 'starting':
        return l10n.tvListeningStarting;
      case 'waiting':
        return l10n.tvListeningWaiting;
      case 'receiving':
        return l10n.tvListeningReceiving;
      case 'stopping':
        return l10n.tvListeningStopping;
      case 'error':
        return l10n.tvListeningError;
      default:
        return l10n.tvListeningStopped;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _service.status,
      builder: (context, _) {
        final status = _service.status.value;
        final error = _error ?? status.error;
        final errorIsFatal = _error != null || status.phase == 'error';
        return SettingsScaffold(
          title: l10n.tvListeningTitle,
          actions: [
            IconButton(
              tooltip: l10n.tvListeningRefresh,
              onPressed: _loading || _refreshing ? null : _refresh,
              icon: const Icon(LucideIcons.refreshCw, size: 20),
            ),
          ],
          footer: status.supported ? _buildFooter(status) : null,
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _contentWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.spacingXs,
                    ),
                    child: Text(
                      l10n.tvListeningSubtitle,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppConstants.spacingLg),
                  if (_loading)
                    const LinearProgressIndicator()
                  else if (!status.supported) ...[
                    SettingsSectionHeader(
                      l10n.tvListeningStatusSection,
                      sectionId: 'tv-listening-status',
                    ),
                    SettingsCard(
                      children: [
                        InfoSetting(
                          icon: LucideIcons.tv,
                          title: l10n.tvListeningTitle,
                          subtitle: l10n.tvListeningUnsupported,
                        ),
                      ],
                    ),
                  ] else ...[
                    SettingsSectionHeader(
                      l10n.tvListeningReceiverSection,
                      sectionId: 'tv-listening-receiver',
                    ),
                    SettingsCard(
                      children: [
                        _ValueSetting(
                          icon: LucideIcons.radio,
                          title: l10n.tvListeningStatusSection,
                          value: _phaseLabel(status),
                          emphasis: status.active,
                        ),
                        const SettingsDivider(),
                        _ValueSetting(
                          icon: LucideIcons.headphones,
                          title: l10n.tvListeningWiredOutput,
                          value:
                              status.wiredOutputName ??
                              l10n.tvListeningNoWiredOutput,
                        ),
                        if (status.active) ...[
                          const SettingsDivider(),
                          _CopySetting(
                            icon: LucideIcons.wifi,
                            title: l10n.tvListeningRelayAddress,
                            value: status.endpoint,
                            placeholder: l10n.tvListeningNoAddress,
                            onCopy: () => _copy(status.endpoint),
                          ),
                          const SettingsDivider(),
                          _CopySetting(
                            icon: LucideIcons.shieldCheck,
                            title: l10n.tvListeningPairingCode,
                            value: status.pairingCode,
                            placeholder: l10n.tvListeningStopped,
                            onCopy: () => _copy(status.token ?? ''),
                          ),
                          const SettingsDivider(),
                          _ValueSetting(
                            icon: LucideIcons.audioLines,
                            title: l10n.tvListeningSession,
                            value: l10n.tvListeningStats(
                              status.connectedSeconds,
                              status.bufferMs,
                              status.underruns,
                            ),
                            secondary: status.peer == null
                                ? null
                                : l10n.tvListeningPeer(status.peer!),
                          ),
                        ],
                      ],
                    ),
                    if (status.needsWiredOutput) ...[
                      const SizedBox(height: AppConstants.spacingMd),
                      _MessageCard(
                        icon: LucideIcons.headphones,
                        message: l10n.tvListeningWiredRequired,
                      ),
                    ],
                    const SizedBox(height: AppConstants.spacingLg),
                    SettingsSectionHeader(
                      l10n.tvListeningHelpSection,
                      sectionId: 'tv-listening-help',
                    ),
                    SettingsCard(
                      children: [
                        InfoSetting(
                          icon: LucideIcons.router,
                          title: l10n.tvListeningHowItWorks,
                          subtitle: l10n.tvListeningHowItWorksBody,
                        ),
                        const SettingsDivider(),
                        InfoSetting(
                          icon: LucideIcons.shieldCheck,
                          title: l10n.tvListeningSecurityTitle,
                          subtitle: l10n.tvListeningSecurityHint,
                        ),
                        const SettingsDivider(),
                        InfoSetting(
                          icon: LucideIcons.triangleAlert,
                          title: l10n.tvListeningLatencyTitle,
                          subtitle: l10n.tvListeningLatencyHint,
                        ),
                        const SettingsDivider(),
                        InfoSetting(
                          icon: LucideIcons.play,
                          title: l10n.tvListeningStart,
                          subtitle: l10n.tvListeningStartHint,
                        ),
                      ],
                    ),
                  ],
                  if (error != null) ...[
                    const SizedBox(height: AppConstants.spacingMd),
                    _MessageCard(
                      icon: LucideIcons.triangleAlert,
                      message: error,
                      error: errorIsFatal,
                    ),
                  ],
                  const SizedBox(height: AppConstants.navBarHeight + 40),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFooter(TvListeningStatus status) {
    final busy = _busy || status.phase == 'stopping';
    final canStart = !busy && !status.needsWiredOutput;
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
            child: status.active
                ? OutlinedButton.icon(
                    onPressed: busy ? null : _stop,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      backgroundColor: AppColors.surface.withValues(alpha: 0.9),
                      foregroundColor: AppColors.textPrimary,
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(LucideIcons.square, size: 18),
                    label: Text(l10n.tvListeningStop),
                  )
                : FilledButton.icon(
                    onPressed: canStart ? _start : null,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      backgroundColor: AppColors.accentLight,
                      foregroundColor: AppColors.background,
                      disabledBackgroundColor: AppColors.surfaceLight
                          .withValues(alpha: 0.7),
                      disabledForegroundColor: AppColors.textTertiary,
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(LucideIcons.play, size: 18),
                    label: Text(l10n.tvListeningStart),
                  ),
          ),
        ),
      ),
    );
  }
}

class _ValueSetting extends StatelessWidget {
  const _ValueSetting({
    required this.icon,
    required this.title,
    required this.value,
    this.secondary,
    this.emphasis = false,
  });

  final IconData icon;
  final String title;
  final String value;
  final String? secondary;
  final bool emphasis;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppConstants.spacingLg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SettingsIcon(icon: icon),
          const SizedBox(width: AppConstants.spacingMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.adaptiveTextTertiary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: emphasis
                        ? AppColors.accentLight
                        : context.adaptiveTextPrimary,
                  ),
                ),
                if (secondary != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    secondary!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.adaptiveTextTertiary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CopySetting extends StatelessWidget {
  const _CopySetting({
    required this.icon,
    required this.title,
    required this.value,
    required this.placeholder,
    required this.onCopy,
  });

  final IconData icon;
  final String title;
  final String value;
  final String placeholder;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.spacingLg,
        AppConstants.spacingSm,
        AppConstants.spacingSm,
        AppConstants.spacingSm,
      ),
      child: Row(
        children: [
          SettingsIcon(icon: icon),
          const SizedBox(width: AppConstants.spacingMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.adaptiveTextTertiary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value.isEmpty ? placeholder : value,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: value.isEmpty
                        ? context.adaptiveTextTertiary
                        : context.adaptiveTextPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: l10n.tvListeningCopy,
            onPressed: value.isEmpty ? null : onCopy,
            icon: const Icon(LucideIcons.copy, size: 20),
          ),
        ],
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
    required this.icon,
    required this.message,
    this.error = false,
  });

  final IconData icon;
  final String message;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final color = error ? AppColors.error : AppColors.accentLight;
    return Container(
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: AppConstants.spacingSm),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.adaptiveTextPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
