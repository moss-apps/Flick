import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../core/constants/metadata_constants.dart';
import '../core/constants/metadata_inspection.dart';
import '../core/utils/artwork_path_utils.dart';
import '../core/utils/audio_metadata_utils.dart';
import '../data/database.dart';
import '../data/repositories/song_repository.dart';
import '../data/repositories/folder_repository.dart';
import '../data/repositories/scan_index_repository.dart';
import '../services/music_folder_service.dart';
import '../services/permission_service.dart';
import '../services/library_scan_preferences_service.dart';
import '../services/playlist_service.dart';
import '../services/cue_file_service.dart';
import '../services/rip_log_service.dart';
import '../services/fingerprint_cache_service.dart';
import '../services/uac2_preferences_service.dart';
import '../services/audio_preload_service.dart';
import '../services/album_art_service.dart';
import '../services/apple_music/apple_music_settings.dart';
import '../services/apple_music/auto_metadata_enricher.dart';
import '../services/artwork_backfill_tracker.dart';
import '../services/scan_baseline_trace.dart';
import '../services/scan_discovery_record.dart';
import 'scanner/metadata_merge_policy.dart';
import 'scanner/metadata_planner.dart';
import 'scanner/extraction_scheduler.dart';
import 'scanner/scheduled_metadata_probe.dart';
import 'scanner/scan_authority.dart';
import '../src/rust/api/scanner.dart'; // Rust bridge
import 'package:flick/core/utils/dev_log.dart';
import 'package:flick/l10n/l10n.dart';

/// How thoroughly a scan re-reads the library.
enum ScanMode {
  /// Only new/changed files are re-read; the walk still runs so additions
  /// and deletions are picked up.
  quick,

  /// Re-read metadata for every file found on disk.
  full,
}

/// High-level stage of a scan, independent of the engine (MediaStore, SAF, Rust).
enum ScanStage {
  preparing,
  discovering,
  readingMetadata,
  finalizing,
  enriching,
  completed,
}

/// Terminal state of a scan. A scan that finishes with skipped folders is
/// [completedWithErrors], not a clean completion.
enum ScanOutcome {
  running,
  completed,
  completedWithErrors,
  cancelled,
  unavailable,
  failed,
}

/// Actionable category for a scan problem.
enum ScanIssueKind { permission, storage, incomplete, unknown }

/// One user-actionable problem encountered while scanning a folder.
class ScanIssue {
  final ScanIssueKind kind;
  final String message;
  final String? folderName;

  const ScanIssue({required this.kind, required this.message, this.folderName});
}

/// Classifies a scanner failure into a recovery-oriented issue. The message is
/// localized for the current UI locale; callers without a thrown error can
/// construct a [ScanIssue] directly.
ScanIssue classifyScanIssue(Object error, {String? folderName}) {
  final text = error.toString().toLowerCase();
  final permission =
      text.contains('permission') ||
      text.contains('denied') ||
      text.contains('security') ||
      text.contains('eacces') ||
      text.contains('not authorized');
  final storage =
      text.contains('no space') ||
      text.contains('enospc') ||
      text.contains('disk full') ||
      text.contains('storage') ||
      text.contains('not mounted') ||
      text.contains('disconnected') ||
      text.contains('unavailable') ||
      text.contains('enoent') ||
      text.contains('filesystem') ||
      text.contains('file system') ||
      text.contains('i/o');
  final incomplete =
      text.contains('incomplete') ||
      text.contains('partial') ||
      text.contains('interrupted');
  if (permission) {
    return ScanIssue(
      kind: ScanIssueKind.permission,
      message: l10n.scanIssuePermission,
      folderName: folderName,
    );
  }
  if (storage) {
    return ScanIssue(
      kind: ScanIssueKind.storage,
      message: l10n.scanIssueStorage,
      folderName: folderName,
    );
  }
  if (incomplete) {
    return ScanIssue(
      kind: ScanIssueKind.incomplete,
      message: l10n.scanIssueIncomplete,
      folderName: folderName,
    );
  }
  return ScanIssue(
    kind: ScanIssueKind.unknown,
    message: l10n.scanFailedPleaseTryAgain,
    folderName: folderName,
  );
}

/// Live snapshot of a single folder while several folders scan concurrently.
class FolderScanProgress {
  final String displayName;
  final int songsFound;
  final int totalFiles;
  final int filesProcessed;
  final String? currentFile;
  final String? phase;
  final int newSongs;
  final int modifiedSongs;
  final int deletedSongs;
  final bool isComplete;
  final bool unavailable;
  final String? unavailableMessage;
  final ScanStage? stage;
  final ScanOutcome? outcome;
  final ScanIssue? issue;
  final int? availableTracks;
  final bool enrichmentRunning;

  const FolderScanProgress({
    required this.displayName,
    this.songsFound = 0,
    this.totalFiles = 0,
    this.filesProcessed = 0,
    this.currentFile,
    this.phase,
    this.newSongs = 0,
    this.modifiedSongs = 0,
    this.deletedSongs = 0,
    this.isComplete = false,
    this.unavailable = false,
    this.unavailableMessage,
    this.stage,
    this.outcome,
    this.issue,
    this.availableTracks,
    this.enrichmentRunning = false,
  });

  double get progressFraction =>
      totalFiles > 0 ? (filesProcessed / totalFiles).clamp(0.0, 1.0) : 0.0;
}

/// Progress update during library scanning.
class ScanProgress {
  final int songsFound;
  final int totalFiles;
  final int filesProcessed;
  final String? currentFile;
  final String? currentFolder;
  final String? phase;
  final String? scanEngine;
  final int newSongs;
  final int modifiedSongs;
  final int deletedSongs;
  final int? foldersTotal;
  final int? foldersCompleted;

  /// Per-folder snapshots; non-null only when several folders run at once.
  final List<FolderScanProgress>? folders;
  final bool backgroundTasksRunning;
  final bool isComplete;
  final bool unavailable;

  /// Localized explanation for [unavailable]; null falls back to the USB
  /// storage message in the UI.
  final String? unavailableMessage;

  /// Tracks known usable in the library right now. Unlike [songsFound] this is
  /// meaningful before foreground enumeration has finished and never counts
  /// optional enrichment work.
  final int? availableTracks;

  /// Optional enrichment work that continues after tracks are browsable.
  final bool enrichmentRunning;
  final int? enrichmentCompleted;
  final int? enrichmentTotal;

  /// Foreground metadata work, tracked separately from file discovery.
  final int? metadataProcessed;
  final int? metadataTotal;

  /// Tracks derived from CUE sheets during this scan, including in-progress work.
  final int? cueTrackCount;

  final ScanStage? stage;
  final ScanOutcome? outcome;
  final List<ScanIssue> issues;

  ScanProgress({
    required this.songsFound,
    required this.totalFiles,
    this.filesProcessed = 0,
    this.currentFile,
    this.currentFolder,
    this.phase,
    this.scanEngine,
    this.newSongs = 0,
    this.modifiedSongs = 0,
    this.deletedSongs = 0,
    this.foldersTotal,
    this.foldersCompleted,
    this.folders,
    this.backgroundTasksRunning = false,
    this.isComplete = false,
    this.unavailable = false,
    this.unavailableMessage,
    this.availableTracks,
    this.enrichmentRunning = false,
    this.enrichmentCompleted,
    this.enrichmentTotal,
    this.metadataProcessed,
    this.metadataTotal,
    this.cueTrackCount,
    this.stage,
    this.outcome,
    this.issues = const [],
  });

  /// Kept for compatibility with existing progress consumers.
  double get progressFraction =>
      totalFiles > 0 ? (filesProcessed / totalFiles).clamp(0.0, 1.0) : 0.0;

  int get tracksAvailable => availableTracks ?? songsFound;

  bool get isEnrichmentRunning =>
      enrichmentRunning || phase == 'Loading artwork';

  double? get enrichmentFraction {
    final total = enrichmentTotal;
    if (total == null || total <= 0) return null;
    return ((enrichmentCompleted ?? 0) / total).clamp(0.0, 1.0);
  }

  ScanStage get resolvedStage {
    if (stage != null) return stage!;
    if (isEnrichmentRunning || phase == 'Loading artwork') {
      return ScanStage.enriching;
    }
    if (isComplete) return ScanStage.completed;
    if (availableTracks != null && availableTracks! > 0) {
      return ScanStage.discovering;
    }
    return ScanStage.preparing;
  }

  ScanOutcome get resolvedOutcome {
    if (outcome != null) return outcome!;
    if (unavailable) return ScanOutcome.unavailable;
    if (!isComplete) return ScanOutcome.running;
    return issues.isEmpty
        ? ScanOutcome.completed
        : ScanOutcome.completedWithErrors;
  }

  ScanIssue? get primaryIssue => issues.isEmpty ? null : issues.first;

  ScanProgress copyWith({
    int? songsFound,
    int? totalFiles,
    int? filesProcessed,
    String? currentFile,
    String? currentFolder,
    String? phase,
    String? scanEngine,
    int? newSongs,
    int? modifiedSongs,
    int? deletedSongs,
    int? foldersTotal,
    int? foldersCompleted,
    List<FolderScanProgress>? folders,
    bool? backgroundTasksRunning,
    bool? isComplete,
    bool? unavailable,
    String? unavailableMessage,
    int? availableTracks,
    bool? enrichmentRunning,
    int? enrichmentCompleted,
    int? enrichmentTotal,
    int? metadataProcessed,
    int? metadataTotal,
    int? cueTrackCount,
    ScanStage? stage,
    ScanOutcome? outcome,
    List<ScanIssue>? issues,
  }) {
    return ScanProgress(
      songsFound: songsFound ?? this.songsFound,
      totalFiles: totalFiles ?? this.totalFiles,
      filesProcessed: filesProcessed ?? this.filesProcessed,
      currentFile: currentFile ?? this.currentFile,
      currentFolder: currentFolder ?? this.currentFolder,
      phase: phase ?? this.phase,
      scanEngine: scanEngine ?? this.scanEngine,
      newSongs: newSongs ?? this.newSongs,
      modifiedSongs: modifiedSongs ?? this.modifiedSongs,
      deletedSongs: deletedSongs ?? this.deletedSongs,
      foldersTotal: foldersTotal ?? this.foldersTotal,
      foldersCompleted: foldersCompleted ?? this.foldersCompleted,
      folders: folders ?? this.folders,
      backgroundTasksRunning:
          backgroundTasksRunning ?? this.backgroundTasksRunning,
      isComplete: isComplete ?? this.isComplete,
      unavailable: unavailable ?? this.unavailable,
      unavailableMessage: unavailableMessage ?? this.unavailableMessage,
      availableTracks: availableTracks ?? this.availableTracks,
      enrichmentRunning: enrichmentRunning ?? this.enrichmentRunning,
      enrichmentCompleted: enrichmentCompleted ?? this.enrichmentCompleted,
      enrichmentTotal: enrichmentTotal ?? this.enrichmentTotal,
      metadataProcessed: metadataProcessed ?? this.metadataProcessed,
      metadataTotal: metadataTotal ?? this.metadataTotal,
      cueTrackCount: cueTrackCount ?? this.cueTrackCount,
      stage: stage ?? this.stage,
      outcome: outcome ?? this.outcome,
      issues: issues ?? this.issues,
    );
  }
}

/// Service for scanning music folders and indexing songs in the database.
class LibraryScannerService {
  final SongRepository _songRepository;
  final FolderRepository _folderRepository;
  final MusicFolderService _musicFolderService;
  final PermissionService _permissionService;
  final LibraryScanPreferencesService _scanPreferencesService;
  final PlaylistService _playlistService;
  final bool _isAndroid;
  final int _discoveryPageSize;
  final ExtractionScheduler _scheduler;
  final ScanAuthority _scanAuthority;
  final ScanIndexRepository _scanIndexRepository;
  final FileFingerprintCache _fingerprintCache = FileFingerprintCache();
  late final ScheduledMetadataProbe _metadataProbe = ScheduledMetadataProbe(
    folderService: _musicFolderService,
    scheduler: _scheduler,
  );

  bool _isCancelled = false;
  ExtractionCancellationToken _scanCancellation = ExtractionCancellationToken();
  bool _profileLoadAttempted = false;
  final Set<ScanToken> _activeAuthorityTokens = {};
  final Set<ScanBaselineTrace> _activeBaselineTraces = {};
  final Map<String, Future<void>> _folderFinalization = {};
  final ArtworkBackfillTracker _artworkBackfill = ArtworkBackfillTracker();
  int _pendingDetachedScanTasks = 0;

  /// Number of detached post-scan tasks (finalization, metadata, sidecars,
  /// playlists, preload) still running. Read by progress snapshots so the UI
  /// can show optional enrichment continuing after tracks are browsable.
  int get pendingBackgroundTaskCount => _pendingDetachedScanTasks;

  bool get hasPendingBackgroundTasks => _pendingDetachedScanTasks > 0;

  /// Aggregate progress of post-scan artwork backfill; null when idle.
  ValueListenable<ArtworkBackfillProgress?> get artworkBackfillProgress =>
      _artworkBackfill.progress;

  /// Resolves when artwork backfill for [folderUri] has finished (immediately
  /// when no backfill is pending for it).
  Future<void> awaitArtworkBackfill(String folderUri) =>
      _artworkBackfill.awaitFolder(normalizeFolderIdentifier(folderUri));

  /// Resolves when every currently pending artwork backfill has finished.
  Future<void> awaitAllArtworkBackfill() => _artworkBackfill.awaitAll();

  void _trackFinalization(String folderUri, Future<void> task) {
    _folderFinalization[folderUri] = task;
    unawaited(
      task.whenComplete(() {
        if (identical(_folderFinalization[folderUri], task)) {
          _folderFinalization.remove(folderUri);
        }
      }),
    );
  }

  static const MethodChannel _storageChannel = MethodChannel(
    'com.mossapps.flick/storage',
  );

  LibraryScannerService({
    SongRepository? songRepository,
    FolderRepository? folderRepository,
    MusicFolderService? musicFolderService,
    PermissionService? permissionService,
    LibraryScanPreferencesService? scanPreferencesService,
    PlaylistService? playlistService,
    @visibleForTesting bool? isAndroid,
    int discoveryPageSize = 500,
    ExtractionScheduler? scheduler,
    ScanAuthority? scanAuthority,
    ScanIndexRepository? scanIndexRepository,
  }) : assert(discoveryPageSize > 0),
       _scanAuthority = scanAuthority ?? ScanAuthority.instance,
       _scanIndexRepository = scanIndexRepository ?? ScanIndexRepository(),
       _songRepository = songRepository ?? SongRepository(),
       _folderRepository = folderRepository ?? FolderRepository(),
       _musicFolderService = musicFolderService ?? MusicFolderService(),
       _permissionService = permissionService ?? PermissionService(),
       _scanPreferencesService =
           scanPreferencesService ?? LibraryScanPreferencesService(),
       _playlistService = playlistService ?? PlaylistService(),
       _isAndroid = isAndroid ?? Platform.isAndroid,
       _discoveryPageSize = discoveryPageSize,
       _scheduler = scheduler ?? ExtractionScheduler.instance;

  void cancelScan() {
    _isCancelled = true;
    for (final token in _activeAuthorityTokens.toList(growable: false)) {
      _scanAuthority.cancel(token, reason: 'cancelled');
    }
    final cancelled = _scanCancellation;
    _scanCancellation = ExtractionCancellationToken();
    cancelled.cancel();
    for (final trace in _activeBaselineTraces) {
      trace.markCancelRequested();
    }
    // A detached preload pass outlives the scan stream; stop it too or it
    // keeps decoding (and holding the artwork gate) against the next scan.
    AudioPreloadService.instance.cancel();
  }

  void _beginScanGeneration() {
    if (_scanCancellation.isCancelled || _isCancelled) {
      _scanCancellation = ExtractionCancellationToken();
    }
    _isCancelled = false;
  }

  bool _isAuthoritativeCurrent(ScanToken? token) {
    if (_isCancelled) return false;
    if (token == null) return true;
    return token.isCurrent;
  }

  Future<void> _invalidateScanIndexRoot(
    String scanKey, {
    required String reason,
    int? generation,
    ScanBaselineTrace? baseline,
  }) async {
    try {
      await _scanIndexRepository.invalidateRoot(
        scanKey,
        reason: reason,
        generation: generation,
      );
      baseline?.addCounter('scanIndexInvalidated', 1);
    } catch (e) {
      devLog('Could not invalidate scan index for $scanKey: $e');
      baseline?.addCounter('scanIndexWriteFailed', 1);
    }
  }

  Future<void> _persistSafDirectorySnapshot({
    required ScanToken? authority,
    required String folderUri,
    required LibraryScanPreferences scanPreferences,
    required List<SafDirectoryInfo> directories,
    required bool complete,
    ScanBaselineTrace? baseline,
  }) async {
    final rootKey = normalizeFolderIdentifier(folderUri);
    if (!complete || !_isAuthoritativeCurrent(authority)) {
      await _invalidateScanIndexRoot(
        rootKey,
        reason: !complete ? 'incomplete_walk' : 'invalidated_during_scan',
        generation: authority?.generation,
        baseline: baseline,
      );
      return;
    }
    if (authority == null) return;
    try {
      final now = DateTime.now();
      final providerAuthority = Uri.tryParse(folderUri)?.authority;
      StorageVolumeInfo? storageInfo;
      try {
        storageInfo = await _musicFolderService.resolveStorageInfo(folderUri);
      } catch (_) {}
      final root = ScanRootEntity()
        ..rootKey = rootKey
        ..sourceType = 'saf'
        ..location = folderUri
        ..treeUri = folderUri
        ..providerAuthority = providerAuthority
        ..volumeId =
            storageInfo?.volumeId ??
            storageInfo?.mediaStoreVolume ??
            storageInfo?.fsPath
        ..permissionGrant = storageInfo?.permissionGrant
        ..filterSignature =
            'nomedia=${scanPreferences.filterNonMusicFilesAndFolders}'
        ..providerVersion = 1
        ..providerVerified = false
        ..complete = true
        ..lastCompletedGeneration = authority.generation
        ..lastCompletedAt = now
        ..invalidatedAt = null
        ..invalidationReason = null;
      final rows = <ScanDirectoryEntity>[];
      for (final directory in directories) {
        // Only complete directory boundaries belong in a reusable snapshot.
        if (!directory.complete) continue;
        rows.add(
          ScanDirectoryEntity()
            ..rootKey = rootKey
            ..relativePath = directory.relativePath
            ..parentPath = () {
              if (directory.relativePath.isEmpty) return null;
              final slash = directory.relativePath.lastIndexOf('/');
              return slash < 0
                  ? ''
                  : directory.relativePath.substring(0, slash);
            }()
            ..documentId = directory.documentId
            ..location = directory.location
            ..lastModifiedMs = directory.lastModifiedMs
            ..entryCount = directory.entryCount
            ..scanGeneration = authority.generation
            ..complete = directory.complete
            ..providerReportsStableTimestamp =
                directory.providerReportsStableTimestamp
            ..observedAt = now,
        );
      }
      await _scanIndexRepository.saveSnapshot(root: root, directories: rows);
      baseline
        ?..addCounter('scanIndexSnapshotsSaved', 1)
        ..addCounter('scanIndexDirectoriesSaved', rows.length);
      // Observe-only rollout: snapshots are recorded for invalidation audits,
      // but no provider is verified for subtree skipping yet.
      baseline?.addCounter('directoryCacheReuseSkipped', 0);
    } catch (e) {
      devLog('Could not persist scan index for $folderUri: $e');
      baseline?.addCounter('scanIndexWriteFailed', 1);
    }
  }

  Future<void> _ensureDeviceProfile() async {
    if (_profileLoadAttempted) return;
    _profileLoadAttempted = true;
    try {
      final profile = await _musicFolderService
          .fetchScanDeviceProfile()
          .timeout(const Duration(seconds: 2));
      _scheduler.updateProfile(profile);
    } catch (_) {
      // Keep deterministic defaults when the platform profile is unavailable.
    }
  }

  /// Backfill volume metadata onto a folder entity resolved before this
  /// feature shipped. Best-effort: failure just leaves the folder unannotated.
  Future<void> _backfillFolderStorageInfo(
    FolderEntity entity,
    StorageVolumeInfo storageInfo,
  ) async {
    try {
      await _folderRepository.updateFolderVolumeInfo(
        uri: entity.uri,
        isRemovable: storageInfo.isRemovable,
        mediaStoreVolume: storageInfo.mediaStoreVolume,
        state: storageInfo.state,
      );
    } catch (e) {
      devLog('Volume-info backfill failed for ${entity.displayName}: $e');
    }
  }

  /// Scan engine routing decision (pure; unit-tested).
  ///
  /// Deep Scan is the switch that opts into filesystem-level traversal:
  /// Rust walks wherever it can open the folder directly, MediaStore covers
  /// readable removable volumes (Rust can't open scoped FUSE paths), and the
  /// SAF tree covers Android 11+ scoped trees where only the picker grant is
  /// readable. With Deep Scan off, normal scans stay on MediaStore even when
  /// All Files Access is granted, so the toggle actually changes the engine.
  /// SAF remains the fallback when no readable path exists.
  static String chooseAndroidScanEngine({
    required bool allFilesAccess,
    required bool hasReadableFsPath,
    required bool useDeepScan,
    required bool isRemovable,
    bool scopedTreeRequired = false,
  }) {
    if (useDeepScan) {
      if (allFilesAccess && hasReadableFsPath) return 'rust';
      if (isRemovable) {
        return hasReadableFsPath ? 'mediaStore' : 'saf';
      }
      return hasReadableFsPath && !scopedTreeRequired ? 'rust' : 'saf';
    }
    return hasReadableFsPath ? 'mediaStore' : 'saf';
  }

  static const _safDocumentsPrefix =
      'content://com.android.externalstorage.documents';

  /// Songs keyed by a SAF document URI belong to the SAF engine's URI space;
  /// raw-path engines (MediaStore DATA, Rust walk) can neither match nor
  /// confirm them and must not report them as deleted.
  bool _isSafUri(String filePath) =>
      filePath.startsWith('$_safDocumentsPrefix/');

  bool _isDocumentInTree(String filePath, String folderUri) {
    final file = Uri.tryParse(filePath);
    final folder = Uri.tryParse(folderUri);
    if (file == null ||
        folder == null ||
        file.scheme != 'content' ||
        folder.scheme != 'content' ||
        file.authority != folder.authority) {
      return false;
    }
    final segments = file.pathSegments;
    final root = folder.pathSegments;
    return segments.length >= 4 &&
        root.length >= 2 &&
        segments.first == 'tree' &&
        root.first == 'tree' &&
        segments[1] == root[1] &&
        segments[2] == 'document';
  }

  /// Maps a SAF document URI
  /// (content://com.android.externalstorage.documents/tree/.../document/
  /// primary%3AMusic%2Ftrack.dsf) to its raw filesystem path
  /// (/storage/emulated/0/Music/track.dsf), or null when unmappable.
  /// Pure; unit-tested.
  static String? rawPathFromSafUri(String uriString) {
    if (!uriString.startsWith('$_safDocumentsPrefix/')) return null;
    final uri = Uri.tryParse(uriString);
    if (uri == null) return null;
    final segments = uri.pathSegments;
    String? docId;
    for (var i = 0; i + 1 < segments.length; i++) {
      if (segments[i] == 'document') docId = segments[i + 1];
    }
    return docId == null ? null : _rawPathFromStorageDocId(docId);
  }

  static String? _rawPathFromStorageDocId(String docId, {bool isTree = false}) {
    final colon = docId.indexOf(':');
    if (colon <= 0) return null;
    final volume = docId.substring(0, colon);
    final relative = docId.substring(colon + 1);
    final volumeRoot = switch (volume) {
      'primary' => '/storage/emulated/0',
      'home' => '/storage/emulated/0/Documents',
      _ => '/storage/$volume',
    };
    if (relative.isEmpty) return isTree ? volumeRoot : null;
    return '$volumeRoot/$relative';
  }

  /// Maps a `file://` URI (or passes through a plain absolute path) to its
  /// raw filesystem path, or null for anything else. Synthesized fallback
  /// rows are keyed `file:///storage/...`; the Rust parser needs raw paths.
  /// Pure; unit-tested.
  static String? rawPathFromFileUri(String uriString) {
    if (uriString.startsWith('file://')) {
      return Uri.tryParse(uriString)?.toFilePath();
    }
    if (uriString.startsWith('/')) return uriString;
    return null;
  }

  /// Directory of [filePath] relative to the actual [scanRootPath], using
  /// on-disk names. Returns '' when the file sits directly under the root and
  /// null when [filePath] is not a raw path inside [scanRootPath] (a content
  /// URI, another volume, or an unrelated prefix). Recording this at scan
  /// time avoids guessing the root from volume-id conventions later.
  /// Pure; unit-tested.
  static String? relativeFolderPathFor(String scanRootPath, String? filePath) {
    if (filePath == null) return null;
    final root = _normalizedRawScanPath(scanRootPath);
    final file = _normalizedRawScanPath(filePath);
    if (root == null || file == null) return null;
    if (file == root) return '';

    final prefix = root.endsWith('/') ? root : '$root/';
    if (!file.startsWith(prefix)) return null;

    final relative = file.substring(prefix.length);
    final slash = relative.lastIndexOf('/');
    return slash < 0 ? '' : relative.substring(0, slash);
  }

  static String? _normalizedRawScanPath(String path) {
    final raw = rawPathFromFileUri(path);
    if (raw == null) return null;
    var normalized = raw.replaceAll('\\', '/').replaceAll(RegExp('/+'), '/');
    if (normalized.length > 1 && normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    return normalized;
  }

  /// Selects rows whose recorded folder path is missing or stale, and updates
  /// only that field. Ids, metadata, and local edits are untouched, so callers
  /// can upsert the returned batch without recreating library entries.
  /// Discovered paths may also be keyed by their confirmed MediaStore URI.
  /// Pure apart from mutating [SongEntity.relativeFolderPath]; unit-tested.
  static List<SongEntity> folderPathBackfillFor({
    required Iterable<SongEntity> songs,
    required Map<String, String> expectedByFilePath,
    Set<int> excludedIds = const {},
  }) {
    final batch = <SongEntity>[];
    for (final song in songs) {
      if (excludedIds.contains(song.id)) continue;
      final expected =
          expectedByFilePath[song.filePath] ??
          expectedByFilePath[song.mediaStoreUri];
      if (expected == null || song.relativeFolderPath == expected) continue;
      song.relativeFolderPath = expected;
      batch.add(song);
    }
    return batch;
  }

  /// Rewrites existing raw-path rows to the SAF document URI that represents
  /// the same file in the current tree walk. The row keeps its id (playlists
  /// and history reference it), metadata, and local edits; only the identity
  /// fields change. Files without a matching SAF URI are left untouched.
  ///
  /// This is the Android 11+ upgrade path for folders that were previously
  /// indexed through MediaStore/Rust: the next SAF scan moves them to the URI
  /// space the scoped scan actually uses instead of deleting and re-adding.
  /// Pure apart from mutating the songs; unit-tested.
  static List<SongEntity> migrateRawRowsToSafUris({
    required Iterable<SongEntity> songs,
    required Map<String, String> safUriByRawPath,
    required Map<String, String> relativeFolderPathByUri,
    Set<int> excludedIds = const {},
  }) => migrateSongPaths(
    songs: songs,
    targetBySource: safUriByRawPath,
    relativeFolderPathByTarget: relativeFolderPathByUri,
    excludedIds: excludedIds,
    toSaf: true,
  );

  @visibleForTesting
  static List<SongEntity> migrateSongPaths({
    required Iterable<SongEntity> songs,
    required Map<String, String> targetBySource,
    required Map<String, String> relativeFolderPathByTarget,
    Set<int> excludedIds = const {},
    bool toSaf = false,
  }) {
    final migrated = <SongEntity>[];
    final occupied = {
      for (final song in songs)
        if (!excludedIds.contains(song.id)) (song.filePath, song.startOffsetMs),
    };
    for (final song in songs) {
      if (excludedIds.contains(song.id)) continue;
      final target = targetBySource[song.filePath];
      // Never let an upsert silently adopt another row's id. Older versions
      // may have left both aliases in the DB with valid playlist references.
      if (target == null || !occupied.add((target, song.startOffsetMs))) {
        continue;
      }

      song.filePath = target;
      song.mediaStoreUri = toSaf ? target : null;
      final relative = relativeFolderPathByTarget[target];
      if (relative != null) song.relativeFolderPath = relative;
      migrated.add(song);
    }
    return migrated;
  }

  /// Scan a single folder using appropriate method for platform.
  Stream<ScanProgress> scanFolder(
    String folderUri,
    String displayName, {
    ScanMode mode = ScanMode.quick,
    bool promptForMediaAccess = false,
  }) async* {
    // Cancellation is sticky for the whole operation; only entry points may
    // clear it, so a Stop can't be wiped by a folder scan that starts late.
    _beginScanGeneration();
    yield* _scanFolderInternal(
      folderUri,
      displayName,
      mode: mode,
      requestMediaAccess: promptForMediaAccess ? _requestMediaAccess : null,
    );
  }

  /// Discover music from the device-wide MediaStore audio index. This source
  /// coexists with manually selected folders and never performs an unrestricted
  /// filesystem walk.
  Stream<ScanProgress> scanAutomaticLibrary({
    ScanMode mode = ScanMode.quick,
    bool promptForMediaAccess = false,
  }) async* {
    _beginScanGeneration();
    yield* _scanFolderInternal(
      kAutomaticLibraryFolderUri,
      l10n.automaticDiscovery,
      mode: mode,
      requestMediaAccess: promptForMediaAccess ? _requestMediaAccess : null,
    );
  }

  /// Only primary-storage automatic rows may be pruned from a global
  /// MediaStore sweep. Removable volumes can be unmounted when absent from the
  /// index; keeping those rows avoids turning an SD-card disconnect into a
  /// destructive library cleanup.
  static bool isAutomaticPrunablePath(String filePath) {
    final raw = rawPathFromFileUri(filePath) ?? filePath;
    if (!raw.startsWith('/')) return false;
    final normalized = raw.replaceAll('\\', '/');
    return normalized.startsWith('/storage/emulated/');
  }

  /// Relative directory path for a device-wide MediaStore file, used to keep
  /// folder browsing meaningful under the synthetic automatic root.
  static String? relativeFolderPathForAutomaticDiscovery(String? filePath) {
    if (filePath == null) return null;
    final path = _normalizedRawScanPath(filePath);
    if (path == null) return null;
    final patterns = [
      RegExp(r'^/storage/emulated/\d+/(.+)$'),
      RegExp(r'^/storage/[^/]+/(.+)$'),
      RegExp(r'^/mnt/media_rw/[^/]+/(.+)$'),
      RegExp(r'^/sdcard/(.+)$'),
    ];
    String? relative;
    for (final pattern in patterns) {
      final match = pattern.firstMatch(path);
      if (match != null) {
        relative = match.group(1);
        break;
      }
    }
    if (relative == null || relative.isEmpty) return null;
    final slash = relative.lastIndexOf('/');
    return slash < 0 ? '' : relative.substring(0, slash);
  }

  Future<bool> _requestMediaAccess(int sdkInt) async {
    try {
      return await _permissionService.requestStoragePermission(sdkInt: sdkInt);
    } catch (e) {
      devLog('Could not request MediaStore permission: $e');
      return false;
    }
  }

  Stream<ScanProgress> _scanFolderInternal(
    String folderUri,
    String displayName, {
    ScanMode mode = ScanMode.quick,
    Future<bool> Function(int sdkInt)? requestMediaAccess,
  }) async* {
    if (isAutomaticLibraryFolderUri(folderUri)) {
      final prefs = await _scanPreferencesService.getPreferences();
      yield* _scanAutomaticLibraryInternal(
        displayName,
        scanPreferences: prefs,
        mode: mode,
        requestMediaAccess: requestMediaAccess,
      );
      return;
    }
    final scanStopwatch = Stopwatch()..start();
    final scanKey = normalizeFolderIdentifier(folderUri);
    final scanPreferences = await _scanPreferencesService.getPreferences();

    final authorityToken = _scanAuthority.tryBegin(
      scanKey,
      owner: 'scanner:${identityHashCode(this)}',
    );
    if (authorityToken == null) {
      devLog('Folder $displayName is already being scanned, skipping...');
      return;
    }
    _activeAuthorityTokens.add(authorityToken);
    void Function() releaseStorageContext = () {};
    final scanBaseline = ScanBaselineTrace(
      folderUri: folderUri,
      displayName: displayName,
      mode: mode.name,
      onComplete: (trace) {
        trace.recordSchedulerMetrics(_scheduler.metricsSnapshot().toJson());
        _activeBaselineTraces.remove(trace);
        _logScanBaseline(trace);
      },
    );
    _activeBaselineTraces.add(scanBaseline);
    final artworkBackfillToken = _artworkBackfill.begin(scanKey);
    final artworkCacheGeneration = AlbumArtService.instance.cacheGeneration;
    try {
      await _ensureDeviceProfile();
      if (_isAndroid) {
        var storageInfo = await _musicFolderService.resolveStorageInfo(
          folderUri,
        );
        final storageClass = storageInfo.isRemovable
            ? ScanStorageClass.removable
            : (folderUri.startsWith('content://') &&
                  storageInfo.requiresSafTreeWalk)
            ? ScanStorageClass.saf
            : (storageInfo.fsPath == null
                  ? ScanStorageClass.unknown
                  : ScanStorageClass.internal);
        releaseStorageContext = _scheduler.beginStorageContext(storageClass);

        final folderEntity = await _folderRepository.getFolderByUri(folderUri);
        final useDeepScan =
            folderEntity?.useDeepScan ?? scanPreferences.useDeepScan;

        // A picker grant does not grant MediaStore access. Ask only for
        // user-initiated scans that may use the index, then resolve the path
        // again: granting media access can make a previously hidden path readable.
        final mayUseMediaStore =
            (!useDeepScan || storageInfo.isRemovable) &&
            (storageInfo.fsPath != null || _isSafUri(folderUri)) &&
            (!storageInfo.isRemovable || storageInfo.isMounted);
        var mediaAccessDenied = false;
        if (requestMediaAccess != null &&
            !storageInfo.allFilesAccess &&
            mayUseMediaStore) {
          mediaAccessDenied = !await requestMediaAccess(storageInfo.sdkInt);
          if (_isCancelled) return;
          if (!mediaAccessDenied) {
            storageInfo = await _musicFolderService.resolveStorageInfo(
              folderUri,
            );
          }
        }
        final resolvedScanRoot = storageInfo.fsPath;

        // Lazy migration: backfill volume metadata for pre-feature folders.
        if (folderEntity != null && folderEntity.mediaStoreVolume == null) {
          await _backfillFolderStorageInfo(folderEntity, storageInfo);
        } else if (folderEntity != null &&
            storageInfo.isRemovable &&
            folderEntity.volumeState != storageInfo.state) {
          await _folderRepository.updateFolderVolumeState(
            folderUri,
            storageInfo.state,
          );
        }

        // Unplugged removable storage: retain songs, mark unavailable, skip scan.
        if (storageInfo.isRemovable && !storageInfo.isMounted) {
          scanBaseline.setOutcome('unavailable');
          devLog(
            'Skipping scan for $displayName: removable storage not mounted '
            '("${storageInfo.state}"), songs retained',
          );
          _logScanTiming(
            displayName,
            'scan folder (unavailable: ${storageInfo.state})',
            scanStopwatch.elapsed,
          );
          final issue = ScanIssue(
            kind: ScanIssueKind.storage,
            message: l10n.scanIssueStorage,
            folderName: displayName,
          );
          yield ScanProgress(
            songsFound: 0,
            totalFiles: 0,
            currentFolder: displayName,
            stage: ScanStage.completed,
            outcome: ScanOutcome.unavailable,
            issues: [issue],
            isComplete: true,
            unavailable: true,
            unavailableMessage: issue.message,
          );
          return;
        }

        final hasReadableFsPath =
            resolvedScanRoot != null && resolvedScanRoot.isNotEmpty;
        // Android 11+ without All Files Access: only the picker-granted SAF
        // tree is guaranteed to expose every file in the folder.
        final scopedTreeRequired = storageInfo.requiresSafTreeWalk;
        final scanEngineChoice = chooseAndroidScanEngine(
          allFilesAccess: storageInfo.allFilesAccess,
          hasReadableFsPath: hasReadableFsPath,
          useDeepScan: useDeepScan,
          isRemovable: storageInfo.isRemovable,
          scopedTreeRequired: scopedTreeRequired,
        );

        if (scanEngineChoice == 'rust') {
          // The null re-check is required for Dart promotion.
          if (resolvedScanRoot != null) {
            try {
              yield* _scanFolderRust(
                resolvedScanRoot,
                folderUri,
                displayName,
                scanPreferences,
                mode: mode,
                baseline: scanBaseline,
                authority: authorityToken,
              );
              _logScanTiming(
                displayName,
                'scan folder (Rust)',
                scanStopwatch.elapsed,
              );
              return;
            } catch (e) {
              devLog(
                'Rust scan failed for $displayName at $resolvedScanRoot: '
                '$e, falling back to SAF',
              );
            }
          }
        }

        if (scanEngineChoice == 'mediaStore' && !mediaAccessDenied) {
          if (resolvedScanRoot != null && resolvedScanRoot.isNotEmpty) {
            try {
              yield* _scanFolderMediaStore(
                resolvedScanRoot,
                folderUri,
                displayName,
                scanPreferences,
                volumeName: storageInfo.mediaStoreVolume,
                deepScan: useDeepScan,
                mode: mode,
                baseline: scanBaseline,
                authority: authorityToken,
              );
              _logScanTiming(
                displayName,
                'scan folder (MediaStore)',
                scanStopwatch.elapsed,
              );
              return;
            } catch (e) {
              devLog(
                'MediaStore scan failed for $displayName at $resolvedScanRoot: '
                '$e, falling back to SAF',
              );
            }
          }
        }

        // 'saf' (and any fallback above): the picker tree is authoritative.
        yield* _scanFolderAndroid(
          folderUri,
          displayName,
          scanPreferences,
          deferMetadata: !useDeepScan,
          mode: mode,
          baseline: scanBaseline,
          authority: authorityToken,
        );
        _logScanTiming(displayName, 'scan folder (SAF)', scanStopwatch.elapsed);
      } else {
        yield* _scanFolderRust(
          folderUri,
          folderUri,
          displayName,
          scanPreferences,
          mode: mode,
          baseline: scanBaseline,
          authority: authorityToken,
        );
        _logScanTiming(
          displayName,
          'scan folder (Rust)',
          scanStopwatch.elapsed,
        );
      }
    } finally {
      releaseStorageContext();
      final authoritative =
          !_isCancelled &&
          !authorityToken.isCancelled &&
          authorityToken.markedAuthoritative &&
          authorityToken.isCurrent;
      if (!authoritative) {
        await _invalidateScanIndexRoot(
          scanKey,
          reason: _isCancelled
              ? 'cancelled'
              : (authorityToken.invalidatedReason ?? 'incomplete_scan'),
          generation: authorityToken.generation,
          baseline: scanBaseline,
        );
      }
      _scanAuthority.finish(authorityToken, authoritative: authoritative);
      _activeAuthorityTokens.remove(authorityToken);
      if (_isCancelled) {
        scanBaseline.markCancelledObserved();
        // Cancelled: no backfill will run, so release anyone awaiting covers.
        _artworkBackfill.finish(scanKey, artworkBackfillToken);
      } else {
        // Detached artwork backfill: resolve covers the lazy tile path hasn't
        // reached yet, so art persists after the scan instead of appearing
        // only when tiles are tapped. Runs unpaused — tiles may resolve
        // concurrently; _inFlightResolutions dedupes. The tracker lets the
        // manual scan session wait for covers before reporting "done".
        final task = _runDetachedScanTask(
          displayName,
          'artwork resolve',
          () async {
            // Capture the generation token before any await: a later scan or
            // cancellation replaces the field but must still stop this task.
            final backgroundToken = _scanCancellation;
            // CUE/log finalization upserts entities it loaded before artwork
            // existed; wait for it so it cannot clobber freshly resolved art
            // and so CUE-created tracks get resolved too.
            final pending = _folderFinalization[folderUri];
            if (pending != null) {
              await pending;
            }
            if (backgroundToken.isCancelled) return;
            final songs = await _songRepository.getSongEntitiesByFolder(
              folderUri,
            );
            await AlbumArtService.instance.resolveMissingArtwork(
              songs,
              priority: ExtractionPriority.maintenance,
              token: backgroundToken,
              expectedCacheGeneration: artworkCacheGeneration,
              onProgress: (completed, total) => _artworkBackfill.setProgress(
                scanKey,
                artworkBackfillToken,
                completed,
                total,
              ),
            );
            try {
              if (await AppleMusicSettings().autoEnrichEnabled()) {
                final models = await _songRepository.getSongsByFolder(
                  folderUri,
                );
                await AutoMetadataEnricher.instance.enrichMissing(models);
              }
            } catch (error) {
              devLog('Auto metadata enrichment failed for $folderUri: $error');
            }
          },
          trace: scanBaseline,
        );
        unawaited(
          task.whenComplete(
            () => _artworkBackfill.finish(scanKey, artworkBackfillToken),
          ),
        );
      }
      scanBaseline.recordSchedulerMetrics(
        _scheduler.metricsSnapshot().toJson(),
      );
      scanBaseline.completeForeground();
    }
  }

  Stream<ScanProgress> _scanAutomaticLibraryInternal(
    String displayName, {
    required LibraryScanPreferences scanPreferences,
    ScanMode mode = ScanMode.quick,
    Future<bool> Function(int sdkInt)? requestMediaAccess,
  }) async* {
    if (!_isAndroid) return;
    final scanStopwatch = Stopwatch()..start();
    const folderUri = kAutomaticLibraryFolderUri;
    final scanKey = normalizeFolderIdentifier(folderUri);
    final authorityToken = _scanAuthority.tryBegin(
      scanKey,
      owner: 'scanner:${identityHashCode(this)}',
    );
    if (authorityToken == null) {
      devLog('Automatic discovery is already being scanned, skipping...');
      return;
    }
    _activeAuthorityTokens.add(authorityToken);
    final scanBaseline = ScanBaselineTrace(
      folderUri: folderUri,
      displayName: displayName,
      mode: mode.name,
      onComplete: (trace) {
        trace.recordSchedulerMetrics(_scheduler.metricsSnapshot().toJson());
        _activeBaselineTraces.remove(trace);
        _logScanBaseline(trace);
      },
    );
    _activeBaselineTraces.add(scanBaseline);
    final artworkBackfillToken = _artworkBackfill.begin(scanKey);
    final artworkCacheGeneration = AlbumArtService.instance.cacheGeneration;
    final releaseStorageContext = _scheduler.beginStorageContext(
      ScanStorageClass.internal,
    );
    try {
      await _ensureDeviceProfile();
      bool granted;
      if (requestMediaAccess != null) {
        var sdkInt = 33;
        try {
          final detected = await _permissionService.getAndroidSdkInt();
          if (detected > 0) sdkInt = detected;
        } catch (_) {}
        granted = await requestMediaAccess(sdkInt);
      } else {
        try {
          granted = await _permissionService.hasStoragePermission();
        } catch (_) {
          granted = false;
        }
      }
      if (_isCancelled) return;
      if (!granted) {
        final issue = ScanIssue(
          kind: ScanIssueKind.permission,
          message: l10n.scanIssueAutomaticPermission,
          folderName: displayName,
        );
        yield ScanProgress(
          songsFound: 0,
          totalFiles: 0,
          currentFolder: displayName,
          stage: ScanStage.completed,
          outcome: ScanOutcome.unavailable,
          issues: [issue],
          isComplete: true,
          unavailable: true,
          unavailableMessage: issue.message,
        );
        return;
      }
      yield* _scanFolderMediaStore(
        '',
        folderUri,
        displayName,
        scanPreferences,
        automaticDiscovery: true,
        mode: mode,
        baseline: scanBaseline,
        authority: authorityToken,
      );
      _logScanTiming(displayName, 'scan automatic', scanStopwatch.elapsed);
    } finally {
      releaseStorageContext();
      final authoritative =
          !_isCancelled &&
          !authorityToken.isCancelled &&
          authorityToken.markedAuthoritative &&
          authorityToken.isCurrent;
      if (!authoritative) {
        await _invalidateScanIndexRoot(
          scanKey,
          reason: _isCancelled
              ? 'cancelled'
              : (authorityToken.invalidatedReason ?? 'incomplete_scan'),
          generation: authorityToken.generation,
          baseline: scanBaseline,
        );
      }
      _scanAuthority.finish(authorityToken, authoritative: authoritative);
      _activeAuthorityTokens.remove(authorityToken);
      if (_isCancelled) {
        scanBaseline.markCancelledObserved();
        _artworkBackfill.finish(scanKey, artworkBackfillToken);
      } else {
        final task = _runDetachedScanTask(
          displayName,
          'artwork resolve',
          () async {
            final backgroundToken = _scanCancellation;
            final pending = _folderFinalization[folderUri];
            if (pending != null) await pending;
            if (backgroundToken.isCancelled) return;
            final songs = await _songRepository.getSongEntitiesByFolder(
              folderUri,
            );
            await AlbumArtService.instance.resolveMissingArtwork(
              songs,
              priority: ExtractionPriority.maintenance,
              token: backgroundToken,
              expectedCacheGeneration: artworkCacheGeneration,
              onProgress: (completed, total) => _artworkBackfill.setProgress(
                scanKey,
                artworkBackfillToken,
                completed,
                total,
              ),
            );
            try {
              if (await AppleMusicSettings().autoEnrichEnabled()) {
                final models = await _songRepository.getSongsByFolder(
                  folderUri,
                );
                await AutoMetadataEnricher.instance.enrichMissing(models);
              }
            } catch (error) {
              devLog('Auto metadata enrichment failed for $folderUri: $error');
            }
          },
          trace: scanBaseline,
        );
        unawaited(
          task.whenComplete(
            () => _artworkBackfill.finish(scanKey, artworkBackfillToken),
          ),
        );
      }
      scanBaseline.recordSchedulerMetrics(
        _scheduler.metricsSnapshot().toJson(),
      );
      scanBaseline.completeForeground();
    }
  }

  Stream<ScanProgress> _scanFolderMediaStore(
    String folderPath,
    String folderUri,
    String displayName,
    LibraryScanPreferences scanPreferences, {
    String? volumeName,
    bool deepScan = false,
    bool automaticDiscovery = false,
    ScanMode mode = ScanMode.quick,
    ScanBaselineTrace? baseline,
    ScanToken? authority,
  }) async* {
    if (!_isAuthoritativeCurrent(authority)) return;
    final automatic =
        automaticDiscovery || isAutomaticLibraryFolderUri(folderUri);
    String? relativeFor(String? path) => automatic
        ? relativeFolderPathForAutomaticDiscovery(path)
        : relativeFolderPathFor(folderPath, path);
    final totalStopwatch = Stopwatch()..start();
    const scanEngine = 'MediaStore';
    baseline?.markEngine(scanEngine);
    var newSongs = 0;
    var modifiedSongs = 0;
    var deletedSongs = 0;
    yield ScanProgress(
      songsFound: 0,
      totalFiles: 0,
      currentFolder: displayName,
      scanEngine: scanEngine,
      phase: 'Querying filesystem',
      isComplete: false,
    );

    MediaStoreAudioScanSession? session;
    var processedAnyPage = false;
    var discoveryComplete = false;
    var discoveryObservedComplete = true;
    var discoveryRootAccessible = true;
    var processedFiles = 0;

    Future<void> closeSession() async {
      final active = session;
      session = null;
      if (active == null) return;
      try {
        await active.close();
      } catch (e) {
        devLog('Failed to close MediaStore scan session: $e');
      }
    }

    try {
      final startStopwatch = Stopwatch()..start();
      session = await _musicFolderService.startMediaStoreAudioScan(
        automatic ? const <String>[] : <String>[folderPath],
        volumeName: volumeName,
      );
      _logScanTiming(
        displayName,
        'MediaStore scan start',
        startStopwatch.elapsed,
      );
      baseline?.recordStage('platformTransfer', startStopwatch.elapsed);

      MediaStoreAudioScanPage? firstPage;
      while (true) {
        if (!_isAuthoritativeCurrent(authority)) return;
        final fetchStopwatch = Stopwatch()..start();
        final page = await session!.nextPage(limit: _discoveryPageSize);
        discoveryObservedComplete = discoveryObservedComplete && page.complete;
        discoveryRootAccessible =
            discoveryRootAccessible && page.rootAccessible;
        _logScanTiming(
          displayName,
          'MediaStore audio page (${page.files.length})',
          fetchStopwatch.elapsed,
        );
        baseline?.recordStage(
          'platformTransfer',
          fetchStopwatch.elapsed,
          items: page.files.length,
        );
        if (page.files.isNotEmpty || (automatic && page.done)) {
          firstPage = page;
          break;
        }
        if (page.done) break;
      }

      if (!_isAuthoritativeCurrent(authority)) return;
      if (firstPage == null) {
        await closeSession();
        if (automatic) {
          baseline?.setOutcome('completed');
          yield ScanProgress(
            songsFound: await _songRepository.countSongsInFolder(folderUri),
            totalFiles: 0,
            filesProcessed: 0,
            currentFolder: displayName,
            scanEngine: scanEngine,
            stage: ScanStage.completed,
            outcome: ScanOutcome.completed,
            isComplete: true,
          );
          return;
        }
        devLog(
          'MediaStore returned 0 files for $displayName at $folderPath; '
          'falling back to SAF',
        );
        yield* _scanFolderAndroid(
          folderUri,
          displayName,
          scanPreferences,
          deferMetadata: !deepScan,
          mode: mode,
          baseline: baseline,
          authority: authority,
        );
        return;
      }

      final dbLoadStopwatch = Stopwatch()..start();
      final existingSongs = await _songRepository.getSongEntitiesByFolder(
        folderUri,
      );
      _logScanTiming(displayName, 'existing DB load', dbLoadStopwatch.elapsed);
      baseline?.recordStage(
        'dbLookup',
        dbLoadStopwatch.elapsed,
        items: existingSongs.length,
      );

      final filteredExistingSongs = await _purgeExistingSongsFilteredByRules(
        existingSongs,
        scanPreferences,
      );
      final filteredSongIds = filteredExistingSongs.map((s) => s.id).toSet();
      final activeExisting = existingSongs
          .where((song) => !filteredSongIds.contains(song.id))
          .toList(growable: false);

      final rawExistingMap = <String, SongEntity>{};
      final existingByContentUri = <String, SongEntity>{};
      final existingCuePaths = <String>{};
      final rowsByPath = <String, List<SongEntity>>{};
      final occupiedKeys = <(String, int?)>{};
      final legacyRowsByRawPath = <String, List<SongEntity>>{};
      final migratedSongIds = <int>{};

      void addRowToIndexes(SongEntity song) {
        rowsByPath.putIfAbsent(song.filePath, () => []).add(song);
        occupiedKeys.add((song.filePath, song.startOffsetMs));
        if (song.startOffsetMs != null) {
          existingCuePaths.add(song.filePath);
          return;
        }
        rawExistingMap[song.filePath] = song;
        if (song.filePath.startsWith('content://')) {
          existingByContentUri[song.filePath] = song;
        }
        final mediaStoreUri = song.mediaStoreUri;
        if (mediaStoreUri != null && mediaStoreUri.isNotEmpty) {
          existingByContentUri[mediaStoreUri] = song;
        }
      }

      void removeRowFromIndexes(SongEntity song) {
        rowsByPath[song.filePath]?.remove(song);
        occupiedKeys.remove((song.filePath, song.startOffsetMs));
        if (rawExistingMap[song.filePath] == song) {
          rawExistingMap.remove(song.filePath);
        }
        if (existingByContentUri[song.filePath] == song) {
          existingByContentUri.remove(song.filePath);
        }
        final mediaStoreUri = song.mediaStoreUri;
        if (mediaStoreUri != null &&
            existingByContentUri[mediaStoreUri] == song) {
          existingByContentUri.remove(mediaStoreUri);
        }
        if (song.startOffsetMs != null) {
          final remainingCue = rowsByPath[song.filePath]?.any(
            (row) => row.startOffsetMs != null,
          );
          if (remainingCue != true) {
            existingCuePaths.remove(song.filePath);
          }
        }
      }

      for (final song in activeExisting) {
        addRowToIndexes(song);
        final rawPath = rawPathFromSafUri(song.filePath);
        if (rawPath != null) {
          legacyRowsByRawPath.putIfAbsent(rawPath, () => []).add(song);
        }
      }

      final manualOwnedPaths = <String>{};
      final manualOwnedRawPaths = <String>{};
      final manualOwnedUris = <String>{};
      final manualCuePaths = <String>{};
      final manualRoots = <String>[];
      String normalizeRoot(String path) {
        var normalized = path
            .replaceAll('\\', '/')
            .replaceAll(RegExp(r'/+'), '/');
        if (normalized.length > 1 && normalized.endsWith('/')) {
          normalized = normalized.substring(0, normalized.length - 1);
        }
        return normalized;
      }

      bool isUnderManualRoot(String? path) {
        if (path == null || manualRoots.isEmpty) return false;
        final normalized = normalizeRoot(path);
        return manualRoots.any(
          (root) => normalized == root || normalized.startsWith('$root/'),
        );
      }

      if (automatic) {
        try {
          final manualFolders = await _folderRepository.getAllFolders();
          for (final folder in manualFolders) {
            if (isAutomaticLibraryFolderUri(folder.uri)) continue;
            try {
              final info = await _musicFolderService.resolveStorageInfo(
                folder.uri,
              );
              final root = info.fsPath;
              if (root != null && root.isNotEmpty) {
                manualRoots.add(normalizeRoot(root));
              }
            } catch (_) {}
          }
        } catch (_) {}
        try {
          final allRows = await _songRepository.getAllSongEntities();
          for (final row in allRows) {
            if (isAutomaticLibraryFolderUri(row.folderUri)) continue;
            if (row.sourceType != null) continue;
            manualOwnedPaths.add(row.filePath);
            final mediaUri = row.mediaStoreUri;
            if (mediaUri != null && mediaUri.isNotEmpty) {
              manualOwnedUris.add(mediaUri);
            }
            final rawPath =
                rawPathFromSafUri(row.filePath) ??
                rawPathFromFileUri(row.filePath);
            if (rawPath != null) {
              manualOwnedRawPaths.add(rawPath);
              manualOwnedPaths.add(rawPath);
            }
            if (row.startOffsetMs != null) {
              manualCuePaths.add(row.filePath);
              if (rawPath != null) manualCuePaths.add(rawPath);
            }
          }
        } catch (e) {
          devLog('Could not load library rows for automatic dedup: $e');
        }
      }

      // Query non-audio sidecars once and retain only audio rows referenced by
      // CUE sheets or rip logs; the rest of the audio rows are not needed once
      // their page has been committed.
      var nonAudioMaps = <Map<String, dynamic>>[];
      if (!automatic) {
        try {
          final nonAudioStopwatch = Stopwatch()..start();
          nonAudioMaps = await _musicFolderService.queryMediaStoreNonAudio([
            folderPath,
          ], volumeName: volumeName);
          _logScanTiming(
            displayName,
            'MediaStore non-audio query',
            nonAudioStopwatch.elapsed,
          );
          baseline?.recordStage(
            'platformTransfer',
            nonAudioStopwatch.elapsed,
            items: nonAudioMaps.length,
          );
        } catch (e) {
          devLog('MediaStore non-audio query failed for $folderPath: $e');
        }
      }

      final nonAudioFiles = nonAudioMaps
          .map(_audioInfoFromNonAudioMap)
          .toList(growable: false);
      final cueDirectories = <String>{};
      final neededStems = <String>{};
      for (final file in nonAudioFiles) {
        final extension = file.extension.toLowerCase();
        if (extension == 'cue') {
          final lookupPath = _sidecarLookupPath(file);
          final slash = lookupPath.lastIndexOf('/');
          cueDirectories.add(slash >= 0 ? lookupPath.substring(0, slash) : '');
        } else if (extension == 'log' || extension == 'txt') {
          neededStems.add(_fileStem(file.name).toLowerCase());
        }
      }

      final sidecarScannedByPath = <String, AudioFileInfo>{};
      final sidecarScannedByUri = <String, AudioFileInfo>{};

      bool isSidecarRelevant(AudioFileInfo file) {
        if (cueDirectories.isEmpty && neededStems.isEmpty) return false;
        final lookupPath = _sidecarLookupPath(file);
        if (cueDirectories.isNotEmpty) {
          final slash = lookupPath.lastIndexOf('/');
          final directory = slash >= 0 ? lookupPath.substring(0, slash) : '';
          if (cueDirectories.contains(directory)) return true;
        }
        if (neededStems.isNotEmpty) {
          if (neededStems.contains(_fileStem(file.name).toLowerCase())) {
            return true;
          }
        }
        return false;
      }

      final urisNeedingSparseMetadata = <String>[];
      final metadataPathsByUri = <String, String>{};
      final pendingMetadataPlans = <String, MetadataPlan>{};
      final knownLocations = <String>{};

      var page = firstPage;
      while (true) {
        if (!_isAuthoritativeCurrent(authority)) return;
        processedAnyPage = true;
        final pageStopwatch = Stopwatch()..start();
        final pageFiles = page.files;
        processedFiles += pageFiles.length;

        for (final file in pageFiles) {
          knownLocations.add(file.uri);
          final filePath = file.filePath;
          if (filePath != null) knownLocations.add(filePath);
          if (isSidecarRelevant(file)) {
            final lookupPath = _sidecarLookupPath(file);
            sidecarScannedByPath[lookupPath] = file;
            sidecarScannedByUri[file.uri] = file;
          }
        }

        final expectedRelativeByPath = <String, String>{};
        final pageRows = <SongEntity>{};
        for (final file in pageFiles) {
          final filePath = file.filePath;
          if (filePath != null) {
            final relative = relativeFor(filePath);
            if (relative != null) {
              expectedRelativeByPath[filePath] = relative;
              expectedRelativeByPath[file.uri] = relative;
            }
          }
          pageRows.addAll(rowsByPath[filePath] ?? const []);
          pageRows.addAll(rowsByPath[file.uri] ?? const []);
        }

        // Migrate legacy SAF rows to the MediaStore path only for files that
        // are present in this page, without materializing the rest of the
        // discovery list.
        final migratedRows = <SongEntity>[];
        for (final file in pageFiles) {
          final targetPath = file.filePath;
          if (targetPath == null) continue;
          final legacyRows = legacyRowsByRawPath[targetPath];
          if (legacyRows == null) continue;
          for (final song in legacyRows) {
            if (migratedSongIds.contains(song.id)) continue;
            final oldKey = (song.filePath, song.startOffsetMs);
            final newKey = (targetPath, song.startOffsetMs);
            if (occupiedKeys.contains(newKey) && oldKey != newKey) continue;
            occupiedKeys.remove(oldKey);
            removeRowFromIndexes(song);
            song.filePath = targetPath;
            song.mediaStoreUri = file.uri;
            final relative = relativeFor(targetPath);
            if (relative != null) song.relativeFolderPath = relative;
            addRowToIndexes(song);
            migratedSongIds.add(song.id);
            migratedRows.add(song);
          }
        }
        if (migratedRows.isNotEmpty) {
          final migrateStopwatch = Stopwatch()..start();
          await _songRepository.upsertScannedSongs(migratedRows);
          baseline?.recordStage(
            'dbWrite',
            migrateStopwatch.elapsed,
            items: migratedRows.length,
          );
          devLog(
            'Migrated ${migratedRows.length} rows to MediaStore paths in $displayName',
          );
        }

        final folderPathBackfill = folderPathBackfillFor(
          songs: pageRows,
          expectedByFilePath: expectedRelativeByPath,
        );
        if (folderPathBackfill.isNotEmpty) {
          final backfillStopwatch = Stopwatch()..start();
          await _songRepository.upsertScannedSongs(folderPathBackfill);
          baseline?.recordStage(
            'dbWrite',
            backfillStopwatch.elapsed,
            items: folderPathBackfill.length,
          );
        }

        final pageBatch = <SongEntity>[];
        final inlineDeletes = <int>[];
        for (final file in pageFiles) {
          final discovery = ScanDiscoveryRecord.fromAudioFileInfo(
            file,
            sourceType: 'mediastore',
            volumeId: volumeName,
          );
          final lookupKey = discovery.location;
          final existing =
              rawExistingMap[lookupKey] ?? existingByContentUri[file.uri];
          if (existing == null && existingCuePaths.contains(lookupKey)) {
            continue;
          }
          if (automatic) {
            if (isUnderManualRoot(file.filePath)) continue;
            if (isAutomaticDiscoveryPathExcluded(
              file.filePath,
              scanPreferences,
            )) {
              if (existing != null) inlineDeletes.add(existing.id);
              continue;
            }
            final rawPath = file.filePath == null
                ? null
                : (rawPathFromFileUri(file.filePath!) ??
                      rawPathFromSafUri(file.filePath!));
            final ownedByManual =
                manualOwnedPaths.contains(file.filePath) ||
                manualOwnedPaths.contains(file.uri) ||
                manualOwnedUris.contains(file.uri) ||
                (file.filePath != null &&
                    manualOwnedRawPaths.contains(file.filePath)) ||
                (rawPath != null &&
                    (manualOwnedRawPaths.contains(rawPath) ||
                        manualCuePaths.contains(rawPath))) ||
                (file.filePath != null &&
                    manualCuePaths.contains(file.filePath));
            if (ownedByManual) {
              if (existing != null) inlineDeletes.add(existing.id);
              continue;
            }
          }
          final fingerprintMatches =
              existing != null &&
              discovery.matchesStoredFingerprint(
                storedFileSize: existing.fileSize ?? discovery.fileSize,
                storedLastModified:
                    existing.lastModified?.millisecondsSinceEpoch,
              );
          final metadataPlan = MetadataPlanner.planForDiscovered(
            file: file,
            existing: existing,
            fingerprintMatches: fingerprintMatches,
            forceFull: mode == ScanMode.full,
          );
          if (metadataPlan.action == MetadataAction.skip) {
            baseline?.addCounter('metadataSkipped', 1);
            continue;
          }
          final looksLikeAudio =
              _looksLikeSupportedAudioExtension(file.extension) ||
              (file.mimeType?.toLowerCase().startsWith('audio/') ?? false) ||
              (file.duration ?? 0) > 0;
          if (!looksLikeAudio) continue;
          if (_shouldIgnoreDiscoveredTrack(
            fileSizeBytes: discovery.fileSize,
            durationMs: file.duration,
            scanPreferences: scanPreferences,
          )) {
            if (existing != null) inlineDeletes.add(existing.id);
            continue;
          }

          final needsSparseMetadata = metadataPlan.needsExtraction;
          if (metadataPlan.action == MetadataAction.useIndexed) {
            baseline?.addCounter('metadataIndexedOnly', 1);
          } else if (metadataPlan.technicalOnly) {
            baseline?.addCounter('metadataTechnicalProbe', 1);
          } else {
            baseline?.addCounter('metadataFullExtraction', 1);
            if (metadataPlan.engine == MetadataEngine.rust) {
              baseline?.addCounter('metadataRustExtraction', 1);
            }
          }
          final preserveExisting = existing != null && fingerprintMatches;
          final prior = preserveExisting ? existing : null;
          final fileTitle = file.title?.trim();
          final fileArtist = file.artist?.trim();
          final fileAlbum = file.album?.trim();
          final fileAlbumArtist = file.albumArtist?.trim();
          final priorArtist = prior == null ? null : prior.artist.trim();
          final priorAlbum = prior == null ? null : prior.album?.trim();
          final priorAlbumArtist = prior == null
              ? null
              : prior.albumArtist?.trim();
          final artist = fileArtist != null && fileArtist.isNotEmpty
              ? fileArtist
              : priorArtist != null && priorArtist.isNotEmpty
              ? priorArtist
              : l10n.unknownArtist;
          final song = SongEntity()
            ..filePath = file.filePath ?? file.uri
            ..mediaStoreUri = file.uri
            ..title = fileTitle != null && fileTitle.isNotEmpty
                ? fileTitle
                : prior != null && prior.title.trim().isNotEmpty
                ? prior.title
                : _extractTitleFromFilename(file.name)
            ..artist = artist
            ..nativeArtists = file.nativeArtists ?? prior?.nativeArtists
            ..album = fileAlbum != null && fileAlbum.isNotEmpty
                ? fileAlbum
                : priorAlbum != null && priorAlbum.isNotEmpty
                ? priorAlbum
                : l10n.unknownAlbum
            ..albumArtist =
                fileAlbumArtist != null && fileAlbumArtist.isNotEmpty
                ? fileAlbumArtist
                : priorAlbumArtist != null && priorAlbumArtist.isNotEmpty
                ? priorAlbumArtist
                : artist
            ..trackNumber = file.trackNumber ?? prior?.trackNumber ?? 0
            ..trackTotal = file.trackTotal ?? prior?.trackTotal
            ..discNumber = file.discNumber ?? prior?.discNumber ?? 1
            ..discTotal = file.discTotal ?? prior?.discTotal
            ..durationMs = (file.duration ?? 0) > 0
                ? file.duration!
                : (prior?.durationMs ?? 0)
            ..fileType = file.extension.toUpperCase()
            ..dateAdded =
                existing?.dateAdded ??
                (file.dateAdded != null
                    ? DateTime.fromMillisecondsSinceEpoch(file.dateAdded!)
                    : DateTime.now())
            ..lastModified = DateTime.fromMillisecondsSinceEpoch(
              discovery.lastModified,
            )
            ..folderUri = folderUri
            ..relativeFolderPath = relativeFor(file.filePath)
            ..fileSize = discovery.fileSize
            ..albumArtPath = _carriedArtworkPath(
              existing,
              lastModified: DateTime.fromMillisecondsSinceEpoch(
                discovery.lastModified,
              ),
              fileSize: discovery.fileSize,
            )
            ..artworkSourceKind = _carriedArtworkSourceKind(
              existing,
              lastModified: DateTime.fromMillisecondsSinceEpoch(
                discovery.lastModified,
              ),
              fileSize: discovery.fileSize,
            )
            ..artworkSourceFingerprint = _carriedArtworkSourceFingerprint(
              existing,
              lastModified: DateTime.fromMillisecondsSinceEpoch(
                discovery.lastModified,
              ),
              fileSize: discovery.fileSize,
            )
            ..bitrate = file.bitrate != null
                ? AudioMetadataUtils.bitrateFromBitsPerSecond(
                    int.tryParse(file.bitrate!),
                  )
                : prior?.bitrate
            ..bitDepth = file.bitDepth ?? prior?.bitDepth
            ..sampleRate = file.sampleRate ?? prior?.sampleRate
            ..genre = file.genre?.trim().isNotEmpty == true
                ? file.genre!.trim()
                : prior?.genre
            ..year = file.year ?? prior?.year
            ..ripper = existing?.ripper
            ..readMode = existing?.readMode
            ..accurateRip = existing?.accurateRip
            ..metadataComplete = prior?.metadataComplete ?? false
            ..metadataInspection = prior != null
                ? MetadataPlanner.effectiveInspectionMask(prior)
                : 0
            ..metadataFailureCount = prior?.metadataFailureCount ?? 0
            ..metadataLastAttempt = prior?.metadataLastAttempt
            ..metadataVersion = prior?.metadataVersion ?? 0;
          if (existing != null) {
            song.id = existing.id;
            _preserveArtistTagsAndLocalEdits(song, existing);
            modifiedSongs++;
          } else {
            newSongs++;
          }
          if (metadataPlan.action == MetadataAction.useIndexed) {
            MetadataMergePolicy.markIndexed(song, file: file);
            song.metadataVersion = kCurrentTrackMetadataVersion;
          }
          pageBatch.add(song);
          if (needsSparseMetadata) {
            urisNeedingSparseMetadata.add(file.uri);
            metadataPathsByUri[file.uri] = song.filePath;
            pendingMetadataPlans[file.uri] = metadataPlan;
          }
        }

        _logScanTiming(
          displayName,
          'diff/build entities (${pageFiles.length})',
          pageStopwatch.elapsed,
        );
        baseline?.recordStage(
          'diff',
          pageStopwatch.elapsed,
          items: pageFiles.length,
        );

        if (inlineDeletes.isNotEmpty) {
          var safeDeletes = inlineDeletes;
          if (automatic) {
            try {
              final currentAuto = await _songRepository.getSongEntitiesByFolder(
                folderUri,
              );
              final autoIds = currentAuto.map((song) => song.id).toSet();
              safeDeletes = inlineDeletes
                  .where((id) => autoIds.contains(id))
                  .toList();
            } catch (_) {
              safeDeletes = const [];
            }
          }
          final deleteStopwatch = Stopwatch()..start();
          await _songRepository.deleteSongsByIds(safeDeletes);
          baseline?.recordStage(
            'dbWrite',
            deleteStopwatch.elapsed,
            items: inlineDeletes.length,
          );
          deletedSongs += inlineDeletes.length;
        }
        if (automatic && pageBatch.isNotEmpty) {
          try {
            final freshRows = await _songRepository.getSongEntitiesByFilePaths(
              pageBatch.map((song) => song.filePath),
            );
            final manualPaths = {
              for (final row in freshRows)
                if (!isAutomaticLibraryFolderUri(row.folderUri)) row.filePath,
            };
            if (manualPaths.isNotEmpty) {
              pageBatch.removeWhere(
                (song) => manualPaths.contains(song.filePath),
              );
            }
          } catch (e) {
            devLog('Could not verify automatic ownership before upsert: $e');
          }
        }
        if (pageBatch.isNotEmpty) {
          final writeStopwatch = Stopwatch()..start();
          await _songRepository.upsertScannedSongs(pageBatch);
          _logScanTiming(
            displayName,
            'MediaStore page upsert (${pageBatch.length})',
            writeStopwatch.elapsed,
          );
          baseline?.recordStage(
            'dbWrite',
            writeStopwatch.elapsed,
            items: pageBatch.length,
          );
          baseline?.markBatchCommitted(
            pageBatch.length,
            availableTracks: processedFiles,
          );
        }

        baseline
          ?..setCounter('discovered', processedFiles)
          ..setCounter('existingTracks', existingSongs.length)
          ..setCounter('inserted', newSongs)
          ..setCounter('modified', modifiedSongs)
          ..setCounter('deleted', deletedSongs)
          ..setCounter('metadataRequested', urisNeedingSparseMetadata.length);

        if (!page.done) {
          yield ScanProgress(
            songsFound: processedFiles,
            totalFiles: 0,
            filesProcessed: processedFiles,
            currentFolder: displayName,
            scanEngine: scanEngine,
            phase: 'Discovering and committing',
            newSongs: newSongs,
            modifiedSongs: modifiedSongs,
            deletedSongs: deletedSongs,
            availableTracks: processedFiles,
            stage: ScanStage.discovering,
            isComplete: false,
          );
          if (!_isAuthoritativeCurrent(authority)) return;
          final fetchStopwatch = Stopwatch()..start();
          page = await session!.nextPage(limit: _discoveryPageSize);
          discoveryObservedComplete =
              discoveryObservedComplete && page.complete;
          discoveryRootAccessible =
              discoveryRootAccessible && page.rootAccessible;
          _logScanTiming(
            displayName,
            'MediaStore audio page (${page.files.length})',
            fetchStopwatch.elapsed,
          );
          baseline?.recordStage(
            'platformTransfer',
            fetchStopwatch.elapsed,
            items: page.files.length,
          );
          continue;
        }

        discoveryComplete =
            discoveryObservedComplete && discoveryRootAccessible;
        if (!discoveryComplete) {
          baseline?.addCounter('partialDiscovery');
        }
        baseline
          ?..setCounter('discoveryComplete', discoveryComplete ? 1 : 0)
          ..setCounter(
            'reconciliationComplete',
            discoveryObservedComplete ? 1 : 0,
          );
        break;
      }

      if (!_isAuthoritativeCurrent(authority)) return;

      if (discoveryComplete) {
        final unresolvedRows = <SongEntity>[];
        for (final song in activeExisting) {
          if (_isSafUri(song.filePath)) continue;
          final mediaStoreUri = song.mediaStoreUri;
          final isKnown =
              knownLocations.contains(song.filePath) ||
              (mediaStoreUri != null &&
                  mediaStoreUri.isNotEmpty &&
                  knownLocations.contains(mediaStoreUri));
          if (!isKnown) unresolvedRows.add(song);
        }
        List<int> idsToDelete;
        if (automatic) {
          var stillGranted = false;
          try {
            stillGranted = await _permissionService.hasStoragePermission();
          } catch (_) {
            stillGranted = false;
          }
          if (!_isAuthoritativeCurrent(authority)) return;
          idsToDelete = stillGranted
              ? [
                  for (final song in unresolvedRows)
                    if (isAutomaticLibraryFolderUri(song.folderUri) &&
                        isAutomaticPrunablePath(song.filePath))
                      song.id,
                ]
              : const [];
          if (!stillGranted) {
            devLog(
              'Skipping automatic deletion check: permission no longer granted',
            );
          }
        } else {
          idsToDelete = await _confirmMediaStoreDeletions(
            folderUri,
            folderPath,
            unresolvedRows,
            authority: authority,
          );
        }
        if (!_isAuthoritativeCurrent(authority)) return;
        if (automatic && idsToDelete.isNotEmpty) {
          try {
            final currentAuto = await _songRepository.getSongEntitiesByFolder(
              folderUri,
            );
            final autoIds = currentAuto.map((song) => song.id).toSet();
            idsToDelete = idsToDelete
                .where((id) => autoIds.contains(id))
                .toList();
          } catch (_) {
            idsToDelete = const [];
          }
        }
        if (idsToDelete.isNotEmpty) {
          final deleteStopwatch = Stopwatch()..start();
          await _songRepository.deleteSongsByIds(idsToDelete);
          baseline?.recordStage(
            'dbWrite',
            deleteStopwatch.elapsed,
            items: idsToDelete.length,
          );
          deletedSongs += idsToDelete.length;
        }
      }

      baseline
        ?..setCounter('discovered', processedFiles)
        ..setCounter('existingTracks', existingSongs.length)
        ..setCounter('inserted', newSongs)
        ..setCounter('modified', modifiedSongs)
        ..setCounter('deleted', deletedSongs)
        ..setCounter('metadataRequested', urisNeedingSparseMetadata.length);

      yield ScanProgress(
        songsFound: processedFiles,
        totalFiles: processedFiles,
        filesProcessed: processedFiles,
        currentFolder: displayName,
        scanEngine: scanEngine,
        phase: 'Finishing up',
        newSongs: newSongs,
        modifiedSongs: modifiedSongs,
        deletedSongs: deletedSongs,
        availableTracks: processedFiles,
        stage: ScanStage.finalizing,
        isComplete: false,
      );

      final Future<void> sparseMetadata = urisNeedingSparseMetadata.isEmpty
          ? Future<void>.value()
          : _runDetachedScanTask(
              displayName,
              'sparse metadata',
              () => _extractSparseMetadataInBackground(
                urisNeedingSparseMetadata,
                folderUri,
                displayName,
                filePathsByUri: metadataPathsByUri,
                plansByUri: pendingMetadataPlans,
                baseline: baseline,
              ),
              trace: baseline,
            );

      final finalCount = await _songRepository.countSongsInFolder(folderUri);
      if (!automatic) {
        await _folderRepository.updateFolderScanInfo(folderUri, finalCount);
      }

      if (!automatic) {
        _runDetachedScanTask(
          displayName,
          'sidecar metadata',
          () => _enrichMediaStoreSidecarsInBackground(
            folderPath: folderPath,
            folderUri: folderUri,
            displayName: displayName,
            mediaStoreFiles: const [],
            scannedAudioByPath: sidecarScannedByPath,
            scannedAudioByUri: sidecarScannedByUri,
            nonAudioFiles: nonAudioMaps,
            scanPreferences: scanPreferences,
            sparseMetadata: sparseMetadata,
            volumeName: volumeName,
            baseline: baseline,
          ),
          trace: baseline,
        );

        _runDetachedScanTask(
          displayName,
          'playlist sync',
          () => _syncPlaylistSourcesForFolder(
            folderUri,
            scanPreferences,
            scanRootPath: folderPath,
          ),
          trace: baseline,
        );
      } else {
        // Keep the sparse metadata future tracked so automatic scans still
        // report enrichment while it runs.
        if (urisNeedingSparseMetadata.isNotEmpty) {
          _runDetachedScanTask(
            displayName,
            'sparse metadata wait',
            () => sparseMetadata,
            trace: baseline,
          );
        }
      }

      if (discoveryComplete && _isAuthoritativeCurrent(authority)) {
        authority?.markAuthoritative();
      }
      _logScanTiming(
        displayName,
        'MediaStore scan total',
        totalStopwatch.elapsed,
      );
      baseline?.setOutcome('completed');
      final scannedCount = processedFiles;
      final enriching = hasPendingBackgroundTasks;
      yield ScanProgress(
        songsFound: finalCount,
        totalFiles: scannedCount,
        filesProcessed: scannedCount,
        currentFolder: displayName,
        scanEngine: scanEngine,
        newSongs: newSongs,
        modifiedSongs: modifiedSongs,
        deletedSongs: deletedSongs,
        availableTracks: finalCount,
        backgroundTasksRunning: enriching,
        enrichmentRunning: enriching,
        stage: enriching ? ScanStage.enriching : ScanStage.completed,
        outcome: ScanOutcome.completed,
        isComplete: true,
      );
    } catch (e, st) {
      devLog('MediaStore paged scan failed for $displayName: $e\n$st');
      await closeSession();
      if (!automatic &&
          !processedAnyPage &&
          _isAuthoritativeCurrent(authority)) {
        yield* _scanFolderAndroid(
          folderUri,
          displayName,
          scanPreferences,
          deferMetadata: !deepScan,
          mode: mode,
          baseline: baseline,
          authority: authority,
        );
        return;
      }
      baseline?.setOutcome('failed');
      final issue = classifyScanIssue(e, folderName: displayName);
      yield ScanProgress(
        songsFound: processedFiles,
        totalFiles: processedFiles,
        filesProcessed: processedFiles,
        currentFolder: displayName,
        scanEngine: scanEngine,
        phase: 'Finishing up',
        newSongs: newSongs,
        modifiedSongs: modifiedSongs,
        deletedSongs: deletedSongs,
        availableTracks: processedFiles,
        unavailable: true,
        unavailableMessage: issue.message,
        issues: [issue],
        stage: ScanStage.completed,
        outcome: ScanOutcome.failed,
        isComplete: true,
      );
    } finally {
      await closeSession();
    }
  }

  Future<List<int>> _confirmMediaStoreDeletions(
    String folderUri,
    String folderPath,
    List<SongEntity> unmatchedRows, {
    ScanToken? authority,
  }) async {
    if (unmatchedRows.isEmpty || !_isSafUri(folderUri)) return [];
    if (!_isAuthoritativeCurrent(authority)) return [];
    final segments = Uri.parse(folderUri).pathSegments;
    if (segments.length != 2 || segments.first != 'tree') return [];
    final treePath = _rawPathFromStorageDocId(segments[1], isTree: true);
    final root = folderPath.replaceFirst(RegExp(r'/+$'), '');
    if (treePath != root) return [];
    final prefix = '$root/';

    // File.exists() can return false for permission-denied paths. Use it
    // only as positive evidence, so most unindexed tracks don't need a walk.
    final candidates = <String, List<int>>{};
    for (final song in unmatchedRows) {
      final path = rawPathFromFileUri(song.filePath);
      if (path == null || !path.startsWith(prefix)) continue;
      (candidates[path] ??= []).add(song.id);
    }
    for (final path in candidates.keys.toList()) {
      if (!_isAuthoritativeCurrent(authority)) return [];
      if (await File(path).exists()) candidates.remove(path);
    }
    if (candidates.isEmpty) return [];

    SafAudioScanSession? session;
    try {
      session = await _musicFolderService.startSafAudioScan(
        folderUri,
        filterNonMusicFilesAndFolders: false,
      );
      var rootAccessible = true;
      var complete = true;
      while (true) {
        if (!_isAuthoritativeCurrent(authority)) return [];
        final page = await session.nextPage(limit: _discoveryPageSize);
        rootAccessible = rootAccessible && page.rootAccessible;
        complete = complete && page.complete;
        for (final file in page.files) {
          final path = rawPathFromSafUri(file.uri);
          if (!_isDocumentInTree(file.uri, folderUri) ||
              path == null ||
              !path.startsWith(prefix) ||
              !complete) {
            return [];
          }
          candidates.remove(path);
        }
        if (page.done) break;
      }
      if (!rootAccessible || !complete || !_isAuthoritativeCurrent(authority)) {
        return [];
      }
      return candidates.values.expand((ids) => ids).toList();
    } catch (e) {
      devLog('Could not confirm MediaStore deletions for $folderUri: $e');
      return [];
    } finally {
      try {
        await session?.close();
      } catch (_) {}
    }
  }

  Future<void> _extractSparseMetadataInBackground(
    List<String> contentUris,
    String folderUri,
    String displayName, {
    Map<String, String> filePathsByUri = const {},
    Map<String, MetadataPlan> plansByUri = const {},
    ScanBaselineTrace? baseline,
  }) async {
    final metadataBatchSize = _recommendedMetadataBatchSize(contentUris.length);
    final token = _scanCancellation;
    final dbLoadStopwatch = Stopwatch()..start();
    final rawSongs = await _songRepository.getRawSongEntitiesByFilePaths([
      for (final uri in contentUris) filePathsByUri[uri] ?? uri,
    ]);
    baseline?.recordStage(
      'dbLookup',
      dbLoadStopwatch.elapsed,
      items: rawSongs.length,
    );
    final rowsByPath = {for (final s in rawSongs) s.filePath: s};
    final pathMap = <String, SongEntity>{};
    // MediaStore content URIs carry no filesystem path the Rust fallback
    // could use; hand it the row's raw path so retries read the file
    // directly instead of staging a full copy through the cache.
    final rawPathByUri = <String, String>{};
    for (final uri in contentUris) {
      final row = rowsByPath[filePathsByUri[uri] ?? uri];
      if (row != null) pathMap[uri] = row;
    }
    for (final s in rawSongs) {
      pathMap[s.filePath] = s;
      final mediaStoreUri = s.mediaStoreUri;
      if (mediaStoreUri != null && mediaStoreUri.isNotEmpty) {
        pathMap[mediaStoreUri] = s;
        final raw = rawPathFromFileUri(s.filePath);
        if (raw != null && mediaStoreUri.startsWith('content://')) {
          rawPathByUri[mediaStoreUri] = raw;
        }
      }
    }

    for (
      var start = 0;
      start < contentUris.length;
      start += metadataBatchSize
    ) {
      if (_isCancelled || token.isCancelled) break;
      final end = (start + metadataBatchSize).clamp(0, contentUris.length);
      final chunkUris = contentUris.sublist(start, end);

      final stopwatch = Stopwatch()..start();
      final metadataList = await _fetchMetadataChunk(
        chunkUris,
        rawPathByUri: rawPathByUri,
        plansByUri: plansByUri,
        priority: ExtractionPriority.enrichment,
        token: token,
      );
      if (_isCancelled || token.isCancelled) break;
      _logScanTiming(
        displayName,
        'sparse metadata chunk ${chunkUris.length}',
        stopwatch.elapsed,
      );
      baseline?.recordStage(
        'metadataExtraction',
        stopwatch.elapsed,
        items: chunkUris.length,
      );

      final metadataByUri = <String, AudioFileInfo>{
        if (metadataList != null)
          for (final meta in metadataList) meta.uri: meta,
      };
      final updateBatch = <SongEntity>[];
      var successCount = 0;
      var failureCount = 0;

      for (final uri in chunkUris) {
        if (_isCancelled || token.isCancelled) break;
        final existing = pathMap[uri];
        if (existing == null) continue;
        final plan =
            plansByUri[uri] ??
            MetadataPlanner.fullExtractionFor(existing.fileType);
        final meta = metadataByUri[uri];
        final success =
            meta != null &&
            MetadataMergePolicy.applyExtraction(
              song: existing,
              meta: meta,
              plan: plan,
              fingerprintUnchanged: true,
            );
        if (success) {
          successCount++;
        } else if (!_isCancelled && !token.isCancelled) {
          MetadataMergePolicy.markFailure(song: existing, plan: plan);
          failureCount++;
        }
        updateBatch.add(existing);
      }

      if (_isCancelled || token.isCancelled) break;
      if (updateBatch.isNotEmpty) {
        final writeStopwatch = Stopwatch()..start();
        await _songRepository.upsertScannedSongs(updateBatch);
        baseline?.recordStage(
          'dbWrite',
          writeStopwatch.elapsed,
          items: updateBatch.length,
        );
        baseline?.addCounter('metadataUpdated', successCount);
        if (failureCount > 0) {
          baseline?.addCounter('metadataFailed', failureCount);
        }
      }
    }
  }

  Future<void> _enrichMediaStoreSidecarsInBackground({
    required String folderPath,
    required String folderUri,
    required String displayName,
    List<AudioFileInfo> mediaStoreFiles = const [],
    Map<String, AudioFileInfo>? scannedAudioByPath,
    Map<String, AudioFileInfo>? scannedAudioByUri,
    List<Map<String, dynamic>>? nonAudioFiles,
    required LibraryScanPreferences scanPreferences,
    required Future<void> sparseMetadata,
    String? volumeName,
    ScanBaselineTrace? baseline,
  }) async {
    if (_isCancelled) return;
    if (mediaStoreFiles.isEmpty &&
        (scannedAudioByPath == null || scannedAudioByPath.isEmpty) &&
        (scannedAudioByUri == null || scannedAudioByUri.isEmpty)) {
      return;
    }

    List<Map<String, dynamic>> resolvedNonAudio;
    if (nonAudioFiles != null) {
      resolvedNonAudio = nonAudioFiles;
    } else {
      try {
        final stopwatch = Stopwatch()..start();
        resolvedNonAudio = await _musicFolderService.queryMediaStoreNonAudio([
          folderPath,
        ], volumeName: volumeName);
        _logScanTiming(
          displayName,
          'MediaStore non-audio query',
          stopwatch.elapsed,
        );
        baseline?.recordStage(
          'platformTransfer',
          stopwatch.elapsed,
          items: resolvedNonAudio.length,
        );
      } catch (e) {
        devLog('MediaStore non-audio query failed for $displayName: $e');
        return;
      }
    }

    if (_isCancelled || resolvedNonAudio.isEmpty) return;

    final scannedByPath = <String, AudioFileInfo>{...?scannedAudioByPath};
    final scannedByUri = <String, AudioFileInfo>{...?scannedAudioByUri};
    for (final file in mediaStoreFiles) {
      if (file.filePath != null) scannedByPath[file.filePath!] = file;
      scannedByUri[file.uri] = file;
    }

    final cueFilesForParsing = resolvedNonAudio
        .where((f) => (f['extension'] as String?)?.toLowerCase() == 'cue')
        .map(_audioInfoFromNonAudioMap)
        .toList();
    final logFilesForParsing = resolvedNonAudio
        .where((f) {
          final ext = (f['extension'] as String?)?.toLowerCase() ?? '';
          return ext == 'log' || ext == 'txt';
        })
        .map(_audioInfoFromNonAudioMap)
        .toList();

    final sidecarStopwatch = Stopwatch()..start();
    final cueMap = cueFilesForParsing.isNotEmpty
        ? await _parseCueFilesAndroid(cueFilesForParsing, scannedByPath)
        : <String, CueSheet>{};
    final logMap = logFilesForParsing.isNotEmpty
        ? await _parseLogFilesAndroid(logFilesForParsing, scannedByPath)
        : <String, RipLog>{};
    _logScanTiming(displayName, 'CUE/log parse', sidecarStopwatch.elapsed);
    baseline?.recordStage(
      'sidecar',
      sidecarStopwatch.elapsed,
      items: cueFilesForParsing.length + logFilesForParsing.length,
    );

    if (cueMap.isEmpty && logMap.isEmpty) return;

    // Use the tags from the sparse metadata pass, and finish its writes before
    // replacing the raw song with CUE tracks.
    await sparseMetadata;
    if (_isCancelled) return;

    final dbLoadStopwatch = Stopwatch()..start();
    final sidecarPaths = <String>{...cueMap.keys, ...logMap.keys};
    final existingSongs = await _songRepository.getSongEntitiesByFilePaths(
      sidecarPaths,
    );
    baseline?.recordStage(
      'dbLookup',
      dbLoadStopwatch.elapsed,
      items: existingSongs.length,
    );
    final rawExistingMap = <String, SongEntity>{};
    for (final song in existingSongs) {
      if (song.startOffsetMs == null) {
        rawExistingMap[song.filePath] = song;
      }
    }

    final idsToDelete = <int>[];
    final cueReplacements = <({int rawId, List<SongEntity> tracks})>[];
    final entitiesToUpsert = <SongEntity>[];

    for (final entry in cueMap.entries) {
      if (_isCancelled) break;

      final audioPath = entry.key;
      final file = scannedByPath[audioPath] ?? scannedByUri[audioPath];
      if (file == null) continue;

      final rawExisting = rawExistingMap[audioPath];

      // CUE tracks with no per-track/sheet performer inherit the audio file's
      // individual artist tags. MediaStore's indexed row only exposes a single
      // display artist, so resolve that detached sidecar detail with Rust
      // while keeping the initial playable insertion free of file opens.
      final needsFileArtists =
          entry.value.tracks.any((track) => track.performer.trim().isEmpty) &&
          (rawExisting?.nativeArtists ?? file.nativeArtists) == null;
      if (needsFileArtists) {
        final rust = await extractRustMetadataForUri(
          audioPath,
          folderService: _musicFolderService,
          rawPath: rawPathFromFileUri(audioPath),
          extensionHint: file.extension,
          allowStaging: () => !_isCancelled,
        );
        if (rust != null && rawExisting != null) {
          rawExisting.nativeArtists = rust.artists;
        }
      }

      final cueExistingMap = <String, SongEntity>{};
      final cueTracksInDb = existingSongs.where(
        (s) => s.filePath == audioPath && s.startOffsetMs != null,
      );
      for (final song in cueTracksInDb) {
        cueExistingMap['${song.filePath}#${song.startOffsetMs}'] = song;
      }

      final cueEntities = _buildCueTrackEntities(
        audioUri: audioPath,
        cueSheet: entry.value,
        meta: file,
        rawTrack: rawExisting,
        folderUri: folderUri,
        existingMap: cueExistingMap,
        ripLog: logMap[audioPath],
        lastModified: DateTime.fromMillisecondsSinceEpoch(file.lastModified),
        relativeFolderPath:
            file.relativeFolderPath ??
            relativeFolderPathFor(folderPath, file.filePath),
      );

      final keptCueEntities = <SongEntity>[];
      for (final entity in cueEntities) {
        if (_shouldIgnoreDiscoveredTrack(
          fileSizeBytes: entity.fileSize,
          durationMs: entity.durationMs,
          scanPreferences: scanPreferences,
        )) {
          continue;
        }
        keptCueEntities.add(entity);
      }
      if (rawExisting != null) {
        cueReplacements.add((
          rawId: rawExisting.id,
          tracks: keptCueEntities,
        ));
      } else {
        entitiesToUpsert.addAll(keptCueEntities);
      }
    }

    for (final entry in logMap.entries) {
      if (cueMap.containsKey(entry.key)) continue;
      final existing = rawExistingMap[entry.key];
      if (existing == null || existing.startOffsetMs != null) continue;

      existing.ripper = entry.value.ripper;
      existing.readMode = entry.value.readMode;
      existing.accurateRip = entry.value.accurateRipEnabled;
      entitiesToUpsert.add(existing);
    }

    if (idsToDelete.isNotEmpty) {
      final deleteStopwatch = Stopwatch()..start();
      await _songRepository.deleteSongsByIds(idsToDelete);
      baseline?.recordStage(
        'dbWrite',
        deleteStopwatch.elapsed,
        items: idsToDelete.length,
      );
    }
    for (final replacement in cueReplacements) {
      final writeStopwatch = Stopwatch()..start();
      await _songRepository.replaceRawSongWithCueTracks(
        replacement.rawId,
        replacement.tracks,
      );
      baseline?.recordStage(
        'dbWrite',
        writeStopwatch.elapsed,
        items: replacement.tracks.length,
      );
    }
    if (entitiesToUpsert.isNotEmpty) {
      final writeStopwatch = Stopwatch()..start();
      await _songRepository.upsertScannedSongs(entitiesToUpsert);
      baseline?.recordStage(
        'dbWrite',
        writeStopwatch.elapsed,
        items: entitiesToUpsert.length,
      );
    }

    final finalCount = await _songRepository.countSongsInFolder(folderUri);
    await _folderRepository.updateFolderScanInfo(folderUri, finalCount);
  }

  Future<List<SongEntity>> _buildSafInstantSongs({
    required String folderUri,
    required Map<String, AudioFileInfo> fastScanMap,
    required Map<String, SongEntity> existingMap,
    required List<String> urisToProcess,
    required LibraryScanPreferences scanPreferences,
  }) async {
    final newBatch = <SongEntity>[];
    for (final uri in urisToProcess) {
      if (existingMap.containsKey(uri)) continue; // already visible
      final basic = fastScanMap[uri];
      if (basic == null) continue;
      if (!_looksLikeSupportedAudioExtension(basic.extension)) continue;
      if (_shouldIgnoreDiscoveredTrack(
        fileSizeBytes: basic.size,
        durationMs: null, // duration unknown until background enrichment
        scanPreferences: scanPreferences,
      )) {
        continue;
      }
      newBatch.add(
        SongEntity()
          ..filePath = basic.uri
          ..mediaStoreUri = basic.uri.startsWith('content://')
              ? basic.uri
              : null
          ..title = _extractTitleFromFilename(basic.name)
          ..artist = l10n.unknownArtist
          ..album = l10n.unknownAlbum
          ..albumArtist = l10n.unknownArtist
          ..trackNumber = 0
          ..discNumber = 1
          ..durationMs = 0
          ..fileType = basic.extension.toUpperCase()
          ..dateAdded = DateTime.now()
          ..lastModified = DateTime.fromMillisecondsSinceEpoch(
            basic.lastModified,
          )
          ..folderUri = folderUri
          ..relativeFolderPath = basic.relativeFolderPath
          ..fileSize = basic.size
          ..metadataComplete = false,
      );
    }
    return newBatch;
  }

  Future<int> _commitSafInstantNewSongs({
    required String folderUri,
    required Map<String, AudioFileInfo> fastScanMap,
    required Map<String, SongEntity> existingMap,
    required List<String> urisToProcess,
    required LibraryScanPreferences scanPreferences,
    required int availableTracksBefore,
    ScanBaselineTrace? baseline,
  }) async {
    final newBatch = await _buildSafInstantSongs(
      folderUri: folderUri,
      fastScanMap: fastScanMap,
      existingMap: existingMap,
      urisToProcess: urisToProcess,
      scanPreferences: scanPreferences,
    );
    if (newBatch.isEmpty) return 0;
    final writeStopwatch = Stopwatch()..start();
    await _songRepository.upsertScannedSongs(newBatch);
    baseline?.recordStage(
      'dbWrite',
      writeStopwatch.elapsed,
      items: newBatch.length,
    );
    baseline?.markBatchCommitted(
      newBatch.length,
      availableTracks: availableTracksBefore + newBatch.length,
    );
    return newBatch.length;
  }

  void _scheduleSafBackgroundEnrichment({
    required String folderUri,
    required String displayName,
    required List<String> uris,
    required LibraryScanPreferences scanPreferences,
    Map<String, MetadataPlan> metadataPlansByUri = const {},
    ScanBaselineTrace? baseline,
  }) {
    if (uris.isEmpty) return;
    _runDetachedScanTask(
      displayName,
      'deferred metadata',
      () => _enrichSafMetadataInBackground(
        uris: uris,
        folderUri: folderUri,
        displayName: displayName,
        scanPreferences: scanPreferences,
        metadataPlansByUri: metadataPlansByUri,
        baseline: baseline,
      ),
      trace: baseline,
    );
  }

  /// Instant SAF path: surfaces new files immediately with filename-derived
  /// metadata, then defers accurate retrieval to the background. Used for
  /// non-deep scans where appearing fast matters more than perfect metadata.
  Stream<ScanProgress> _scanFolderAndroidInstant({
    required String folderUri,
    required String displayName,
    required Map<String, AudioFileInfo> fastScanMap,
    required Map<String, SongEntity> existingMap,
    required List<String> urisToProcess,
    required int initialSongCount,
    required int totalFiles,
    required int deletedSongs,
    required Stopwatch totalStopwatch,
    required LibraryScanPreferences scanPreferences,
    Map<String, MetadataPlan> metadataPlansByUri = const {},
    required String? unavailableMessage,
    ScanBaselineTrace? baseline,
    ScanToken? authority,
  }) async* {
    if (!_isAuthoritativeCurrent(authority)) return;
    const scanEngine = 'SAF (instant)';
    baseline?.markEngine(scanEngine);
    final newSongs = await _commitSafInstantNewSongs(
      folderUri: folderUri,
      fastScanMap: fastScanMap,
      existingMap: existingMap,
      urisToProcess: urisToProcess,
      scanPreferences: scanPreferences,
      availableTracksBefore: initialSongCount,
      baseline: baseline,
    );

    baseline
      ?..setCounter('discovered', totalFiles)
      ..setCounter('existingTracks', existingMap.length)
      ..setCounter('inserted', newSongs)
      ..setCounter('modified', 0)
      ..setCounter('deleted', deletedSongs)
      ..setCounter('metadataRequested', urisToProcess.length);
    yield ScanProgress(
      songsFound: initialSongCount + newSongs,
      totalFiles: totalFiles,
      filesProcessed: totalFiles,
      currentFolder: displayName,
      scanEngine: scanEngine,
      phase: 'Upserting songs',
      newSongs: newSongs,
      deletedSongs: deletedSongs,
      availableTracks: initialSongCount + newSongs,
      stage: ScanStage.discovering,
      outcome: ScanOutcome.running,
      isComplete: false,
    );

    _scheduleSafBackgroundEnrichment(
      folderUri: folderUri,
      displayName: displayName,
      uris: urisToProcess,
      scanPreferences: scanPreferences,
      metadataPlansByUri: metadataPlansByUri,
      baseline: baseline,
    );

    final finalCount = await _songRepository.countSongsInFolder(folderUri);
    await _folderRepository.updateFolderScanInfo(folderUri, finalCount);

    _runDetachedScanTask(
      displayName,
      'SAF playlist sync',
      () => _syncPlaylistSourcesForFolder(folderUri, scanPreferences),
      trace: baseline,
    );

    if (!_isAuthoritativeCurrent(authority)) return;
    authority?.markAuthoritative();
    _logScanTiming(displayName, 'SAF scan total', totalStopwatch.elapsed);
    baseline?.setOutcome('completed');
    final enriching = hasPendingBackgroundTasks;
    final issue = unavailableMessage == null
        ? null
        : ScanIssue(
            kind: ScanIssueKind.incomplete,
            message: unavailableMessage,
            folderName: displayName,
          );

    yield ScanProgress(
      songsFound: finalCount,
      totalFiles: totalFiles,
      filesProcessed: totalFiles,
      currentFolder: displayName,
      scanEngine: scanEngine,
      newSongs: newSongs,
      deletedSongs: deletedSongs,
      availableTracks: finalCount,
      backgroundTasksRunning: enriching,
      enrichmentRunning: enriching,
      stage: enriching ? ScanStage.enriching : ScanStage.completed,
      outcome: issue == null
          ? ScanOutcome.completed
          : ScanOutcome.completedWithErrors,
      issues: issue == null ? const [] : [issue],
      isComplete: true,
      unavailable: unavailableMessage != null,
      unavailableMessage: unavailableMessage,
    );
  }

  /// Background enrichment for the instant SAF path. Fetches real metadata
  /// via MediaMetadataRetriever and fills the placeholder fields left by the
  /// filename-derived basic entities.
  Future<void> _enrichSafMetadataInBackground({
    required List<String> uris,
    required String folderUri,
    required String displayName,
    required LibraryScanPreferences scanPreferences,
    Map<String, MetadataPlan> metadataPlansByUri = const {},
    ScanBaselineTrace? baseline,
  }) async {
    if (uris.isEmpty) return;

    final metadataBatchSize = _recommendedMetadataBatchSize(uris.length);

    final dbLoadStopwatch = Stopwatch()..start();
    final rawSongs = await _songRepository.getRawSongEntitiesByFilePaths(uris);
    baseline?.recordStage(
      'dbLookup',
      dbLoadStopwatch.elapsed,
      items: rawSongs.length,
    );
    final pathMap = <String, SongEntity>{};
    for (final s in rawSongs) {
      if (s.startOffsetMs == null) pathMap[s.filePath] = s;
    }
    final plansByUri = <String, MetadataPlan>{};
    for (final uri in uris) {
      final song = pathMap[uri];
      if (song == null) continue;
      final provided = metadataPlansByUri[uri];
      final plan = provided != null && provided.needsExtraction
          ? provided
          : MetadataPlanner.planForExisting(song);
      if (plan.needsExtraction) plansByUri[uri] = plan;
    }
    final activeUris = uris.where(plansByUri.containsKey).toList();
    final token = _scanCancellation;

    for (var start = 0; start < activeUris.length; start += metadataBatchSize) {
      if (_isCancelled || token.isCancelled) break;
      final end = (start + metadataBatchSize).clamp(0, activeUris.length);
      final chunkUris = activeUris.sublist(start, end);

      final stopwatch = Stopwatch()..start();
      final metadataList = await _fetchMetadataChunk(
        chunkUris,
        plansByUri: plansByUri,
        priority: ExtractionPriority.enrichment,
        token: token,
      );
      if (_isCancelled || token.isCancelled) break;
      _logScanTiming(
        displayName,
        'deferred metadata chunk ${chunkUris.length}',
        stopwatch.elapsed,
      );
      baseline?.recordStage(
        'metadataExtraction',
        stopwatch.elapsed,
        items: chunkUris.length,
      );

      final metadataByUri = <String, AudioFileInfo>{
        if (metadataList != null)
          for (final m in metadataList) m.uri: m,
      };
      final updateBatch = <SongEntity>[];
      final idsToDelete = <int>[];
      var successCount = 0;
      var failureCount = 0;

      for (final uri in chunkUris) {
        if (_isCancelled || token.isCancelled) break;
        final existing = pathMap[uri];
        if (existing == null) continue;
        final plan = plansByUri[uri]!;
        final meta = metadataByUri[uri];

        // Duration is now known: apply the full ignore filter.
        if (meta != null &&
            _shouldIgnoreDiscoveredTrack(
              fileSizeBytes: existing.fileSize,
              durationMs: meta.duration,
              scanPreferences: scanPreferences,
            )) {
          idsToDelete.add(existing.id);
          continue;
        }

        final success =
            meta != null &&
            MetadataMergePolicy.applyExtraction(
              song: existing,
              meta: meta,
              plan: plan,
              fingerprintUnchanged: true,
            );
        if (success) {
          successCount++;
        } else if (!_isCancelled && !token.isCancelled) {
          MetadataMergePolicy.markFailure(song: existing, plan: plan);
          failureCount++;
        }
        updateBatch.add(existing);
      }

      if (_isCancelled || token.isCancelled) break;
      if (idsToDelete.isNotEmpty) {
        final deleteStopwatch = Stopwatch()..start();
        await _songRepository.deleteSongsByIds(idsToDelete);
        baseline?.recordStage(
          'dbWrite',
          deleteStopwatch.elapsed,
          items: idsToDelete.length,
        );
      }
      if (updateBatch.isNotEmpty) {
        final writeStopwatch = Stopwatch()..start();
        await _songRepository.upsertScannedSongs(updateBatch);
        baseline?.recordStage(
          'dbWrite',
          writeStopwatch.elapsed,
          items: updateBatch.length,
        );
        baseline?.addCounter('metadataUpdated', successCount);
        if (failureCount > 0) {
          baseline?.addCounter('metadataFailed', failureCount);
        }
      }
    }

    final finalCount = await _songRepository.countSongsInFolder(folderUri);
    await _folderRepository.updateFolderScanInfo(folderUri, finalCount);
  }

  Stream<ScanProgress> _scanFolderAndroid(
    String folderUri,
    String displayName,
    LibraryScanPreferences scanPreferences, {
    bool deferMetadata = false,
    ScanMode mode = ScanMode.quick,
    ScanBaselineTrace? baseline,
    ScanToken? authority,
  }) async* {
    if (!_isAuthoritativeCurrent(authority)) return;
    final totalStopwatch = Stopwatch()..start();
    const scanEngine = 'SAF';
    baseline?.markEngine(scanEngine);
    var newSongs = 0;
    var modifiedSongs = 0;
    var deletedSongs = 0;
    yield ScanProgress(
      songsFound: 0,
      totalFiles: 0,
      currentFolder: displayName,
      scanEngine: scanEngine,
      phase: 'Querying filesystem',
      stage: ScanStage.discovering,
      isComplete: false,
    );

    // 1. Fast Scan: stream SAF discovery pages and retain only lightweight rows.
    final fastScanFiles = <AudioFileInfo>[];
    final safDirectories = <SafDirectoryInfo>[];
    var treeWalkComplete = true;
    final discoveryStopwatch = Stopwatch()..start();
    SafAudioScanSession? safSession;
    try {
      final startStopwatch = Stopwatch()..start();
      safSession = await _musicFolderService.startSafAudioScan(
        folderUri,
        filterNonMusicFilesAndFolders:
            scanPreferences.filterNonMusicFilesAndFolders,
      );
      baseline?.recordStage('discovery', startStopwatch.elapsed);
      while (true) {
        if (!_isAuthoritativeCurrent(authority)) return;
        final pageStopwatch = Stopwatch()..start();
        final page = await safSession.nextPage(limit: _discoveryPageSize);
        baseline?.recordStage(
          'discovery',
          pageStopwatch.elapsed,
          items: page.files.length,
        );
        safDirectories.addAll(page.directories);
        baseline?.addCounter('safDirectoryEvents', page.directories.length);
        if (!page.rootAccessible) {
          // Revoked permission, unplugged volume, or a provider that vanished:
          // the walk saw nothing, but that is not an empty folder. Keep the
          // library and tell the user how to restore access.
          devLog(
            'SAF tree unavailable for $displayName ($folderUri); '
            'retaining existing songs',
          );
          _logScanTiming(
            displayName,
            'SAF fast scan (root unavailable)',
            discoveryStopwatch.elapsed,
          );
          baseline?.setOutcome('unavailable');
          final issue = ScanIssue(
            kind: ScanIssueKind.permission,
            message: l10n.folderAccessLostReselect,
            folderName: displayName,
          );
          yield ScanProgress(
            songsFound: 0,
            totalFiles: 0,
            currentFolder: displayName,
            scanEngine: scanEngine,
            stage: ScanStage.completed,
            outcome: ScanOutcome.unavailable,
            issues: [issue],
            isComplete: true,
            unavailable: true,
            unavailableMessage: issue.message,
          );
          return;
        }
        fastScanFiles.addAll(page.files);
        treeWalkComplete = treeWalkComplete && page.complete;
        if (page.done) break;
      }
      _logScanTiming(
        displayName,
        'SAF fast scan (${fastScanFiles.length} files'
        '${treeWalkComplete ? '' : ', partial'})',
        discoveryStopwatch.elapsed,
      );
      if (!treeWalkComplete) baseline?.addCounter('partialDiscovery');
    } catch (e) {
      devLog("Error scanning Android folder: $e");
      baseline?.setOutcome('failed');
      final issue = classifyScanIssue(e, folderName: displayName);
      yield ScanProgress(
        songsFound: 0,
        totalFiles: 0,
        currentFolder: displayName,
        scanEngine: scanEngine,
        stage: ScanStage.completed,
        outcome: ScanOutcome.failed,
        issues: [issue],
        isComplete: true,
        unavailable: true,
        unavailableMessage: issue.message,
      );
      return;
    } finally {
      try {
        await safSession?.close();
      } catch (e) {
        devLog('Failed to close SAF scan session: $e');
      }
    }

    if (!_isAuthoritativeCurrent(authority)) return;

    // 2. Diff Logic
    final dbLoadStopwatch = Stopwatch()..start();
    final existingSongs = await _songRepository.getSongEntitiesByFolder(
      folderUri,
    );
    baseline?.recordStage(
      'dbLookup',
      dbLoadStopwatch.elapsed,
      items: existingSongs.length,
    );
    final filteredExistingSongs = await _purgeExistingSongsFilteredByRules(
      existingSongs,
      scanPreferences,
    );

    // Android 11+ upgrade path: rows indexed by MediaStore or the Rust walk
    // are keyed by raw paths. The SAF walk just found the same files under
    // document URIs, so rewrite those rows in place. Ids (referenced by
    // playlists/history), metadata, and local edits stay intact instead of
    // being deleted and re-added under a new identity.
    final relativeByUri = <String, String>{};
    for (final file in fastScanFiles) {
      final relative = file.relativeFolderPath;
      if (relative != null) relativeByUri[file.uri] = relative;
    }
    final safUriByRawPath = <String, String>{};
    for (final file in fastScanFiles) {
      final raw = rawPathFromSafUri(file.uri);
      if (raw == null) continue;
      safUriByRawPath[raw] = file.uri;
      safUriByRawPath['file://$raw'] = file.uri;
      safUriByRawPath[Uri.file(raw).toString()] = file.uri;
    }
    final filteredSongIds = filteredExistingSongs.map((s) => s.id).toSet();
    final migratedRows = migrateRawRowsToSafUris(
      songs: existingSongs,
      safUriByRawPath: safUriByRawPath,
      relativeFolderPathByUri: relativeByUri,
      excludedIds: filteredSongIds,
    );
    if (migratedRows.isNotEmpty) {
      final writeStopwatch = Stopwatch()..start();
      await _songRepository.upsertScannedSongs(migratedRows);
      baseline?.recordStage(
        'dbWrite',
        writeStopwatch.elapsed,
        items: migratedRows.length,
      );
      devLog(
        'Migrated ${migratedRows.length} raw-path rows to SAF URIs '
        'for $displayName',
      );
    }

    // Keep unsplit songs separate from CUE tracks sharing the same file.
    final rawExistingMap = <String, SongEntity>{};
    final activeSongs = existingSongs
        .where((song) => !filteredSongIds.contains(song.id))
        .toList(growable: false);
    for (final s in activeSongs) {
      if (s.startOffsetMs == null) {
        rawExistingMap[s.filePath] = s;
      }
    }
    final fastScanMap = {for (var f in fastScanFiles) f.uri: f};

    // Repair the folder path recorded for rows imported before the SAF walker
    // persisted it. This must run before the unchanged-row skip below: quick
    // scans never re-read those rows, so without an explicit backfill legacy
    // entries keep a null path forever and folder grouping has to guess it
    // from opaque document ids (issue #283).
    final folderPathBackfill = folderPathBackfillFor(
      songs: activeSongs,
      expectedByFilePath: relativeByUri,
    );
    if (folderPathBackfill.isNotEmpty) {
      final writeStopwatch = Stopwatch()..start();
      await _songRepository.upsertScannedSongs(folderPathBackfill);
      baseline?.recordStage(
        'dbWrite',
        writeStopwatch.elapsed,
        items: folderPathBackfill.length,
      );
    }

    // 2b. Parse CUE and log files
    final cueFiles = fastScanFiles
        .where((f) => f.extension.toLowerCase() == 'cue')
        .toList();
    final logFiles = fastScanFiles.where((f) {
      final ext = f.extension.toLowerCase();
      return ext == 'log' || ext == 'txt';
    }).toList();

    final sidecarStopwatch = Stopwatch()..start();
    var cueReadFailed = false;
    final cueMap = cueFiles.isNotEmpty
        ? await _parseCueFilesAndroid(
            cueFiles,
            fastScanMap,
            onReadFailure: () => cueReadFailed = true,
          )
        : <String, CueSheet>{};
    final logMap = logFiles.isNotEmpty
        ? await _parseLogFilesAndroid(logFiles, fastScanMap)
        : <String, RipLog>{};
    _logScanTiming(displayName, 'SAF CUE/log parse', sidecarStopwatch.elapsed);
    baseline?.recordStage(
      'sidecar',
      sidecarStopwatch.elapsed,
      items: cueFiles.length + logFiles.length,
    );
    final unavailableMessage = !treeWalkComplete || cueReadFailed
        ? l10n.scanFailedPleaseTryAgain
        : null;
    if (!_isAuthoritativeCurrent(authority)) return;
    final canPrune = treeWalkComplete && !cueReadFailed;

    // Calculate variations
    final diffStopwatch = Stopwatch()..start();
    final scannedUris = fastScanMap.keys.toSet();

    // Delete by id, not by a single row per URI: every CUE offset is a song.
    // Only a complete walk can prove missing documents in this tree are gone.
    final missingIds = [
      if (canPrune)
        for (final song in activeSongs)
          if (_isDocumentInTree(song.filePath, folderUri) &&
              !scannedUris.contains(song.filePath))
            song.id,
    ];
    if (missingIds.isNotEmpty) {
      final deleteStopwatch = Stopwatch()..start();
      await _songRepository.deleteSongsByIds(missingIds);
      baseline?.recordStage(
        'dbWrite',
        deleteStopwatch.elapsed,
        items: missingIds.length,
      );
      deletedSongs += missingIds.length;
    }

    // Delete orphaned CUE tracks (audio file in scan but no CUE file)
    final audioFilesWithCue = cueMap.keys.toSet();
    final existingCuePaths = activeSongs
        .where((s) => s.startOffsetMs != null)
        .map((s) => s.filePath)
        .toSet();
    if (!_isAuthoritativeCurrent(authority)) return;
    if (canPrune) {
      final orphanedCueIds = [
        for (final song in activeSongs)
          if (song.startOffsetMs != null &&
              scannedUris.contains(song.filePath) &&
              !audioFilesWithCue.contains(song.filePath))
            song.id,
      ];
      if (orphanedCueIds.isNotEmpty) {
        final deleteStopwatch = Stopwatch()..start();
        await _songRepository.deleteSongsByIds(orphanedCueIds);
        baseline?.recordStage(
          'dbWrite',
          deleteStopwatch.elapsed,
          items: orphanedCueIds.length,
        );
        deletedSongs += orphanedCueIds.length;
      }
    }

    await _persistSafDirectorySnapshot(
      authority: authority,
      folderUri: folderUri,
      scanPreferences: scanPreferences,
      directories: safDirectories,
      complete:
          treeWalkComplete &&
          !cueReadFailed &&
          _isAuthoritativeCurrent(authority),
      baseline: baseline,
    );

    // Updates: New files or Modified files
    final urisToProcess = <String>[];
    final metadataPlansByUri = <String, MetadataPlan>{};
    final fingerprintMatchesByUri = <String, bool>{};
    final indexedUpdates = <SongEntity>[];
    for (final file in fastScanFiles) {
      if (!_looksLikeSupportedAudioExtension(file.extension)) continue;
      // A sidecar may be temporarily unavailable. Don't replace its tracks
      // with an unsplit row unless we've confirmed the sidecar is gone.
      if (existingCuePaths.contains(file.uri) &&
          !audioFilesWithCue.contains(file.uri) &&
          (!treeWalkComplete || cueReadFailed)) {
        continue;
      }
      final existing = rawExistingMap[file.uri];
      var fingerprintMatches = false;
      if (existing != null) {
        final existingTime = existing.lastModified?.millisecondsSinceEpoch ?? 0;
        final currentFileType = file.extension.trim().toUpperCase();
        final storedFileType = existing.fileType?.trim().toUpperCase();
        final fileTypeMismatch =
            currentFileType.isNotEmpty &&
            (storedFileType == null || storedFileType != currentFileType);
        fingerprintMatches =
            file.lastModified == existingTime &&
            (existing.fileSize == null || existing.fileSize == file.size) &&
            !fileTypeMismatch;
      }
      final plan = MetadataPlanner.planForDiscovered(
        file: file,
        existing: existing,
        fingerprintMatches: fingerprintMatches,
        forceFull: mode == ScanMode.full,
      );
      if (plan.action == MetadataAction.skip) {
        baseline?.addCounter('metadataSkipped', 1);
        continue;
      }
      fingerprintMatchesByUri[file.uri] = fingerprintMatches;
      if (plan.action == MetadataAction.useIndexed) {
        baseline?.addCounter('metadataIndexedOnly', 1);
        if (existing != null) {
          MetadataMergePolicy.markIndexed(existing, file: file);
          indexedUpdates.add(existing);
        }
        continue;
      }
      if (plan.needsExtraction) {
        if (plan.technicalOnly) {
          baseline?.addCounter('metadataTechnicalProbe', 1);
        } else {
          baseline?.addCounter('metadataFullExtraction', 1);
          if (plan.engine == MetadataEngine.rust) {
            baseline?.addCounter('metadataRustExtraction', 1);
          }
        }
        urisToProcess.add(file.uri);
        metadataPlansByUri[file.uri] = plan;
      }
    }
    if (indexedUpdates.isNotEmpty) {
      final writeStopwatch = Stopwatch()..start();
      await _songRepository.upsertScannedSongs(indexedUpdates);
      baseline?.recordStage(
        'dbWrite',
        writeStopwatch.elapsed,
        items: indexedUpdates.length,
      );
    }

    // Ensure audio files referenced by CUE sheets are processed
    for (final audioUri in cueMap.keys) {
      final file = fastScanMap[audioUri];
      final existing = rawExistingMap[audioUri];
      if (existing != null) {
        final existingTime = existing.lastModified?.millisecondsSinceEpoch ?? 0;
        fingerprintMatchesByUri[audioUri] =
            file != null &&
            file.lastModified == existingTime &&
            (existing.fileSize == null || existing.fileSize == file.size);
      } else {
        fingerprintMatchesByUri.putIfAbsent(audioUri, () => false);
      }
      metadataPlansByUri[audioUri] = MetadataPlanner.fullExtractionFor(
        file?.extension ?? existing?.fileType ?? audioUri,
      );
      if (!urisToProcess.contains(audioUri)) {
        urisToProcess.add(audioUri);
      }
    }
    baseline?.recordStage(
      'diff',
      diffStopwatch.elapsed,
      items: fastScanFiles.length,
    );
    baseline
      ?..setCounter('discovered', fastScanFiles.length)
      ..setCounter('existingTracks', existingSongs.length)
      ..setCounter('deleted', deletedSongs)
      ..setCounter('metadataRequested', urisToProcess.length);

    // 3. Process Metadata in Chunks
    int processed = 0;

    // Progress counts audio files, not CUE/log sidecars. Counting sidecars as
    // completed work made a fresh mixed library appear stuck at "5 of 934"
    // while all 929 audio files were still waiting for metadata.
    final audioFileCount = fastScanFiles
        .where((file) => _looksLikeSupportedAudioExtension(file.extension))
        .length;
    final int totalFiles = audioFileCount;

    // UX Metric: Initial "Songs Found" = Existing - Deleted
    int initialSongCount = activeSongs.length - deletedSongs;

    // Unchanged audio files are already accounted for on the progress bar; the
    // metadata loop below adds the ones that actually get re-read.
    final initiallyAccounted = (totalFiles - urisToProcess.length).clamp(
      0,
      totalFiles,
    );

    final cueTrackCount = cueMap.values.fold<int>(
      0,
      (count, sheet) => count + sheet.tracks.length,
    );

    // Report initial state after diff
    yield ScanProgress(
      songsFound: initialSongCount,
      totalFiles: totalFiles,
      filesProcessed: initiallyAccounted,
      currentFolder: displayName,
      scanEngine: scanEngine,
      phase: 'Reading metadata',
      deletedSongs: deletedSongs,
      availableTracks: initialSongCount,
      metadataProcessed: 0,
      metadataTotal: urisToProcess.length,
      cueTrackCount: cueTrackCount,
      stage: ScanStage.readingMetadata,
      outcome: ScanOutcome.running,
      isComplete: false,
    );

    final cueSourceUris = cueMap.keys.toSet();
    final ordinaryUris = urisToProcess
        .where((uri) => !cueSourceUris.contains(uri))
        .toList(growable: false);
    final cueSourceUrisToProcess = urisToProcess
        .where(cueSourceUris.contains)
        .toList(growable: false);

    if (deferMetadata && cueSourceUrisToProcess.isEmpty) {
      yield* _scanFolderAndroidInstant(
        folderUri: folderUri,
        displayName: displayName,
        fastScanMap: fastScanMap,
        existingMap: rawExistingMap,
        urisToProcess: urisToProcess,
        initialSongCount: initialSongCount,
        totalFiles: totalFiles,
        deletedSongs: deletedSongs,
        totalStopwatch: totalStopwatch,
        scanPreferences: scanPreferences,
        metadataPlansByUri: metadataPlansByUri,
        unavailableMessage: unavailableMessage,
        baseline: baseline,
        authority: authority,
      );
      return;
    }

    var pendingMetadataUris = urisToProcess;
    var instantOrdinarySongs = 0;
    if (deferMetadata) {
      // A single CUE sheet must not delay every ordinary song in the folder.
      // Commit ordinary files immediately, then extract only CUE-referenced
      // audio accurately in the foreground so track splitting stays reliable.
      pendingMetadataUris = cueSourceUrisToProcess;
      if (ordinaryUris.isNotEmpty) {
        instantOrdinarySongs = await _commitSafInstantNewSongs(
          folderUri: folderUri,
          fastScanMap: fastScanMap,
          existingMap: rawExistingMap,
          urisToProcess: ordinaryUris,
          scanPreferences: scanPreferences,
          availableTracksBefore: initialSongCount,
          baseline: baseline,
        );
        if (!_isAuthoritativeCurrent(authority)) return;
        newSongs += instantOrdinarySongs;
        _scheduleSafBackgroundEnrichment(
          folderUri: folderUri,
          displayName: displayName,
          uris: ordinaryUris,
          scanPreferences: scanPreferences,
          metadataPlansByUri: metadataPlansByUri,
          baseline: baseline,
        );
        if (instantOrdinarySongs > 0 || pendingMetadataUris.isNotEmpty) {
          yield ScanProgress(
            songsFound: initialSongCount + instantOrdinarySongs,
            totalFiles: totalFiles,
            filesProcessed: initiallyAccounted + ordinaryUris.length,
            currentFolder: displayName,
            scanEngine: scanEngine,
            phase: 'Upserting songs',
            newSongs: instantOrdinarySongs,
            deletedSongs: deletedSongs,
            availableTracks: initialSongCount + instantOrdinarySongs,
            metadataProcessed: 0,
            metadataTotal: pendingMetadataUris.length,
            cueTrackCount: cueTrackCount,
            stage: pendingMetadataUris.isEmpty
                ? ScanStage.completed
                : ScanStage.readingMetadata,
            outcome: ScanOutcome.running,
            isComplete: false,
          );
        }
      }
    }

    final metadataBatchSize = _recommendedMetadataBatchSize(
      pendingMetadataUris.length,
    );
    final token = _scanCancellation;
    final metadataTotal = pendingMetadataUris.length;
    var metadataProcessed = 0;
    final instantAccounted = deferMetadata ? ordinaryUris.length : 0;

    for (
      var start = 0;
      start < pendingMetadataUris.length;
      start += metadataBatchSize
    ) {
      if (_isCancelled ||
          token.isCancelled ||
          !_isAuthoritativeCurrent(authority)) {
        break;
      }
      final end = (start + metadataBatchSize).clamp(
        0,
        pendingMetadataUris.length,
      );
      final chunkUris = pendingMetadataUris.sublist(start, end);

      final chunkStopwatch = Stopwatch()..start();
      final metadataList = await _fetchMetadataChunk(
        chunkUris,
        plansByUri: metadataPlansByUri,
        priority: ExtractionPriority.foreground,
        token: token,
      );
      if (_isCancelled ||
          token.isCancelled ||
          !_isAuthoritativeCurrent(authority)) {
        break;
      }
      _logScanTiming(
        displayName,
        'SAF metadata chunk ${chunkUris.length}',
        chunkStopwatch.elapsed,
      );
      baseline?.recordStage(
        'metadataExtraction',
        chunkStopwatch.elapsed,
        items: chunkUris.length,
      );

      final batch = <SongEntity>[];
      final idsToDelete = <int>[];
      final cueReplacements = <({int rawId, List<SongEntity> tracks})>[];
      final metadataByUri = <String, AudioFileInfo>{
        if (metadataList != null)
          for (final meta in metadataList) meta.uri: meta,
      };
      var chunkSuccessCount = 0;
      var chunkFailureCount = 0;

      for (final uri in chunkUris) {
        if (_isCancelled || token.isCancelled) break;
        final basic = fastScanMap[uri];
        if (basic == null) continue;

        final meta = metadataByUri[uri];
        final existing = rawExistingMap[basic.uri];
        final plan =
            metadataPlansByUri[uri] ??
            MetadataPlanner.fullExtractionFor(basic.extension);
        final fingerprintMatches = fingerprintMatchesByUri[uri] ?? false;
        final looksLikeAudio =
            _looksLikeSupportedAudioExtension(basic.extension) ||
            (meta?.mimeType?.toLowerCase().startsWith('audio/') ?? false) ||
            ((meta?.duration ?? 0) > 0);
        if (!looksLikeAudio) {
          continue;
        }

        final cueSheet = cueMap[basic.uri];
        final ripLog = logMap[basic.uri];

        if (cueSheet != null) {
          final rawExisting = rawExistingMap[basic.uri];

          // Build composite-key map so _buildCueTrackEntities can
          // preserve IDs of existing CUE tracks across rescans.
          final cueExistingMap = <String, SongEntity>{};
          final cueTracksInDb = activeSongs.where(
            (s) => s.filePath == basic.uri && s.startOffsetMs != null,
          );
          for (final s in cueTracksInDb) {
            cueExistingMap['${s.filePath}#${s.startOffsetMs}'] = s;
          }

          final cueEntities = _buildCueTrackEntities(
            audioUri: basic.uri,
            cueSheet: cueSheet,
            meta: meta ?? basic,
            rawTrack: rawExisting,
            plan: plan,
            extractionFailed: meta == null || !meta.metadataRead,
            fingerprintUnchanged: fingerprintMatches,
            folderUri: folderUri,
            existingMap: cueExistingMap,
            ripLog: ripLog,
            lastModified: DateTime.fromMillisecondsSinceEpoch(
              basic.lastModified,
            ),
            relativeFolderPath: basic.relativeFolderPath,
          );

          final keptCueEntities = <SongEntity>[];
          for (final entity in cueEntities) {
            if (_shouldIgnoreDiscoveredTrack(
              fileSizeBytes: entity.fileSize,
              durationMs: entity.durationMs,
              scanPreferences: scanPreferences,
            )) {
              continue;
            }
            keptCueEntities.add(entity);
          }
          if (rawExisting != null) {
            // Replace the raw row and insert CUE offsets atomically so process
            // death cannot leave the album with no playable tracks.
            cueReplacements.add((
              rawId: rawExisting.id,
              tracks: keptCueEntities,
            ));
            modifiedSongs++;
          } else {
            batch.addAll(keptCueEntities);
            if (keptCueEntities.isNotEmpty) newSongs++;
          }
          if (cueEntities.isNotEmpty && cueEntities.first.metadataComplete) {
            chunkSuccessCount++;
          } else if (cueEntities.isNotEmpty) {
            chunkFailureCount++;
          }
          continue;
        }

        final preserveExisting = existing != null && fingerprintMatches;
        final prior = preserveExisting ? existing : null;
        final preserveTags =
            prior != null && !plan.requestsGroup(MetadataInspectionGroup.tags);
        final metaTitle = meta?.title?.trim();
        final metaArtist = meta?.artist?.trim();
        final metaAlbum = meta?.album?.trim();
        final metaAlbumArtist = meta?.albumArtist?.trim();
        final priorTitle = prior == null ? null : prior.title.trim();
        final priorArtist = prior == null ? null : prior.artist.trim();
        final priorAlbum = prior == null ? null : prior.album?.trim();
        final priorAlbumArtist = prior == null
            ? null
            : prior.albumArtist?.trim();
        final priorTrackNumber = prior == null ? null : prior.trackNumber;
        final priorDiscNumber = prior == null ? null : prior.discNumber;
        final artist =
            preserveTags && priorArtist != null && priorArtist.isNotEmpty
            ? priorArtist
            : metaArtist != null && metaArtist.isNotEmpty
            ? metaArtist
            : priorArtist != null && priorArtist.isNotEmpty
            ? priorArtist
            : l10n.unknownArtist;
        final parsedMetaBitrate = int.tryParse(meta?.bitrate ?? '');
        final song = SongEntity()
          ..filePath = basic.uri
          ..mediaStoreUri = basic.uri.startsWith('content://')
              ? basic.uri
              : null
          ..title = preserveTags && priorTitle != null && priorTitle.isNotEmpty
              ? priorTitle
              : metaTitle != null && metaTitle.isNotEmpty
              ? metaTitle
              : priorTitle != null && priorTitle.isNotEmpty
              ? priorTitle
              : _extractTitleFromFilename(basic.name)
          ..artist = artist
          ..nativeArtists = meta?.nativeArtists ?? prior?.nativeArtists
          ..album = preserveTags && priorAlbum != null && priorAlbum.isNotEmpty
              ? priorAlbum
              : metaAlbum != null && metaAlbum.isNotEmpty
              ? metaAlbum
              : priorAlbum != null && priorAlbum.isNotEmpty
              ? priorAlbum
              : l10n.unknownAlbum
          ..albumArtist =
              preserveTags &&
                  priorAlbumArtist != null &&
                  priorAlbumArtist.isNotEmpty
              ? priorAlbumArtist
              : metaAlbumArtist != null && metaAlbumArtist.isNotEmpty
              ? metaAlbumArtist
              : priorAlbumArtist != null && priorAlbumArtist.isNotEmpty
              ? priorAlbumArtist
              : artist
          ..trackNumber = preserveTags && priorTrackNumber != null
              ? priorTrackNumber
              : meta?.trackNumber ?? priorTrackNumber ?? 0
          ..trackTotal = meta?.trackTotal ?? prior?.trackTotal
          ..discNumber = preserveTags && priorDiscNumber != null
              ? priorDiscNumber
              : meta?.discNumber ?? priorDiscNumber ?? 1
          ..discTotal = meta?.discTotal ?? prior?.discTotal
          ..durationMs = (meta?.duration ?? 0) > 0
              ? meta!.duration!
              : (prior?.durationMs ?? 0)
          ..fileType = basic.extension.toUpperCase()
          ..dateAdded = existing?.dateAdded ?? DateTime.now()
          ..lastModified = DateTime.fromMillisecondsSinceEpoch(
            basic.lastModified,
          )
          ..folderUri = folderUri
          ..relativeFolderPath = basic.relativeFolderPath
          ..fileSize = basic.size
          ..albumArtPath = _carriedArtworkPath(
            existing,
            lastModified: DateTime.fromMillisecondsSinceEpoch(
              basic.lastModified,
            ),
            fileSize: basic.size,
          )
          ..artworkSourceKind = _carriedArtworkSourceKind(
            existing,
            lastModified: DateTime.fromMillisecondsSinceEpoch(
              basic.lastModified,
            ),
            fileSize: basic.size,
          )
          ..artworkSourceFingerprint = _carriedArtworkSourceFingerprint(
            existing,
            lastModified: DateTime.fromMillisecondsSinceEpoch(
              basic.lastModified,
            ),
            fileSize: basic.size,
          )
          ..bitrate = parsedMetaBitrate != null && parsedMetaBitrate > 0
              ? AudioMetadataUtils.bitrateFromBitsPerSecond(parsedMetaBitrate)
              : prior?.bitrate
          ..bitDepth = meta?.bitDepth ?? prior?.bitDepth
          ..sampleRate = meta?.sampleRate ?? prior?.sampleRate
          ..genre = (meta?.genre?.trim().isNotEmpty ?? false)
              ? meta!.genre!.trim()
              : prior?.genre
          ..year = meta?.year ?? prior?.year
          ..ripper = ripLog?.ripper
          ..readMode = ripLog?.readMode
          ..accurateRip = ripLog?.accurateRipEnabled
          ..metadataComplete = prior?.metadataComplete ?? false
          ..metadataInspection = prior != null
              ? MetadataPlanner.effectiveInspectionMask(prior)
              : 0
          ..metadataFailureCount = prior?.metadataFailureCount ?? 0
          ..metadataLastAttempt = prior?.metadataLastAttempt
          ..metadataVersion = prior?.metadataVersion ?? 0;

        if (existing != null) {
          song.id = existing.id;
          _preserveArtistTagsAndLocalEdits(song, existing);
        }

        final success =
            meta != null &&
            MetadataMergePolicy.applyExtraction(
              song: song,
              meta: meta,
              plan: plan,
              fingerprintUnchanged: fingerprintMatches,
            );
        if (_isCancelled || token.isCancelled) break;
        if (success) {
          chunkSuccessCount++;
          if (existing != null) {
            modifiedSongs++;
          } else {
            newSongs++;
          }
        } else {
          MetadataMergePolicy.markFailure(song: song, plan: plan);
          chunkFailureCount++;
          if (existing != null) {
            modifiedSongs++;
          } else {
            newSongs++;
          }
        }

        if (_shouldIgnoreDiscoveredTrack(
          fileSizeBytes: basic.size,
          durationMs: song.durationMs,
          scanPreferences: scanPreferences,
        )) {
          if (existing != null) {
            idsToDelete.add(existing.id);
          }
          continue;
        }

        batch.add(song);
      }
      if (_isCancelled ||
          token.isCancelled ||
          !_isAuthoritativeCurrent(authority)) {
        break;
      }
      if (chunkSuccessCount > 0) {
        baseline?.addCounter('metadataUpdated', chunkSuccessCount);
      }
      if (chunkFailureCount > 0) {
        baseline?.addCounter('metadataFailed', chunkFailureCount);
      }

      if (idsToDelete.isNotEmpty) {
        final deleteStopwatch = Stopwatch()..start();
        await _songRepository.deleteSongsByIds(idsToDelete);
        baseline?.recordStage(
          'dbWrite',
          deleteStopwatch.elapsed,
          items: idsToDelete.length,
        );
      }
      deletedSongs += idsToDelete.length;

      for (final replacement in cueReplacements) {
        final writeStopwatch = Stopwatch()..start();
        await _songRepository.replaceRawSongWithCueTracks(
          replacement.rawId,
          replacement.tracks,
        );
        baseline?.recordStage(
          'dbWrite',
          writeStopwatch.elapsed,
          items: replacement.tracks.length,
        );
        baseline?.markBatchCommitted(replacement.tracks.length);
      }

      if (batch.isNotEmpty) {
        final writeStopwatch = Stopwatch()..start();
        await _songRepository.upsertScannedSongs(batch);
        baseline?.recordStage(
          'dbWrite',
          writeStopwatch.elapsed,
          items: batch.length,
        );
        baseline?.markBatchCommitted(batch.length);
      }

      processed += chunkUris.length;
      metadataProcessed += chunkUris.length;
      final availableNow = initialSongCount + instantOrdinarySongs + processed;
      yield ScanProgress(
        songsFound: availableNow,
        totalFiles: totalFiles,
        filesProcessed: initiallyAccounted + instantAccounted + processed,
        currentFile: batch.isNotEmpty
            ? batch.last.title
            : cueReplacements.isNotEmpty &&
                  cueReplacements.last.tracks.isNotEmpty
            ? cueReplacements.last.tracks.last.title
            : null,
        currentFolder: displayName,
        scanEngine: scanEngine,
        phase: 'Reading metadata',
        newSongs: newSongs,
        modifiedSongs: modifiedSongs,
        deletedSongs: deletedSongs,
        availableTracks: availableNow,
        metadataProcessed: metadataProcessed,
        metadataTotal: metadataTotal,
        cueTrackCount: cueTrackCount,
        stage: ScanStage.readingMetadata,
        isComplete: false,
      );
    }

    if (_isCancelled) return;

    if (!_isAuthoritativeCurrent(authority)) return;
    final finalCount = await _songRepository.countSongsInFolder(folderUri);
    if (canPrune && _isAuthoritativeCurrent(authority)) {
      authority?.markAuthoritative();
    }
    _logScanTiming(displayName, 'SAF scan total', totalStopwatch.elapsed);
    baseline
      ?..setCounter('inserted', newSongs)
      ..setCounter('modified', modifiedSongs)
      ..setCounter('deleted', deletedSongs);

    // Metadata is written; report completion now so the UI can close. Folder
    // stats and playlist sync are bookkeeping and run detached so they cannot
    // hold the completion event back.
    yield ScanProgress(
      songsFound: finalCount,
      totalFiles: totalFiles,
      filesProcessed: totalFiles,
      currentFolder: displayName,
      scanEngine: scanEngine,
      newSongs: newSongs,
      modifiedSongs: modifiedSongs,
      deletedSongs: deletedSongs,
      availableTracks: finalCount,
      metadataProcessed: metadataProcessed,
      metadataTotal: metadataTotal,
      cueTrackCount: cueTrackCount,
      phase: 'Finishing up',
      stage: ScanStage.finalizing,
      isComplete: false,
    );

    final finalization = _runDetachedScanTask(
      displayName,
      'scan finalization',
      () async {
        if (_isCancelled) return;
        await _folderRepository.updateFolderScanInfo(folderUri, finalCount);
        await _syncPlaylistSourcesForFolder(folderUri, scanPreferences);
      },
      trace: baseline,
    );
    _trackFinalization(folderUri, finalization);
    baseline?.setOutcome('completed');
    final enriching = hasPendingBackgroundTasks;
    final issue = unavailableMessage == null
        ? null
        : ScanIssue(
            kind: ScanIssueKind.incomplete,
            message: unavailableMessage,
            folderName: displayName,
          );

    yield ScanProgress(
      songsFound: finalCount,
      totalFiles: totalFiles,
      filesProcessed: totalFiles,
      currentFolder: displayName,
      scanEngine: scanEngine,
      newSongs: newSongs,
      modifiedSongs: modifiedSongs,
      deletedSongs: deletedSongs,
      availableTracks: finalCount,
      metadataProcessed: metadataProcessed,
      metadataTotal: metadataTotal,
      cueTrackCount: cueTrackCount,
      backgroundTasksRunning: enriching,
      enrichmentRunning: enriching,
      stage: enriching ? ScanStage.enriching : ScanStage.completed,
      outcome: unavailableMessage == null
          ? ScanOutcome.completed
          : ScanOutcome.completedWithErrors,
      issues: issue == null ? const [] : [issue],
      isComplete: true,
      unavailable: unavailableMessage != null,
      unavailableMessage: unavailableMessage,
    );
  }

  Stream<ScanProgress> _scanFolderRust(
    String scanRootPath,
    String folderUri,
    String displayName,
    LibraryScanPreferences scanPreferences, {
    ScanMode mode = ScanMode.quick,
    ScanBaselineTrace? baseline,
    ScanToken? authority,
  }) async* {
    if (!_isAuthoritativeCurrent(authority)) return;
    final totalStopwatch = Stopwatch()..start();
    const scanEngine = 'Rust deep scan';
    baseline?.markEngine(scanEngine);
    var newSongs = 0;
    var modifiedSongs = 0;
    var deletedSongs = 0;
    final preloadCandidatePaths = <String>[];

    yield ScanProgress(
      songsFound: 0,
      totalFiles: 0,
      currentFolder: displayName,
      scanEngine: scanEngine,
      phase: 'Loading existing entries',
      stage: ScanStage.preparing,
      outcome: ScanOutcome.running,
      isComplete: false,
    );

    // 1. Fetch existing file state from DB
    final dbLoadStopwatch = Stopwatch()..start();
    final existingSongs = await _songRepository.getSongEntitiesByFolder(
      folderUri,
    );
    _logScanTiming(displayName, 'existing DB load', dbLoadStopwatch.elapsed);
    baseline?.recordStage(
      'dbLookup',
      dbLoadStopwatch.elapsed,
      items: existingSongs.length,
    );
    final filteredExistingSongs = await _purgeExistingSongsFilteredByRules(
      existingSongs,
      scanPreferences,
    );
    final knownFiles = <String, int>{};
    final existingMap = <String, SongEntity>{};
    final newOrModifiedFingerprints = <String, int>{};
    final deletedPaths = <String>[];
    final safRowsByRawPath = <String, List<SongEntity>>{};
    final rawRowsByPath = <String, List<SongEntity>>{};

    // Full mode re-reads every file and skips the fingerprint shortcuts,
    // including the CUE/log unchanged checks below. A single stale metadata
    // row also forces this folder's rescan so track totals backfill once.
    final forceFull =
        mode == ScanMode.full ||
        needsMetadataBackfill(
          existingSongs,
          excludedSongs: filteredExistingSongs,
        );

    // Load fingerprint cache — supplements DB with faster lookup
    final cachedFingerprints = forceFull
        ? null
        : await _fingerprintCache.load(folderUri);

    for (var song in existingSongs) {
      if (filteredExistingSongs.contains(song)) {
        continue;
      }
      // Only migrate to a raw path after Rust confirms it can read the file.
      if (song.filePath.startsWith('content://')) {
        final rawPath = rawPathFromSafUri(song.filePath);
        if (rawPath != null) {
          (safRowsByRawPath[rawPath] ??= []).add(song);
        }
        continue;
      }
      (rawRowsByPath[song.filePath] ??= []).add(song);
      if (song.startOffsetMs == null ||
          !existingMap.containsKey(song.filePath)) {
        existingMap[song.filePath] = song;
      }
      if (song.lastModified != null) {
        knownFiles[song.filePath] = song.lastModified!.millisecondsSinceEpoch;
      }
    }

    // Merge fingerprint cache: only entries that correspond to an existing DB
    // song are trusted. An orphaned cache (e.g. restored after reinstall while
    // the DB was wiped) must not mark files as "known", or the scanner skips
    // every file and the library ends up empty.
    if (cachedFingerprints != null) {
      for (final entry in cachedFingerprints.entries) {
        if (existingMap.containsKey(entry.key)) {
          knownFiles[entry.key] = entry.value;
        }
      }
    }
    for (final path in safRowsByRawPath.keys) {
      knownFiles.remove(path);
    }

    // Repair rows from scans that predate this field. The Rust stream only
    // returns new/modified files, so unchanged rows otherwise stay null and
    // folder grouping has to reconstruct the path from volume conventions.
    final expectedRelativeByPath = <String, String>{};
    for (final song in existingMap.values) {
      final expected = relativeFolderPathFor(scanRootPath, song.filePath);
      if (expected != null) expectedRelativeByPath[song.filePath] = expected;
    }
    final folderPathBackfill = folderPathBackfillFor(
      // CUE rows share a file path, so existingMap retains only one of them.
      // Repair every row, without re-inserting songs removed by scan filters.
      songs: existingSongs,
      expectedByFilePath: expectedRelativeByPath,
      excludedIds: filteredExistingSongs.map((song) => song.id).toSet(),
    );
    if (folderPathBackfill.isNotEmpty) {
      final writeStopwatch = Stopwatch()..start();
      await _songRepository.upsertScannedSongs(folderPathBackfill);
      baseline?.recordStage(
        'dbWrite',
        writeStopwatch.elapsed,
        items: folderPathBackfill.length,
      );
    }

    // 2. Stream scan batches from Rust
    int processed = 0;
    int metadataRequested = 0;
    int filesAccounted = 0;
    int totalFiles = 0;
    int initialSongCount = existingMap.length;
    bool initialProgressSent = false;
    final rustScanStopwatch = Stopwatch()..start();
    final rustToken = _scanCancellation;
    var rustWalkComplete = false;

    await for (final chunk in _scanRustWithBudget(
      rootPath: scanRootPath,
      knownFiles: knownFiles,
      filterNonMusicFilesAndFolders:
          scanPreferences.filterNonMusicFilesAndFolders,
      forceFullRescan: forceFull,
    )) {
      if (!_isAuthoritativeCurrent(authority) ||
          _isCancelled ||
          rustToken.isCancelled) {
        break;
      }
      if (chunk.isComplete) rustWalkComplete = true;

      // Walk-phase heartbeat: the directory walk is still running, so there
      // is no file total yet. filesWalked drives the "checking" counter.
      if (chunk.totalFiles == 0 && chunk.filesWalked > 0 && !chunk.isComplete) {
        yield ScanProgress(
          songsFound: initialSongCount,
          totalFiles: 0,
          filesProcessed: chunk.filesWalked,
          currentFolder: displayName,
          scanEngine: scanEngine,
          phase: 'Checking for changes',
          deletedSongs: deletedSongs,
          availableTracks: initialSongCount,
          stage: ScanStage.discovering,
          outcome: ScanOutcome.running,
          isComplete: false,
        );
        continue;
      }

      totalFiles = chunk.totalFiles;
      // Unchanged files (and deletions) are accounted for up front, so the
      // bar reflects checked files instead of only re-read ones.
      filesAccounted = chunk.filesProcessed;

      if (!initialProgressSent) {
        // Deletions are collected here and applied only after the walk
        // finishes: an interrupted or failed scan must never leave the
        // folder emptied (files are re-verified by the next scan).
        deletedPaths.addAll(chunk.deletedPaths);
        initialSongCount = existingMap.length - chunk.deletedPaths.length;
        initialProgressSent = true;
      }

      SongEntity? lastProcessed;
      metadataRequested += chunk.newOrModified.length;
      if (chunk.newOrModified.isNotEmpty) {
        final batch = <SongEntity>[];
        final migratedRows = <SongEntity>[];
        final idsToDelete = <int>[];

        for (final metadata in chunk.newOrModified) {
          final safRows = safRowsByRawPath[metadata.path];
          if (safRows != null) {
            final migrated = migrateSongPaths(
              songs: [...?rawRowsByPath[metadata.path], ...safRows],
              targetBySource: {
                for (final row in safRows) row.filePath: metadata.path,
              },
              relativeFolderPathByTarget: {
                metadata.path: ?relativeFolderPathFor(
                  scanRootPath,
                  metadata.path,
                ),
              },
            );
            migratedRows.addAll(migrated);
            for (final song in migrated) {
              if (song.startOffsetMs == null ||
                  !existingMap.containsKey(metadata.path)) {
                existingMap[metadata.path] = song;
              }
            }
          }
          final existing = existingMap[metadata.path];
          // The sidecar pass owns CUE rows. Don't overwrite one of them with
          // an unsplit song just to refresh metadata for the source file.
          if (existing?.startOffsetMs != null) continue;
          final artist = (metadata.artist?.trim().isNotEmpty ?? false)
              ? metadata.artist!.trim()
              : l10n.unknownArtist;
          final song = SongEntity()
            ..filePath = metadata.path
            ..title = (metadata.title?.trim().isNotEmpty ?? false)
                ? metadata.title!.trim()
                : _extractTitleFromFilename(metadata.path.split('/').last)
            ..artist = artist
            ..nativeArtists = metadata.artists
            ..album = (metadata.album?.trim().isNotEmpty ?? false)
                ? metadata.album!.trim()
                : l10n.unknownAlbum
            ..albumArtist = existing?.albumArtist ?? artist
            ..trackNumber = metadata.trackNumber ?? existing?.trackNumber ?? 0
            ..trackTotal = metadata.trackTotal
            ..discNumber = metadata.discNumber ?? existing?.discNumber ?? 1
            ..discTotal = metadata.discTotal
            ..durationMs = metadata.durationMs?.toInt() ?? 0
            ..fileType = metadata.format.toUpperCase()
            ..dateAdded = existing?.dateAdded ?? DateTime.now()
            ..lastModified = DateTime.fromMillisecondsSinceEpoch(
              metadata.lastModified,
            )
            ..folderUri = folderUri
            ..relativeFolderPath = relativeFolderPathFor(
              scanRootPath,
              metadata.path,
            )
            ..fileSize = metadata.fileSize.toInt()
            ..albumArtPath = _carriedArtworkPath(
              existing,
              lastModified: DateTime.fromMillisecondsSinceEpoch(
                metadata.lastModified,
              ),
              fileSize: metadata.fileSize.toInt(),
            )
            ..artworkSourceKind = _carriedArtworkSourceKind(
              existing,
              lastModified: DateTime.fromMillisecondsSinceEpoch(
                metadata.lastModified,
              ),
              fileSize: metadata.fileSize.toInt(),
            )
            ..artworkSourceFingerprint = _carriedArtworkSourceFingerprint(
              existing,
              lastModified: DateTime.fromMillisecondsSinceEpoch(
                metadata.lastModified,
              ),
              fileSize: metadata.fileSize.toInt(),
            )
            ..bitrate = AudioMetadataUtils.normalizeStoredBitrateKbps(
              metadata.bitrate,
              sampleRate: metadata.sampleRate,
              bitDepth: metadata.bitDepth,
            )
            ..bitDepth = metadata.bitDepth
            ..sampleRate = metadata.sampleRate
            ..replaygainTrackGain = metadata.replaygainTrackGain
            ..replaygainTrackPeak = metadata.replaygainTrackPeak
            ..replaygainAlbumGain = metadata.replaygainAlbumGain
            ..replaygainAlbumPeak = metadata.replaygainAlbumPeak;

          MetadataMergePolicy.markVerifiedAll(song);
          if (existing != null) {
            song.id = existing.id;
            _preserveArtistTagsAndLocalEdits(song, existing);
            modifiedSongs++;
          } else {
            newSongs++;
          }

          if (_shouldIgnoreDiscoveredTrack(
            fileSizeBytes: metadata.fileSize.toInt(),
            durationMs: song.durationMs,
            scanPreferences: scanPreferences,
          )) {
            if (existing != null) {
              idsToDelete.add(existing.id);
            }
            continue;
          }

          batch.add(song);
          newOrModifiedFingerprints[metadata.path] = metadata.lastModified;
        }

        if (migratedRows.isNotEmpty) {
          final writeStopwatch = Stopwatch()..start();
          await _songRepository.upsertScannedSongs(migratedRows);
          baseline?.recordStage(
            'dbWrite',
            writeStopwatch.elapsed,
            items: migratedRows.length,
          );
        }
        if (idsToDelete.isNotEmpty) {
          final deleteStopwatch = Stopwatch()..start();
          await _songRepository.deleteSongsByIds(idsToDelete);
          baseline?.recordStage(
            'dbWrite',
            deleteStopwatch.elapsed,
            items: idsToDelete.length,
          );
        }
        deletedSongs += idsToDelete.length;

        if (batch.isNotEmpty) {
          final writeStopwatch = Stopwatch()..start();
          await _songRepository.upsertScannedSongs(batch);
          baseline?.recordStage(
            'dbWrite',
            writeStopwatch.elapsed,
            items: batch.length,
          );
          baseline?.markBatchCommitted(batch.length);
          preloadCandidatePaths.addAll(batch.map((song) => song.filePath));
        }
        processed += batch.length;
        lastProcessed = batch.isNotEmpty ? batch.last : null;
      }

      yield ScanProgress(
        songsFound: initialSongCount + processed,
        totalFiles: totalFiles,
        filesProcessed: filesAccounted,
        currentFile: lastProcessed?.title,
        currentFolder: displayName,
        scanEngine: scanEngine,
        phase: 'Reading metadata',
        newSongs: newSongs,
        modifiedSongs: modifiedSongs,
        deletedSongs: deletedSongs,
        availableTracks: initialSongCount + processed,
        stage: ScanStage.readingMetadata,
        outcome: ScanOutcome.running,
        isComplete: false,
      );
    }
    _logScanTiming(displayName, 'Rust scan stream', rustScanStopwatch.elapsed);
    // Rust performs discovery and metadata extraction in one pass, so this
    // stage is their combined cost unless a future stream split exposes both.
    baseline?.recordStage(
      'discovery',
      rustScanStopwatch.elapsed,
      items: totalFiles,
    );

    // Stopped mid-scan: skip deletions, sidecars, playlist/cache sync and the
    // detached preload, so a cancelled scan can't keep mutating state.
    if (_isCancelled || rustToken.isCancelled) return;

    // Apply deletions only when the backend marked the walk authoritative as
    // well as the stream finishing cleanly. An incomplete walk can hide files
    // behind unreadable directories, so deleting would be unsafe.
    if (!rustWalkComplete) {
      baseline?.setOutcome('incomplete');
      devLog(
        'Rust walk for $displayName was incomplete; skipped deletions '
        '($deletedPaths.length candidates ignored)',
      );
    }
    if (rustWalkComplete &&
        _isAuthoritativeCurrent(authority) &&
        deletedPaths.isNotEmpty) {
      final idsToDelete = [
        for (final path in deletedPaths.toSet())
          for (final song in rawRowsByPath[path] ?? const <SongEntity>[])
            song.id,
      ];
      if (idsToDelete.isNotEmpty) {
        final deleteStopwatch = Stopwatch()..start();
        await _songRepository.deleteSongsByIds(idsToDelete);
        baseline?.recordStage(
          'dbWrite',
          deleteStopwatch.elapsed,
          items: idsToDelete.length,
        );
        deletedSongs += idsToDelete.length;
      }
    }

    final finalCount = await _songRepository.countSongsInFolder(folderUri);
    await _folderRepository.updateFolderScanInfo(folderUri, finalCount);
    if (rustWalkComplete && _isAuthoritativeCurrent(authority)) {
      authority?.markAuthoritative();
    }
    baseline
      ?..setCounter('discovered', totalFiles)
      ..setCounter('existingTracks', existingSongs.length)
      ..setCounter('inserted', newSongs)
      ..setCounter('modified', modifiedSongs)
      ..setCounter('deleted', deletedSongs)
      ..setCounter('metadataRequested', metadataRequested);

    _logScanTiming(displayName, 'Rust scan total', totalStopwatch.elapsed);

    // The scan itself is done. Anything left (CUE/log sidecars, playlist and
    // fingerprint caches, the optional preload) is bookkeeping the UI should
    // not have to wait on, so announce the "finishing up" state and then run
    // it as one detached task before reporting completion.
    yield ScanProgress(
      songsFound: finalCount,
      totalFiles: totalFiles,
      filesProcessed: totalFiles,
      currentFolder: displayName,
      scanEngine: scanEngine,
      newSongs: newSongs,
      modifiedSongs: modifiedSongs,
      deletedSongs: deletedSongs,
      availableTracks: finalCount,
      phase: 'Finishing up',
      stage: ScanStage.finalizing,
      isComplete: false,
    );

    final finalization = _runDetachedScanTask(
      displayName,
      'scan finalization',
      () async {
        if (_isCancelled) return;

        // Post-process CUE and log files (single walk, both collected in one pass)
        if (!_isCancelled) {
          final sidecarStopwatch = Stopwatch()..start();
          final (:cueMap, :logMap) = await _parseCueAndLogFilesRust(
            scanRootPath,
          );
          _logScanTiming(
            displayName,
            'Rust CUE/log parse',
            sidecarStopwatch.elapsed,
          );
          baseline?.recordStage(
            'sidecar',
            sidecarStopwatch.elapsed,
            items: cueMap.length + logMap.length,
          );

          if (cueMap.isNotEmpty || logMap.isNotEmpty) {
            final dbLoadStopwatch = Stopwatch()..start();
            final sidecarPaths = <String>{...cueMap.keys, ...logMap.keys};
            final existingSongsAfterScan = await _songRepository
                .getSongEntitiesByFilePaths(sidecarPaths);
            baseline?.recordStage(
              'dbLookup',
              dbLoadStopwatch.elapsed,
              items: existingSongsAfterScan.length,
            );
            // Separate raw entities from CUE tracks — the old collapsible map
            // (keyed only by filePath) lost raw entities when CUE tracks shared
            // the same path, causing raw entities to survive alongside CUE tracks.
            final rawEntitiesByPath = <String, SongEntity>{};
            final logExistingByPath = <String, SongEntity>{};
            for (var s in existingSongsAfterScan) {
              if (s.startOffsetMs == null) {
                rawEntitiesByPath[s.filePath] = s;
              }
              logExistingByPath[s.filePath] = s;
            }

            // Process CUE files
            for (final entry in cueMap.entries) {
              final audioPath = entry.key;
              final cueSheet = entry.value;

              // Skip if audio file unchanged since last scan and CUE tracks
              // already exist in DB — avoids redundant re-parsing.
              final cachedTs = cachedFingerprints?[audioPath];
              if (cachedTs != null) {
                final existingCueCount = existingSongsAfterScan
                    .where(
                      (s) => s.filePath == audioPath && s.startOffsetMs != null,
                    )
                    .length;
                if (existingCueCount > 0) {
                  try {
                    final stat = FileStat.statSync(audioPath);
                    if (stat.type != FileSystemEntityType.notFound &&
                        stat.modified.millisecondsSinceEpoch == cachedTs) {
                      continue;
                    }
                  } catch (_) {}
                }
              }

              final rawEntity = rawEntitiesByPath[audioPath];

              // Re-fetch existing CUE tracks for this path to preserve IDs
              final cueExistingMap = <String, SongEntity>{};
              final cueTracksInDb = existingSongsAfterScan.where(
                (s) => s.filePath == audioPath && s.startOffsetMs != null,
              );
              for (final s in cueTracksInDb) {
                cueExistingMap['${s.filePath}#${s.startOffsetMs}'] = s;
              }

              // Build fallback metadata — prefer raw entity (fresh audio tags),
              // then fall back to existing CUE tracks (preserve across rescans
              // when the raw entity was already deleted).
              SongEntity? fallbackSource = rawEntity;
              fallbackSource ??= cueTracksInDb.isNotEmpty
                  ? cueTracksInDb.first
                  : null;
              final AudioFileInfo? fallbackMeta = fallbackSource != null
                  ? AudioFileInfo(
                      uri: audioPath,
                      name: audioPath.split('/').last,
                      size: fallbackSource.fileSize ?? 0,
                      lastModified:
                          fallbackSource.lastModified?.millisecondsSinceEpoch ??
                          0,
                      extension: audioPath.split('.').last,
                      title: fallbackSource.title,
                      artist: fallbackSource.artist,
                      album: fallbackSource.album,
                      albumArtist: fallbackSource.albumArtist,
                      trackNumber: fallbackSource.trackNumber,
                      trackTotal: fallbackSource.trackTotal,
                      discNumber: fallbackSource.discNumber,
                      discTotal: fallbackSource.discTotal,
                      duration: fallbackSource.durationMs,
                      albumArtPath: fallbackSource.albumArtPath,
                      bitrate: fallbackSource.bitrate?.toString(),
                      bitDepth: fallbackSource.bitDepth,
                      sampleRate: fallbackSource.sampleRate,
                    )
                  : null;

              final ripLog = logMap[audioPath];
              final lastModified =
                  rawEntity?.lastModified ??
                  fallbackSource?.lastModified ??
                  DateTime.fromMillisecondsSinceEpoch(
                    DateTime.now().millisecondsSinceEpoch,
                  );

              final entities = _buildCueTrackEntities(
                audioUri: audioPath,
                cueSheet: cueSheet,
                meta: fallbackMeta,
                rawTrack: rawEntity,
                folderUri: folderUri,
                existingMap: cueExistingMap,
                ripLog: ripLog,
                lastModified: lastModified,
                relativeFolderPath:
                    fallbackSource?.relativeFolderPath ??
                    relativeFolderPathFor(scanRootPath, audioPath),
              );

              if (entities.isNotEmpty) {
                final writeStopwatch = Stopwatch()..start();
                if (rawEntity != null) {
                  await _songRepository.replaceRawSongWithCueTracks(
                    rawEntity.id,
                    entities,
                  );
                } else {
                  await _songRepository.upsertScannedSongs(entities);
                }
                baseline?.recordStage(
                  'dbWrite',
                  writeStopwatch.elapsed,
                  items: entities.length,
                );
              } else if (rawEntity != null) {
                await _songRepository.deleteSongsByIds([rawEntity.id]);
              }
            }

            // Apply log metadata to raw audio files without CUE
            final logUpdates = <SongEntity>[];
            for (final entry in logMap.entries) {
              final audioPath = entry.key;
              if (cueMap.containsKey(audioPath)) continue;

              // Skip if audio file unchanged since last scan and already
              // has log metadata — avoids redundant re-parsing.
              final cachedTs = cachedFingerprints?[audioPath];
              final existing = logExistingByPath[audioPath];
              if (cachedTs != null &&
                  existing != null &&
                  existing.ripper != null) {
                try {
                  final stat = FileStat.statSync(audioPath);
                  if (stat.type != FileSystemEntityType.notFound &&
                      stat.modified.millisecondsSinceEpoch == cachedTs) {
                    continue;
                  }
                } catch (_) {}
              }

              if (existing == null) continue;
              existing.ripper = entry.value.ripper;
              existing.readMode = entry.value.readMode;
              existing.accurateRip = entry.value.accurateRipEnabled;
              logUpdates.add(existing);
            }
            if (logUpdates.isNotEmpty) {
              final writeStopwatch = Stopwatch()..start();
              await _songRepository.upsertScannedSongs(logUpdates);
              baseline?.recordStage(
                'dbWrite',
                writeStopwatch.elapsed,
                items: logUpdates.length,
              );
            }
          }
        }

        final playlistStopwatch = Stopwatch()..start();
        await _syncPlaylistSourcesForFolder(
          folderUri,
          scanPreferences,
          scanRootPath: scanRootPath,
        );
        _logScanTiming(
          displayName,
          'Rust playlist sync',
          playlistStopwatch.elapsed,
        );

        final fingerprintStopwatch = Stopwatch()..start();
        await _fingerprintCache.sync(
          folderUri,
          newOrModifiedFingerprints,
          deletedPaths,
        );
        _logScanTiming(
          displayName,
          'Rust fingerprint sync',
          fingerprintStopwatch.elapsed,
        );

        _logScanTiming(displayName, 'Rust scan total', totalStopwatch.elapsed);
      },
      trace: baseline,
    );
    _trackFinalization(folderUri, finalization);

    // Audio preload runs after finalization (CUE/log upserts must exist first)
    // but detached from the artwork wait, so cover resolution is not delayed
    // by the decode pass — which holds the artwork gate for its whole run.
    unawaited(
      _runDetachedScanTask(displayName, 'scan preload', () async {
        await finalization;
        // Re-read the pref at spawn time so a mid-scan toggle is honored
        // instead of using the snapshot captured at scan start.
        final currentPrefs = await _scanPreferencesService.getPreferences();
        if (_isCancelled) return;
        if (currentPrefs.preloadAudioData &&
            preloadCandidatePaths.isNotEmpty &&
            !_isCancelled) {
          // Read candidates back in bounded DB chunks instead of retaining a
          // full folder of SongEntity instances during the Rust walk.
          for (
            var start = 0;
            start < preloadCandidatePaths.length;
            start += 500
          ) {
            if (_isCancelled) break;
            final end = (start + 500).clamp(0, preloadCandidatePaths.length);
            final songs = await _songRepository.getSongEntitiesByFilePaths(
              preloadCandidatePaths.sublist(start, end),
            );
            if (songs.isNotEmpty) {
              await _preloadAudioData(songs);
            }
          }
        }
      }, trace: baseline),
    );
    baseline?.setOutcome('completed');
    final enriching = hasPendingBackgroundTasks;

    yield ScanProgress(
      songsFound: finalCount,
      totalFiles: totalFiles,
      filesProcessed: totalFiles,
      currentFolder: displayName,
      scanEngine: scanEngine,
      newSongs: newSongs,
      modifiedSongs: modifiedSongs,
      deletedSongs: deletedSongs,
      availableTracks: finalCount,
      backgroundTasksRunning: enriching,
      enrichmentRunning: enriching,
      stage: enriching ? ScanStage.enriching : ScanStage.completed,
      outcome: rustWalkComplete
          ? ScanOutcome.completed
          : ScanOutcome.completedWithErrors,
      issues: rustWalkComplete
          ? const []
          : [
              ScanIssue(
                kind: ScanIssueKind.incomplete,
                message: l10n.scanIssueIncomplete,
                folderName: displayName,
              ),
            ],
      isComplete: true,
    );
  }

  Stream<ScanProgress> scanAllFolders({
    ScanMode mode = ScanMode.quick,
    bool promptForMediaAccess = false,
  }) async* {
    _beginScanGeneration();
    final cancelToken = _scanCancellation;
    final totalStopwatch = Stopwatch()..start();
    final folders = List<FolderEntity>.from(
      await _folderRepository.getAllFolders(),
    );
    final scanPreferences = await _scanPreferencesService.getPreferences();
    if (scanPreferences.automaticDiscoveryEnabled &&
        !folders.any((folder) => isAutomaticLibraryFolderUri(folder.uri))) {
      folders.add(
        FolderEntity()
          ..uri = kAutomaticLibraryFolderUri
          ..displayName = l10n.automaticDiscovery
          ..dateAdded = DateTime.now(),
      );
    }
    final scanPlan = _deduplicateFoldersForScan(folders);
    if (scanPlan.isEmpty) return;

    final foldersTotal = scanPlan.length;

    // Scan all deduplicated folders concurrently, but publish one aggregated
    // progress event per folder update so the UI never bounces between
    // per-folder counters.
    final controller = StreamController<ScanProgress>();
    final folderStates = <String, FolderScanProgress>{};
    var completed = 0;
    Future<bool>? mediaAccess;
    String? aggScanEngine;
    String? lastPhase;
    ScanStage? lastStage;
    String? lastCurrentFile;

    int sumOf(int Function(FolderScanProgress) pick) =>
        folderStates.values.fold(0, (sum, state) => sum + pick(state));

    List<ScanIssue> collectIssues() => [
      for (final snapshot in folderStates.values)
        if (snapshot.issue != null) snapshot.issue!,
    ];

    bool anyEnrichment() =>
        hasPendingBackgroundTasks ||
        folderStates.values.any((state) => state.enrichmentRunning);

    void emitAggregate() {
      if (controller.isClosed) return;
      final snapshots = folderStates.values.toList(growable: false);
      var totalFiles = 0;
      var filesProcessed = 0;
      var songsFound = 0;
      var availableTracks = 0;
      for (final snapshot in snapshots) {
        totalFiles += snapshot.totalFiles;
        filesProcessed += snapshot.filesProcessed;
        songsFound += snapshot.songsFound;
        availableTracks += snapshot.availableTracks ?? snapshot.songsFound;
      }
      final enrichment = anyEnrichment();
      controller.add(
        ScanProgress(
          songsFound: songsFound,
          totalFiles: totalFiles,
          filesProcessed: filesProcessed,
          currentFile: lastCurrentFile,
          currentFolder: snapshots.length == 1
              ? snapshots.first.displayName
              : null,
          phase: lastPhase,
          scanEngine: aggScanEngine,
          newSongs: sumOf((s) => s.newSongs),
          modifiedSongs: sumOf((s) => s.modifiedSongs),
          deletedSongs: sumOf((s) => s.deletedSongs),
          foldersTotal: foldersTotal,
          foldersCompleted: completed,
          folders: snapshots,
          availableTracks: availableTracks,
          backgroundTasksRunning: enrichment,
          enrichmentRunning: enrichment,
          stage: lastStage,
          outcome: ScanOutcome.running,
          issues: collectIssues(),
          isComplete: false,
        ),
      );
    }

    var nextFolderIndex = 0;
    var activeWorkers = 0;

    Future<void> runWorker() async {
      activeWorkers++;
      try {
        while (true) {
          if (_isCancelled || cancelToken.isCancelled) break;
          if (nextFolderIndex >= scanPlan.length) break;
          final folder = scanPlan[nextFolderIndex++];
          try {
            await _scheduler.runFolderProducer<void>(
              priority: ExtractionPriority.foreground,
              token: cancelToken,
              task: () async {
                final done = Completer<void>();
                late final StreamSubscription<ScanProgress> subscription;
                void completeOnce() {
                  if (!done.isCompleted) done.complete();
                }

                bool counted = false;
                void finishFolder() {
                  if (counted) return;
                  counted = true;
                  completed++;
                  final state = folderStates[folder.uri];
                  if (state != null && state.totalFiles > 0) {
                    folderStates[folder.uri] = FolderScanProgress(
                      displayName: state.displayName,
                      songsFound: state.songsFound,
                      totalFiles: state.totalFiles,
                      filesProcessed: state.totalFiles,
                      phase: state.phase,
                      newSongs: state.newSongs,
                      modifiedSongs: state.modifiedSongs,
                      deletedSongs: state.deletedSongs,
                      isComplete: true,
                      unavailable: state.unavailable,
                      unavailableMessage: state.unavailableMessage,
                      stage: state.stage,
                      outcome: state.outcome,
                      issue: state.issue,
                      availableTracks: state.availableTracks,
                      enrichmentRunning: state.enrichmentRunning,
                    );
                  }
                  emitAggregate();
                }

                void onCancel() {
                  unawaited(subscription.cancel());
                  finishFolder();
                  completeOnce();
                }

                subscription =
                    _scanFolderInternal(
                      folder.uri,
                      folder.displayName,
                      mode: mode,
                      requestMediaAccess: promptForMediaAccess
                          ? (sdkInt) =>
                                mediaAccess ??= _requestMediaAccess(sdkInt)
                          : null,
                    ).listen(
                      (progress) {
                        folderStates[folder.uri] = FolderScanProgress(
                          displayName: folder.displayName,
                          songsFound: progress.songsFound,
                          totalFiles: progress.totalFiles,
                          filesProcessed: progress.filesProcessed,
                          currentFile: progress.currentFile,
                          phase: progress.phase,
                          newSongs: progress.newSongs,
                          modifiedSongs: progress.modifiedSongs,
                          deletedSongs: progress.deletedSongs,
                          isComplete: progress.isComplete,
                          unavailable: progress.unavailable,
                          unavailableMessage: progress.unavailableMessage,
                          stage: progress.resolvedStage,
                          outcome: progress.resolvedOutcome,
                          issue: progress.primaryIssue,
                          availableTracks: progress.tracksAvailable,
                          enrichmentRunning: progress.isEnrichmentRunning,
                        );
                        aggScanEngine ??= progress.scanEngine;
                        lastPhase = progress.phase;
                        lastStage = progress.resolvedStage;
                        lastCurrentFile = progress.currentFile;
                        emitAggregate();
                      },
                      onDone: () {
                        finishFolder();
                        completeOnce();
                      },
                      onError: (e) {
                        if (!controller.isClosed) controller.addError(e);
                        finishFolder();
                        completeOnce();
                      },
                      cancelOnError: false,
                    );
                cancelToken.addListener(onCancel);
                try {
                  await done.future;
                } finally {
                  cancelToken.removeListener(onCancel);
                }
              },
            );
          } on ExtractionCancelledException {
            break;
          } on ExtractionQueueFullException {
            await Future<void>.delayed(const Duration(milliseconds: 50));
          } catch (e) {
            devLog('Folder scan failed for ${folder.displayName}: $e');
            completed++;
          }
        }
      } finally {
        activeWorkers--;
        if (activeWorkers == 0 && !controller.isClosed) {
          emitAggregate();
          await controller.close();
        }
      }
    }

    final workerCount = scanPlan.length < _scheduler.maxFolderProducers
        ? scanPlan.length
        : _scheduler.maxFolderProducers;
    for (var i = 0; i < workerCount; i++) {
      unawaited(runWorker());
    }

    yield* controller.stream;

    if (!_isCancelled) {
      final finalCount = await _songRepository.getSongCount();
      _logScanTiming('all folders', 'scan all total', totalStopwatch.elapsed);
      final issues = collectIssues();
      final unavailable = folderStates.values.any((state) => state.unavailable);
      final enrichment = anyEnrichment();
      yield ScanProgress(
        songsFound: finalCount,
        totalFiles: 0,
        scanEngine: aggScanEngine,
        newSongs: sumOf((s) => s.newSongs),
        modifiedSongs: sumOf((s) => s.modifiedSongs),
        deletedSongs: sumOf((s) => s.deletedSongs),
        foldersTotal: foldersTotal,
        foldersCompleted: foldersTotal,
        folders: folderStates.values.toList(growable: false),
        availableTracks: finalCount,
        backgroundTasksRunning: enrichment,
        enrichmentRunning: enrichment,
        stage: enrichment ? ScanStage.enriching : ScanStage.completed,
        outcome: issues.isEmpty && !unavailable
            ? ScanOutcome.completed
            : ScanOutcome.completedWithErrors,
        issues: issues,
        isComplete: true,
        unavailable: unavailable,
      );
    }
  }

  /// Efficiently check for externally deleted files across all folders.
  /// Only removes songs whose file paths no longer exist on disk.
  Future<void> refreshDeletions() async {
    final stopwatch = Stopwatch()..start();
    final scanPreferences = await _scanPreferencesService.getPreferences();
    if (scanPreferences.automaticDiscoveryEnabled) {
      try {
        await _refreshAutomaticDeletions(scanPreferences);
      } catch (e) {
        devLog('Automatic deletion refresh failed: $e');
      }
    }
    final folders = await _folderRepository.getAllFolders();
    if (folders.isEmpty) {
      _logScanTiming(
        'all folders',
        'deletion refresh total',
        stopwatch.elapsed,
      );
      return;
    }

    for (final folder in folders) {
      try {
        await _refreshDeletionsForFolder(
          folder.uri,
          folder.displayName,
          scanPreferences,
        );
      } catch (e) {
        devLog('Deletion refresh failed for ${folder.displayName}: $e');
      }
    }

    _logScanTiming('all folders', 'deletion refresh total', stopwatch.elapsed);
  }

  Future<int> _refreshAutomaticDeletions(
    LibraryScanPreferences scanPreferences,
  ) async {
    if (!_isAndroid) return 0;
    var granted = false;
    try {
      granted = await _permissionService.hasStoragePermission();
    } catch (_) {
      granted = false;
    }
    if (!granted) return 0;
    const folderUri = kAutomaticLibraryFolderUri;
    final rootKey = normalizeFolderIdentifier(folderUri);
    final authority = _scanAuthority.tryBegin(
      rootKey,
      owner: 'deletion-refresh-auto',
    );
    if (authority == null) return 0;
    _activeAuthorityTokens.add(authority);
    MediaStoreAudioScanSession? session;
    try {
      final existing = await _songRepository.getSongEntitiesByFolder(folderUri);
      if (existing.isEmpty) return 0;
      session = await _musicFolderService.startMediaStoreAudioScan(
        const <String>[],
      );
      final knownLocations = <String>{};
      var complete = true;
      var rootAccessible = true;
      while (true) {
        if (!_isAuthoritativeCurrent(authority)) return 0;
        final page = await session.nextPage(limit: _discoveryPageSize);
        complete = complete && page.complete;
        rootAccessible = rootAccessible && page.rootAccessible;
        for (final file in page.files) {
          knownLocations.add(file.uri);
          final path = file.filePath;
          if (path != null && path.isNotEmpty) {
            knownLocations.add(path);
          }
        }
        if (page.done) break;
      }
      if (!complete || !rootAccessible) return 0;
      final idsToDelete = [
        for (final song in existing)
          if (isAutomaticLibraryFolderUri(song.folderUri) &&
              isAutomaticPrunablePath(song.filePath) &&
              !knownLocations.contains(song.filePath) &&
              (song.mediaStoreUri == null ||
                  !knownLocations.contains(song.mediaStoreUri)))
            song.id,
      ];
      if (idsToDelete.isNotEmpty) {
        await _songRepository.deleteSongsByIds(idsToDelete);
      }
      return idsToDelete.length;
    } finally {
      await session?.close();
      _scanAuthority.finish(authority, authoritative: false);
      _activeAuthorityTokens.remove(authority);
    }
  }

  Future<int> _refreshDeletionsForFolder(
    String folderUri,
    String displayName,
    LibraryScanPreferences scanPreferences,
  ) async {
    final stopwatch = Stopwatch()..start();
    final rootKey = normalizeFolderIdentifier(folderUri);
    final authority = _scanAuthority.tryBegin(
      rootKey,
      owner: 'deletion-refresh',
    );
    if (authority == null) {
      devLog('Skipping deletion refresh for $displayName: scan in progress');
      return 0;
    }
    _activeAuthorityTokens.add(authority);
    try {
      final existingSongs = await _songRepository.getSongEntitiesByFolder(
        folderUri,
      );
      if (existingSongs.isEmpty) return 0;

      final hasContentUris = existingSongs.any(
        (s) => s.filePath.startsWith('content://'),
      );

      // Scoped storage: the SAF tree is authoritative. Raw-path rows are legacy
      // entries awaiting migration by the next scan; keep them rather than
      // judging them through MediaStore, which may not index their files.
      var scopedTreeWalk = false;
      if (_isAndroid) {
        final storageInfo = await _musicFolderService.resolveStorageInfo(
          folderUri,
        );
        scopedTreeWalk = storageInfo.requiresSafTreeWalk;
      }

      List<String> deletedPaths;

      if (hasContentUris || scopedTreeWalk) {
        deletedPaths = await _checkDeletedPathsSaf(
          folderUri,
          existingSongs,
          scanPreferences,
          authority: authority,
        );
      } else if (_isAndroid) {
        final resolvedScanRoot = await _musicFolderService
            .resolveFilesystemPath(folderUri);
        if (resolvedScanRoot != null && resolvedScanRoot.isNotEmpty) {
          deletedPaths = await _checkDeletedPathsRust(
            resolvedScanRoot,
            existingSongs,
            scanPreferences,
          );
        } else {
          devLog(
            'Skipping deletion check for $displayName: '
            'cannot resolve filesystem path',
          );
          return 0;
        }
      } else {
        deletedPaths = await _checkDeletedPathsRust(
          folderUri,
          existingSongs,
          scanPreferences,
        );
      }

      if (!_isAuthoritativeCurrent(authority)) return 0;
      final missingPaths = deletedPaths.toSet();
      final idsToDelete = [
        for (final song in existingSongs)
          if (missingPaths.contains(song.filePath)) song.id,
      ];
      if (idsToDelete.isNotEmpty) {
        await _songRepository.deleteSongsByIds(idsToDelete);
        devLog('Deleted ${idsToDelete.length} missing songs from $displayName');
      }

      // Update folder stats
      final finalCount = await _songRepository.countSongsInFolder(folderUri);
      await _folderRepository.updateFolderScanInfo(folderUri, finalCount);

      _logScanTiming(
        displayName,
        'deletion refresh (${idsToDelete.length} removed)',
        stopwatch.elapsed,
      );

      return idsToDelete.length;
    } finally {
      _scanAuthority.finish(authority, authoritative: false);
      _activeAuthorityTokens.remove(authority);
    }
  }

  Future<List<String>> _checkDeletedPathsSaf(
    String folderUri,
    List<SongEntity> existingSongs,
    LibraryScanPreferences scanPreferences, {
    ScanToken? authority,
  }) async {
    final candidates = <String>{
      for (final song in existingSongs)
        if (_isDocumentInTree(song.filePath, folderUri)) song.filePath,
    };
    if (candidates.isEmpty) return [];

    SafAudioScanSession? session;
    try {
      session = await _musicFolderService.startSafAudioScan(
        folderUri,
        filterNonMusicFilesAndFolders:
            scanPreferences.filterNonMusicFilesAndFolders,
      );
      var rootAccessible = true;
      var complete = true;
      while (true) {
        if (!_isAuthoritativeCurrent(authority)) return [];
        final page = await session.nextPage(limit: _discoveryPageSize);
        rootAccessible = rootAccessible && page.rootAccessible;
        complete = complete && page.complete;
        for (final file in page.files) {
          if (!_isDocumentInTree(file.uri, folderUri)) {
            return [];
          }
          candidates.remove(file.uri);
        }
        if (page.done) break;
      }
      if (!rootAccessible || !complete || !_isAuthoritativeCurrent(authority)) {
        // Never interpret an unavailable or partial walk as a mass deletion.
        devLog(
          'Skipping SAF deletion check for $folderUri: '
          'rootAccessible=$rootAccessible complete=$complete',
        );
        return [];
      }
      return candidates.toList();
    } catch (e) {
      devLog('SAF deletion check failed for $folderUri: $e');
      return [];
    } finally {
      try {
        await session?.close();
      } catch (_) {}
    }
  }

  Future<List<String>> _checkDeletedPathsRust(
    String rootPath,
    List<SongEntity> existingSongs,
    LibraryScanPreferences scanPreferences,
  ) async {
    final knownFiles = <String, int>{};
    for (final song in existingSongs) {
      // SAF-keyed rows live in a URI space the Rust walker cannot see;
      // handing them over would mark every one of them as deleted.
      if (song.filePath.startsWith('content://')) {
        continue;
      }
      if (song.lastModified != null) {
        knownFiles[song.filePath] = song.lastModified!.millisecondsSinceEpoch;
      }
    }

    final stopwatch = Stopwatch()..start();
    final result = await _scheduler
        .run<List<String>>(
          type: ExtractionWorkType.rustScan,
          priority: ExtractionPriority.maintenance,
          token: _scanCancellation,
          cost: 1,
          task: (permit) async {
            permit.throwIfCancelled();
            final deleted = await checkDeletedPaths(
              rootPath: rootPath,
              knownFiles: knownFiles,
              scanOptions: ScanOptions(
                filterNonMusicFilesAndFolders:
                    scanPreferences.filterNonMusicFilesAndFolders,
                forceFullRescan: false,
                maxWorkers: 1,
              ),
            );
            permit.throwIfCancelled();
            return deleted;
          },
        )
        .catchError((Object error) {
          if (error is ExtractionCancelledException ||
              error is ExtractionQueueFullException) {
            return <String>[];
          }
          throw error;
        });
    if (Uac2PreferencesService.isDeveloperModeEnabledSync) {
      devLog(
        '[LibraryScanner] Rust deletion check (${knownFiles.length} known): '
        '${stopwatch.elapsed.inMilliseconds}ms, ${result.length} deleted',
      );
    }
    return result;
  }

  List<FolderEntity> _deduplicateFoldersForScan(List<FolderEntity> folders) {
    final sortedFolders = List<FolderEntity>.from(folders)
      ..sort((a, b) {
        final normalizedA = normalizeFolderIdentifier(a.uri);
        final normalizedB = normalizeFolderIdentifier(b.uri);
        final lengthCompare = normalizedA.length.compareTo(normalizedB.length);
        if (lengthCompare != 0) {
          return lengthCompare;
        }
        return normalizedA.compareTo(normalizedB);
      });

    final scheduledRoots = <String>{};
    final scanPlan = <FolderEntity>[];

    for (final folder in sortedFolders) {
      final normalized = normalizeFolderIdentifier(folder.uri);
      final overlapsExisting = scheduledRoots.any(
        (root) =>
            isSameOrDescendantFolder(normalized, root) ||
            isSameOrDescendantFolder(root, normalized),
      );
      if (overlapsExisting) {
        devLog(
          'Skipping overlapping scan root ${folder.displayName} (${folder.uri})',
        );
        continue;
      }
      scheduledRoots.add(normalized);
      scanPlan.add(folder);
    }

    return scanPlan;
  }

  String _extractTitleFromFilename(String filename) {
    final dotIndex = filename.lastIndexOf('.');
    String name = dotIndex > 0 ? filename.substring(0, dotIndex) : filename;
    name = name.replaceFirst(RegExp(r'^\d{1,3}[\s._-]+'), '');
    name = name.replaceAll('_', ' ');
    return name.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Extensions MediaMetadataRetriever cannot reliably decode (WavPack:
  /// never, on any device; DSD: most OEM builds). Rows of these types get a
  /// second chance through the Rust parsers.
  static const _rustFallbackExtensions = {'wv', 'dsf', 'dff'};

  /// Decides whether a retriever result warrants a Rust parser retry.
  ///
  /// WavPack/DSD always retry. Other formats retry when the retriever could
  /// not establish the core stream layout (missing sample rate or duration) —
  /// OEM extractors have been seen failing on hi-res FLAC (HiOS, 192 kHz)
  /// while reporting the container bitrate. Missing bit depth alone is normal
  /// for lossy codecs and must not trigger a parse. Pure; unit-tested.
  static bool shouldRustRetryMetadata({
    required String extension,
    required bool hasMetadata,
    required bool hasSampleRate,
    required bool hasDuration,
  }) {
    if (_rustFallbackExtensions.contains(extension)) return true;
    return !hasMetadata || !hasSampleRate || !hasDuration;
  }

  /// Upper bound for staging a SAF document just to read its tags (256 MB).
  /// Larger files stay sparse in the SAF tier; playback staging is unaffected.
  static const _metadataStagingMaxBytes = 256 * 1024 * 1024;

  Future<List<AudioFileInfo>?> _fetchMetadataChunk(
    List<String> chunkUris, {
    Map<String, String>? rawPathByUri,
    Map<String, MetadataPlan>? plansByUri,
    ExtractionPriority priority = ExtractionPriority.enrichment,
    ExtractionCancellationToken? token,
  }) async {
    final cancellationToken = token ?? _scanCancellation;
    if (_isCancelled || cancellationToken.isCancelled) return null;
    Future<List<AudioFileInfo>> fetchProbe(
      List<String> uris, {
      bool technicalOnly = false,
    }) {
      return _metadataProbe.fetch(
        uris,
        technicalOnly: technicalOnly,
        priority: priority,
        token: cancellationToken,
      );
    }

    if (plansByUri == null) {
      try {
        final metadataList = await fetchProbe(chunkUris);
        if (_isCancelled || cancellationToken.isCancelled) return null;
        return await _fillRustMetadataFallback(
          metadataList,
          chunkUris,
          rawPathByUri: rawPathByUri,
          plansByUri: {
            for (final uri in chunkUris)
              uri: MetadataPlanner.fullExtractionFor(_extensionOfUri(uri)),
          },
          priority: priority,
          token: cancellationToken,
        );
      } on ExtractionCancelledException {
        return null;
      } catch (e) {
        if (_isCancelled || cancellationToken.isCancelled) return null;
        devLog('Error fetching metadata chunk (${chunkUris.length} files): $e');
        return null;
      }
    }

    try {
      final result = <AudioFileInfo>[];
      final rustOnlyUris = <String>[];
      final technicalUris = <String>[];
      final fullUris = <String>[];
      for (final uri in chunkUris) {
        final plan = plansByUri[uri];
        if (plan?.isRustExtraction == true) {
          rustOnlyUris.add(uri);
        } else if (plan?.technicalOnly == true) {
          technicalUris.add(uri);
        } else {
          fullUris.add(uri);
        }
      }

      for (final uri in rustOnlyUris) {
        if (_isCancelled || cancellationToken.isCancelled) break;
        final rawPath = rawPathByUri?[uri] ?? rawPathFromSafUri(uri);
        final rust = await extractRustMetadataForUri(
          uri,
          folderService: _musicFolderService,
          rawPath: rawPath,
          extensionHint: _extensionOfUri(uri),
          allowStaging: () => !_isCancelled && !cancellationToken.isCancelled,
          scheduler: _scheduler,
          token: cancellationToken,
          priority: priority,
        );
        if (_isCancelled || cancellationToken.isCancelled) break;
        if (rust != null) {
          result.add(mergeRustMetadata(null, uri, rust));
        } else {
          result.add(
            AudioFileInfo(
              uri: uri,
              name: '',
              size: 0,
              lastModified: 0,
              extension: _extensionOfUri(uri),
              metadataRead: false,
            ),
          );
        }
      }

      if (technicalUris.isNotEmpty) {
        try {
          final technicalMetadata = await fetchProbe(
            technicalUris,
            technicalOnly: true,
          );
          if (!_isCancelled && !cancellationToken.isCancelled) {
            result.addAll(
              await _fillRustMetadataFallback(
                technicalMetadata,
                technicalUris,
                rawPathByUri: rawPathByUri,
                plansByUri: plansByUri,
                priority: priority,
                token: cancellationToken,
              ),
            );
          }
        } on ExtractionCancelledException {
          // Callers suppress failure bookkeeping when the token is cancelled.
        } catch (e) {
          if (!_isCancelled && !cancellationToken.isCancelled) {
            devLog(
              'Error fetching technical metadata '
              '(${technicalUris.length} files): $e',
            );
          }
        }
      }
      if (fullUris.isNotEmpty) {
        try {
          final fullMetadata = await fetchProbe(fullUris);
          if (!_isCancelled && !cancellationToken.isCancelled) {
            result.addAll(
              await _fillRustMetadataFallback(
                fullMetadata,
                fullUris,
                rawPathByUri: rawPathByUri,
                plansByUri: plansByUri,
                priority: priority,
                token: cancellationToken,
              ),
            );
          }
        } on ExtractionCancelledException {
          // Cancelled work is discarded.
        } catch (e) {
          if (!_isCancelled && !cancellationToken.isCancelled) {
            devLog(
              'Error fetching full metadata (${fullUris.length} files): $e',
            );
          }
        }
      }
      if (_isCancelled || cancellationToken.isCancelled) return null;
      return result;
    } on ExtractionCancelledException {
      return null;
    } catch (e) {
      if (_isCancelled || cancellationToken.isCancelled) return null;
      devLog('Error fetching metadata chunk (${chunkUris.length} files): $e');
      return null;
    }
  }

  /// Read tags that Android's retriever omits, or retry incomplete stream
  /// metadata. Keep retriever results when the Rust read fails.
  Future<List<AudioFileInfo>> _fillRustMetadataFallback(
    List<AudioFileInfo> metadataList,
    List<String> chunkUris, {
    Map<String, String>? rawPathByUri,
    Map<String, MetadataPlan>? plansByUri,
    ExtractionPriority priority = ExtractionPriority.enrichment,
    ExtractionCancellationToken? token,
  }) async {
    if (chunkUris.isEmpty || !_isAndroid) return metadataList;
    final cancellationToken = token ?? _scanCancellation;

    final byUri = {for (final m in metadataList) m.uri: m};
    var changed = false;

    for (final uri in chunkUris) {
      if (_isCancelled || cancellationToken.isCancelled) break;

      final meta = byUri[uri];
      final rawPath = rawPathByUri?[uri];
      final extension = meta?.extension.isNotEmpty == true
          ? meta!.extension
          : _extensionOfUri(rawPath ?? uri);
      final plan = plansByUri?[uri];
      final technicalOnly = plan?.technicalOnly == true;
      final retrieverSolved =
          meta != null &&
          meta.metadataRead &&
          MetadataPlanner.isTechnicalMetadataSufficient(meta);
      final rustyFormat = _rustFallbackExtensions.contains(
        MetadataPlanner.normalizedExtension(extension),
      );

      if (technicalOnly) {
        // A targeted probe must stay targeted: only retry Rust when the
        // stream layout itself is still unsolved, never for optional totals
        // or multi-artist tags.
        if (retrieverSolved && !rustyFormat) continue;
      } else {
        final needsArtists =
            meta?.nativeArtists == null && supportsNativeArtistTags(extension);
        // Android commonly omits standalone Vorbis/MP4 total tags even when it
        // can read the stream. Check them with Rust during this metadata pass;
        // the version marker prevents repeating the backfill on unchanged rows.
        final needsTotals = meta?.trackTotal == null || meta?.discTotal == null;
        if (retrieverSolved && !needsTotals && !needsArtists && !rustyFormat) {
          continue;
        }
      }

      final rustMeta = await extractRustMetadataForUri(
        uri,
        folderService: _musicFolderService,
        rawPath: rawPath,
        extensionHint: extension,
        allowStaging: () => !_isCancelled && !cancellationToken.isCancelled,
        scheduler: _scheduler,
        token: cancellationToken,
        priority: priority,
      );
      if (_isCancelled || cancellationToken.isCancelled) break;
      if (rustMeta == null) continue;

      byUri[uri] = mergeRustMetadata(meta, uri, rustMeta);
      changed = true;
    }

    if (!changed) return metadataList;

    // Preserve the original order; append entries for URIs the retriever
    // never returned (defensive — Kotlin always emits a row per URI).
    final result = <AudioFileInfo>[];
    final seen = <String>{};
    for (final m in metadataList) {
      result.add(byUri[m.uri] ?? m);
      seen.add(m.uri);
    }
    for (final uri in chunkUris) {
      if (!seen.contains(uri) && byUri.containsKey(uri)) {
        result.add(byUri[uri]!);
      }
    }
    return result;
  }

  static String _extensionOfUri(String uri) {
    final path = rawPathFromFileUri(uri) ?? rawPathFromSafUri(uri) ?? uri;
    final dot = path.lastIndexOf('.');
    if (dot < 0 || dot == path.length - 1) return '';
    return path.substring(dot + 1).toLowerCase();
  }

  static Future<AudioFileMetadata?> extractRustMetadataForUri(
    String uri, {
    required MusicFolderService folderService,
    String? rawPath,
    String? extensionHint,
    bool Function()? allowStaging,
    ExtractionScheduler? scheduler,
    ExtractionCancellationToken? token,
    ExtractionPriority priority = ExtractionPriority.enrichment,
  }) async {
    final extractionScheduler = scheduler ?? ExtractionScheduler.instance;
    try {
      return await extractionScheduler.run<AudioFileMetadata?>(
        type: ExtractionWorkType.rustMetadata,
        priority: priority,
        token: token,
        task: (permit) async {
          permit.throwIfCancelled();
          Future<AudioFileMetadata?> readMetadata(String path) async {
            permit.throwIfCancelled();
            try {
              final metadata = await extractFileMetadata(path: path);
              permit.throwIfCancelled();
              return metadata;
            } on ExtractionCancelledException {
              rethrow;
            } catch (e) {
              devLog('Rust metadata fallback failed for $uri: $e');
              return null;
            }
          }

          final directPath =
              rawPathFromFileUri(uri) ?? rawPath ?? rawPathFromSafUri(uri);
          if (directPath != null) {
            final metadata = await readMetadata(directPath);
            if (metadata != null) return metadata;
          }
          if (!uri.startsWith('content://') || allowStaging?.call() == false) {
            return null;
          }
          // A derived path can be valid but unreadable under scoped storage.
          // The document grant still lets Android copy the original bytes to
          // the cache. Staging and extraction share one permit so waiting for
          // the staging slot cannot deadlock with the extraction permit.
          final stagedPath = await folderService.cacheUriForPlayback(
            uri,
            extensionHint: extensionHint ?? _extensionOfUri(uri),
            maxSizeBytes: _metadataStagingMaxBytes,
          );
          permit.throwIfCancelled();
          return stagedPath == null ? null : await readMetadata(stagedPath);
        },
      );
    } on ExtractionCancelledException {
      return null;
    } on ExtractionQueueFullException {
      return null;
    }
  }

  static AudioFileInfo mergeRustMetadata(
    AudioFileInfo? base,
    String uri,
    AudioFileMetadata rust,
  ) {
    return AudioFileInfo(
      uri: uri,
      name: base?.name ?? '',
      size: base?.size ?? rust.fileSize.toInt(),
      lastModified: base?.lastModified ?? rust.lastModified.toInt(),
      mimeType: base?.mimeType,
      extension: base?.extension ?? rust.format,
      title: base?.title ?? rust.title,
      artist: rust.artists.length > 1
          ? rust.artist
          : base?.artist ?? rust.artist,
      nativeArtists: rust.artists,
      album: base?.album ?? rust.album,
      albumArtist: base?.albumArtist,
      trackNumber: base?.trackNumber ?? rust.trackNumber,
      trackTotal: base?.trackTotal ?? rust.trackTotal,
      discNumber: base?.discNumber ?? rust.discNumber,
      discTotal: base?.discTotal ?? rust.discTotal,
      genre: base?.genre ?? rust.genre,
      duration: _positiveOrNull(base?.duration) ?? rust.durationMs?.toInt(),
      albumArtPath: base?.albumArtPath,
      // Call sites parse this as bits-per-second (retriever convention);
      // the Rust parsers report bits-per-second too.
      bitrate:
          _positiveBitrateString(base?.bitrate) ??
          (rust.bitrate != null && rust.bitrate! > 0
              ? rust.bitrate.toString()
              : null),
      // Lofty reports plain-u32 rates for MP4, where a failed ALAC cookie
      // parse yields 0 — treat that as unsolved rather than "0 kHz".
      bitDepth:
          _positiveOrNull(base?.bitDepth) ?? _positiveOrNull(rust.bitDepth),
      sampleRate:
          _positiveOrNull(base?.sampleRate) ?? _positiveOrNull(rust.sampleRate),
      filePath: base?.filePath,
      year: base?.year ?? rust.year,
      dateAdded: base?.dateAdded,
      relativeFolderPath: base?.relativeFolderPath,
      metadataRead: true,
    );
  }

  static int? _positiveOrNull(int? value) =>
      value != null && value > 0 ? value : null;

  static String? _positiveBitrateString(String? value) {
    final parsed = int.tryParse(value ?? '');
    return parsed != null && parsed > 0 ? value : null;
  }

  Future<void> _runDetachedScanTask(
    String displayName,
    String label,
    Future<void> Function() task, {
    ScanBaselineTrace? trace,
  }) {
    trace?.backgroundStarted(label);
    _pendingDetachedScanTasks++;
    final future = () async {
      final stopwatch = Stopwatch()..start();
      var failed = false;
      try {
        await task();
      } on ExtractionCancelledException {
        // Cancellation is an expected outcome, not a background failure.
      } catch (e) {
        failed = true;
        devLog('[LibraryScanner] $label failed for $displayName: $e');
      } finally {
        _pendingDetachedScanTasks = (_pendingDetachedScanTasks - 1).clamp(
          0,
          1 << 30,
        );
        _logScanTiming(displayName, label, stopwatch.elapsed);
        trace?.backgroundFinished(label, stopwatch.elapsed, failed: failed);
      }
    }();
    unawaited(future);
    return future;
  }

  void _logScanTiming(String displayName, String label, Duration elapsed) {
    if (!Uac2PreferencesService.isDeveloperModeEnabledSync) return;
    devLog('[LibraryScanner] $displayName $label: ${elapsed.inMilliseconds}ms');
  }

  void _logScanBaseline(ScanBaselineTrace trace) {
    if (!Uac2PreferencesService.isDeveloperModeEnabledSync) return;
    devLog('[LibraryScanner][baseline] ${jsonEncode(trace.toJson())}');
  }

  /// Queues newly scanned songs onto the shared auto preload pass.
  Future<void> _preloadAudioData(List<SongEntity> songs) async {
    await AudioPreloadService.instance.enqueueAutoPreload(songs);
  }

  /// Runs the Rust scan stream under the shared extraction budget. The Rust
  /// walk/extraction pool receives the scheduler's granted worker count, and
  /// cancellation drops the stream (which stops the Rust sink) while keeping
  /// the scheduler permit until the native stream settles.
  Stream<ScanChunk> _scanRustWithBudget({
    required String rootPath,
    required Map<String, int> knownFiles,
    required bool filterNonMusicFilesAndFolders,
    required bool forceFullRescan,
  }) {
    final controller = StreamController<ScanChunk>();
    final token = _scanCancellation;
    StreamSubscription<ScanChunk>? subscription;
    Completer<void>? streamDone;

    final job = _scheduler.run<void>(
      type: ExtractionWorkType.rustScan,
      priority: ExtractionPriority.foreground,
      token: token,
      cost: 2,
      onCancel: (permit) {
        final sub = subscription;
        if (sub != null) {
          unawaited(sub.cancel());
        }
        final done = streamDone;
        if (done != null && !done.isCompleted) {
          // Complete normally; the task observes the cancelled permit after
          // awaiting `done` so no unhandled error is created here.
          done.complete();
        }
      },
      task: (permit) async {
        permit.throwIfCancelled();
        final done = Completer<void>();
        streamDone = done;
        final sub =
            scanMusicLibrary(
              rootPath: rootPath,
              knownFiles: knownFiles,
              scanOptions: ScanOptions(
                filterNonMusicFilesAndFolders: filterNonMusicFilesAndFolders,
                forceFullRescan: forceFullRescan,
                maxWorkers: permit.workers,
              ),
            ).listen(
              (chunk) {
                if (permit.isCancelled) return;
                if (!controller.isClosed) controller.add(chunk);
              },
              onError: (Object error, StackTrace stackTrace) {
                if (!controller.isClosed)
                  controller.addError(error, stackTrace);
                if (!done.isCompleted) done.complete();
              },
              onDone: () {
                if (!done.isCompleted) done.complete();
              },
              cancelOnError: false,
            );
        subscription = sub;
        if (permit.isCancelled) {
          await sub.cancel();
          if (!done.isCompleted) {
            done.complete();
          }
        }
        await done.future;
        permit.throwIfCancelled();
      },
    );

    unawaited(
      job.then(
        (_) {
          if (!controller.isClosed) {
            unawaited(controller.close());
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!controller.isClosed) {
            if (error is! ExtractionCancelledException) {
              controller.addError(error, stackTrace);
            }
            unawaited(controller.close());
          }
        },
      ),
    );
    return controller.stream;
  }

  AudioFileInfo _audioInfoFromNonAudioMap(Map<String, dynamic> map) {
    final path = map['filePath'] as String?;
    return AudioFileInfo(
      uri: path ?? '',
      filePath: path,
      name: map['name'] as String? ?? '',
      size: (map['size'] as num?)?.toInt() ?? 0,
      lastModified: (map['lastModified'] as num?)?.toInt() ?? 0,
      extension: map['extension'] as String? ?? '',
    );
  }

  int _recommendedMetadataBatchSize(int pendingFiles) {
    // Keep Isar write batches bounded on constrained devices while avoiding
    // transport overhead on ordinary internal storage.
    if (_scheduler.profile.lowRam) return 25;
    if (_scheduler.baseBudget <= 2) return 50;
    return 100;
  }

  Future<List<SongEntity>> _purgeExistingSongsFilteredByRules(
    List<SongEntity> existingSongs,
    LibraryScanPreferences scanPreferences,
  ) async {
    final filtered = existingSongs
        .where((song) => _shouldIgnoreStoredSong(song, scanPreferences))
        .toList();

    final ids = filtered.map((song) => song.id).toList();
    if (ids.isNotEmpty) {
      await _songRepository.deleteSongsByIds(ids);
    }

    return filtered;
  }

  bool _shouldIgnoreStoredSong(
    SongEntity song,
    LibraryScanPreferences scanPreferences,
  ) {
    return _shouldIgnoreDiscoveredTrack(
      fileSizeBytes: song.fileSize,
      durationMs: song.durationMs,
      scanPreferences: scanPreferences,
    );
  }

  bool _shouldIgnoreDiscoveredTrack({
    required int? fileSizeBytes,
    required int? durationMs,
    required LibraryScanPreferences scanPreferences,
  }) {
    if (scanPreferences.ignoreTracksSmallerThan500Kb &&
        fileSizeBytes != null &&
        fileSizeBytes > 0 &&
        fileSizeBytes < kIgnoredTrackMinSizeBytes) {
      return true;
    }

    if (scanPreferences.ignoreTracksShorterThan60Seconds &&
        durationMs != null &&
        durationMs > 0 &&
        durationMs < kIgnoredTrackMinDurationMs) {
      return true;
    }

    return false;
  }

  static const _audioExtensions = {
    'mp3',
    'flac',
    'ogg',
    'oga',
    'ogx',
    'opus',
    'm4a',
    'wav',
    'aif',
    'aiff',
    'alac',
    'aac',
    'wma',
    'dsf',
    'dff',
    'wv',
  };

  static bool supportsNativeArtistTags(String extension) {
    final type = extension.trim().toLowerCase();
    return type == 'wv-dsd' ||
        type == 'mp4' ||
        (type != 'wma' && _audioExtensions.contains(type));
  }

  bool _looksLikeSupportedAudioExtension(String extension) =>
      _audioExtensions.contains(extension.trim().toLowerCase());

  Future<void> _syncPlaylistSourcesForFolder(
    String folderUri,
    LibraryScanPreferences scanPreferences, {
    String? scanRootPath,
  }) async {
    if (_isCancelled || !scanPreferences.createPlaylistsFromM3uFiles) {
      return;
    }

    try {
      final sources = scanRootPath != null && scanRootPath.isNotEmpty
          ? await _discoverRustPlaylistSources(
              scanRootPath,
              folderUri,
              scanPreferences,
            )
          : _isAndroid
          ? await _discoverAndroidPlaylistSources(folderUri, scanPreferences)
          : await _discoverRustPlaylistSources(
              folderUri,
              folderUri,
              scanPreferences,
            );
      if (sources.isEmpty) {
        return;
      }

      await _playlistService.syncPlaylistsFromSources(sources);
    } catch (e) {
      devLog('Failed to sync playlists from $folderUri: $e');
    }
  }

  Future<List<PlaylistSourceFile>> _discoverAndroidPlaylistSources(
    String folderUri,
    LibraryScanPreferences scanPreferences,
  ) async {
    final files = await _musicFolderService.scanPlaylistFiles(
      folderUri,
      filterNonMusicFilesAndFolders:
          scanPreferences.filterNonMusicFilesAndFolders,
    );

    return files
        .map(
          (file) =>
              PlaylistSourceFile(sourcePath: file.uri, displayName: file.name),
        )
        .toList();
  }

  Future<List<PlaylistSourceFile>> _discoverRustPlaylistSources(
    String scanRootPath,
    String folderUri,
    LibraryScanPreferences scanPreferences,
  ) async {
    final files = await discoverPlaylistFiles(
      rootPath: scanRootPath,
      scanOptions: ScanOptions(
        filterNonMusicFilesAndFolders:
            scanPreferences.filterNonMusicFilesAndFolders,
        forceFullRescan: false,
        maxWorkers: 1,
      ),
    );

    return files.map((path) => PlaylistSourceFile(sourcePath: path)).toList();
  }

  // ── CUE / Log helpers ──────────────────────────────────────────────

  Future<String?> _readTextFile(String uri) async {
    try {
      if (uri.startsWith('/') && File(uri).existsSync()) {
        return await File(uri).readAsString();
      }
      return await _storageChannel.invokeMethod<String>('readTextDocument', {
        'uri': uri,
      });
    } catch (e) {
      devLog('[LibraryScanner] Failed to read text file $uri: $e');
      return null;
    }
  }

  String _sidecarLookupPath(AudioFileInfo file) {
    if (file.filePath case final path?) return path;
    final relative = file.relativeFolderPath;
    if (relative == null || relative.isEmpty) return '/${file.name}';
    return '/$relative/${file.name}';
  }

  Future<Map<String, CueSheet>> _parseCueFilesAndroid(
    List<AudioFileInfo> cueFiles,
    Map<String, AudioFileInfo> fastScanMap, {
    void Function()? onReadFailure,
  }) async {
    final cueService = CueFileService();
    final result = <String, CueSheet>{};
    final audioFilesByDir = <String, Map<String, String>>{};
    for (final file in fastScanMap.values) {
      if (!_looksLikeSupportedAudioExtension(file.extension)) continue;
      final path = _sidecarLookupPath(file);
      final slash = path.lastIndexOf('/');
      final directory = slash < 0 ? '' : path.substring(0, slash);
      audioFilesByDir.putIfAbsent(
        directory,
        () => {},
      )[file.name.toLowerCase()] = file.filePath ?? file.uri;
    }
    for (final cue in cueFiles) {
      final content = await _readTextFile(cue.uri);
      if (content == null) {
        onReadFailure?.call();
        continue;
      }
      if (content.isEmpty) continue;
      final sheets = cueService.parseCueSheets(content, cueFilePath: cue.uri);
      for (final sheet in sheets) {
        final audioUri = resolveCueAudioPath(
          cuePath: _sidecarLookupPath(cue),
          audioFile: sheet.audioFile,
          audioFilesByDir: audioFilesByDir,
        );
        if (audioUri != null) {
          result[audioUri] = sheet;
        }
      }
    }
    return result;
  }

  Future<Map<String, RipLog>> _parseLogFilesAndroid(
    List<AudioFileInfo> logFiles,
    Map<String, AudioFileInfo> fastScanMap,
  ) async {
    final logService = RipLogService();
    final result = <String, RipLog>{};
    for (final log in logFiles) {
      final content = await _readTextFile(log.uri);
      if (content == null || content.isEmpty) continue;
      final ripLog = logService.parseLog(content);
      if (ripLog == null) continue;
      final logStem = _fileStem(log.name).toLowerCase();
      for (final entry in fastScanMap.values) {
        if (_looksLikeSupportedAudioExtension(entry.extension)) {
          final audioStem = _fileStem(entry.name).toLowerCase();
          if (audioStem == logStem) {
            result[entry.filePath ?? entry.uri] = ripLog;
            break;
          }
        }
      }
    }
    return result;
  }

  Future<({Map<String, CueSheet> cueMap, Map<String, RipLog> logMap})>
  _parseCueAndLogFilesRust(String scanRootPath) async {
    final cueService = CueFileService();
    final logService = RipLogService();
    final cueMap = <String, CueSheet>{};
    final result = <String, RipLog>{};
    try {
      final dir = Directory(scanRootPath);
      if (!dir.existsSync()) return (cueMap: cueMap, logMap: result);

      // Single walk — collect audio stems, cue files, log files simultaneously
      final cueFiles = <String>[];
      final logFiles = <String>[];
      final audioStems = <String, String>{};
      final audioFilesByDir = <String, Map<String, String>>{};

      await for (final entity in dir.list(
        recursive: true,
        followLinks: false,
      )) {
        if (_isCancelled) break;
        if (entity is! File) continue;
        final path = entity.path;
        final ext = path.split('.').last.toLowerCase();
        final name = path.split('/').last;

        if (_looksLikeSupportedAudioExtension(ext)) {
          audioStems[_fileStem(name).toLowerCase()] = path;
          final sep = path.lastIndexOf('/');
          final dirPath = sep == -1 ? '' : path.substring(0, sep);
          audioFilesByDir.putIfAbsent(dirPath, () => {})[name.toLowerCase()] =
              path;
        } else if (ext == 'cue') {
          cueFiles.add(path);
        } else if (ext == 'log' || ext == 'txt') {
          logFiles.add(path);
        }
      }

      // Parse CUE files
      for (final path in cueFiles) {
        if (_isCancelled) break;
        final content = await File(path).readAsString().catchError((_) => '');
        if (content.isEmpty) continue;
        final sheets = cueService.parseCueSheets(content, cueFilePath: path);
        for (final sheet in sheets) {
          final audioPath = resolveCueAudioPath(
            cuePath: path,
            audioFile: sheet.audioFile,
            audioFilesByDir: audioFilesByDir,
          );
          if (audioPath == null) continue;
          cueMap[audioPath] = sheet;
        }
      }

      // Parse log files
      for (final path in logFiles) {
        if (_isCancelled) break;
        final content = await File(path).readAsString().catchError((_) => '');
        if (content.isEmpty) continue;
        final ripLog = logService.parseLog(content);
        if (ripLog == null) continue;
        final stem = _fileStem(path.split('/').last).toLowerCase();
        final audioPath = audioStems[stem];
        if (audioPath != null) {
          result[audioPath] = ripLog;
        }
      }
    } catch (e) {
      devLog('[LibraryScanner] Error scanning for CUE/log files: $e');
    }
    return (cueMap: cueMap, logMap: result);
  }

  static String _fileStem(String fileName) {
    final lastDot = fileName.lastIndexOf('.');
    if (lastDot <= 0) return fileName;
    return fileName.substring(0, lastDot);
  }

  /// Resolve a CUE `FILE` entry to an audio file discovered in the same scan.
  ///
  /// Exact names win. A unique same-stem sibling is accepted as well so a
  /// converted rip with a stale `.wav` entry still binds to its `.flac` file;
  /// ambiguous or missing names are treated as unresolved instead of creating
  /// rows for paths that do not exist.
  @visibleForTesting
  static String? resolveCueAudioPath({
    required String cuePath,
    required String audioFile,
    required Map<String, Map<String, String>> audioFilesByDir,
  }) {
    final resolved = CueFileService().resolveAudioFilePath(cuePath, audioFile);
    final slash = resolved.lastIndexOf('/');
    final dir = slash == -1 ? '' : resolved.substring(0, slash);
    final name = (slash == -1 ? resolved : resolved.substring(slash + 1))
        .toLowerCase();
    final files = audioFilesByDir[dir];
    if (files == null) return null;

    final exact = files[name];
    if (exact != null) return exact;

    final stem = _fileStem(name);
    String? match;
    for (final entry in files.entries) {
      if (_fileStem(entry.key) != stem) continue;
      if (match != null) return null;
      match = entry.value;
    }
    return match;
  }

  @visibleForTesting
  static bool needsMetadataBackfill(
    Iterable<SongEntity> songs, {
    Iterable<SongEntity> excludedSongs = const [],
  }) {
    final excluded = excludedSongs.toSet();
    return songs.any(
      (song) =>
          !excluded.contains(song) &&
          song.metadataVersion < kCurrentTrackMetadataVersion,
    );
  }

  /// Refresh totals independently of user-edited titles and track numbers.
  /// A successful read with absent tags must also clear stale cached totals.
  @visibleForTesting
  static void applyTrackTotals(SongEntity song, AudioFileInfo metadata) {
    if (!metadata.metadataRead) return;
    song.trackTotal = metadata.trackTotal;
    song.discTotal = metadata.discTotal;
    song.metadataVersion = kCurrentTrackMetadataVersion;
  }

  /// Keep local edits, and don't discard tag values on an unchanged file
  /// when a discovery-only pass didn't read them again.
  void _preserveArtistTagsAndLocalEdits(SongEntity song, SongEntity existing) {
    if (!existing.hasLocalEdits) {
      if (song.nativeArtists == null &&
          song.lastModified == existing.lastModified &&
          song.fileSize == existing.fileSize) {
        song.nativeArtists = existing.nativeArtists;
      }
      return;
    }
    song.title = existing.title;
    song.artist = existing.artist;
    song.nativeArtists = existing.nativeArtists;
    song.album = existing.album;
    song.albumArtist = existing.albumArtist;
    song.genre = existing.genre;
    song.year = existing.year;
    song.trackNumber = existing.trackNumber;
    song.discNumber = existing.discNumber;
    song.hasLocalEdits = true;
  }

  String? _carriedArtworkSourceKind(
    SongEntity? existing, {
    required DateTime? lastModified,
    required int? fileSize,
  }) {
    return _carriedArtworkSourceMetadata(
      existing,
      lastModified: lastModified,
      fileSize: fileSize,
    ).kind;
  }

  String? _carriedArtworkSourceFingerprint(
    SongEntity? existing, {
    required DateTime? lastModified,
    required int? fileSize,
  }) {
    return _carriedArtworkSourceMetadata(
      existing,
      lastModified: lastModified,
      fileSize: fileSize,
    ).fingerprint;
  }

  ({String? kind, String? fingerprint}) _carriedArtworkSourceMetadata(
    SongEntity? existing, {
    required DateTime? lastModified,
    required int? fileSize,
  }) {
    final path = existing?.albumArtPath;
    if (existing == null || path == null || path.isEmpty) {
      return (kind: null, fingerprint: null);
    }
    final carried = canCarryArtworkPointer(
      albumArtPath: path,
      existingLastModified: existing.lastModified,
      existingFileSize: existing.fileSize,
      lastModified: lastModified,
      fileSize: fileSize,
    );
    if (!carried) return (kind: null, fingerprint: null);
    return (
      kind: existing.artworkSourceKind,
      fingerprint: existing.artworkSourceFingerprint,
    );
  }

  String? _carriedArtworkPath(
    SongEntity? existing, {
    required DateTime? lastModified,
    required int? fileSize,
  }) {
    final path = existing?.albumArtPath;
    if (existing == null || path == null || path.isEmpty) return null;
    final carried = canCarryArtworkPointer(
      albumArtPath: path,
      existingLastModified: existing.lastModified,
      existingFileSize: existing.fileSize,
      lastModified: lastModified,
      fileSize: fileSize,
    );
    if (!carried) {
      devLog(
        '[LibraryScanner] dropped stale artwork pointer for '
        '${existing.filePath}',
      );
    }
    return carried ? path : null;
  }

  List<SongEntity> _buildCueTrackEntities({
    required String audioUri,
    required CueSheet cueSheet,
    required AudioFileInfo? meta,
    required String folderUri,
    required Map<String, SongEntity> existingMap,
    required RipLog? ripLog,
    required DateTime lastModified,
    SongEntity? rawTrack,
    MetadataPlan? plan,
    bool extractionFailed = false,
    bool fingerprintUnchanged = false,
    String? relativeFolderPath,
  }) {
    final entities = <SongEntity>[];
    final seenStartOffsets = <int>{};
    final fileArtist = (rawTrack?.artist ?? meta?.artist)?.trim();
    final fileArtistTags = rawTrack?.nativeArtists ?? meta?.nativeArtists;
    final metaRead = meta?.metadataRead == true;
    final extension = meta?.extension.isNotEmpty == true
        ? meta!.extension
        : rawTrack?.fileType ?? audioUri;
    final parsedMetaBitrate = int.tryParse(meta?.bitrate ?? '');
    final metaBitrate = parsedMetaBitrate != null && parsedMetaBitrate > 0
        ? AudioMetadataUtils.bitrateFromBitsPerSecond(parsedMetaBitrate)
        : null;
    final sourceDuration =
        _positiveOrNull(meta?.duration) ??
        _positiveOrNull(rawTrack?.durationMs) ??
        _positiveOrNull(meta?.duration);
    final rawMask = rawTrack != null
        ? MetadataPlanner.effectiveInspectionMask(rawTrack)
        : 0;
    for (final track in cueSheet.tracks) {
      // SongEntity is unique on (filePath, startOffsetMs). Malformed sheets can
      // repeat an INDEX time; keep the first track instead of aborting the
      // whole bulk upsert with a unique-index violation.
      if (!seenStartOffsets.add(track.startOffsetMs)) continue;
      final trackPerformer = track.performer.trim();
      final sheetPerformer = cueSheet.performer?.trim() ?? '';
      final cuePerformer = trackPerformer.isNotEmpty
          ? trackPerformer
          : sheetPerformer;
      final existing = existingMap['$audioUri#${track.startOffsetMs}'];
      final existingArtist = existing == null ? null : existing.artist.trim();
      final artist = cuePerformer.isNotEmpty
          ? cuePerformer
          : fileArtist != null && fileArtist.isNotEmpty
          ? fileArtist
          : existingArtist != null && existingArtist.isNotEmpty
          ? existingArtist
          : l10n.unknownArtist;
      final trackLog = ripLog?.tracks.firstWhere(
        (t) => t.trackNumber == track.trackNumber,
        orElse: () => const RipLogTrack(trackNumber: -1),
      );
      final entity = SongEntity()
        ..filePath = audioUri
        ..mediaStoreUri = meta?.uri.startsWith('content://') == true
            ? meta!.uri
            : null
        ..startOffsetMs = track.startOffsetMs
        ..endOffsetMs = track.endOffsetMs
        ..title = track.title.trim().isNotEmpty
            ? track.title.trim()
            : existing?.title.trim().isNotEmpty == true
            ? existing!.title
            : _extractTitleFromFilename(
                meta?.name ?? 'Track ${track.trackNumber}',
              )
        ..artist = artist
        ..nativeArtists = cuePerformer.isEmpty ? fileArtistTags : const []
        ..album = cueSheet.title?.trim().isNotEmpty ?? false
            ? cueSheet.title!.trim()
            : (meta?.album?.trim().isNotEmpty ?? false)
            ? meta!.album!.trim()
            : (rawTrack?.album?.trim().isNotEmpty ?? false)
            ? rawTrack!.album!.trim()
            : existing?.album?.trim().isNotEmpty == true
            ? existing!.album
            : l10n.unknownAlbum
        ..albumArtist = cueSheet.performer?.trim().isNotEmpty ?? false
            ? cueSheet.performer!.trim()
            : (meta?.albumArtist?.trim().isNotEmpty ?? false)
            ? meta!.albumArtist!.trim()
            : (rawTrack?.albumArtist?.trim().isNotEmpty ?? false)
            ? rawTrack!.albumArtist!.trim()
            : artist
        ..trackNumber = track.trackNumber
        ..trackTotal =
            meta?.trackTotal ??
            (rawTrack?.trackTotal != null && rawTrack!.trackTotal! > 0
                ? rawTrack.trackTotal
                : cueSheet.tracks.length)
        ..discNumber =
            meta?.discNumber ??
            rawTrack?.discNumber ??
            existing?.discNumber ??
            1
        ..discTotal =
            meta?.discTotal ?? rawTrack?.discTotal ?? existing?.discTotal
        ..durationMs = track.durationMs(sourceDurationMs: sourceDuration)
        ..fileType = extension.toUpperCase()
        ..dateAdded =
            existing?.dateAdded ?? rawTrack?.dateAdded ?? DateTime.now()
        ..lastModified = lastModified
        ..folderUri = folderUri
        ..relativeFolderPath = relativeFolderPath
        ..fileSize = meta?.size != null && meta!.size > 0
            ? meta.size
            : rawTrack?.fileSize ?? existing?.fileSize ?? 0
        ..albumArtPath = _carriedArtworkPath(
          existing,
          lastModified: lastModified,
          fileSize: meta?.size,
        )
        ..artworkSourceKind = _carriedArtworkSourceKind(
          existing,
          lastModified: lastModified,
          fileSize: meta?.size,
        )
        ..artworkSourceFingerprint = _carriedArtworkSourceFingerprint(
          existing,
          lastModified: lastModified,
          fileSize: meta?.size,
        )
        ..bitrate = metaBitrate ?? rawTrack?.bitrate
        ..bitDepth = meta?.bitDepth ?? rawTrack?.bitDepth
        ..sampleRate = meta?.sampleRate ?? rawTrack?.sampleRate
        ..genre = (cueSheet.genre?.trim().isNotEmpty ?? false)
            ? cueSheet.genre!.trim()
            : (meta?.genre?.trim().isNotEmpty ?? false)
            ? meta!.genre!.trim()
            : (rawTrack?.genre?.trim().isNotEmpty ?? false)
            ? rawTrack!.genre!.trim()
            : existing?.genre
        ..year =
            int.tryParse(cueSheet.date ?? '') ??
            meta?.year ??
            rawTrack?.year ??
            existing?.year
        ..ripper = ripLog?.ripper
        ..readMode = ripLog?.readMode
        ..accurateRip = trackLog?.trackNumber == track.trackNumber
            ? trackLog?.accurate
            : null
        ..testCrc = trackLog?.trackNumber == track.trackNumber
            ? trackLog?.testCrc
            : null
        ..copyCrc = trackLog?.trackNumber == track.trackNumber
            ? trackLog?.copyCrc
            : null;

      final technicalSufficient = MetadataPlanner.isTechnicalFieldsSufficient(
        durationMs: entity.durationMs,
        sampleRate: entity.sampleRate,
        bitDepth: entity.bitDepth,
        extension: entity.fileType,
      );
      final rawTechnicalState = metadataInspectionState(
        rawMask,
        MetadataInspectionGroup.technical,
      );
      final rawTechnicalComplete =
          rawTechnicalState == MetadataInspectionState.verified ||
          rawTechnicalState == MetadataInspectionState.indexed;

      var mask = 0;
      mask = withMetadataInspectionState(
        mask,
        MetadataInspectionGroup.tags,
        MetadataInspectionState.verified,
      );
      mask = withMetadataInspectionState(
        mask,
        MetadataInspectionGroup.totals,
        MetadataInspectionState.verified,
      );
      if (entity.nativeArtists != null) {
        mask = withMetadataInspectionState(
          mask,
          MetadataInspectionGroup.nativeArtists,
          MetadataInspectionState.verified,
        );
      }

      var failureCount =
          rawTrack?.metadataFailureCount ?? existing?.metadataFailureCount ?? 0;
      var lastAttempt =
          rawTrack?.metadataLastAttempt ?? existing?.metadataLastAttempt;

      MetadataInspectionState technicalState;
      if (extractionFailed) {
        if (rawTechnicalComplete && technicalSufficient && rawMask != 0) {
          technicalState = rawTechnicalState == MetadataInspectionState.verified
              ? MetadataInspectionState.verified
              : MetadataInspectionState.indexed;
        } else {
          technicalState = MetadataInspectionState.failed;
          if (rawTechnicalState != MetadataInspectionState.failed) {
            failureCount =
                (rawTrack?.metadataFailureCount ??
                    existing?.metadataFailureCount ??
                    0) +
                1;
            lastAttempt = DateTime.now();
          }
        }
      } else if (metaRead) {
        if (technicalSufficient) {
          technicalState = MetadataInspectionState.verified;
          failureCount = 0;
          lastAttempt = DateTime.now();
        } else {
          technicalState = MetadataInspectionState.failed;
          failureCount += 1;
          lastAttempt = DateTime.now();
        }
      } else if (rawMask != 0 && rawTechnicalComplete && technicalSufficient) {
        technicalState = rawTechnicalState == MetadataInspectionState.verified
            ? MetadataInspectionState.verified
            : MetadataInspectionState.indexed;
        if (technicalState == MetadataInspectionState.verified) {
          failureCount = 0;
        }
      } else if (rawTechnicalState == MetadataInspectionState.failed) {
        technicalState = MetadataInspectionState.failed;
      } else if (technicalSufficient &&
          MetadataPlanner.isTechnicalMetadataSufficient(
            meta ??
                AudioFileInfo(
                  uri: audioUri,
                  name: '',
                  size: 0,
                  lastModified: 0,
                  extension: extension,
                ),
            requireMetadataRead: true,
          )) {
        technicalState = MetadataInspectionState.verified;
      } else if (technicalSufficient) {
        technicalState = MetadataInspectionState.indexed;
      } else {
        technicalState = MetadataInspectionState.failed;
        failureCount += 1;
        lastAttempt = DateTime.now();
      }

      mask = withMetadataInspectionState(
        mask,
        MetadataInspectionGroup.technical,
        technicalState,
      );
      entity
        ..metadataInspection = mask
        ..metadataComplete =
            technicalState == MetadataInspectionState.verified ||
            technicalState == MetadataInspectionState.indexed
        ..metadataFailureCount = failureCount
        ..metadataLastAttempt = lastAttempt
        ..metadataVersion = kCurrentTrackMetadataVersion;

      if (existing != null) {
        entity.id = existing.id;
        _preserveArtistTagsAndLocalEdits(entity, existing);
      }
      entities.add(entity);
    }
    return entities;
  }
}
