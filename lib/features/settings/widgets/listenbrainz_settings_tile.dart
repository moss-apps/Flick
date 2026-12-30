import 'package:flutter/material.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flick/widgets/common/flick_snackbar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/utils/responsive.dart';
import 'package:flick/providers/app_preferences_provider.dart';
import 'package:flick/providers/listenbrainz_provider.dart';
import 'package:flick/features/settings/widgets/settings_widgets.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flick/widgets/common/brand_icon.dart';
import 'package:flick/widgets/common/glass_bottom_sheet.dart';
import 'package:flick/l10n/settings_l10n.dart';

/// Self-contained ListenBrainz connect/disconnect tile.
class ListenBrainzSettingsTile extends ConsumerStatefulWidget {
  const ListenBrainzSettingsTile({super.key});

  @override
  ConsumerState<ListenBrainzSettingsTile> createState() =>
      _ListenBrainzSettingsTileState();
}

class _ListenBrainzSettingsTileState
    extends ConsumerState<ListenBrainzSettingsTile> {
  Future<void> _showTokenDialog() async {
    final auth = ref.read(listenbrainzAuthServiceProvider);
    final existing = await auth.getSession();

    final tokenController = TextEditingController(text: existing?.token ?? '');

    if (!mounted) return;

    await showModalBottomSheet(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _TokenInputSheet(
        tokenController: tokenController,
        onConnect: (token) async {
          await auth.connect(token);
          ref.invalidate(listenbrainzSessionProvider);
        },
      ),
    );

    tokenController.dispose();
  }

  Future<void> _disconnect() async {
    final confirmed = await showModalBottomSheet<bool>(
      useRootNavigator: true,
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: AppBottomSheetSurface.decorationFor(context),
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(ctx).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.adaptiveTextTertiary.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.warning_rounded,
                      color: Colors.red,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.englishForFilipino.disconnectListenbrainz,
                          style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                            color: context.adaptiveTextPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.glassBackgroundStrong,
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusMd,
                      ),
                      border: Border.all(
                        color: context.flickOutlineColor(
                          context.adaptiveTextTertiary.withValues(alpha: 0.1),
                        ),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: context.adaptiveTextSecondary,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            l10n.yourListensWillRemainOnListenbrainz,
                            style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                              color: context.adaptiveTextSecondary,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: BorderSide(
                              color: context.flickOutlineColor(
                                context.adaptiveTextTertiary.withValues(
                                  alpha: 0.3,
                                ),
                              ),
                            ),
                            foregroundColor: context.adaptiveTextPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppConstants.radiusMd,
                              ),
                            ),
                          ),
                          child: Text(
                            l10n.cancel,
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppConstants.radiusMd,
                              ),
                            ),
                          ),
                          child: Text(
                            l10n.disconnect,
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) {
      return;
    }

    final auth = ref.read(listenbrainzAuthServiceProvider);
    await auth.disconnect();
    await ref.read(listenbrainzScrobbleQueueProvider).clear();
    ref.invalidate(listenbrainzSessionProvider);
  }

  Future<void> _setScrobblingEnabled(WidgetRef ref, bool value) async {
    await ref
        .read(appPreferencesProvider.notifier)
        .setListenBrainzScrobblingEnabled(value);
    if (!value) {
      await ref.read(listenbrainzScrobbleQueueProvider).clear();
    }
  }

  Widget _buildScrobblingSwitch() {
    return Consumer(
      builder: (context, ref, _) {
        final enabled = ref.watch(
          appPreferencesProvider.select((p) => p.listenBrainzScrobblingEnabled),
        );
        return Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppConstants.radiusMd),
            onTap: () => _setScrobblingEnabled(ref, !enabled),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.glassBackgroundStrong,
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                border: Border.all(
                  color: context.flickOutlineColor(
                    context.adaptiveTextTertiary.withValues(alpha: 0.1),
                  ),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.sync, color: Color(0xFF353070), size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.scrobbleToListenBrainz,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                color: context.adaptiveTextPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.scrobbleToListenBrainzSubtitle,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: context.adaptiveTextSecondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  IgnorePointer(
                    child: CustomSwitch(
                      value: enabled,
                      onChanged: (v) => _setScrobblingEnabled(ref, v),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _showConnectedBottomSheet(String username) async {
    await showModalBottomSheet(
      useRootNavigator: true,
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: AppBottomSheetSurface.decorationFor(context),
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(ctx).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.adaptiveTextTertiary.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4CAF50).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.check_circle,
                      color: Color(0xFF4CAF50),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.englishForFilipino.listenbrainzConnected,
                          style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                            color: context.adaptiveTextPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Consumer(
                          builder: (context, ref, _) {
                            final enabled = ref.watch(
                              appPreferencesProvider.select(
                                (p) => p.listenBrainzScrobblingEnabled,
                              ),
                            );
                            return Text(
                              enabled
                                  ? l10n.yourMusicIsBeingSubmitted
                                  : l10n.scrobblingPaused,
                              style: Theme.of(ctx).textTheme.bodySmall
                                  ?.copyWith(
                                    color: context.adaptiveTextSecondary,
                                  ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.glassBackgroundStrong,
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusMd,
                      ),
                      border: Border.all(
                        color: context.flickOutlineColor(
                          context.adaptiveTextTertiary.withValues(alpha: 0.1),
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF353070,
                            ).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.person,
                            color: Color(0xFF353070),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.englishForFilipino.connectedAccount,
                                style: Theme.of(ctx).textTheme.bodySmall
                                    ?.copyWith(
                                      color: context.adaptiveTextSecondary,
                                    ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                username,
                                style: Theme.of(ctx).textTheme.bodyLarge
                                    ?.copyWith(
                                      color: context.adaptiveTextPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildScrobblingSwitch(),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showTokenDialog();
                      },
                      icon: const Icon(Icons.edit, size: 18),
                      label: Text(l10n.editToken),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(
                          color: context.flickOutlineColor(
                            context.adaptiveTextTertiary.withValues(alpha: 0.3),
                          ),
                        ),
                        foregroundColor: context.adaptiveTextPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusMd,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _disconnect();
                      },
                      icon: const Icon(Icons.logout, size: 18),
                      label: Text(l10n.disconnect),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.withValues(alpha: 0.1),
                        foregroundColor: Colors.red,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusMd,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sessionAsync = ref.watch(listenbrainzSessionProvider);

    return sessionAsync.when(
      loading: () => _buildLoadingTile(context),
      error: (error, stackTrace) => _buildErrorTile(context),
      data: (session) {
        if (session != null) {
          return _buildConnectedTile(context, username: session.username);
        }
        return _buildDisconnectedTile(context);
      },
    );
  }

  Widget _buildLoadingTile(BuildContext context) {
    return _buildTileContainer(
      context,
      child: Row(
        children: [
          _buildLeadingIcon(context),
          const SizedBox(width: AppConstants.spacingMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.listenbrainz,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: context.adaptiveTextPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.loadingSession,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.adaptiveTextTertiary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorTile(BuildContext context) {
    return _buildTapTile(
      context,
      title: l10n.englishForFilipino.listenbrainz,
      subtitle: l10n.couldNotLoadSession,
      onTap: _showTokenDialog,
      trailing: Icon(
        Icons.chevron_right,
        color: context.adaptiveTextTertiary,
        size: 20,
      ),
    );
  }

  Widget _buildConnectedTile(BuildContext context, {required String username}) {
    return _buildTapTile(
      context,
      title: l10n.englishForFilipino.listenbrainz,
      subtitle: l10n.connectedAs(username),
      onTap: () => _showConnectedBottomSheet(username),
      trailing: Icon(
        Icons.check_circle,
        color: const Color(0xFF4CAF50),
        size: 20,
      ),
    );
  }

  Widget _buildDisconnectedTile(BuildContext context) {
    return _buildTapTile(
      context,
      title: l10n.englishForFilipino.listenbrainz,
      subtitle: l10n.connectToSubmitYourListeningHistory,
      onTap: _showTokenDialog,
      trailing: Icon(
        Icons.chevron_right,
        color: context.adaptiveTextTertiary,
        size: 20,
      ),
    );
  }

  Widget _buildTapTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
    required Widget trailing,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: _buildTileContainer(
          context,
          child: Row(
            children: [
              _buildLeadingIcon(context),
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
              trailing,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTileContainer(BuildContext context, {required Widget child}) {
    return Padding(
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      child: child,
    );
  }

  Widget _buildLeadingIcon(BuildContext context) {
    return Container(
      width: context.scaleSize(AppConstants.containerSizeMd),
      height: context.scaleSize(AppConstants.containerSizeMd),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.glassBackgroundStrong,
        borderRadius: BorderRadius.circular(AppConstants.radiusSm),
      ),
      child: BrandIcon(
        asset: BrandAssets.listenbrainz,
        size: context.responsiveIcon(AppConstants.iconSizeMd),
      ),
    );
  }
}

/// Internal bottom sheet for entering and validating a ListenBrainz token.
class _TokenInputSheet extends StatefulWidget {
  const _TokenInputSheet({
    required this.tokenController,
    required this.onConnect,
  });

  final TextEditingController tokenController;
  final Future<void> Function(String token) onConnect;

  @override
  State<_TokenInputSheet> createState() => _TokenInputSheetState();
}

class _TokenInputSheetState extends State<_TokenInputSheet> {
  bool _isConnecting = false;
  bool _obscureToken = true;
  String? _errorMessage;

  Future<void> _connect() async {
    final token = widget.tokenController.text.trim();

    if (token.isEmpty) {
      setState(() => _errorMessage = l10n.pleaseEnterYourListenbrainzUserToken);
      return;
    }

    setState(() {
      _isConnecting = true;
      _errorMessage = null;
    });

    try {
      await widget.onConnect(token);
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showFlickSnackBar(
          SnackBar(
            content: Text(l10n.listenbrainzConnected2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final message =
            e.toString().contains('SocketException') ||
                e.toString().contains('Failed host lookup')
            ? l10n.noInternetConnectionPleaseCheckYour
            : l10n.couldNotConnectToListenbrainzCheck;
        setState(() {
          _isConnecting = false;
          _errorMessage = message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: AppBottomSheetSurface.decorationFor(context),
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle bar
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.adaptiveTextTertiary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
              child: Text(
                l10n.englishForFilipino.connectListenbrainz,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: context.adaptiveTextPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                l10n.copyYourUserTokenFromListenbrainz,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.adaptiveTextSecondary,
                  height: 1.4,
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: InkWell(
                onTap: () async {
                  final uri = Uri.parse('https://listenbrainz.org/settings/');
                  try {
                    final launched = await launchUrl(
                      uri,
                      mode: LaunchMode.externalApplication,
                    );
                    if (!launched && context.mounted) {
                      ScaffoldMessenger.of(context).showFlickSnackBar(
                        SnackBar(
                          content: Text(l10n.couldNotOpenBrowser),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showFlickSnackBar(
                        SnackBar(
                          content: Text(l10n.couldNotOpenLink2(e)),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  }
                },
                borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 4,
                    horizontal: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.open_in_new,
                        size: 16,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        l10n.openListenbrainzOrgSettings,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: TextField(
                controller: widget.tokenController,
                obscureText: _obscureToken,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: l10n.englishForFilipino.userToken,
                  hintText: l10n.pasteYourListenbrainzToken,
                  errorText: _errorMessage,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureToken ? Icons.visibility_off : Icons.visibility,
                      color: context.adaptiveTextTertiary,
                    ),
                    onPressed: () {
                      setState(() => _obscureToken = !_obscureToken);
                    },
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isConnecting ? null : _connect,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusMd,
                      ),
                    ),
                  ),
                  child: _isConnecting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          l10n.connect,
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
