import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/adaptive_color_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/flick_outline.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../data/database.dart';
import '../../../l10n/settings_l10n.dart';
import '../../../providers/network_server_provider.dart';
import '../../../services/network_connection/connection_result.dart';
import '../../../services/network_sync/failure.dart';
import '../widgets/network_connection_widgets.dart';
import '../widgets/network_protocol_meta.dart';
import '../widgets/network_sync_status.dart';
import '../widgets/settings_widgets.dart';

/// Shows the separate endpoint, transport, sign-in and library-access checks
/// for a configured server so a failure names the step that needs attention.
class NetworkConnectionDiagnosticsScreen extends ConsumerWidget {
  const NetworkConnectionDiagnosticsScreen({super.key, required this.server});

  final NetworkServerEntity server;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connectionAsync = ref.watch(
      networkServerConnectionProvider(server),
    );
    final result = connectionAsync.value;
    final checking = connectionAsync.isLoading && !connectionAsync.hasValue;
    final meta = networkProtocolMetaFor(l10n, server.protocol);
    final error = connectionAsync.hasError
        ? NetworkConnectionResult(
            checkedAt: DateTime.now(),
            elapsed: Duration.zero,
            failureCode: NetworkSyncFailureCode.unknown,
            detail: l10n.networkSyncFailureUnknown,
          )
        : result;

    void checkAgain() {
      AppHaptics.tap();
      ref.invalidate(networkServerConnectionProvider(server));
    }

    return SettingsScaffold(
      title: l10n.englishForFilipino.networkConnectionDiagnostics,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SettingsCard(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppConstants.spacingLg),
                child: Row(
                  children: [
                    ColoredSettingsIcon(
                      icon: meta.icon,
                      asset: meta.logoAsset,
                      backgroundColor: AppColors.glassBackgroundStrong,
                      iconColor: context.adaptiveTextSecondary,
                    ),
                    const SizedBox(width: AppConstants.spacingMd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            server.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: context.adaptiveTextPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            server.baseUrl,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: context.adaptiveTextTertiary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppConstants.spacingSm),
                    NetworkConnectionBadge(
                      result: error,
                      checking: checking,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingLg),
          SettingsSectionHeader(l10n.englishForFilipino.connection),
          SettingsCard(
            children: [
              _StageRow(
                label: l10n.networkDiagnosticsEndpoint,
                detail: server.baseUrl,
                state: _stageState(
                  NetworkConnectionStage.endpoint,
                  error,
                  checking,
                ),
              ),
              const SettingsDivider(),
              _StageRow(
                label: l10n.networkDiagnosticsConnecting,
                state: _stageState(
                  NetworkConnectionStage.connecting,
                  error,
                  checking,
                ),
              ),
              const SettingsDivider(),
              _StageRow(
                label: l10n.networkDiagnosticsAuthenticating,
                state: _stageState(
                  NetworkConnectionStage.authenticating,
                  error,
                  checking,
                ),
              ),
              const SettingsDivider(),
              _StageRow(
                label: l10n.networkDiagnosticsLibraryAccess,
                state: _stageState(
                  NetworkConnectionStage.library,
                  error,
                  checking,
                ),
              ),
            ],
          ),
          if (!checking && error != null && !error.success) ...[
            const SizedBox(height: AppConstants.spacingMd),
            Container(
              padding: const EdgeInsets.all(AppConstants.spacingLg),
              decoration: BoxDecoration(
                color: AppColors.glassBackground,
                borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                border: Border.all(
                  color: context.flickOutlineColor(AppColors.glassBorder),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    LucideIcons.triangleAlert,
                    size: 18,
                    color: networkConnectionErrorColor,
                  ),
                  const SizedBox(width: AppConstants.spacingSm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          networkConnectionFailureText(error),
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: context.adaptiveTextSecondary,
                              ),
                        ),
                        if (error.failureCode != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            networkSyncFailureLabel(error.failureCode!.name),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: context.adaptiveTextTertiary,
                                ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (!checking && error != null && error.success) ...[
            const SizedBox(height: AppConstants.spacingMd),
            Row(
              children: [
                const Icon(
                  LucideIcons.checkCircle2,
                  size: 18,
                  color: AppColors.success,
                ),
                const SizedBox(width: AppConstants.spacingSm),
                Expanded(
                  child: Text(
                    l10n.connectionOk,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.adaptiveTextSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (error != null) ...[
            const SizedBox(height: AppConstants.spacingMd),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.spacingXs,
              ),
              child: Wrap(
                spacing: AppConstants.spacingMd,
                runSpacing: AppConstants.spacingXs,
                children: [
                  Text(
                    '${l10n.networkDiagnosticsLastChecked}: ${formatNetworkDate(error.checkedAt)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.adaptiveTextTertiary,
                    ),
                  ),
                  Text(
                    '${error.elapsed.inMilliseconds} ms',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.adaptiveTextTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppConstants.spacingLg),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: checking ? null : checkAgain,
              icon: checking
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(LucideIcons.refreshCw, size: 18),
              label: Text(l10n.checkAgain),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.spacingXs,
            ),
            child: Text(
              l10n.networkDiagnosticsNote,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.adaptiveTextTertiary,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  _StageState _stageState(
    NetworkConnectionStage stage,
    NetworkConnectionResult? result,
    bool checking,
  ) {
    if (checking || result == null) return _StageState.pending;
    if (result.success) return _StageState.passed;
    final failed = result.failedStage.index;
    if (stage.index < failed) return _StageState.passed;
    if (stage.index == failed) return _StageState.failed;
    return _StageState.skipped;
  }
}

enum _StageState { pending, passed, failed, skipped }

class _StageRow extends StatelessWidget {
  const _StageRow({required this.label, required this.state, this.detail});

  final String label;
  final String? detail;
  final _StageState state;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (state) {
      _StageState.pending => (
        LucideIcons.clock,
        context.adaptiveTextTertiary,
      ),
      _StageState.passed => (LucideIcons.checkCircle2, AppColors.success),
      _StageState.failed => (LucideIcons.xCircle, networkConnectionErrorColor),
      _StageState.skipped => (
        LucideIcons.minusCircle,
        context.adaptiveTextTertiary,
      ),
    };
    return Padding(
      padding: const EdgeInsets.all(AppConstants.spacingLg),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: AppConstants.spacingMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: state == _StageState.skipped
                        ? context.adaptiveTextTertiary
                        : context.adaptiveTextPrimary,
                  ),
                ),
                if (detail != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    detail!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
