import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/adaptive_color_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../data/database.dart';
import '../../../data/repositories/network_sync_repository.dart';
import '../../../data/repositories/network_sync_schedule_repository.dart';
import '../../../l10n/settings_l10n.dart';
import '../../../providers/network_sync_provider.dart';
import '../../../services/network_sync/network_sync_scheduler.dart';
import '../../../services/network_sync/schedule_policy.dart';
import '../../../widgets/common/flick_snackbar.dart';
import '../screens/network_server_edit_screen.dart';
import 'network_connection_widgets.dart';
import 'settings_widgets.dart';

/// Per-server opt-in automatic sync configuration and status.
///
/// Absence of a persisted row means manual-only sync. Enabling requires a
/// completed library checkpoint so the first scheduled run always reconciles
/// against a trusted baseline.
class NetworkSyncScheduleSection extends ConsumerStatefulWidget {
  const NetworkSyncScheduleSection({super.key, required this.server});

  final NetworkServerEntity server;

  @override
  ConsumerState<NetworkSyncScheduleSection> createState() =>
      _NetworkSyncScheduleSectionState();
}

class _NetworkSyncScheduleSectionState
    extends ConsumerState<NetworkSyncScheduleSection> {
  static const _warningColor = Color(0xFFE0A030);

  NetworkSyncScheduleRepository get _repository =>
      NetworkSyncScheduleRepository(isar: Database.instance);

  NetworkSyncRepository get _syncRepository =>
      NetworkSyncRepository(isar: Database.instance);

  NetworkSyncScheduleEntity? _schedule;
  DateTime? _lastSuccess;
  NetworkSyncConditionSnapshot _conditions = const NetworkSyncConditionSnapshot(
    isConnected: false,
  );
  bool _hasPendingScope = false;
  bool _loading = true;
  bool _saving = false;
  StreamSubscription<NetworkSyncScheduleEntity?>? _subscription;
  Timer? _conditionTimer;

  @override
  void initState() {
    super.initState();
    _subscription = _repository.watchSchedule(widget.server.id).listen((
      schedule,
    ) {
      if (!mounted) return;
      setState(() {
        _schedule = schedule;
        _loading = false;
      });
      unawaited(_refreshContext());
    });
    ref.listenManual<NetworkSyncState>(networkSyncProvider, (previous, next) {
      final before = previous?.jobFor(widget.server.id)?.status;
      final after = next.jobFor(widget.server.id)?.status;
      if (before != after) unawaited(_refreshContext());
    });
    unawaited(_loadAll());
    _conditionTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => unawaited(_refreshContext()),
    );
  }

  @override
  void dispose() {
    _conditionTimer?.cancel();
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  Future<void> _loadAll() async {
    try {
      final schedule = await _repository.getSchedule(widget.server.id);
      final lastSuccess = await _repository.lastSuccessfulLibrarySyncAt(
        widget.server.id,
      );
      final scope = await _syncRepository.getScopeEntity(widget.server.id);
      final conditions = await NetworkSyncScheduler.instance.readConditions();
      if (!mounted) return;
      setState(() {
        _schedule = schedule;
        _lastSuccess = lastSuccess;
        _hasPendingScope = scope?.hasPendingScope ?? false;
        _conditions = conditions;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _refreshContext() async {
    try {
      final lastSuccess = await _repository.lastSuccessfulLibrarySyncAt(
        widget.server.id,
      );
      final scope = await _syncRepository.getScopeEntity(widget.server.id);
      final conditions = await NetworkSyncScheduler.instance.readConditions();
      if (!mounted) return;
      setState(() {
        _lastSuccess = lastSuccess;
        _hasPendingScope = scope?.hasPendingScope ?? false;
        _conditions = conditions;
      });
    } catch (_) {
      // Keep the last known snapshot; the next refresh retries.
    }
  }

  Future<void> _save({
    bool? enabled,
    int? intervalHours,
    bool? wifiOnly,
    bool? requiresCharging,
  }) async {
    if (_saving) return;
    final current = _schedule;
    final nextEnabled = enabled ?? current?.enabled ?? false;
    final nextInterval =
        intervalHours ??
        current?.intervalHours ??
        NetworkSyncSchedulePolicy.defaultIntervalHours;
    final nextWifiOnly = wifiOnly ?? current?.wifiOnly ?? true;
    final nextCharging = requiresCharging ?? current?.requiresCharging ?? false;
    setState(() => _saving = true);
    try {
      await _repository.saveSettings(
        serverId: widget.server.id,
        enabled: nextEnabled,
        intervalHours: nextInterval,
        wifiOnly: nextWifiOnly,
        requiresCharging: nextCharging,
      );
      await NetworkSyncScheduler.instance.notifySchedulesChanged();
      await _refreshContext();
    } on NetworkSyncScheduleRequiresSyncException {
      if (mounted) {
        ScaffoldMessenger.of(context).showFlickSnackBar(
          SnackBar(content: Text(l10n.networkAutoSyncRequiresSync)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showFlickSnackBar(
          SnackBar(content: Text(l10n.networkAutoSyncSaveFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickFrequency() async {
    final current =
        _schedule?.intervalHours ??
        NetworkSyncSchedulePolicy.defaultIntervalHours;
    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppConstants.spacingLg),
              child: Text(
                l10n.networkAutoSyncFrequency,
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
            ),
            for (final hours in NetworkSyncSchedulePolicy.supportedIntervals)
              ListTile(
                title: Text(l10n.networkAutoSyncEveryHours(hours)),
                trailing: current == hours
                    ? const Icon(LucideIcons.check)
                    : null,
                onTap: () => Navigator.of(sheetContext).pop(hours),
              ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    await _save(intervalHours: picked);
  }

  Future<void> _resume() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await _repository.resume(widget.server.id);
      await NetworkSyncScheduler.instance.notifySchedulesChanged();
      await _refreshContext();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _editCredentials() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => NetworkServerEditScreen(server: widget.server),
      ),
    );
    if (changed == true && mounted) {
      await _refreshContext();
    }
  }

  String? _waitingReason(NetworkSyncScheduleDecision? decision) {
    final block = decision?.block;
    return switch (block) {
      NetworkSyncScheduleBlock.offline => l10n.networkAutoSyncWaitingOffline,
      NetworkSyncScheduleBlock.wifiOrEthernetRequired =>
        l10n.networkAutoSyncWaitingWifi,
      NetworkSyncScheduleBlock.chargingRequired =>
        l10n.networkAutoSyncWaitingCharging,
      NetworkSyncScheduleBlock.pendingScope =>
        l10n.networkAutoSyncWaitingPendingScope,
      NetworkSyncScheduleBlock.notYetDue => l10n.networkAutoSyncWaitingNotDue,
      NetworkSyncScheduleBlock.noCompletedLibrarySync =>
        l10n.networkAutoSyncRequiresSync,
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final schedule = _schedule;
    final enabled = schedule?.enabled ?? false;
    final intervalHours = NetworkSyncSchedulePolicy.normalizeInterval(
      schedule?.intervalHours,
    );
    final wifiOnly = schedule?.wifiOnly ?? true;
    final requiresCharging = schedule?.requiresCharging ?? false;
    final hasSuccess = _lastSuccess != null;
    final suspension = schedule?.suspensionReason;
    final suspended = enabled && suspension != null;
    final decision = enabled && schedule != null && !suspended
        ? NetworkSyncSchedulePolicy.evaluate(
            schedule: schedule,
            now: DateTime.now(),
            lastSuccessfulLibrarySyncAt: _lastSuccess,
            conditions: _conditions,
            hasPendingScope: _hasPendingScope,
            serverExists: true,
          )
        : null;
    final waitingReason = suspended ? null : _waitingReason(decision);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsSectionHeader(l10n.networkAutoSync),
        if (suspended)
          Container(
            margin: const EdgeInsets.only(bottom: AppConstants.spacingSm),
            padding: const EdgeInsets.all(AppConstants.spacingMd),
            decoration: BoxDecoration(
              color: _warningColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(AppConstants.radiusLg),
              border: Border.all(color: _warningColor.withValues(alpha: 0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      LucideIcons.pauseCircle,
                      size: 18,
                      color: _warningColor,
                    ),
                    const SizedBox(width: AppConstants.spacingSm),
                    Expanded(
                      child: Text(
                        l10n.networkAutoSyncWaitingSuspended,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: context.adaptiveTextPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.spacingXs),
                Text(
                  suspension == 'auth'
                      ? l10n.networkAutoSyncPausedAuth
                      : l10n.networkAutoSyncPausedEmpty,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.adaptiveTextSecondary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: AppConstants.spacingSm),
                Wrap(
                  spacing: AppConstants.spacingSm,
                  runSpacing: AppConstants.spacingXs,
                  children: [
                    if (suspension == 'auth')
                      OutlinedButton.icon(
                        onPressed: _saving ? null : _editCredentials,
                        icon: const Icon(LucideIcons.pencil, size: 15),
                        label: Text(l10n.networkSyncActionUpdateCredentials),
                      ),
                    FilledButton.icon(
                      onPressed: _saving ? null : _resume,
                      icon: const Icon(LucideIcons.play, size: 15),
                      label: Text(l10n.networkAutoSyncResume),
                    ),
                  ],
                ),
              ],
            ),
          ),
        SettingsCard(
          children: [
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(AppConstants.spacingLg),
                child: Center(child: LinearProgressIndicator()),
              )
            else ...[
              _ScheduleSwitchTile(
                icon: LucideIcons.calendarClock,
                title: l10n.networkAutoSync,
                subtitle: hasSuccess
                    ? l10n.networkAutoSyncSubtitle
                    : l10n.networkAutoSyncRequiresSync,
                value: enabled,
                enabled: !_saving && (hasSuccess || enabled),
                onChanged: (value) {
                  AppHaptics.tap();
                  unawaited(_save(enabled: value));
                },
              ),
              const SettingsDivider(),
              ActionButton(
                icon: LucideIcons.timer,
                title: l10n.networkAutoSyncFrequency,
                subtitle: l10n.networkAutoSyncEveryHours(intervalHours),
                onTap: _saving ? null : _pickFrequency,
              ),
              const SettingsDivider(),
              _ScheduleSwitchTile(
                icon: LucideIcons.wifi,
                title: l10n.networkAutoSyncWifiOnly,
                subtitle: l10n.networkAutoSyncWifiOnlySubtitle,
                value: wifiOnly,
                enabled: !_saving,
                onChanged: (value) {
                  AppHaptics.tap();
                  unawaited(_save(wifiOnly: value));
                },
              ),
              const SettingsDivider(),
              _ScheduleSwitchTile(
                icon: LucideIcons.batteryCharging,
                title: l10n.networkAutoSyncChargingOnly,
                subtitle: l10n.networkAutoSyncChargingOnlySubtitle,
                value: requiresCharging,
                enabled: !_saving,
                onChanged: (value) {
                  AppHaptics.tap();
                  unawaited(_save(requiresCharging: value));
                },
              ),
              if (enabled) ...[
                const SettingsDivider(),
                InfoSetting(
                  icon: LucideIcons.checkCircle2,
                  title: l10n.networkAutoSyncLastSuccess,
                  subtitle: _lastSuccess == null
                      ? l10n.neverSynced
                      : formatNetworkDate(_lastSuccess!),
                ),
                if (schedule?.nextEligibleAt != null) ...[
                  const SettingsDivider(),
                  InfoSetting(
                    icon: LucideIcons.calendar,
                    title: l10n.networkAutoSyncNextEligible,
                    subtitle: formatNetworkDate(schedule!.nextEligibleAt!),
                  ),
                ],
                if (waitingReason != null) ...[
                  const SettingsDivider(),
                  InfoSetting(
                    icon: LucideIcons.hourglass,
                    title: l10n.networkAutoSyncWaiting,
                    subtitle: waitingReason,
                  ),
                ],
              ],
              const SettingsDivider(),
              _ScheduleNote(
                icon: LucideIcons.info,
                text: l10n.networkAutoSyncAndroidNote,
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _ScheduleSwitchTile extends StatelessWidget {
  const _ScheduleSwitchTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppConstants.spacingLg),
      child: Row(
        children: [
          SettingsIcon(
            icon: icon,
            color: enabled
                ? context.adaptiveTextSecondary
                : context.adaptiveTextTertiary,
          ),
          const SizedBox(width: AppConstants.spacingMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: context.adaptiveTextPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.adaptiveTextTertiary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppConstants.spacingSm),
          IgnorePointer(
            ignoring: !enabled,
            child: Opacity(
              opacity: enabled ? 1 : 0.5,
              child: CustomSwitch(value: value, onChanged: onChanged),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleNote extends StatelessWidget {
  const _ScheduleNote({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppConstants.spacingLg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: context.adaptiveTextTertiary),
          const SizedBox(width: AppConstants.spacingSm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.adaptiveTextTertiary,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
