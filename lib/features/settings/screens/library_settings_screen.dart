import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:flick/widgets/common/flick_dialog.dart';
import 'package:flick/widgets/common/flick_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flick/features/settings/widgets/settings_scroll_target.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/utils/responsive.dart';
import 'package:flick/core/utils/album_grid_layout.dart';
import 'package:flick/data/entities/folder_entity.dart';
import 'package:flick/data/repositories/folder_repository.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/features/settings/screens/artist_separation_settings_screen.dart';
import 'package:flick/features/settings/screens/duplicate_cleaner_screen.dart';
import 'package:flick/features/settings/screens/missing_metadata_screen.dart';
import 'package:flick/features/settings/widgets/settings_widgets.dart';
import 'package:flick/providers/providers.dart';
import 'package:flick/providers/music_folder_import_provider.dart';
import 'package:flick/services/album_art_service.dart';
import 'package:flick/services/alac_converter_service.dart';
import 'package:flick/services/android_audio_device_service.dart';
import 'package:flick/services/artwork_backfill_tracker.dart';
import 'package:flick/services/artwork/artwork_cache_preferences.dart';
import 'package:flick/services/artwork/artwork_disk_store.dart';
import 'package:flick/services/audio_preload_service.dart';
import 'package:flick/services/playback_cache_preferences_service.dart';
import 'package:flick/services/replaygain_scan_service.dart';
import 'package:flick/services/scan_session_controller.dart';
import 'package:flick/services/scan_recovery_service.dart';
import 'package:flick/services/library_scan_preferences_service.dart';
import 'package:flick/services/library_scanner_service.dart';
import 'package:flick/services/music_folder_service.dart';
import 'package:flick/services/permission_service.dart';
import 'package:flick/widgets/common/album_grid_columns_sheet.dart';
import 'package:flick/widgets/common/glass_bottom_sheet.dart';
import 'package:flick/widgets/common/music_folder_import_panel.dart';
import 'package:flick/widgets/common/scan_progress_dashboard.dart';
import 'package:flick/l10n/settings_l10n.dart';
import 'package:flick/features/onboarding/tutorial_targets.dart';

class LibrarySettingsScreen extends ConsumerStatefulWidget {
  const LibrarySettingsScreen({super.key, this.initialSection});

  final String? initialSection;

  @override
  ConsumerState<LibrarySettingsScreen> createState() =>
      _LibrarySettingsScreenState();
}

class _LibrarySettingsScreenState extends ConsumerState<LibrarySettingsScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final MusicFolderService _folderService = MusicFolderService();
  final LibraryScannerService _scannerService = LibraryScannerService();
  final SongRepository _songRepository = SongRepository();
  final ScanRecoveryService _recoveryService = ScanRecoveryService();
  ScanRecoveryCheckpoint? _recoveryCheckpoint;
  bool _recoveryDismissed = false;
  DateTime? _lastRecoverySave;

  List<MusicFolder> _folders = [];
  final Map<String, FolderEntity> _folderEntities = {};
  int _songCount = 0;
  bool _localScanInProgress = false;
  bool get _isScanning =>
      _localScanInProgress ||
      ScanSessionController.instance.isActive ||
      ref.read(musicFolderImportProvider).isBusy;
  ScanProgress? _scanProgress;
  bool _showBatteryOptimizationNotice = false;
  bool _showAllFilesAccessNotice = false;
  bool _allFilesAccessGranted = false;
  bool _allFilesAccessSupported = false;
  bool _isXiaomiDevice = false;
  bool _scanSettingsExpanded = false;
  bool _libraryExpanded = false;
  final ArtworkCachePreferencesService _artworkCachePreferences =
      ArtworkCachePreferencesService();
  ArtworkDiskUsage? _artworkCacheUsage;
  int _artworkCacheCapBytes = kArtworkCacheDefaultMaxBytes;
  ArtworkLoadingMode _artworkLoadingMode = ArtworkLoadingMode.smart;
  bool _isClearingCache = false;
  int _wavCacheBytes = -1;
  bool _isClearingWavCache = false;
  int _cacheCapBytes = kPlaybackCacheDefaultMaxBytes;

  final ValueNotifier<ScanProgress?> _scanProgressNotifier = ValueNotifier(
    null,
  );
  final Stopwatch _scanStopwatch = Stopwatch();
  bool _scanOverlayOpen = false;

  @override
  void initState() {
    super.initState();
    _scanSettingsExpanded = widget.initialSection == 'scanningSettings';
    WidgetsBinding.instance.addObserver(this);
    _loadLibraryData();
    _loadRecoveryCheckpoint();
    _syncFoldersToDatabase();
    _loadAndroidDeviceNotices();
    final artwork = AlbumArtService.instance;
    _artworkCacheUsage = artwork.cacheUsage.value;
    artwork.cacheUsage.addListener(_onArtworkUsageChanged);
    unawaited(artwork.refreshCacheUsage());
    _loadArtworkCacheSettings();
    _refreshWavCacheSize();
    _loadCacheCap();
    ScanSessionController.instance.session.addListener(_sessionChanged);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // All Files Access is granted from the system settings screen; refresh
      // status when the user comes back.
      _loadAndroidDeviceNotices();
    }
  }

  @override
  void dispose() {
    AlbumArtService.instance.cacheUsage.removeListener(_onArtworkUsageChanged);
    ScanSessionController.instance.session.removeListener(_sessionChanged);
    WidgetsBinding.instance.removeObserver(this);
    _scanProgressNotifier.dispose();
    _scanStopwatch.stop();
    super.dispose();
  }

  void _sessionChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadRecoveryCheckpoint() async {
    final checkpoint = await _recoveryService.load();
    if (!mounted) return;
    setState(() => _recoveryCheckpoint = checkpoint);
  }

  Future<void> _dismissRecoveryCheckpoint() async {
    await _recoveryService.clear();
    if (!mounted) return;
    setState(() {
      _recoveryCheckpoint = null;
      _recoveryDismissed = true;
    });
  }

  Future<void> _resumeInterruptedScan() async {
    final checkpoint = _recoveryCheckpoint;
    if (checkpoint == null) return;
    await _rescanAllFolders(
      mode: checkpoint.isFullScan ? ScanMode.full : ScanMode.quick,
    );
  }

  Future<void> _syncFoldersToDatabase() async {
    final folders = await _folderService.getSavedFolders();
    final repository = FolderRepository();

    for (final folder in folders) {
      final existing = await repository.getFolderByUri(folder.uri);
      final entity = FolderEntity()
        ..uri = folder.uri
        ..displayName = folder.displayName
        ..dateAdded = folder.dateAdded
        ..songCount = existing?.songCount ?? 0
        ..useDeepScan = existing?.useDeepScan;
      await repository.upsertFolder(entity);
    }
  }

  Future<void> _loadLibraryData() async {
    final folders = await _folderService.getSavedFolders();
    final count = await _songRepository.getSongCount();
    final repo = FolderRepository();
    final entities = <String, FolderEntity>{};
    for (final folder in folders) {
      final entity = await repo.getFolderByUri(folder.uri);
      if (entity != null) entities[folder.uri] = entity;
    }
    if (mounted) {
      setState(() {
        _folders = folders;
        _folderEntities.clear();
        _folderEntities.addAll(entities);
        _songCount = count;
      });
    }
  }

  Future<void> _loadAndroidDeviceNotices() async {
    final permissionService = PermissionService();
    try {
      final isAndroid = Theme.of(context).platform == TargetPlatform.android;
      if (!isAndroid) return;

      final results = await Future.wait<dynamic>([
        AndroidAudioDeviceService.instance.refresh(),
        permissionService.isIgnoringBatteryOptimizations(),
        permissionService.isBatteryNoticeDismissed(),
        permissionService.hasAllFilesAccess(),
        permissionService.isAllFilesAccessSupported(),
        permissionService.isAllFilesNoticeDismissed(),
      ]);
      final deviceInfo = results[0] as AndroidPlaybackDeviceInfo;
      final isIgnoringBatteryOptimizations = results[1] as bool;
      final isNoticeDismissed = results[2] as bool;
      final allFilesAccess = results[3] as bool;
      final allFilesAccessSupported = results[4] as bool;
      final isAllFilesNoticeDismissed = results[5] as bool;

      if (!mounted) return;
      setState(() {
        _isXiaomiDevice = deviceInfo.isXiaomiDevice;
        _showBatteryOptimizationNotice =
            !isIgnoringBatteryOptimizations && !isNoticeDismissed;
        _allFilesAccessGranted = allFilesAccess;
        _allFilesAccessSupported = allFilesAccessSupported;
        _showAllFilesAccessNotice =
            allFilesAccessSupported &&
            !allFilesAccess &&
            !isAllFilesNoticeDismissed;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _showBatteryOptimizationNotice = false;
        _showAllFilesAccessNotice = false;
        _allFilesAccessSupported = false;
      });
    }
  }

  Future<void> _requestBatteryOptimizationDisable() async {
    final permissionService = PermissionService();
    try {
      final launched = await permissionService
          .requestIgnoreBatteryOptimizations();
      if (!mounted) return;
      if (!launched) {
        _showToast(l10n.unableToOpenBatteryOptimizationSettings);
      }
    } catch (e) {
      if (!mounted) return;
      _showToast(l10n.failedToOpenBatteryOptimizationSettings(e));
    }
  }

  Future<void> _dismissBatteryNotice() async {
    final permissionService = PermissionService();
    await permissionService.dismissBatteryNotice();
    if (!mounted) return;
    setState(() => _showBatteryOptimizationNotice = false);
  }

  Future<void> _openAllFilesAccessSettings() async {
    final permissionService = PermissionService();
    try {
      final launched = await permissionService.openAllFilesAccessSettings();
      if (!mounted) return;
      if (!launched) {
        _showToast(l10n.unableToOpenAllFilesAccess);
      }
    } catch (e) {
      if (!mounted) return;
      _showToast(l10n.failedToOpenAllFilesAccess(e));
    }
  }

  Future<void> _dismissAllFilesNotice() async {
    final permissionService = PermissionService();
    await permissionService.dismissAllFilesNotice();
    if (!mounted) return;
    setState(() => _showAllFilesAccessNotice = false);
  }

  void _showToast(String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showFlickSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  void _onArtworkUsageChanged() {
    final usage = AlbumArtService.instance.cacheUsage.value;
    if (usage == null || !mounted) return;
    setState(() => _artworkCacheUsage = usage);
  }

  Future<void> _loadArtworkCacheSettings() async {
    final cap = await _artworkCachePreferences.getMaxCacheBytes();
    final mode = await _artworkCachePreferences.getLoadingMode();
    if (!mounted) return;
    setState(() {
      _artworkCacheCapBytes = cap;
      _artworkLoadingMode = mode;
    });
  }

  String get _cacheSizeLabel {
    if (_isClearingCache) return l10n.clearing;
    final usage = _artworkCacheUsage;
    if (usage == null) return l10n.calculatingSize;
    if (!usage.isReliable) return l10n.artworkCacheSizeUnavailable;
    return l10n.using(_formatBytes(usage.bytes));
  }

  String _artworkCapLabel(int bytes) {
    if (bytes == kArtworkCacheUnlimited) {
      return l10n.artworkCacheLimitUnlimited;
    }
    for (final (label, presetBytes) in kArtworkCacheCapPresets) {
      if (presetBytes == bytes) return label;
    }
    return _formatBytes(bytes);
  }

  String get _artworkLoadingLabel {
    return _artworkLoadingMode == ArtworkLoadingMode.smart
        ? l10n.artworkLoadingSmart
        : l10n.artworkLoadingFullLibrary;
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 MB';
    const units = ['B', 'KB', 'MB', 'GB'];
    var size = bytes.toDouble();
    var unit = 0;
    while (size >= 1024 && unit < units.length - 1) {
      size /= 1024;
      unit++;
    }
    return '${size.toStringAsFixed(size >= 100 || unit == 0 ? 0 : 1)} ${units[unit]}';
  }

  void _confirmClearArtworkCache() {
    if (_isClearingCache) return;
    unawaited(
      FlickDialogs.confirm(
        context,
        title: l10n.englishForFilipino.clearArtworkCache,
        message: _artworkCacheUsage?.isReliable == true
            ? l10n.cachedAlbumArtWillBeRemoved(
                _formatBytes(_artworkCacheUsage!.bytes),
              )
            : l10n.clearCachedAlbumArtGeneric,
        confirmLabel: l10n.englishForFilipino.clear,
      ).then((confirmed) {
        if (confirmed && mounted) unawaited(_clearArtworkCache());
      }),
    );
  }

  Future<void> _clearArtworkCache() async {
    if (_isClearingCache) return;
    setState(() => _isClearingCache = true);
    try {
      final result = await AlbumArtService.instance.clearCache();
      if (!mounted) return;
      if (result.hasFailures) {
        _showToast(l10n.artworkCachePartialClear(result.failedNames.length));
      } else {
        _showToast(l10n.artworkCacheCleared);
      }
    } catch (e) {
      if (mounted) _showToast(l10n.failedToClearCache(e));
    } finally {
      if (mounted) setState(() => _isClearingCache = false);
    }
  }

  Future<void> _setArtworkCacheCap(int bytes) async {
    final saved = await _artworkCachePreferences.setMaxCacheBytes(bytes);
    if (!mounted) return;
    if (!saved) {
      _showToast(l10n.failedToSave);
      return;
    }
    setState(() => _artworkCacheCapBytes = bytes);
    try {
      await AlbumArtService.instance.runCacheMaintenance();
    } catch (_) {
      await AlbumArtService.instance.refreshCacheUsage();
    }
    if (!mounted || _artworkCacheCapBytes != bytes) return;
    _showToast(
      bytes == kArtworkCacheUnlimited
          ? l10n.artworkCacheLimitUnlimited
          : l10n.artworkCacheLimit2(_formatBytes(bytes)),
    );
  }

  String _albumGridColumnsLabel(int columns) {
    final settingsL10n = l10n.englishForFilipino;
    final sanitized = AlbumGridLayout.sanitizePreference(columns);
    if (sanitized == AlbumGridLayout.automaticColumns) {
      return settingsL10n.automatic;
    }
    return settingsL10n.albumGridColumnsValue(sanitized);
  }

  Future<void> _showAlbumGridColumnsSheet() async {
    final selected = await showAlbumGridColumnsSheet(
      context: context,
      selectedColumns: ref.read(appPreferencesProvider).albumGridColumns,
    );
    if (selected == null || !mounted) return;
    await ref
        .read(appPreferencesProvider.notifier)
        .setAlbumGridColumns(selected);
  }

  void _showArtworkCacheCapSheet() {
    GlassBottomSheet.show(
      context: context,
      title: l10n.englishForFilipino.artworkCacheLimit,
      isDismissible: true,
      enableDrag: true,
      maxHeightRatio: 0.5,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: AppConstants.spacingSm),
          for (final (_, bytes) in kArtworkCacheCapPresets)
            _buildArtworkCapOption(bytes),
          const SizedBox(height: AppConstants.spacingLg),
        ],
      ),
    );
  }

  Widget _buildArtworkCapOption(int bytes) {
    final selected = _artworkCacheCapBytes == bytes;
    return InkWell(
      borderRadius: BorderRadius.circular(AppConstants.radiusMd),
      onTap: () {
        Navigator.of(context).pop();
        unawaited(_setArtworkCacheCap(bytes));
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.spacingMd,
          vertical: AppConstants.spacingMd,
        ),
        child: Row(
          children: [
            Icon(
              LucideIcons.image,
              size: context.responsiveIcon(AppConstants.iconSizeSm),
              color: selected ? AppColors.accent : context.adaptiveTextTertiary,
            ),
            const SizedBox(width: AppConstants.spacingMd),
            Expanded(
              child: Text(
                _artworkCapLabel(bytes),
                style: TextStyle(
                  color: selected
                      ? AppColors.accent
                      : context.adaptiveTextPrimary,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            if (selected)
              Icon(
                LucideIcons.check,
                size: context.responsiveIcon(AppConstants.iconSizeSm),
                color: AppColors.accent,
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _setArtworkLoadingMode(ArtworkLoadingMode mode) async {
    final saved = await _artworkCachePreferences.setLoadingMode(mode);
    if (!mounted) return;
    if (!saved) {
      _showToast(l10n.failedToSave);
      return;
    }
    setState(() => _artworkLoadingMode = mode);
  }

  void _showArtworkLoadingSheet() {
    GlassBottomSheet.show(
      context: context,
      title: l10n.englishForFilipino.artworkLoading,
      isDismissible: true,
      enableDrag: true,
      maxHeightRatio: 0.5,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: AppConstants.spacingSm),
          _buildArtworkLoadingOption(
            ArtworkLoadingMode.smart,
            l10n.artworkLoadingSmart,
            l10n.artworkLoadingSmartSubtitle,
          ),
          _buildArtworkLoadingOption(
            ArtworkLoadingMode.fullLibrary,
            l10n.artworkLoadingFullLibrary,
            l10n.artworkLoadingFullLibrarySubtitle,
          ),
          const SizedBox(height: AppConstants.spacingLg),
        ],
      ),
    );
  }

  Widget _buildArtworkLoadingOption(
    ArtworkLoadingMode mode,
    String title,
    String subtitle,
  ) {
    final selected = _artworkLoadingMode == mode;
    return InkWell(
      borderRadius: BorderRadius.circular(AppConstants.radiusMd),
      onTap: () {
        Navigator.of(context).pop();
        unawaited(_setArtworkLoadingMode(mode));
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.spacingMd,
          vertical: AppConstants.spacingMd,
        ),
        child: Row(
          children: [
            Icon(
              mode == ArtworkLoadingMode.smart
                  ? LucideIcons.sparkles
                  : LucideIcons.library,
              size: context.responsiveIcon(AppConstants.iconSizeSm),
              color: selected ? AppColors.accent : context.adaptiveTextTertiary,
            ),
            const SizedBox(width: AppConstants.spacingMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: selected
                          ? AppColors.accent
                          : context.adaptiveTextPrimary,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.adaptiveTextTertiary,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(
                LucideIcons.check,
                size: context.responsiveIcon(AppConstants.iconSizeSm),
                color: AppColors.accent,
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _refreshWavCacheSize() async {
    final bytes = await AlacConverterService.getCacheSize();
    if (mounted) setState(() => _wavCacheBytes = bytes);
  }

  Future<void> _loadCacheCap() async {
    final cap = await PlaybackCachePreferencesService().getMaxCacheBytes();
    if (mounted) setState(() => _cacheCapBytes = cap);
  }

  String get _wavCacheSizeLabel {
    if (_isClearingWavCache) return l10n.clearing;
    if (_wavCacheBytes < 0) return l10n.calculatingSize;
    return l10n.using2(_formatBytes(_wavCacheBytes));
  }

  String get _cacheCapLabel {
    for (final (label, bytes) in kPlaybackCacheCapPresets) {
      if (bytes == _cacheCapBytes) return label;
    }
    return _formatBytes(_cacheCapBytes);
  }

  Future<void> _setCacheCap(int bytes) async {
    await PlaybackCachePreferencesService().setMaxCacheBytes(bytes);
    if (!mounted) return;
    setState(() => _cacheCapBytes = bytes);
    // Shrinking the cap evicts immediately; staging prunes on next stage.
    await AlacConverterService.enforceCacheCap(bytes);
    await _refreshWavCacheSize();
    if (mounted) {
      _showToast(
        bytes == kPlaybackCacheUnlimited
            ? l10n.playbackCacheUnlimited
            : l10n.playbackCacheLimit2(_formatBytes(bytes)),
      );
    }
  }

  void _showCacheCapSheet() {
    GlassBottomSheet.show(
      context: context,
      title: l10n.englishForFilipino.playbackCacheLimit,
      isDismissible: true,
      enableDrag: true,
      maxHeightRatio: 0.5,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: AppConstants.spacingSm),
          for (final (label, bytes) in kPlaybackCacheCapPresets)
            _buildCapOption(label, bytes),
          const SizedBox(height: AppConstants.spacingLg),
        ],
      ),
    );
  }

  Widget _buildCapOption(String label, int bytes) {
    final selected = _cacheCapBytes == bytes;
    return InkWell(
      borderRadius: BorderRadius.circular(AppConstants.radiusMd),
      onTap: () {
        Navigator.of(context).pop();
        unawaited(_setCacheCap(bytes));
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.spacingMd,
          vertical: AppConstants.spacingMd,
        ),
        child: Row(
          children: [
            Icon(
              LucideIcons.hardDrive,
              size: context.responsiveIcon(AppConstants.iconSizeSm),
              color: selected ? AppColors.accent : context.adaptiveTextTertiary,
            ),
            const SizedBox(width: AppConstants.spacingMd),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: selected
                      ? AppColors.accent
                      : context.adaptiveTextPrimary,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            if (selected)
              Icon(
                LucideIcons.check,
                size: context.responsiveIcon(AppConstants.iconSizeSm),
                color: AppColors.accent,
              ),
          ],
        ),
      ),
    );
  }

  void _confirmClearWavCache() {
    unawaited(
      FlickDialogs.confirm(
        context,
        title: l10n.englishForFilipino.clearConvertedAudioCache,
        message: l10n.cachedWavConversionsWillBeRemoved(
          _formatBytes(_wavCacheBytes < 0 ? 0 : _wavCacheBytes),
        ),
        confirmLabel: l10n.englishForFilipino.clear,
      ).then((confirmed) {
        if (confirmed) _clearWavCache();
      }),
    );
  }

  Future<void> _clearWavCache() async {
    setState(() => _isClearingWavCache = true);
    try {
      await AlacConverterService.clearCache();
      await _refreshWavCacheSize();
      if (mounted) _showToast(l10n.convertedAudioCacheCleared);
    } catch (e) {
      if (mounted) _showToast(l10n.failedToClearCache(e));
    } finally {
      if (mounted) setState(() => _isClearingWavCache = false);
    }
  }

  void _confirmRemoveAllSongs() {
    unawaited(
      FlickDialogs.confirm(
        context,
        title: l10n.englishForFilipino.removeAllSongs,
        message: l10n.everySongIsRemovedFromYour,
        confirmLabel: l10n.englishForFilipino.remove,
        destructive: true,
      ).then((confirmed) {
        if (confirmed) _removeAllSongs();
      }),
    );
  }

  Future<void> _removeAllSongs() async {
    try {
      await SongRepository().deleteAllSongs();
      if (mounted) _showToast(l10n.libraryEmptied);
    } catch (e) {
      if (mounted) _showToast(l10n.failedToRemoveSongs(e));
    }
  }

  Future<void> _addFolder() async {
    await showMusicFolderImport(context);
    if (mounted) await _loadLibraryData();
  }

  Future<void> _setAutomaticDiscovery(bool enabled) async {
    if (_isScanning) return;
    await ref
        .read(libraryScanPreferencesProvider.notifier)
        .setAutomaticDiscoveryEnabled(enabled);
    if (!mounted) return;
    if (enabled) {
      await _rescanAllFolders(mode: ScanMode.quick);
      return;
    }
    await _songRepository.deleteSongsForFolder(kAutomaticLibraryFolderUri);
    if (mounted) await _loadLibraryData();
  }

  Future<void> _setExcludeSystemAudio(bool value) async {
    await ref
        .read(libraryScanPreferencesProvider.notifier)
        .setAutomaticDiscoveryExcludeSystemAudio(value);
    if (!mounted || _isScanning) return;
    await _rescanAllFolders(mode: ScanMode.quick);
  }

  Future<void> _addExcludedFolder() async {
    if (_isScanning) return;
    try {
      final uri = await PermissionService().openFolderPicker();
      if (uri == null || !mounted) return;
      final info = await _folderService.resolveStorageInfo(uri);
      final path = info.fsPath;
      if (path == null || path.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showFlickSnackBar(
            SnackBar(content: Text(l10n.excludedFolderPathUnavailable)),
          );
        }
        return;
      }
      await ref
          .read(libraryScanPreferencesProvider.notifier)
          .addAutomaticDiscoveryExcludedPath(path);
      if (!mounted || _isScanning) return;
      await _rescanAllFolders(mode: ScanMode.quick);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showFlickSnackBar(
          SnackBar(content: Text(l10n.excludedFolderPathUnavailable)),
        );
      }
    }
  }

  Future<void> _removeExcludedFolder(String path) async {
    await ref
        .read(libraryScanPreferencesProvider.notifier)
        .removeAutomaticDiscoveryExcludedPath(path);
    if (!mounted || _isScanning) return;
    await _rescanAllFolders(mode: ScanMode.quick);
  }

  Widget _buildAutomaticDiscoverySection(LibraryScanPreferences prefs) {
    final excluded = prefs.automaticDiscoveryExcludedPaths;
    return Column(
      children: [
        ToggleSetting(
          icon: LucideIcons.library,
          title: l10n.englishForFilipino.automaticDiscovery,
          subtitle: prefs.automaticDiscoveryEnabled
              ? l10n.automaticDiscoveryEnabledSubtitle
              : l10n.automaticDiscoverySubtitle,
          value: prefs.automaticDiscoveryEnabled,
          enabled: !_isScanning,
          onChanged: _setAutomaticDiscovery,
        ),
        if (prefs.automaticDiscoveryEnabled) ...[
          const SettingsDivider(),
          ToggleSetting(
            icon: LucideIcons.bellOff,
            title: l10n.englishForFilipino.excludeSystemAudioFolders,
            subtitle: l10n.excludeSystemAudioFoldersSubtitle,
            value: prefs.automaticDiscoveryExcludeSystemAudio,
            enabled: !_isScanning,
            onChanged: _setExcludeSystemAudio,
          ),
          const SettingsDivider(),
          for (final path in excluded)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.spacingMd,
                vertical: AppConstants.spacingSm,
              ),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.folderX,
                    color: context.adaptiveTextSecondary,
                    size: 20,
                  ),
                  const SizedBox(width: AppConstants.spacingMd),
                  Expanded(
                    child: Text(
                      path,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.adaptiveTextPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.remove,
                    onPressed: _isScanning
                        ? null
                        : () => _removeExcludedFolder(path),
                    icon: Icon(
                      LucideIcons.x,
                      color: context.adaptiveTextTertiary,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ActionButton(
            icon: LucideIcons.folderMinus,
            title: l10n.englishForFilipino.excludedFolders,
            subtitle: l10n.excludedFoldersSubtitle,
            onTap: _isScanning ? null : _addExcludedFolder,
          ),
        ],
      ],
    );
  }

  Future<void> _removeFolder(MusicFolder folder) async {
    try {
      await _folderService.removeFolder(folder.uri);
      await _loadLibraryData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showFlickSnackBar(
          SnackBar(content: Text(l10n.failedToRemoveFolder(e))),
        );
      }
    }
  }

  Future<_ScanRunResult> _runScanSession({
    required String title,
    required ScanSessionKind kind,
    required VoidCallback onCancel,
    required Stream<ScanProgress> Function() run,
    bool includeProgressInSummary = true,
    Future<void> Function()? artworkBackfill,
    void Function(ScanProgress progress)? onProgress,
  }) async {
    if (_isScanning) {
      return const _ScanRunResult(
        completed: false,
        cancelled: false,
        failed: false,
        unavailable: false,
        progress: null,
      );
    }
    setState(() {
      _localScanInProgress = true;
      _scanProgress = null;
    });
    _scanStopwatch.reset();
    _scanStopwatch.start();
    final generation = ScanSessionController.instance.begin(
      title: title,
      kind: kind,
      onCancel: onCancel,
    );
    _showScanningOverlay(title, generation);

    // The stream's `isComplete` event is the real finish line: stop consuming
    // as soon as it arrives so post-scan bookkeeping can finish in the
    // background instead of holding the overlay open.
    var completed = false;
    var failed = false;
    ScanProgress? lastProgress;
    try {
      await for (final progress in run()) {
        if (!ScanSessionController.instance.isCurrent(generation)) break;
        lastProgress = progress;
        ScanSessionController.instance.update(generation, progress);
        onProgress?.call(progress);
        if (mounted) {
          setState(() => _scanProgress = progress);
          _scanProgressNotifier.value = progress;
        }
        if (progress.isComplete) {
          completed = true;
          break;
        }
      }
    } catch (error, stackTrace) {
      failed = true;
      debugPrint('Scan session "$title" failed: $error\n$stackTrace');
      if (mounted) {
        final issue = classifyScanIssue(error);
        ScaffoldMessenger.of(
          context,
        ).showFlickSnackBar(SnackBar(content: Text(issue.message)));
      }
    }

    // A Stop action ends the session before the stream drains; the completion
    // sheet would misreport cancelled work as finished.
    final wasCancelled = !ScanSessionController.instance.isCurrent(generation);

    // Metadata is scanned; covers may still be resolving in the background.
    // Hold the session open and show progress so the library is actually
    // ready when it reports done. Skip lets the work continue detached.
    if (completed &&
        !wasCancelled &&
        artworkBackfill != null &&
        lastProgress?.unavailable != true) {
      await _awaitArtworkBackfill(
        generation: generation,
        backfill: artworkBackfill,
        lastProgress: lastProgress,
      );
    }

    _scanStopwatch.stop();
    final finalProgress = lastProgress ?? _scanProgress;
    final showUnavailable =
        !wasCancelled && completed && finalProgress?.unavailable == true;
    final showUnavailableNotice = showUnavailable && !_scanOverlayOpen;
    if (!wasCancelled && completed && !showUnavailable) {
      ScanSessionController.instance.markCompleted();
    }
    ScanSessionController.instance.end(generation);
    final result = _ScanRunResult(
      completed: completed,
      cancelled: wasCancelled,
      failed: failed,
      progress: finalProgress,
      unavailable: showUnavailable,
    );
    if (!mounted) return result;
    await _loadLibraryData();
    if (mounted) {
      if (_scanOverlayOpen && !showUnavailable) {
        Navigator.of(context).pop();
        _scanProgressNotifier.value = null;
      }
      setState(() {
        _localScanInProgress = false;
        if (!showUnavailable || !_scanOverlayOpen) _scanProgress = null;
      });
      if (showUnavailableNotice) {
        final details = _unavailableFolders(finalProgress!, title);
        final singleFolder = details.singleOrNull;
        ScaffoldMessenger.of(context).showFlickSnackBar(
          SnackBar(
            content: Text(
              singleFolder != null
                  ? '${singleFolder.$1}: ${singleFolder.$2}'
                  : '${details.map((detail) => detail.$1).join(', ')}\n'
                        '${l10n.scanFailedPleaseTryAgain}',
            ),
          ),
        );
      } else if (!wasCancelled && completed && !showUnavailable) {
        _showScanCompleteBottomSheet(
          scanDuration: _scanStopwatch.elapsed,
          progress: includeProgressInSummary ? finalProgress : null,
          totalSongs: _songCount,
        );
      }
    }
    return result;
  }

  /// Keeps the scan session alive while post-scan artwork backfill runs,
  /// mirroring its progress as a synthetic `Loading artwork` phase. The user
  /// can request a skip (dashboard button or floating pill), after which the
  /// backfill keeps running detached.
  Future<void> _awaitArtworkBackfill({
    required int generation,
    required Future<void> Function() backfill,
    required ScanProgress? lastProgress,
  }) async {
    final controller = ScanSessionController.instance;
    if (!controller.isCurrent(generation)) return;
    controller.postProcessing.value = true;

    void pushProgress(ArtworkBackfillProgress art) {
      final progress =
          (lastProgress ?? ScanProgress(songsFound: 0, totalFiles: art.total))
              .copyWith(
                phase: l10n.loadingArtwork,
                filesProcessed: art.completed,
                totalFiles: art.total,
                isComplete: false,
              );
      controller.update(generation, progress);
      if (mounted) {
        setState(() => _scanProgress = progress);
        _scanProgressNotifier.value = progress;
      }
    }

    void onArtworkProgress() {
      final art = _scannerService.artworkBackfillProgress.value;
      if (art == null) return;
      pushProgress(art);
    }

    final skipSignal = Completer<void>();
    void onSkipRequest() {
      if (!skipSignal.isCompleted) skipSignal.complete();
    }

    _scannerService.artworkBackfillProgress.addListener(onArtworkProgress);
    controller.skipRequests.addListener(onSkipRequest);
    // If another folder's backfill is already tracked, reflect it right away.
    onArtworkProgress();
    try {
      await Future.any<void>([
        backfill().catchError((Object error) {
          debugPrint('Artwork backfill wait failed: $error');
        }),
        skipSignal.future,
      ]);
    } finally {
      _scannerService.artworkBackfillProgress.removeListener(onArtworkProgress);
      controller.skipRequests.removeListener(onSkipRequest);
      controller.postProcessing.value = false;
    }
  }

  Future<void> _rescanAllFolders({ScanMode mode = ScanMode.quick}) async {
    if (_isScanning) return;
    final progressive = ref
        .read(libraryScanPreferencesProvider)
        .progressiveScanCompletion;
    final checkpoint = ScanRecoveryCheckpoint(
      mode: mode.name,
      startedAt: DateTime.now(),
    );
    _lastRecoverySave = null;
    _recoveryCheckpoint = checkpoint;
    _recoveryDismissed = false;
    await _recoveryService.save(checkpoint);
    final result = await _runScanSession(
      title: l10n.englishForFilipino.allFolders,
      kind: ScanSessionKind.scan,
      onCancel: _scannerService.cancelScan,
      run: () => _scannerService.scanAllFolders(
        mode: mode,
        promptForMediaAccess: true,
      ),
      artworkBackfill: progressive
          ? null
          : _scannerService.awaitAllArtworkBackfill,
      onProgress: (progress) {
        final current = _recoveryCheckpoint;
        if (current == null) return;
        final now = DateTime.now();
        if (!progress.isComplete &&
            _lastRecoverySave != null &&
            now.difference(_lastRecoverySave!) < const Duration(seconds: 2)) {
          return;
        }
        _lastRecoverySave = now;
        final updated = current.copyWith(
          availableTracks: progress.tracksAvailable,
          foldersCompleted:
              progress.foldersCompleted ?? current.foldersCompleted,
          foldersTotal: progress.foldersTotal ?? current.foldersTotal,
          lastFolder: progress.currentFolder ?? current.lastFolder,
        );
        _recoveryCheckpoint = updated;
        unawaited(_recoveryService.save(updated));
      },
    );
    final cleanCompletion =
        result.cancelled ||
        (result.completed &&
            !result.unavailable &&
            (result.progress?.issues.isEmpty ?? true));
    if (cleanCompletion) {
      await _recoveryService.clear();
      if (!mounted) return;
      setState(() {
        _recoveryCheckpoint = null;
        _recoveryDismissed = false;
      });
    } else {
      if (!mounted) return;
      setState(() => _recoveryCheckpoint = _recoveryCheckpoint ?? checkpoint);
    }
  }

  Future<void> _showRescanModeChooser() async {
    final mode = await GlassBottomSheet.show<ScanMode>(
      context: context,
      title: l10n.englishForFilipino.rescanLibrary,
      maxHeightRatio: 0.4,
      content: Builder(
        builder: (sheetContext) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildRescanModeTile(
              icon: LucideIcons.zap,
              title: l10n.englishForFilipino.quickScan,
              subtitle: l10n.onlyReReadFilesThatAre,
              onTap: () => Navigator.of(sheetContext).pop(ScanMode.quick),
            ),
            const SettingsDivider(),
            _buildRescanModeTile(
              icon: LucideIcons.refreshCw,
              title: l10n.englishForFilipino.fullScan,
              subtitle: l10n.reReadMetadataForEveryFile,
              onTap: () => Navigator.of(sheetContext).pop(ScanMode.full),
            ),
          ],
        ),
      ),
    );

    if (mode != null && mounted) {
      await _rescanAllFolders(mode: mode);
    }
  }

  Widget _buildRescanModeTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppConstants.radiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.spacingMd,
          vertical: AppConstants.spacingMd,
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.accent, size: 22),
            const SizedBox(width: AppConstants.spacingMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: 'GoogleSansFlex',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontFamily: 'GoogleSansFlex',
                      fontSize: 12,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openDuplicateCleaner() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const DuplicateCleanerScreen()),
    );
  }

  Future<void> _preloadLibraryAudio() async {
    final songs = await _songRepository.getAllSongEntities();
    if (songs.isEmpty) return;
    if (!mounted) return;

    final service = AudioPreloadService.instance;
    await _runScanSession(
      title: l10n.englishForFilipino.preloadingAudio,
      kind: ScanSessionKind.preload,
      onCancel: service.cancel,
      includeProgressInSummary: false,
      run: () => service
          .preloadSongs(songs, forceAll: false)
          .map(
            (progress) => ScanProgress(
              songsFound: progress.completed,
              totalFiles: progress.total,
              filesProcessed: progress.completed,
              currentFile: progress.currentFile,
              currentFolder: l10n.preloadingAudio,
              phase: l10n.analyzingAudio,
              isComplete: progress.isComplete,
            ),
          ),
    );
  }

  Future<void> _scanReplayGain() async {
    final songs = await _songRepository.getAllSongEntities();
    if (songs.isEmpty) return;
    if (!mounted) return;

    final service = ReplayGainScanService();
    await _runScanSession(
      title: l10n.englishForFilipino.replaygainScan,
      kind: ScanSessionKind.replayGain,
      onCancel: service.cancel,
      includeProgressInSummary: false,
      run: () => service
          .scanLibrary(songs)
          .map(
            (progress) => ScanProgress(
              songsFound: progress.completed,
              totalFiles: progress.total,
              filesProcessed: progress.completed,
              currentFile: progress.currentFile,
              currentFolder: l10n.replaygainScan,
              phase: l10n.analyzingLoudness,
              isComplete: progress.isComplete,
            ),
          ),
    );
  }

  void _confirmRemoveFolder(MusicFolder folder) {
    unawaited(
      FlickDialogs.confirm(
        context,
        title: l10n.englishForFilipino.removeFolder,
        message: l10n.removeAndAllOfItsSongs(folder.displayName),
        confirmLabel: l10n.englishForFilipino.remove,
        destructive: true,
      ).then((confirmed) {
        if (confirmed) _removeFolder(folder);
      }),
    );
  }

  void _showScanningOverlay(String folderName, int generation) {
    _scanOverlayOpen = true;
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (dialogContext, __, ___) {
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: Stack(
            fit: StackFit.expand,
            children: [
              BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: AppConstants.glassBlurSigma,
                  sigmaY: AppConstants.glassBlurSigma,
                ),
                child: const SizedBox.expand(),
              ),
              SafeArea(
                child: ValueListenableBuilder<ScanProgress?>(
                  valueListenable: _scanProgressNotifier,
                  builder: (context, progress, _) {
                    if (progress?.unavailable == true) {
                      return ScanUnavailableState(
                        progress: progress!,
                        folderName: folderName,
                        onDone: () => Navigator.of(dialogContext).pop(),
                      );
                    }
                    return ScanProgressDashboard(
                      progress: progress,
                      folderName: folderName,
                      onMinimize: () => Navigator.of(dialogContext).pop(),
                      onCancel: () {
                        ScanSessionController.instance.stop();
                        _scanStopwatch.stop();
                        Navigator.of(dialogContext).pop();
                        _scanProgressNotifier.value = null;
                        if (mounted) {
                          setState(() {
                            _localScanInProgress = false;
                            _scanProgress = null;
                          });
                        }
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    ).whenComplete(() {
      // Covers minimize, system-back, cancel, natural completion, and the
      // unavailable state's Done button: if the work is still running, the
      // floating pill takes over.
      _scanOverlayOpen = false;
      _scanProgressNotifier.value = null;
      if (mounted) {
        setState(() => _scanProgress = null);
      }
      ScanSessionController.instance.overlayDismissed(generation);
    });
  }

  List<(String, String)> _unavailableFolders(
    ScanProgress progress,
    String folderName,
  ) {
    final folders = progress.folders;
    if (folders != null) {
      return [
        for (final folder in folders)
          if (folder.unavailable)
            (
              folder.displayName,
              folder.unavailableMessage ??
                  folder.issue?.message ??
                  _disconnectedScanMessage(folder.displayName),
            ),
      ];
    }
    final name = progress.currentFolder ?? folderName;
    return [
      (
        name,
        progress.unavailableMessage ??
            progress.primaryIssue?.message ??
            _disconnectedScanMessage(name),
      ),
    ];
  }

  String _disconnectedScanMessage(String name) =>
      '${l10n.usbStorageNotConnected}\n${l10n.isOfflineRetainedSongsStillListed(name)}';

  void _showScanCompleteBottomSheet({
    required Duration scanDuration,
    ScanProgress? progress,
    int totalSongs = 0,
  }) {
    final songs = progress?.songsFound ?? totalSongs;

    GlassBottomSheet.show(
      context: context,
      title: l10n.englishForFilipino.scanComplete,
      isDismissible: true,
      enableDrag: true,
      maxHeightRatio: 0.42,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: AppConstants.spacingMd),
          const Icon(
            LucideIcons.circleCheck,
            color: AppColors.accent,
            size: 48,
          ),
          const SizedBox(height: AppConstants.spacingLg),
          _buildStatRow([
            _buildScanStat(
              l10n.newLabel,
              '${progress?.newSongs ?? 0}',
              LucideIcons.plus,
            ),
            _buildScanStat(
              l10n.mod,
              '${progress?.modifiedSongs ?? 0}',
              LucideIcons.refreshCw,
            ),
            _buildScanStat(
              l10n.del,
              '${progress?.deletedSongs ?? 0}',
              LucideIcons.trash2,
            ),
          ]),
          const SizedBox(height: AppConstants.spacingMd),
          _buildStatRow([
            _buildScanStat(l10n.total, '$songs', LucideIcons.music),
            _buildScanStat(
              l10n.time,
              _formatDuration(scanDuration),
              LucideIcons.timer,
            ),
            _buildScanStat(
              l10n.rate,
              _formatRate(progress?.filesProcessed ?? songs, scanDuration),
              LucideIcons.gauge,
            ),
          ]),
          if (progress?.scanEngine != null ||
              progress?.foldersTotal != null) ...[
            const SizedBox(height: AppConstants.spacingMd),
            _buildEngineInfoChip(progress),
          ],
          ValueListenableBuilder<PreloadProgress?>(
            valueListenable: AudioPreloadService.instance.progress,
            builder: (context, preload, _) {
              if (preload == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: AppConstants.spacingMd),
                child: Container(
                  padding: const EdgeInsets.all(AppConstants.spacingSm),
                  decoration: BoxDecoration(
                    color: AppColors.glassBackground,
                    borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                    border: Border.all(
                      color: context.flickOutlineColor(AppColors.glassBorder),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        LucideIcons.activity,
                        color: AppColors.accent,
                        size: 18,
                      ),
                      const SizedBox(width: AppConstants.spacingXs),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.preloadingAudio2(
                                preload.completed,
                                preload.total,
                              ),
                              style: const TextStyle(
                                fontFamily: 'GoogleSansFlex',
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (preload.currentFile != null)
                              Text(
                                preload.currentFile!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'GoogleSansFlex',
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: AudioPreloadService.instance.cancel,
                        child: Text(l10n.stop),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          if (progress?.isEnrichmentRunning == true) ...[
            const SizedBox(height: AppConstants.spacingMd),
            Container(
              padding: const EdgeInsets.all(AppConstants.spacingSm),
              decoration: BoxDecoration(
                color: AppColors.glassBackground,
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                border: Border.all(
                  color: context.flickOutlineColor(AppColors.glassBorder),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    LucideIcons.activity,
                    color: AppColors.accent,
                    size: 18,
                  ),
                  const SizedBox(width: AppConstants.spacingXs),
                  Expanded(
                    child: Text(
                      l10n.scanReadyDetailsContinue,
                      key: const ValueKey('scan-ready-details-continue'),
                      style: const TextStyle(
                        fontFamily: 'GoogleSansFlex',
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (progress?.primaryIssue case final issue?) ...[
            const SizedBox(height: AppConstants.spacingMd),
            Container(
              padding: const EdgeInsets.all(AppConstants.spacingSm),
              decoration: BoxDecoration(
                color: AppColors.glassBackground,
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                border: Border.all(
                  color: context.flickOutlineColor(AppColors.glassBorder),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    LucideIcons.triangleAlert,
                    color: AppColors.textSecondary,
                    size: 18,
                  ),
                  const SizedBox(width: AppConstants.spacingXs),
                  Expanded(
                    child: Text(
                      issue.message,
                      key: const ValueKey('scan-complete-issue'),
                      style: TextStyle(
                        fontFamily: 'GoogleSansFlex',
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (songs == 0) ...[
            const SizedBox(height: AppConstants.spacingMd),
            Container(
              padding: const EdgeInsets.all(AppConstants.spacingSm),
              decoration: BoxDecoration(
                color: AppColors.glassBackground,
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                border: Border.all(
                  color: context.flickOutlineColor(AppColors.glassBorder),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    LucideIcons.info,
                    color: AppColors.textSecondary,
                    size: 18,
                  ),
                  const SizedBox(width: AppConstants.spacingXs),
                  Expanded(
                    child: Text(
                      l10n.noAudioWasFoundIfThis,
                      style: TextStyle(
                        fontFamily: 'GoogleSansFlex',
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppConstants.spacingLg),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                ),
              ),
              child: Text(
                l10n.done,
                style: TextStyle(
                  fontFamily: 'GoogleSansFlex',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEngineInfoChip(ScanProgress? progress) {
    final parts = <String>[];
    if (progress?.scanEngine != null) parts.add(progress!.scanEngine!);
    if (progress?.foldersTotal != null) {
      parts.add(l10n.folders2(progress!.foldersTotal!));
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppConstants.radiusRound),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.cpu, size: 12, color: AppColors.accent),
          const SizedBox(width: 5),
          Text(
            parts.join(' · '),
            style: TextStyle(
              fontFamily: 'GoogleSansFlex',
              fontSize: 12,
              color: AppColors.accent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(List<Widget> stats) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      decoration: BoxDecoration(
        color: AppColors.glassBackground,
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        border: Border.all(
          color: context.flickOutlineColor(AppColors.glassBorder),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (int i = 0; i < stats.length; i++) ...[
            if (i > 0)
              Container(width: 1, height: 40, color: AppColors.glassBorder),
            stats[i],
          ],
        ],
      ),
    );
  }

  String _formatDuration(Duration d) {
    if (d.inMinutes > 0) {
      return '${d.inMinutes}:${(d.inSeconds.remainder(60)).toString().padLeft(2, '0')}';
    }
    return '${d.inSeconds}s';
  }

  String _formatRate(int count, Duration elapsed) {
    final secs = elapsed.inSeconds;
    if (secs < 1) return '—';
    final rate = count / secs;
    return rate < 10 ? '${rate.toStringAsFixed(1)}/s' : '${rate.round()}/s';
  }

  Widget _buildScanStat(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: AppColors.textSecondary, size: 20),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'GoogleSansFlex',
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'GoogleSansFlex',
            fontSize: 12,
            color: AppColors.textTertiary,
          ),
        ),
      ],
    );
  }

  Widget _buildLibraryInfo() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _folders.isEmpty
            ? null
            : () => setState(() => _libraryExpanded = !_libraryExpanded),
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingMd),
          child: Row(
            children: [
              Container(
                width: context.scaleSize(AppConstants.containerSizeMd),
                height: context.scaleSize(AppConstants.containerSizeMd),
                decoration: BoxDecoration(
                  color: AppColors.glassBackgroundStrong,
                  borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                ),
                child: Icon(
                  LucideIcons.music,
                  color: AppColors.textSecondary,
                  size: context.responsiveIcon(AppConstants.iconSizeMd),
                ),
              ),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.englishForFilipino.libraryLabel,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: context.adaptiveTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.songsIn(_songCount, _folders.length),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              if (_folders.isNotEmpty)
                AnimatedRotation(
                  turns: _libraryExpanded ? 0.5 : 0,
                  duration: AppConstants.animationNormal,
                  child: Icon(
                    LucideIcons.chevronDown,
                    color: context.adaptiveTextSecondary,
                    size: 20,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScanningIndicator() {
    return Padding(
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      child: Row(
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: context.adaptiveTextPrimary,
            ),
          ),
          const SizedBox(width: AppConstants.spacingSm),
          Text(
            l10n.scanningSongsFound(_scanProgress?.songsFound ?? 0),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.adaptiveTextSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFolderItem(MusicFolder folder) {
    final globalDeepScan = ref
        .watch(libraryScanPreferencesProvider)
        .useDeepScan;
    final entity = _folderEntities[folder.uri];
    final effectiveDeepScan = entity?.useDeepScan ?? globalDeepScan;

    return Material(
      color: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.spacingMd,
          vertical: AppConstants.spacingSm,
        ),
        child: Row(
          children: [
            Container(
              width: context.scaleSize(AppConstants.containerSizeSm),
              height: context.scaleSize(AppConstants.containerSizeSm),
              decoration: BoxDecoration(
                color: AppColors.glassBackgroundStrong,
                borderRadius: BorderRadius.circular(AppConstants.radiusSm),
              ),
              child: Icon(
                LucideIcons.folder,
                color: context.adaptiveTextSecondary,
                size: context.responsiveIcon(AppConstants.iconSizeMd),
              ),
            ),
            const SizedBox(width: AppConstants.spacingMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    folder.displayName,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.adaptiveTextPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (Platform.isAndroid)
                    Text(
                      [
                        effectiveDeepScan ? l10n.deepScanOn : l10n.deepScanOff,
                        if (folder.isRemovable == true)
                          folder.isOffline
                              ? l10n.usbNotConnected
                              : l10n.externalLabel,
                      ].join(' · '),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                ],
              ),
            ),
            if (Platform.isAndroid)
              CustomSwitch(
                value: effectiveDeepScan,
                onChanged: (value) async {
                  final repo = FolderRepository();
                  if (entity != null) {
                    entity.useDeepScan = value;
                    await repo.upsertFolder(entity);
                  } else {
                    final newEntity = FolderEntity()
                      ..uri = folder.uri
                      ..displayName = folder.displayName
                      ..dateAdded = folder.dateAdded
                      ..songCount = 0
                      ..useDeepScan = value;
                    await repo.upsertFolder(newEntity);
                  }
                  setState(() {});
                },
              ),
            IconButton(
              icon: Icon(
                LucideIcons.trash2,
                color: context.adaptiveTextTertiary,
                size: context.responsiveIcon(AppConstants.iconSizeSm),
              ),
              onPressed: () => _confirmRemoveFolder(folder),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExpandableScanSettings(LibraryScanPreferences prefs) {
    final content = Column(
      children: [
        SettingsSectionAnchor(
          id: 'scanningSettings',
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => setState(
                () => _scanSettingsExpanded = !_scanSettingsExpanded,
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spacingMd),
                child: Row(
                  children: [
                    Container(
                      width: context.scaleSize(AppConstants.containerSizeMd),
                      height: context.scaleSize(AppConstants.containerSizeMd),
                      decoration: BoxDecoration(
                        color: AppColors.glassBackgroundStrong,
                        borderRadius: BorderRadius.circular(
                          AppConstants.radiusSm,
                        ),
                      ),
                      child: Icon(
                        LucideIcons.settings2,
                        color: context.adaptiveTextSecondary,
                        size: context.responsiveIcon(AppConstants.iconSizeMd),
                      ),
                    ),
                    const SizedBox(width: AppConstants.spacingMd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.englishForFilipino.scanningSettings,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(color: context.adaptiveTextPrimary),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.filterFilesSizeLimitsAndPlaylist,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: context.adaptiveTextTertiary),
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: _scanSettingsExpanded ? 0.5 : 0,
                      duration: AppConstants.animationNormal,
                      child: Icon(
                        LucideIcons.chevronDown,
                        color: context.adaptiveTextTertiary,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: AppConstants.animationNormal,
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: AnimatedOpacity(
            duration: AppConstants.animationNormal,
            opacity: _scanSettingsExpanded ? 1.0 : 0.0,
            child: _scanSettingsExpanded
                ? Column(
                    children: [
                      const SettingsDivider(),
                      ToggleSetting(
                        icon: LucideIcons.scanSearch,
                        title:
                            l10n.englishForFilipino.filterNonMusicFilesFolders,
                        subtitle: l10n.skipUnsupportedFilesAndHiddenNomedia,
                        value: prefs.filterNonMusicFilesAndFolders,
                        onChanged: (value) {
                          ref
                              .read(libraryScanPreferencesProvider.notifier)
                              .setFilterNonMusicFilesAndFolders(value);
                        },
                      ),
                      const SettingsDivider(),
                      ToggleSetting(
                        icon: LucideIcons.fileMinus,
                        title: l10n.englishForFilipino.ignoreTracksUnder500Kb,
                        subtitle: l10n.excludeTinyClipsPreviewsAndAccidental,
                        value: prefs.ignoreTracksSmallerThan500Kb,
                        onChanged: (value) {
                          ref
                              .read(libraryScanPreferencesProvider.notifier)
                              .setIgnoreTracksSmallerThan500Kb(value);
                        },
                      ),
                      const SettingsDivider(),
                      ToggleSetting(
                        icon: LucideIcons.timerOff,
                        title:
                            l10n.englishForFilipino.ignoreTracksUnder60Seconds,
                        subtitle: l10n.hideShortStingersRingtonesAndVoice,
                        value: prefs.ignoreTracksShorterThan60Seconds,
                        onChanged: (value) {
                          ref
                              .read(libraryScanPreferencesProvider.notifier)
                              .setIgnoreTracksShorterThan60Seconds(value);
                        },
                      ),
                      const SettingsDivider(),
                      ToggleSetting(
                        icon: LucideIcons.listMusic,
                        title: l10n.englishForFilipino.importM3uM3u8Playlists,
                        subtitle: l10n.createOrRefreshPlaylistsFoundInside,
                        value: prefs.createPlaylistsFromM3uFiles,
                        onChanged: (value) {
                          ref
                              .read(libraryScanPreferencesProvider.notifier)
                              .setCreatePlaylistsFromM3uFiles(value);
                        },
                      ),
                      if (Platform.isAndroid) ...[
                        const SettingsDivider(),
                        ToggleSetting(
                          icon: LucideIcons.hardDrive,
                          title: l10n.englishForFilipino.deepScan,
                          subtitle: l10n.useFilesystemLevelScanningInsteadOf,
                          value: prefs.useDeepScan,
                          onChanged: (value) {
                            ref
                                .read(libraryScanPreferencesProvider.notifier)
                                .setUseDeepScan(value);
                          },
                        ),
                        if (_allFilesAccessSupported) ...[
                          const SettingsDivider(),
                          NavigationSetting(
                            icon: _allFilesAccessGranted
                                ? LucideIcons.shieldCheck
                                : LucideIcons.folderSearch,
                            title: l10n.englishForFilipino.fullLibraryAccess,
                            subtitle: _allFilesAccessGranted
                                ? l10n.grantedScansReadEveryVolumeDirectly
                                : l10n.notGrantedEnableSoScansCover,
                            onTap: _openAllFilesAccessSettings,
                          ),
                        ],
                      ],
                      const SettingsDivider(),
                      ToggleSetting(
                        icon: LucideIcons.gauge,
                        title: l10n.englishForFilipino.scanProgressiveUpdates,
                        subtitle: l10n.scanProgressiveUpdatesSubtitle,
                        value: prefs.progressiveScanCompletion,
                        onChanged: (value) {
                          ref
                              .read(libraryScanPreferencesProvider.notifier)
                              .setProgressiveScanCompletion(value);
                        },
                      ),
                      const SettingsDivider(),
                      ToggleSetting(
                        icon: LucideIcons.audioWaveform,
                        title: l10n.englishForFilipino.preloadAudioData,
                        subtitle: l10n.decodeSongsAfterScanningToCache,
                        value: prefs.preloadAudioData,
                        onChanged: (value) {
                          ref
                              .read(libraryScanPreferencesProvider.notifier)
                              .setPreloadAudioData(value);
                        },
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
    return content;
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(musicFolderImportProvider);
    ref.listen(musicFolderImportProvider, (previous, next) {
      if (previous?.folderUri != next.folderUri ||
          (previous?.isBusy == true && !next.isBusy)) {
        _loadLibraryData();
      }
    });
    final libraryScanPreferences = ref.watch(libraryScanPreferencesProvider);
    final appPreferences = ref.watch(appPreferencesProvider);

    return SettingsScaffold(
      title: l10n.englishForFilipino.libraryLabel,
      initialSection: widget.initialSection,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SettingsSectionHeader(
            l10n.englishForFilipino.libraryLabel,
            sectionId: 'libraryLabel',
          ),
          SettingsCard(
            children: [
              _buildLibraryInfo(),
              const SettingsDivider(),
              _buildAutomaticDiscoverySection(libraryScanPreferences),
              const SettingsDivider(),
              if (_showBatteryOptimizationNotice) ...[
                const SettingsDivider(),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _requestBatteryOptimizationDisable,
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(AppConstants.radiusLg),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(AppConstants.spacingMd),
                      child: Row(
                        children: [
                          Container(
                            width: context.scaleSize(
                              AppConstants.containerSizeSm,
                            ),
                            height: context.scaleSize(
                              AppConstants.containerSizeSm,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.glassBackgroundStrong,
                              borderRadius: BorderRadius.circular(
                                AppConstants.radiusSm,
                              ),
                            ),
                            child: Icon(
                              LucideIcons.batteryWarning,
                              color: context.adaptiveTextSecondary,
                              size: context.responsiveIcon(
                                AppConstants.iconSizeMd,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppConstants.spacingMd),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _isXiaomiDevice
                                      ? l10n
                                            .englishForFilipino
                                            .disableBatteryOptimizationRecommended
                                      : l10n.disableBatteryOptimization,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        color: context.adaptiveTextPrimary,
                                      ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _isXiaomiDevice
                                      ? 'Required on many Xiaomi, Redmi, and POCO devices so rescans and background features keep working'
                                      : l10n.allowFlickToRunWithoutAggressive,
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: context.adaptiveTextTertiary,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppConstants.spacingSm),
                          IconButton(
                            icon: Icon(
                              LucideIcons.x,
                              size: context.responsiveIcon(
                                AppConstants.iconSizeSm,
                              ),
                              color: context.adaptiveTextTertiary,
                            ),
                            tooltip: l10n.dismiss,
                            onPressed: _dismissBatteryNotice,
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              if (_showAllFilesAccessNotice) ...[
                const SettingsDivider(),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _openAllFilesAccessSettings,
                    child: Padding(
                      padding: const EdgeInsets.all(AppConstants.spacingMd),
                      child: Row(
                        children: [
                          Container(
                            width: context.scaleSize(
                              AppConstants.containerSizeSm,
                            ),
                            height: context.scaleSize(
                              AppConstants.containerSizeSm,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.glassBackgroundStrong,
                              borderRadius: BorderRadius.circular(
                                AppConstants.radiusSm,
                              ),
                            ),
                            child: Icon(
                              LucideIcons.folderSearch,
                              color: context.adaptiveTextSecondary,
                              size: context.responsiveIcon(
                                AppConstants.iconSizeMd,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppConstants.spacingMd),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n
                                      .englishForFilipino
                                      .enableFullLibraryAccess,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        color: context.adaptiveTextPrimary,
                                      ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  l10n.letsFlickScanYourEntireLibrary,
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: context.adaptiveTextTertiary,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppConstants.spacingSm),
                          IconButton(
                            icon: Icon(
                              LucideIcons.x,
                              size: context.responsiveIcon(
                                AppConstants.iconSizeSm,
                              ),
                              color: context.adaptiveTextTertiary,
                            ),
                            tooltip: l10n.dismiss,
                            onPressed: _dismissAllFilesNotice,
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              const SettingsDivider(),
              if (_recoveryCheckpoint != null &&
                  !_isScanning &&
                  !_recoveryDismissed) ...[
                Padding(
                  padding: const EdgeInsets.all(AppConstants.spacingMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.scanResumePrompt,
                        key: const ValueKey('scan-recovery-prompt'),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: context.adaptiveTextSecondary,
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingSm),
                      Wrap(
                        spacing: AppConstants.spacingSm,
                        alignment: WrapAlignment.end,
                        children: [
                          TextButton(
                            onPressed: _dismissRecoveryCheckpoint,
                            child: Text(l10n.dismiss),
                          ),
                          FilledButton(
                            onPressed: _resumeInterruptedScan,
                            child: Text(l10n.scanResume),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SettingsDivider(),
              ],
              if (_localScanInProgress) ...[
                _buildScanningIndicator(),
                const SettingsDivider(),
              ],
              AnimatedSize(
                duration: AppConstants.animationNormal,
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: AnimatedOpacity(
                  duration: AppConstants.animationNormal,
                  opacity: _libraryExpanded ? 1.0 : 0.0,
                  child: _libraryExpanded && _folders.isNotEmpty
                      ? Column(
                          children: [
                            for (final folder in _folders) ...[
                              _buildFolderItem(folder),
                              if (_folders.last != folder)
                                const SettingsDivider(),
                            ],
                            const SettingsDivider(),
                          ],
                        )
                      : const SizedBox.shrink(),
                ),
              ),
              TutorialTargetAnchor(
                target: TutorialTarget.addMusicFolder,
                child: ActionButton(
                  icon: LucideIcons.folderPlus,
                  title: l10n.englishForFilipino.addMusicFolder,
                  subtitle: l10n.selectAFolderToScan,
                  onTap: _isScanning ? null : _addFolder,
                ),
              ),
              if (_folders.isNotEmpty ||
                  libraryScanPreferences.automaticDiscoveryEnabled) ...[
                const SettingsDivider(),
                ActionButton(
                  icon: LucideIcons.refreshCw,
                  title: l10n.englishForFilipino.rescanLibrary,
                  subtitle: l10n.quickOrFullReIndexOf,
                  onTap: _isScanning ? null : _showRescanModeChooser,
                ),
                const SettingsDivider(),
                ActionButton(
                  icon: LucideIcons.audioWaveform,
                  title: l10n.englishForFilipino.preloadLibraryAudio,
                  subtitle: l10n.cacheWaveformsAndLoudnessForAll,
                  onTap: _isScanning ? null : _preloadLibraryAudio,
                ),
                const SettingsDivider(),
                ActionButton(
                  icon: LucideIcons.gauge,
                  title: l10n.englishForFilipino.scanReplaygain,
                  subtitle: l10n.analyzeLoudnessAndWriteReplaygainTags,
                  onTap: _isScanning ? null : _scanReplayGain,
                ),
                const SettingsDivider(),
                ActionButton(
                  icon: LucideIcons.copy,
                  title: l10n.englishForFilipino.removeDuplicates,
                  subtitle: l10n.findAndRemoveDuplicateSongs,
                  onTap: _isScanning ? null : _openDuplicateCleaner,
                ),
              ],
              const SettingsDivider(),
              _buildExpandableScanSettings(libraryScanPreferences),
            ],
          ),
          const SizedBox(height: AppConstants.spacingLg),
          SettingsSectionHeader(
            l10n.englishForFilipino.storage,
            sectionId: 'storage',
          ),
          SettingsCard(
            children: [
              ActionButton(
                icon: LucideIcons.image,
                title: l10n.englishForFilipino.clearArtworkCache2,
                subtitle: _cacheSizeLabel,
                onTap: _isClearingCache ? null : _confirmClearArtworkCache,
              ),
              const SettingsDivider(),
              ActionButton(
                icon: LucideIcons.hardDrive,
                title: l10n.englishForFilipino.artworkCacheLimit,
                subtitle: _artworkCapLabel(_artworkCacheCapBytes),
                onTap: _showArtworkCacheCapSheet,
              ),
              const SettingsDivider(),
              ActionButton(
                icon: LucideIcons.sparkles,
                title: l10n.englishForFilipino.artworkLoading,
                subtitle: _artworkLoadingLabel,
                onTap: _showArtworkLoadingSheet,
              ),
              const SettingsDivider(),
              ActionButton(
                icon: LucideIcons.database,
                title: l10n.englishForFilipino.playbackCacheLimit,
                subtitle: _cacheCapLabel,
                onTap: _showCacheCapSheet,
              ),
              const SettingsDivider(),
              ActionButton(
                icon: LucideIcons.fileAudio,
                title: l10n.englishForFilipino.clearConvertedAudio,
                subtitle: _wavCacheSizeLabel,
                onTap: _isClearingWavCache ? null : _confirmClearWavCache,
              ),
              const SettingsDivider(),
              ActionButton(
                icon: LucideIcons.trash2,
                title: l10n.englishForFilipino.removeAllSongs2,
                subtitle: l10n.emptyTheLibraryFilesOnDisk,
                onTap: _confirmRemoveAllSongs,
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingLg),
          SettingsSectionHeader(
            l10n.englishForFilipino.albumArtwork,
            sectionId: 'albumArtwork',
          ),
          SettingsCard(
            children: [
              ToggleSetting(
                icon: LucideIcons.crop,
                title: l10n.englishForFilipino.stretchNonSquareArt,
                subtitle: l10n.offCropsToFillTheSquare,
                value: appPreferences.albumsStretchArtwork,
                onChanged: (value) {
                  ref
                      .read(appPreferencesProvider.notifier)
                      .setAlbumsStretchArtwork(value);
                },
              ),
              const SettingsDivider(),
              NavigationSetting(
                icon: LucideIcons.layoutGrid,
                title: l10n.englishForFilipino.gridColumns,
                subtitle: _albumGridColumnsLabel(
                  appPreferences.albumGridColumns,
                ),
                onTap: _showAlbumGridColumnsSheet,
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingLg),
          SettingsSectionHeader(
            l10n.englishForFilipino.metadata,
            sectionId: 'metadata',
          ),
          SettingsCard(
            children: [
              NavigationSetting(
                icon: LucideIcons.users,
                title: l10n.englishForFilipino.multiArtistSupport,
                subtitle:
                    l10n.englishForFilipino.recognizeMultipleArtistsSubtitle,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) =>
                        const ArtistSeparationSettingsScreen(),
                  ),
                ),
              ),
              const SettingsDivider(),
              NavigationSetting(
                icon: LucideIcons.sparkles,
                title: l10n.englishForFilipino.fixMissingMetadata,
                subtitle: l10n.identifyAlbumsWithUnknownArtistOr,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const MissingMetadataScreen(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingLg),
          const SizedBox(height: AppConstants.navBarHeight + 40),
        ],
      ),
    );
  }
}

class _ScanRunResult {
  const _ScanRunResult({
    required this.completed,
    required this.cancelled,
    required this.failed,
    required this.unavailable,
    required this.progress,
  });

  final bool completed;
  final bool cancelled;
  final bool failed;
  final bool unavailable;
  final ScanProgress? progress;
}
