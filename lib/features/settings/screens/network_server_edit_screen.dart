// Main sources
import 'package:flick/widgets/common/flick_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar_community/isar.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

// App constants and other app UI libraries
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/adaptive_color_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/responsive.dart';

// Database, widgets, and service configurations
import '../../../data/database.dart';
import '../../../data/repositories/network_sync_repository.dart';
import '../../../providers/providers.dart';
import '../../../services/network_connection/connection_result.dart';
import '../../../services/sources/jellyfin_service.dart';
import '../../../services/sources/network_credential_store.dart';
import '../../../services/sources/network_endpoint_policy.dart';
import '../../../services/sources/network_source_service.dart';
import '../../../services/sources/smb_failure.dart';
import '../../../services/sources/smb_service.dart';
import '../../../src/rust/api/smb_api.dart' show SmbEntry;
import '../widgets/network_connection_widgets.dart';
import '../widgets/network_protocol_meta.dart';
import '../widgets/settings_widgets.dart';
import 'package:flick/l10n/settings_l10n.dart';

/// Add or edit a network server. All registered protocols are selectable;
/// each dispatches test/sync/stream through [networkSourceServiceFor].
class NetworkServerEditScreen extends ConsumerStatefulWidget {
  const NetworkServerEditScreen({
    super.key,
    this.server,
    this.initialProtocol,
    this.initialLabel,
    this.initialBaseUrl,
  });

  final NetworkServerEntity? server;

  /// Preselected protocol from the guided add-server flow. When set for a new
  /// server, the protocol picker is skipped and the form opens directly.
  final String? initialProtocol;

  /// Optional display name and endpoint prefilled from local discovery.
  final String? initialLabel;
  final String? initialBaseUrl;

  @override
  ConsumerState<NetworkServerEditScreen> createState() =>
      _NetworkServerEditScreenState();
}

class _NetworkServerEditScreenState
    extends ConsumerState<NetworkServerEditScreen> {
  late final TextEditingController _labelController;
  late final TextEditingController _urlController;
  late final TextEditingController _smbHostController;
  late final TextEditingController _smbPortController;
  late final TextEditingController _smbShareController;
  late final TextEditingController _smbFolderController;
  late final TextEditingController _usernameController;
  late final TextEditingController _passwordController;
  late String _selectedProtocol;
  bool _testing = false;
  bool? _testPassed;
  NetworkConnectionResult? _testResult;
  String? _testError;
  bool _saving = false;
  bool _isValid = false;
  String? _insecureHttpEndpoint;

  bool get _isNew => widget.server == null;
  bool get _busy => _testing || _saving;

  /// Editing an existing server or arriving from the guided type picker keeps
  /// the protocol fixed.
  bool get _protocolLocked => !_isNew || widget.initialProtocol != null;

  bool get _isSmb => _selectedProtocol == NetworkProtocol.smb;

  bool get _showInsecureHttpOption =>
      NetworkProtocol.usesAuthenticatedHttp(_selectedProtocol) &&
      NetworkEndpointPolicy.isInsecureHttp(_urlController.text);

  String get _composedSmbUrl {
    final host = _smbHostController.text
        .trim()
        .replaceFirst(RegExp(r'^smb://', caseSensitive: false), '')
        .replaceAll(RegExp(r'/+$'), '');
    if (host.isEmpty) return '';
    final port = int.tryParse(_smbPortController.text.trim());
    final portPart = port != null && port > 0 && port != 445
        ? (host.contains(':') && !host.startsWith('[')
              ? '[$host]:$port'
              : '$host:$port')
        : host;
    final share = _smbShareController.text
        .trim()
        .replaceAll(RegExp(r'^/+|/+$'), '');
    if (share.isEmpty) return 'smb://$portPart';
    final folder = _smbFolderController.text
        .trim()
        .replaceAll(r'\', '/')
        .replaceAll(RegExp(r'^/+|/+$'), '');
    final segments = <String>[
      Uri.encodeComponent(share),
      if (folder.isNotEmpty)
        ...folder
            .split('/')
            .where((segment) => segment.isNotEmpty)
            .map(Uri.encodeComponent),
    ];
    return 'smb://$portPart/${segments.join('/')}';
  }

  String get _enteredEndpoint => NetworkCredentialStore.normalizeEndpoint(
    _isSmb ? _composedSmbUrl : _urlController.text,
  );

  NetworkProtocolMeta get _meta =>
      networkProtocolMetaFor(l10n, _selectedProtocol);

  @override
  void initState() {
    super.initState();
    final server = widget.server;
    final initial = server?.protocol.isNotEmpty == true
        ? server!.protocol
        : (widget.initialProtocol != null &&
              isSupportedNetworkProtocol(widget.initialProtocol!))
        ? widget.initialProtocol!
        : NetworkProtocol.subsonic;
    _selectedProtocol = initial;
    _labelController = TextEditingController(
      text: server?.label ?? widget.initialLabel ?? '',
    );
    final initialBaseUrl = server?.baseUrl ?? widget.initialBaseUrl ?? '';
    _urlController = TextEditingController(
      text: _selectedProtocol == NetworkProtocol.smb ? '' : initialBaseUrl,
    );
    _smbHostController = TextEditingController();
    _smbPortController = TextEditingController();
    _smbShareController = TextEditingController();
    _smbFolderController = TextEditingController();
    _usernameController = TextEditingController(text: server?.username ?? '');
    _passwordController = TextEditingController();
    if (_selectedProtocol == NetworkProtocol.smb) {
      _populateSmbFields(initialBaseUrl);
    }
    if (server?.allowInsecureHttp ?? false) {
      _insecureHttpEndpoint = _enteredEndpoint;
    }
    _labelController.addListener(_updateValidity);
    _urlController.addListener(_endpointChanged);
    _smbHostController.addListener(_endpointChanged);
    _smbPortController.addListener(_endpointChanged);
    _smbShareController.addListener(_endpointChanged);
    _smbFolderController.addListener(_endpointChanged);
    _isValid = _hasRequiredFields;
  }

  void _populateSmbFields(String? url) {
    if (url == null || url.trim().isEmpty) return;
    try {
      final parsed = SmbService.parseServerUrl(url);
      _smbHostController.text = parsed.host;
      if (parsed.port != 445) _smbPortController.text = '${parsed.port}';
      _smbShareController.text = parsed.share;
      _smbFolderController.text = parsed.rootPath;
    } catch (_) {
      // Leave the fields empty and let validation show a clear message.
    }
  }

  @override
  void dispose() {
    _labelController.dispose();
    _urlController.dispose();
    _smbHostController.dispose();
    _smbPortController.dispose();
    _smbShareController.dispose();
    _smbFolderController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool get _hasRequiredFields {
    if (_labelController.text.trim().isEmpty) return false;
    if (_isSmb) {
      return _smbHostController.text.trim().isNotEmpty &&
          _smbShareController.text.trim().isNotEmpty;
    }
    return _urlController.text.trim().isNotEmpty;
  }

  void _updateValidity() {
    final valid = _hasRequiredFields;
    if (_isValid != valid) setState(() => _isValid = valid);
  }

  void _endpointChanged() {
    setState(() {
      _isValid = _hasRequiredFields;
      if (_enteredEndpoint != _insecureHttpEndpoint) {
        _insecureHttpEndpoint = null;
      }
      _testPassed = null;
      _testResult = null;
      _testError = null;
    });
  }

  NetworkCredentialStore get _credentials => NetworkCredentialStore.instance;

  // Snapshot the endpoint, account and HTTP consent together, before awaiting
  // any login or storage operation.
  NetworkServerEntity _draftEntity() {
    final old = widget.server;
    return NetworkServerEntity()
      ..id = old?.id ?? Isar.autoIncrement
      ..lastSyncedAt = old?.lastSyncedAt
      ..label = _labelController.text.trim()
      ..protocol = _selectedProtocol
      ..baseUrl = _enteredEndpoint
      ..username = _usernameController.text.trim().isEmpty
          ? null
          : _usernameController.text.trim()
      ..allowInsecureHttp =
          _showInsecureHttpOption && _insecureHttpEndpoint == _enteredEndpoint;
  }

  void _validateEndpoint(NetworkServerEntity draft) {
    if (NetworkProtocol.usesAuthenticatedHttp(draft.protocol)) {
      NetworkEndpointPolicy.requireAllowed(draft);
    } else if (draft.protocol == NetworkProtocol.smb) {
      try {
        SmbService.parseServerUrl(draft.baseUrl);
      } on FormatException catch (e) {
        throw NetworkCredentialException(e.message);
      }
    }
  }

  Future<NetworkCredential?> _prepareCredential(
    NetworkServerEntity draft,
    String password,
  ) async {
    _validateEndpoint(draft);
    if (password.isNotEmpty && draft.protocol != NetworkProtocol.upnp) {
      final secret = await networkSourceServiceFor(
        draft.protocol,
      ).resolveToken(draft, password);
      if (secret == null || secret.isEmpty) {
        throw NetworkCredentialException(l10n.credentialMissing(draft.label));
      }
      return NetworkCredential.forServer(
        draft,
        secret,
        password: draft.protocol == NetworkProtocol.jellyfin
            ? password
            : null,
      );
    }
    final old = widget.server;
    if (old != null && NetworkCredentialStore.sameDestination(old, draft)) {
      // Validate the current slot, but don't rewrite it on a label or consent
      // edit. An in-flight renewal may have just rotated its secret.
      await _credentials.read(old);
      draft.credentialRef = old.credentialRef;
    } else if (old != null &&
        (old.credentialRef != null ||
            (old.token?.isNotEmpty ?? false))) {
      throw NetworkCredentialException(l10n.serverPasswordReentryRequired);
    }
    if (draft.credentialRef == null &&
        (draft.protocol == NetworkProtocol.jellyfin ||
            draft.protocol == NetworkProtocol.subsonic)) {
      throw NetworkCredentialException(l10n.credentialMissing(draft.label));
    }
    return null;
  }

  Future<void> _testConnection() async {
    if (_busy) return;
    final draft = _draftEntity();
    final password = _passwordController.text;
    setState(() {
      _testing = true;
      _testPassed = null;
      _testResult = null;
      _testError = null;
    });
    AppHaptics.tap();
    try {
      final credential = await _prepareCredential(draft, password);
      if (credential != null) _credentials.setDraft(draft, credential);
      final result = await ref
          .read(networkConnectionServiceProvider)
          .check(draft);
      if (!mounted) return;
      setState(() {
        _testing = false;
        _testResult = result;
        _testPassed = result.success;
        _testError = result.success
            ? null
            : networkConnectionFailureText(result);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _testing = false;
        _testPassed = false;
        _testResult = null;
        _testError = _humanError(e);
      });
    }
  }

  Future<void> _browseSmb() async {
    if (_busy) return;
    final host = _smbHostController.text
        .trim()
        .replaceFirst(RegExp(r'^smb://', caseSensitive: false), '')
        .replaceAll(RegExp(r'/+$'), '');
    if (host.isEmpty) {
      setState(() {
        _testPassed = false;
        _testResult = null;
        _testError = l10n.smbMissingServerAddress;
      });
      return;
    }
    final port = int.tryParse(_smbPortController.text.trim()) ?? 445;
    if (port < 1 || port > 65535) {
      setState(() {
        _testPassed = false;
        _testResult = null;
        _testError = l10n.smbInvalidServerUrl;
      });
      return;
    }
    AppHaptics.tap();
    var password = _passwordController.text;
    final old = widget.server;
    if (password.isEmpty && old != null) {
      try {
        password = await SmbService.instance.storedPassword(old);
      } catch (_) {
        // The browse sheet will surface sign-in errors from the server.
      }
    }
    if (!mounted) return;
    final selection = await showModalBottomSheet<({String share, String folder})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SmbBrowserSheet(
        host: host,
        port: port,
        user: _usernameController.text.trim(),
        password: password,
        initialShare: _smbShareController.text.trim(),
        initialPath: _smbFolderController.text.trim(),
        service: SmbService.instance,
      ),
    );
    if (selection == null || !mounted) return;
    _smbShareController.text = selection.share;
    _smbFolderController.text = selection.folder;
    setState(() {
      _testPassed = null;
      _testResult = null;
      _testError = null;
      _isValid = _hasRequiredFields;
    });
  }

  Future<void> _save({required bool syncAfter}) async {
    if (_busy || !_isValid) return;
    await _saveDraft(
      _draftEntity(),
      _passwordController.text,
      syncAfter: syncAfter,
    );
  }

  Future<void> _saveDraft(
    NetworkServerEntity draft,
    String password, {
    required bool syncAfter,
  }) async {
    setState(() => _saving = true);
    final old = widget.server;
    final providers = ProviderScope.containerOf(context, listen: false);
    final coordinator = providers.read(networkSyncProvider.notifier);
    String? stagedRef;
    int? savedId;
    try {
      final credential = await _prepareCredential(draft, password);
      if (credential != null) {
        stagedRef = await _credentials.stage(credential);
        draft.credentialRef = stagedRef;
      }
      final configChanged =
          old != null &&
          (old.credentialRef != draft.credentialRef ||
              NetworkSyncRepository.configFingerprint(old) !=
                  NetworkSyncRepository.configFingerprint(draft));
      if (configChanged) {
        await coordinator.onServerConfigurationChanged(old.id);
      }
      await Database.instance.writeTxn(() async {
        if (old != null) {
          final current = await Database.networkServers.get(old.id);
          if (current == null ||
              current.credentialRef != old.credentialRef ||
              current.allowInsecureHttp != old.allowInsecureHttp ||
              !NetworkCredentialStore.sameDestination(current, old)) {
            throw NetworkCredentialException(l10n.credentialSaveConflict);
          }
          draft.lastSyncedAt = configChanged ? null : current.lastSyncedAt;
        }
        savedId = await Database.networkServers.put(draft);
      });
    } catch (e) {
      await _credentials.deleteRef(stagedRef);
      if (mounted) {
        setState(() {
          _saving = false;
          _testPassed = false;
          _testError = _humanError(e);
        });
      }
      return;
    }
    if (old?.credentialRef != draft.credentialRef) {
      await _credentials.deleteRef(old?.credentialRef);
    }
    providers.invalidate(networkServersProvider);
    providers.invalidate(playlistsProvider);
    providers.invalidate(songsProvider);
    providers.invalidate(networkServerConnectionProvider);
    providers.invalidate(networkServerSummaryProvider);
    final idToSync = savedId;
    if (syncAfter && idToSync != null) {
      try {
        await coordinator.enqueue(idToSync);
      } catch (_) {
        // The server is saved; the user can retry sync from its card.
      }
    }
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  String _humanError(Object e) {
    return switch (e) {
      NetworkCredentialException() => e.message,
      JellyfinNetworkException() => e.message,
      SmbFailure() => e.message,
      _ => l10n.couldNotReachTheServer,
    };
  }

  Future<void> _delete() async {
    final server = widget.server;
    if (server == null || _busy) return;
    AppHaptics.tap();
    final confirmed = await FlickDialogs.confirm(
      context,
      title: l10n.englishForFilipino.removeServer,
      message: l10n.deleteAndAllSongsAndPlaylists(server.label),
      confirmLabel: l10n.englishForFilipino.delete,
      destructive: true,
    );
    if (!confirmed || !mounted || _busy) return;
    setState(() => _saving = true);
    final providers = ProviderScope.containerOf(context, listen: false);
    try {
      await providers.read(networkServerManagementServiceProvider).removeServer(
        server,
        prepareRemoval: providers
            .read(networkSyncProvider.notifier)
            .prepareServerRemoval,
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _testPassed = false;
          _testResult = null;
          _testError = l10n.networkServerRemovalFailed;
        });
      }
      return;
    } finally {
      providers
          .read(librarySourceProvider.notifier)
          .handleServerRemoved(server.id);
      providers.invalidate(networkServersProvider);
      providers.invalidate(playlistsProvider);
      providers.invalidate(songsProvider);
      providers.invalidate(networkServerConnectionProvider);
      providers.invalidate(networkServerSummaryProvider);
    }
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  IconData get _testIcon => _testPassed == null
      ? LucideIcons.wifi
      : _testPassed!
      ? LucideIcons.checkCircle
      : LucideIcons.xCircle;

  String get _testLabel {
    if (_testPassed == true) return l10n.connectionOk;
    if (_testPassed == false) return l10n.connectionFailedRetry;
    return l10n.testConnection;
  }

  void _selectProtocol(NetworkProtocolMeta meta) {
    if (_busy || _protocolLocked) return;
    AppHaptics.tap();
    setState(() {
      _selectedProtocol = meta.id;
      _testPassed = null;
      _testResult = null;
      _testError = null;
      _insecureHttpEndpoint = null;
      _isValid = _hasRequiredFields;
    });
  }

  @override
  Widget build(BuildContext context) {
    final protocols = networkProtocolsFor(l10n);
    return SettingsScaffold(
      title: _isNew
          ? l10n.englishForFilipino.addServer
          : l10n.englishForFilipino.editServer,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SettingsSectionHeader(l10n.englishForFilipino.protocol),
          if (_protocolLocked)
            _LockedProtocolCard(meta: _meta)
          else
            SettingsCard(
              children: [
                for (var i = 0; i < protocols.length; i++) ...[
                  if (i > 0) const SettingsDivider(),
                  SelectionSetting(
                    icon: protocols[i].icon,
                    iconAsset: protocols[i].logoAsset,
                    title: protocols[i].label,
                    subtitle: protocols[i].subtitle,
                    selected: _selectedProtocol == protocols[i].id,
                    onTap: _busy ? null : () => _selectProtocol(protocols[i]),
                  ),
                ],
              ],
            ),
          if (_isSmb)
            Padding(
              padding: const EdgeInsets.only(
                left: AppConstants.spacingXs,
                top: AppConstants.spacingSm,
              ),
              child: Text(
                l10n.smbSharesCanBeAddedNow,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.adaptiveTextTertiary,
                ),
              ),
            ),
          const SizedBox(height: AppConstants.spacingLg),
          SettingsSectionHeader(l10n.englishForFilipino.connection),
          SettingsCard(
            children: [
              _TextFieldSetting(
                enabled: !_busy,
                controller: _labelController,
                icon: LucideIcons.tag,
                label: l10n.englishForFilipino.label,
                hint: l10n.my(_meta.label),
              ),
              if (_isSmb) ...[
                const SettingsDivider(),
                _TextFieldSetting(
                  enabled: !_busy,
                  controller: _smbHostController,
                  icon: LucideIcons.server,
                  label: l10n.networkSmbHost,
                  hint: l10n.networkSmbHostHint,
                  keyboardType: TextInputType.url,
                ),
                const SettingsDivider(),
                _TextFieldSetting(
                  enabled: !_busy,
                  controller: _smbPortController,
                  icon: LucideIcons.hash,
                  label: l10n.networkSmbPort,
                  keyboardType: TextInputType.number,
                ),
                const SettingsDivider(),
                _TextFieldSetting(
                  enabled: !_busy,
                  controller: _smbShareController,
                  icon: LucideIcons.folder,
                  label: l10n.networkSmbShare,
                  hint: l10n.networkSmbShareHint,
                ),
                const SettingsDivider(),
                _TextFieldSetting(
                  enabled: !_busy,
                  controller: _smbFolderController,
                  icon: LucideIcons.folderOpen,
                  label: l10n.networkSmbFolder,
                  hint: l10n.networkSmbFolderHint,
                ),
                const SettingsDivider(),
                ActionButton(
                  icon: LucideIcons.folderSearch,
                  title: l10n.networkSmbBrowse,
                  subtitle: l10n.networkSmbBrowseSubtitle,
                  onTap: _busy ? null : _browseSmb,
                ),
              ] else ...[
                const SettingsDivider(),
                _TextFieldSetting(
                  enabled: !_busy,
                  controller: _urlController,
                  icon: LucideIcons.link,
                  label: l10n.englishForFilipino.serverUrl,
                  hint: _meta.urlHint,
                  keyboardType: TextInputType.url,
                ),
                if (_showInsecureHttpOption) ...[
                  const SettingsDivider(),
                  ToggleSetting(
                    icon: LucideIcons.triangleAlert,
                    title: l10n.allowInsecureHttp,
                    subtitle: l10n.allowInsecureHttpDescription,
                    value: _insecureHttpEndpoint == _enteredEndpoint,
                    onChanged: (value) {
                      if (_busy) return;
                      setState(() {
                        _insecureHttpEndpoint = value ? _enteredEndpoint : null;
                        _testPassed = null;
                        _testResult = null;
                        _testError = null;
                      });
                    },
                  ),
                ],
              ],
              const SettingsDivider(),
              _TextFieldSetting(
                enabled: !_busy,
                controller: _usernameController,
                icon: LucideIcons.user,
                label: l10n.englishForFilipino.username,
              ),
              const SettingsDivider(),
              _TextFieldSetting(
                enabled: !_busy,
                controller: _passwordController,
                icon: LucideIcons.lock,
                label: l10n.englishForFilipino.password,
                obscureText: true,
                helperText: _isNew
                    ? _meta.passwordHelper
                    : l10n.leaveEmptyToKeepTheCurrent,
              ),
            ],
          ),
          if (_testResult != null && _testResult!.success) ...[
            const SizedBox(height: AppConstants.spacingSm),
            _buildTestStatusBanner(context, _testResult!),
          ],
          const SizedBox(height: AppConstants.spacingLg),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: _busy ? null : _testConnection,
              icon: _testing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(_testIcon, size: 18),
              label: Text(_testLabel),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                ),
              ),
            ),
          ),
          if (_testPassed == false) ...[
            const SizedBox(height: AppConstants.spacingSm),
            _buildFailureBanner(context),
          ],
          const SizedBox(height: AppConstants.spacingSm),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: (_busy || !_isValid)
                  ? null
                  : () => _save(syncAfter: _isNew),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                ),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      _isNew
                          ? l10n.networkSaveAndSync
                          : l10n.englishForFilipino.saveChanges,
                    ),
            ),
          ),
          if (!_isNew) ...[
            const SizedBox(height: AppConstants.spacingLg),
            Center(
              child: TextButton.icon(
                onPressed: _busy ? null : _delete,
                icon: const Icon(LucideIcons.trash2, size: 16),
                label: Text(l10n.removeServer2),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textTertiary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTestStatusBanner(
    BuildContext context,
    NetworkConnectionResult result,
  ) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spacingSm),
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
          const Icon(
            LucideIcons.checkCircle,
            size: 16,
            color: AppColors.success,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.connectionOk,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.adaptiveTextSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFailureBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spacingSm),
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
            LucideIcons.info,
            size: 16,
            color: context.adaptiveTextSecondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _testError ?? l10n.couldNotReachTheServer,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.adaptiveTextSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SmbBrowserSheet extends StatefulWidget {
  const _SmbBrowserSheet({
    required this.host,
    required this.port,
    required this.user,
    required this.password,
    required this.initialShare,
    required this.initialPath,
    required this.service,
  });

  final String host;
  final int port;
  final String user;
  final String password;
  final String initialShare;
  final String initialPath;
  final SmbService service;

  @override
  State<_SmbBrowserSheet> createState() => _SmbBrowserSheetState();
}

class _SmbBrowserSheetState extends State<_SmbBrowserSheet> {
  late String _share;
  late String _path;
  bool _loading = true;
  String? _error;
  List<String> _shares = const [];
  List<SmbEntry> _directories = const [];

  @override
  void initState() {
    super.initState();
    _share = widget.initialShare;
    _path = widget.initialPath;
    if (_share.isEmpty) {
      _loadShares();
    } else {
      _loadDirectories();
    }
  }

  Future<void> _loadShares() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final shares = await widget.service.listShares(
        host: widget.host,
        port: widget.port,
        user: widget.user,
        password: widget.password,
      );
      if (!mounted) return;
      setState(() {
        _shares = shares;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _errorText(e);
      });
    }
  }

  Future<void> _loadDirectories() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final directories = await widget.service.listDirectories(
        host: widget.host,
        port: widget.port,
        share: _share,
        path: _path,
        user: widget.user,
        password: widget.password,
      );
      if (!mounted) return;
      setState(() {
        _directories = directories;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _errorText(e);
      });
    }
  }

  String _errorText(Object error) =>
      error is SmbFailure ? error.message : l10n.networkSmbBrowseFailed;

  Future<void> _selectShare(String share) async {
    setState(() {
      _share = share;
      _path = '';
      _directories = const [];
      _loading = true;
      _error = null;
    });
    await _loadDirectories();
  }

  Future<void> _goUp() async {
    if (_path.isEmpty) return;
    final segments = _path.split('/')..removeLast();
    setState(() => _path = segments.join('/'));
    await _loadDirectories();
  }

  Future<void> _enter(String path) async {
    setState(() => _path = path);
    await _loadDirectories();
  }

  void _retry() {
    if (_share.isEmpty) {
      _loadShares();
    } else {
      _loadDirectories();
    }
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height * 0.7;
    return SafeArea(
      child: Container(
        height: height,
        margin: const EdgeInsets.all(AppConstants.spacingSm),
        padding: const EdgeInsets.all(AppConstants.spacingLg),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          border: Border.all(
            color: context.flickOutlineColor(AppColors.glassBorder),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.networkSmbChooserTitle,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: context.adaptiveTextPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(LucideIcons.x, size: 18),
                ),
              ],
            ),
            if (_share.isNotEmpty) ...[
              const SizedBox(height: AppConstants.spacingSm),
              Row(
                children: [
                  IconButton(
                    tooltip: l10n.networkSmbParentFolder,
                    onPressed: _path.isEmpty ? null : _goUp,
                    icon: const Icon(LucideIcons.arrowUp, size: 18),
                  ),
                  Expanded(
                    child: Text(
                      '\\\\${widget.host}\\$_share${_path.isEmpty ? '' : '\\${_path.replaceAll('/', '\\')}'}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              const SizedBox(height: AppConstants.spacingSm),
              Text(
                l10n.networkSmbChooseShare,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.adaptiveTextTertiary,
                ),
              ),
            ],
            const SizedBox(height: AppConstants.spacingSm),
            Expanded(child: _buildBody(context)),
            if (_share.isNotEmpty) ...[
              const SizedBox(height: AppConstants.spacingSm),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _loading || _error != null
                      ? null
                      : () => Navigator.of(
                          context,
                        ).pop((share: _share, folder: _path)),
                  child: Text(l10n.networkSmbUseFolder),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.adaptiveTextSecondary,
              ),
            ),
            const SizedBox(height: AppConstants.spacingSm),
            TextButton(onPressed: _retry, child: Text(l10n.retry)),
          ],
        ),
      );
    }
    if (_share.isEmpty) {
      if (_shares.isEmpty) {
        return Center(
          child: Text(
            l10n.networkSmbNoShares,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: context.adaptiveTextTertiary,
            ),
          ),
        );
      }
      return ListView.builder(
        itemCount: _shares.length,
        itemBuilder: (context, index) {
          final share = _shares[index];
          return ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.folder, size: 20),
            title: Text(share),
            trailing: const Icon(LucideIcons.chevronRight, size: 18),
            onTap: () => _selectShare(share),
          );
        },
      );
    }
    if (_directories.isEmpty) {
      return Center(
        child: Text(
          l10n.networkSmbNoFolders,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: context.adaptiveTextTertiary,
          ),
        ),
      );
    }
    return ListView.builder(
      itemCount: _directories.length,
      itemBuilder: (context, index) {
        final entry = _directories[index];
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(LucideIcons.folder, size: 20),
          title: Text(entry.name),
          trailing: const Icon(LucideIcons.chevronRight, size: 18),
          onTap: () => _enter(entry.path),
        );
      },
    );
  }
}

class _LockedProtocolCard extends StatelessWidget {
  const _LockedProtocolCard({required this.meta});

  final NetworkProtocolMeta meta;

  @override
  Widget build(BuildContext context) {
    return SettingsCard(
      children: [
        Padding(
          padding: const EdgeInsets.all(AppConstants.spacingLg),
          child: Row(
            children: [
              SettingsIcon(
                icon: meta.icon,
                asset: meta.logoAsset,
                color: context.adaptiveTextSecondary,
              ),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meta.label,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: context.adaptiveTextPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      meta.subtitle,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TextFieldSetting extends StatefulWidget {
  const _TextFieldSetting({
    required this.controller,
    required this.icon,
    required this.label,
    this.hint,
    this.helperText,
    this.obscureText = false,
    this.keyboardType,
    this.enabled = true,
  });

  final TextEditingController controller;
  final IconData icon;
  final String label;
  final String? hint;
  final String? helperText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final bool enabled;

  @override
  State<_TextFieldSetting> createState() => _TextFieldSettingState();
}

class _TextFieldSettingState extends State<_TextFieldSetting> {
  late bool _obscured = widget.obscureText;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppConstants.spacingLg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _SettingsTileIcon(icon: widget.icon),
          const SizedBox(width: AppConstants.spacingMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.label.toUpperCase(),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: context.adaptiveTextTertiary,
                    letterSpacing: 1.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: widget.controller,
                  enabled: widget.enabled,
                  obscureText: _obscured,
                  keyboardType: widget.keyboardType,
                  autocorrect: false,
                  enableSuggestions: !widget.obscureText,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.adaptiveTextPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: widget.hint,
                    helperText: widget.helperText,
                    isDense: true,
                    filled: true,
                    fillColor: AppColors.glassBackground,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    suffixIcon: widget.obscureText
                        ? IconButton(
                            icon: Icon(
                              _obscured ? LucideIcons.eye : LucideIcons.eyeOff,
                              size: 18,
                            ),
                            color: context.adaptiveTextSecondary,
                            tooltip: _obscured
                                ? l10n.showPassword
                                : l10n.hidePassword,
                            onPressed: () {
                              AppHaptics.tap();
                              setState(() => _obscured = !_obscured);
                            },
                          )
                        : null,
                    hintStyle: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: context.adaptiveTextTertiary),
                    helperStyle: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: context.adaptiveTextTertiary),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusSm,
                      ),
                      borderSide: BorderSide(
                        color: context.flickOutlineColor(AppColors.glassBorder),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusSm,
                      ),
                      borderSide: const BorderSide(
                        color: AppColors.glassBorderStrong,
                      ),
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

class _SettingsTileIcon extends StatelessWidget {
  const _SettingsTileIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: context.scaleSize(AppConstants.containerSizeMd),
      height: context.scaleSize(AppConstants.containerSizeMd),
      decoration: BoxDecoration(
        color: AppColors.glassBackgroundStrong,
        borderRadius: BorderRadius.circular(AppConstants.radiusSm),
      ),
      child: Icon(
        icon,
        color: context.adaptiveTextSecondary,
        size: context.responsiveIcon(AppConstants.iconSizeLg),
      ),
    );
  }
}
