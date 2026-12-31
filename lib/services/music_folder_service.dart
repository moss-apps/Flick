import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flick/core/utils/uri_display_utils.dart';

import 'permission_service.dart';
import 'fingerprint_cache_service.dart';
import 'playback_staging.dart';
import '../data/repositories/folder_repository.dart';
import '../data/repositories/scan_index_repository.dart';
import '../data/repositories/song_repository.dart';
import '../data/entities/folder_entity.dart';
import 'package:flick/core/utils/dev_log.dart';
import 'package:flick/l10n/l10n.dart';
import 'scanner/extraction_scheduler.dart';
import 'scanner/scan_authority.dart';

String normalizeFolderIdentifier(String uri) {
  final parsed = Uri.tryParse(uri);
  if (parsed != null && parsed.scheme == 'content') {
    final treeSegments = parsed.pathSegments;
    final treeIndex = treeSegments.indexOf('tree');
    if (treeIndex >= 0 && treeIndex + 1 < treeSegments.length) {
      final treeId = decodeUriDisplayComponent(
        treeSegments[treeIndex + 1],
      ).replaceAll('\\', '/').replaceAll(RegExp(r'/+'), '/').toLowerCase();
      if (treeId == '/' || treeId.endsWith(':')) {
        return treeId;
      }
      return treeId.replaceFirst(RegExp(r'/+$'), '');
    }
  }

  final normalized = uri
      .replaceAll('\\', '/')
      .replaceAll(RegExp(r'/+'), '/')
      .trim();
  if (normalized == '/') {
    return normalized;
  }
  return normalized.replaceFirst(RegExp(r'/$'), '').toLowerCase();
}

bool isSameOrDescendantFolder(String candidateUri, String rootUri) {
  final candidate = normalizeFolderIdentifier(candidateUri);
  final root = normalizeFolderIdentifier(rootUri);

  if (candidate == root) {
    return true;
  }
  if (root.isEmpty) {
    return false;
  }
  if (root == '/' || root.endsWith(':')) {
    return candidate.startsWith(root);
  }
  return candidate.startsWith('$root/');
}

bool foldersOverlap(String firstUri, String secondUri) {
  return isSameOrDescendantFolder(firstUri, secondUri) ||
      isSameOrDescendantFolder(secondUri, firstUri);
}

/// Represents an audio file discovered during folder scanning.
class AudioFileInfo {
  final String uri;
  final String name;
  final int size;
  final int lastModified;
  final String? mimeType;
  final String extension;
  final String? title;
  final String? artist;

  /// Artist tag values in tag order. Null when the source only exposes a
  /// display credit or hasn't read tags, empty after a read found no values.
  final List<String>? nativeArtists;

  final String? album;
  final String? albumArtist;
  final int? trackNumber;
  final int? trackTotal;
  final int? discNumber;
  final int? discTotal;
  final int? duration;
  final String? albumArtPath;
  final String? bitrate;
  final int? bitDepth;
  final int? sampleRate;
  final String? filePath;
  final String? genre;
  final int? year;
  final int? dateAdded;

  /// True after a successful tag read, even if the file has no total tags.
  /// Discovery-only and failed retriever rows leave this false.
  final bool metadataRead;

  /// Directory path relative to the scanned root, recorded by the SAF walker
  /// using on-disk display names ('Hindi/Album'; '' directly under the root).
  /// Null when the source cannot provide it (MediaStore, Rust walks); the
  /// scanner records it from the resolved scan root in that case.
  final String? relativeFolderPath;

  AudioFileInfo({
    required this.uri,
    required this.name,
    required this.size,
    required this.lastModified,
    this.mimeType,
    required this.extension,
    this.title,
    this.artist,
    this.nativeArtists,
    this.album,
    this.albumArtist,
    this.trackNumber,
    this.trackTotal,
    this.discNumber,
    this.discTotal,
    this.duration,
    this.albumArtPath,
    this.bitrate,
    this.bitDepth,
    this.sampleRate,
    this.filePath,
    this.genre,
    this.year,
    this.dateAdded,
    this.metadataRead = false,
    this.relativeFolderPath,
  });

  factory AudioFileInfo.fromMap(Map<String, dynamic> map) {
    return AudioFileInfo(
      uri: map['uri'] as String,
      name: map['name'] as String? ?? '',
      size: (map['size'] as num?)?.toInt() ?? 0,
      lastModified: (map['lastModified'] as num?)?.toInt() ?? 0,
      mimeType: map['mimeType'] as String?,
      extension: map['extension'] as String? ?? '',
      title: map['title'] as String?,
      artist: map['artist'] as String?,
      nativeArtists: (map['nativeArtists'] as List?)
          ?.whereType<String>()
          .toList(),
      album: map['album'] as String?,
      albumArtist: map['albumArtist'] as String?,
      trackNumber: (map['trackNumber'] as num?)?.toInt(),
      trackTotal: (map['trackTotal'] as num?)?.toInt(),
      discNumber: (map['discNumber'] as num?)?.toInt(),
      discTotal: (map['discTotal'] as num?)?.toInt(),
      duration: map['duration'] != null
          ? (map['duration'] as num).toInt()
          : null,
      albumArtPath: map['albumArtPath'] as String?,
      bitrate: map['bitrate'] as String?,
      bitDepth: (map['bitDepth'] as num?)?.toInt(),
      sampleRate: (map['sampleRate'] as num?)?.toInt(),
      filePath: map['filePath'] as String?,
      genre: map['genre'] as String?,
      year: (map['year'] as num?)?.toInt(),
      dateAdded: (map['dateAdded'] as num?)?.toInt(),
      metadataRead: map['metadataRead'] == true,
      relativeFolderPath: map['relativeFolderPath'] as String?,
    );
  }
}

class PlaylistFileInfo {
  final String uri;
  final String name;
  final int size;
  final int lastModified;
  final String extension;

  const PlaylistFileInfo({
    required this.uri,
    required this.name,
    required this.size,
    required this.lastModified,
    required this.extension,
  });

  factory PlaylistFileInfo.fromMap(Map<String, dynamic> map) {
    return PlaylistFileInfo(
      uri: map['uri'] as String,
      name: map['name'] as String? ?? '',
      size: (map['size'] as num?)?.toInt() ?? 0,
      lastModified: (map['lastModified'] as num?)?.toInt() ?? 0,
      extension: map['extension'] as String? ?? '',
    );
  }
}

/// Result of a fast SAF tree walk.
///
/// [rootAccessible] is false when the granted tree could not be queried at all
/// (permission revoked, volume unplugged, provider unavailable); the caller
/// must keep the existing library rows. [complete] is false when some
/// subdirectory could not be listed, so a file missing from [files] is not
/// proof that it was deleted.
class FolderScanResult {
  final List<AudioFileInfo> files;
  final bool rootAccessible;
  final bool complete;

  const FolderScanResult({
    this.files = const [],
    this.rootAccessible = true,
    this.complete = true,
  });

  factory FolderScanResult.fromMap(Map<String, dynamic> map) {
    final rawFiles = map['files'] as List<dynamic>?;
    final rootAccessible = map['rootAccessible'] == true;
    return FolderScanResult(
      files: (rawFiles ?? const [])
          .cast<Map<dynamic, dynamic>>()
          .map((file) => AudioFileInfo.fromMap(file.cast<String, dynamic>()))
          .toList(),
      rootAccessible: rootAccessible,
      complete: rootAccessible && rawFiles != null && map['complete'] == true,
    );
  }
}

/// One directory boundary reported by the SAF walker. Directory events are
/// bounded per page and include empty directories; a missing list from a
/// legacy platform channel simply yields no events.
class SafDirectoryInfo {
  final String relativePath;
  final String? documentId;
  final String? location;
  final int? lastModifiedMs;
  final int entryCount;
  final bool complete;
  final bool isRoot;
  final bool providerReportsStableTimestamp;

  const SafDirectoryInfo({
    required this.relativePath,
    this.documentId,
    this.location,
    this.lastModifiedMs,
    this.entryCount = 0,
    this.complete = true,
    this.isRoot = false,
    this.providerReportsStableTimestamp = false,
  });

  factory SafDirectoryInfo.fromMap(Map<String, dynamic> map) {
    return SafDirectoryInfo(
      relativePath: map['relativePath'] as String? ?? '',
      documentId: map['documentId'] as String?,
      location: map['location'] as String?,
      lastModifiedMs: (map['lastModifiedMs'] as num?)?.toInt(),
      entryCount: (map['entryCount'] as num?)?.toInt() ?? 0,
      complete: map['complete'] != false,
      isRoot: map['isRoot'] == true,
      providerReportsStableTimestamp:
          map['providerReportsStableTimestamp'] == true,
    );
  }
}

class SafAudioScanPage {
  final List<AudioFileInfo> files;
  final List<SafDirectoryInfo> directories;
  final bool done;
  final bool rootAccessible;
  final bool complete;

  const SafAudioScanPage({
    this.files = const [],
    this.directories = const [],
    this.done = false,
    this.rootAccessible = true,
    this.complete = true,
  });

  factory SafAudioScanPage.fromMap(Map<String, dynamic> map) {
    final rawFiles = map['files'] as List<dynamic>?;
    final rawDirectories = map['directories'] as List<dynamic>?;
    final rootAccessible = map['rootAccessible'] == true;
    return SafAudioScanPage(
      files: (rawFiles ?? const [])
          .cast<Map<dynamic, dynamic>>()
          .map((file) => AudioFileInfo.fromMap(file.cast<String, dynamic>()))
          .toList(),
      directories: (rawDirectories ?? const [])
          .cast<Map<dynamic, dynamic>>()
          .map((dir) => SafDirectoryInfo.fromMap(dir.cast<String, dynamic>()))
          .toList(),
      done: map['done'] == true,
      rootAccessible: rootAccessible,
      complete: rootAccessible && rawFiles != null && map['complete'] == true,
    );
  }
}

class MediaStoreAudioScanPage {
  final List<AudioFileInfo> files;
  final bool done;
  final bool rootAccessible;

  /// False when discovery or DSD reconciliation could not complete. Legacy
  /// platform mocks omit the field and are treated as complete.
  final bool complete;

  const MediaStoreAudioScanPage({
    this.files = const [],
    this.done = false,
    this.rootAccessible = true,
    this.complete = true,
  });

  factory MediaStoreAudioScanPage.fromMap(Map<String, dynamic> map) {
    final rawFiles = map['files'] as List<dynamic>?;
    final rootAccessible = map['rootAccessible'] != false;
    return MediaStoreAudioScanPage(
      files: (rawFiles ?? const [])
          .cast<Map<dynamic, dynamic>>()
          .map((file) => AudioFileInfo.fromMap(file.cast<String, dynamic>()))
          .toList(),
      done: map['done'] == true,
      rootAccessible: rootAccessible,
      complete: rootAccessible && map['complete'] != false,
    );
  }
}

class SafAudioScanSession {
  final MusicFolderService _service;
  final String sessionId;
  bool _closed = false;

  SafAudioScanSession(this._service, this.sessionId);

  Future<SafAudioScanPage> nextPage({int limit = 500}) {
    if (_closed) throw StateError(l10n.safScanSessionClosed);
    return _service.nextSafAudioPage(sessionId, limit: limit);
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _service.closeSafAudioScan(sessionId);
  }
}

class MediaStoreAudioScanSession {
  final MusicFolderService _service;
  final String sessionId;
  bool _closed = false;

  MediaStoreAudioScanSession(this._service, this.sessionId);

  Future<MediaStoreAudioScanPage> nextPage({int limit = 500}) {
    if (_closed) throw StateError(l10n.mediaStoreScanSessionClosed);
    return _service.nextMediaStoreAudioPage(sessionId, limit: limit);
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _service.closeMediaStoreAudioScan(sessionId);
  }
}

/// Represents a watched music folder.
/// Resolved storage-volume metadata for a folder URI.
/// Drives scan routing: primary vs removable, MediaStore volume name, mount state.
class StorageVolumeInfo {
  final String? fsPath;
  final String? mediaStoreVolume;
  final bool isRemovable;
  final bool isPrimary;
  final String state;
  final bool allFilesAccess;
  final int sdkInt;
  final String? volumeId;
  final String? permissionGrant;

  const StorageVolumeInfo({
    this.fsPath,
    this.mediaStoreVolume,
    this.isRemovable = false,
    this.isPrimary = false,
    this.state = 'unknown',
    this.allFilesAccess = false,
    this.sdkInt = 0,
    this.volumeId,
    this.permissionGrant,
  });

  static bool canReadVolumeState(String? state) =>
      state == 'mounted' || state == 'mounted_ro';

  bool get isMounted => canReadVolumeState(state);

  /// Android 11+ without broad storage access can only see picker-granted
  /// folders through the SAF tree; MediaStore may omit files the system has
  /// not indexed (non-standard directories, DSD on some OEMs).
  bool get requiresSafTreeWalk => !allFilesAccess && sdkInt >= 30;

  factory StorageVolumeInfo.fromMap(Map<String, dynamic> map) {
    return StorageVolumeInfo(
      fsPath: map['fsPath'] as String?,
      mediaStoreVolume: map['mediaStoreVolume'] as String?,
      isRemovable: map['isRemovable'] as bool? ?? false,
      isPrimary: map['isPrimary'] as bool? ?? false,
      state: map['state'] as String? ?? 'unknown',
      allFilesAccess: map['allFilesAccess'] as bool? ?? false,
      sdkInt: (map['sdkInt'] as num?)?.toInt() ?? 0,
      volumeId: map['volumeId'] as String?,
      permissionGrant: map['permissionGrant'] as String?,
    );
  }
}

class MusicFolder {
  final String uri;
  final String displayName;
  final DateTime dateAdded;
  final bool? isRemovable;
  final String? mediaStoreVolume;
  final String? volumeState;

  MusicFolder({
    required this.uri,
    required this.displayName,
    required this.dateAdded,
    this.isRemovable,
    this.mediaStoreVolume,
    this.volumeState,
  });

  bool get isOffline =>
      isRemovable == true &&
      volumeState != null &&
      !StorageVolumeInfo.canReadVolumeState(volumeState);

  Map<String, dynamic> toJson() => {
    'uri': uri,
    'displayName': displayName,
    'dateAdded': dateAdded.millisecondsSinceEpoch,
    if (isRemovable != null) 'isRemovable': isRemovable,
    if (mediaStoreVolume != null) 'mediaStoreVolume': mediaStoreVolume,
    if (volumeState != null) 'volumeState': volumeState,
  };

  factory MusicFolder.fromJson(Map<String, dynamic> json) {
    return MusicFolder(
      uri: json['uri'] as String,
      displayName: decodeUriDisplayComponent(json['displayName'] as String),
      dateAdded: DateTime.fromMillisecondsSinceEpoch(json['dateAdded'] as int),
      isRemovable: json['isRemovable'] as bool?,
      mediaStoreVolume: json['mediaStoreVolume'] as String?,
      volumeState: json['volumeState'] as String?,
    );
  }
}

/// Exception thrown when trying to add a folder that already exists.
class FolderAlreadyExistsException implements Exception {
  final String message;
  FolderAlreadyExistsException(this.message);
  @override
  String toString() => message;
}

/// Service for managing music folders and their contents.
class MusicFolderService {
  static const _channel = MethodChannel('com.mossapps.flick/storage');
  static const _mediastoreEventChannel = EventChannel(
    'com.mossapps.flick/mediastore_events',
  );
  static const _prefKey = 'music_folders';

  final PermissionService _permissionService;
  final FileFingerprintCache _fingerprintCache = FileFingerprintCache();

  MusicFolderService({PermissionService? permissionService})
    : _permissionService = permissionService ?? PermissionService();

  /// Add a new music folder using the system folder picker.
  /// Returns the added folder, or null if cancelled.
  /// Throws [FolderAlreadyExistsException] if the folder is already added.
  Future<MusicFolder?> addFolder() async {
    // Open folder picker
    final uri = await _permissionService.openFolderPicker();
    if (uri == null) return null;

    // Check if folder already exists
    final existingFolders = await getSavedFolders();
    for (final folder in existingFolders) {
      if (folder.uri == uri) {
        // Re-picking an existing folder is how the user restores a grant that
        // was revoked in system settings. Refresh the permission and keep the
        // existing library identity instead of reporting a duplicate.
        final refreshed = await _permissionService.takePersistablePermission(
          uri,
        );
        if (!refreshed) {
          throw StorageException(l10n.failedToPersistFolderAccess);
        }
        final storageInfo = await resolveStorageInfo(uri);
        final refreshedFolder = MusicFolder(
          uri: folder.uri,
          displayName: folder.displayName,
          dateAdded: folder.dateAdded,
          isRemovable: storageInfo.isRemovable,
          mediaStoreVolume: storageInfo.mediaStoreVolume,
          volumeState: storageInfo.state,
        );
        await _saveFolderToPrefs(refreshedFolder);
        // Preserve the existing folder's song count, scan info and Deep Scan
        // override, or recreate the row when Android restored preferences but
        // not the excluded Isar database.
        await FolderRepository().restoreFolderRecord(
          uri: folder.uri,
          displayName: folder.displayName,
          dateAdded: folder.dateAdded,
          isRemovable: storageInfo.isRemovable,
          mediaStoreVolume: storageInfo.mediaStoreVolume,
          state: storageInfo.state,
        );
        await _invalidateScanRoot(folder.uri, reason: 'permission_refreshed');
        return refreshedFolder;
      }
      if (foldersOverlap(folder.uri, uri)) {
        throw FolderAlreadyExistsException(
          'This folder overlaps with "${folder.displayName}". Keep only one root to avoid duplicate scans.',
        );
      }
    }

    // Take persistable permission
    final success = await _permissionService.takePersistablePermission(uri);
    if (!success) {
      throw StorageException(l10n.failedToPersistFolderAccess);
    }

    // Get display name
    final displayName = await _getDisplayName(uri) ?? 'Unknown Folder';

    // Resolve storage-volume info (path + MediaStore volume + removable flag).
    final storageInfo = await resolveStorageInfo(uri);

    // Create folder object
    final folder = MusicFolder(
      uri: uri,
      displayName: displayName,
      dateAdded: DateTime.now(),
      isRemovable: storageInfo.isRemovable,
      mediaStoreVolume: storageInfo.mediaStoreVolume,
      volumeState: storageInfo.state,
    );

    // Save to preferences AND database
    await _saveFolderToPrefs(folder);
    await _saveFolderToDatabase(folder);
    await _invalidateScanRoot(uri, reason: 'folder_added');

    return folder;
  }

  Future<void> _invalidateScanRoot(
    String uri, {
    required String reason,
    bool clear = false,
  }) async {
    final key = normalizeFolderIdentifier(uri);
    ScanAuthority.instance.invalidateRoot(key, reason: reason);
    try {
      final repository = ScanIndexRepository();
      if (clear) {
        await repository.clearRoot(key);
      } else {
        await repository.invalidateRoot(key, reason: reason);
      }
    } catch (e) {
      // The scan index is an optional optimization; folder management must not
      // fail when Isar is unavailable.
      devLog('Could not invalidate scan index for $uri: $e');
    }
  }

  /// Remove a music folder, its songs, and release its permission.
  Future<void> removeFolder(String uri) async {
    _invalidateScanRoot(uri, reason: 'folder_removed', clear: true);
    // Release permission
    await _permissionService.releasePersistablePermission(uri);

    // Drop the per-folder fingerprint cache so a later re-add does a full scan.
    await _fingerprintCache.removeFolder(uri);

    // Library songs belong to the folder; dropping only the folder entry
    // would leave them orphaned.
    await SongRepository().deleteSongsForFolder(uri);

    // Remove from preferences AND database
    await _removeFolderFromPrefs(uri);
    await _removeFolderFromDatabase(uri);
  }

  /// Get all saved music folders.
  Future<List<MusicFolder>> getSavedFolders() async {
    final prefs = await SharedPreferences.getInstance();
    final foldersJson = prefs.getStringList(_prefKey) ?? [];

    // Overlay live volume state from the DB; prefs only captures add-time
    // state, while the scanner updates isRemovable/volumeState in the entity.
    final entities = {
      for (final e in await FolderRepository().getAllFolders()) e.uri: e,
    };

    final folders = <MusicFolder>[];
    for (final json in foldersJson) {
      try {
        final map = _parseJsonString(json);
        final folder = MusicFolder.fromJson(map);
        final entity = entities[folder.uri];
        if (entity != null) {
          folders.add(
            MusicFolder(
              uri: folder.uri,
              displayName: folder.displayName,
              dateAdded: folder.dateAdded,
              isRemovable: entity.isRemovable ?? folder.isRemovable,
              mediaStoreVolume:
                  entity.mediaStoreVolume ?? folder.mediaStoreVolume,
              volumeState: entity.volumeState ?? folder.volumeState,
            ),
          );
        } else {
          folders.add(folder);
        }
      } catch (e) {
        // Skip invalid entries
      }
    }
    return folders;
  }

  /// Scan a folder for audio files (Fast Scan - no metadata).
  /// Returns a list of discovered audio files with basic info.
  Future<List<AudioFileInfo>> scanFolder(
    String folderUri, {
    bool filterNonMusicFilesAndFolders = true,
  }) async {
    final result = await scanFolderDetailed(
      folderUri,
      filterNonMusicFilesAndFolders: filterNonMusicFilesAndFolders,
    );
    return result.files;
  }

  /// Scan a folder and report whether the tree walk was authoritative.
  ///
  /// Callers that delete missing rows must use this variant: an empty [files]
  /// list with [FolderScanResult.rootAccessible] false means access was lost,
  /// not that the folder is empty.
  Future<FolderScanResult> scanFolderDetailed(
    String folderUri, {
    bool filterNonMusicFilesAndFolders = true,
  }) async {
    try {
      final result = await _channel
          .invokeMethod<Map<dynamic, dynamic>>('listAudioFiles', {
            'uri': folderUri,
            'filterNonMusicFilesAndFolders': filterNonMusicFilesAndFolders,
          });

      if (result == null) {
        return const FolderScanResult(rootAccessible: false, complete: false);
      }

      return FolderScanResult.fromMap(result.cast<String, dynamic>());
    } on PlatformException catch (e) {
      throw StorageException('Failed to scan folder: ${e.message}');
    }
  }

  Future<List<PlaylistFileInfo>> scanPlaylistFiles(
    String folderUri, {
    bool filterNonMusicFilesAndFolders = true,
  }) async {
    try {
      final result = await _channel
          .invokeMethod<List<dynamic>>('listPlaylistFiles', {
            'uri': folderUri,
            'filterNonMusicFilesAndFolders': filterNonMusicFilesAndFolders,
          });

      if (result == null) return [];

      return result
          .cast<Map<dynamic, dynamic>>()
          .map((map) => PlaylistFileInfo.fromMap(map.cast<String, dynamic>()))
          .toList();
    } on PlatformException catch (e) {
      throw StorageException('Failed to scan playlists: ${e.message}');
    }
  }

  /// Fetch rich metadata for a list of audio file URIs.
  ///
  /// When [technicalOnly] is true, native extraction returns only stream
  /// properties (duration, sample rate, bit depth, bitrate) so indexed tags
  /// are not replaced by a second tag parse.
  Future<List<AudioFileInfo>> fetchMetadata(
    List<String> uris, {
    bool technicalOnly = false,
  }) async {
    try {
      final result = await _channel.invokeMethod<List<dynamic>>(
        'fetchAudioMetadata',
        {'uris': uris, 'technicalOnly': technicalOnly},
      );

      return _parseMetadataResult(result);
    } on PlatformException catch (e) {
      throw StorageException('Failed to fetch metadata: ${e.message}');
    }
  }

  static List<AudioFileInfo> _parseMetadataResult(List<dynamic>? result) {
    if (result == null) return [];
    return result
        .cast<Map<dynamic, dynamic>>()
        .map((map) => AudioFileInfo.fromMap(map.cast<String, dynamic>()))
        .toList();
  }

  /// Budgeted metadata probe used by the shared extraction scheduler.
  ///
  /// Fakes/tests usually override [fetchMetadata]; preserve that seam by
  /// delegating to it for subclasses.
  Future<List<AudioFileInfo>> fetchMetadataBounded(
    List<String> uris, {
    bool technicalOnly = false,
    int maxWorkers = 1,
    String? requestId,
  }) async {
    if (runtimeType != MusicFolderService) {
      return fetchMetadata(uris, technicalOnly: technicalOnly);
    }
    try {
      final result = await _channel
          .invokeMethod<List<dynamic>>('fetchAudioMetadata', {
            'uris': uris,
            'technicalOnly': technicalOnly,
            'maxWorkers': maxWorkers.clamp(1, 8),
            if (requestId != null) 'requestId': requestId,
          });
      return _parseMetadataResult(result);
    } on PlatformException catch (e) {
      throw StorageException('Failed to fetch metadata: ${e.message}');
    }
  }

  /// Cooperatively stops an in-flight bounded metadata request.
  Future<void> cancelAudioMetadata(String requestId) async {
    if (runtimeType != MusicFolderService) return;
    try {
      await _channel.invokeMethod<void>('cancelAudioMetadata', {
        'requestId': requestId,
      });
    } catch (_) {
      // Best effort; the native request also stops when it returns.
    }
  }

  /// Device facts used to pick a starting extraction concurrency tier.
  Future<ScanDeviceProfile> fetchScanDeviceProfile() async {
    try {
      final result = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'getScanDeviceProfile',
      );
      if (result == null) return ScanDeviceProfile.unknown;
      return ScanDeviceProfile.fromMap(result.cast<String, dynamic>());
    } catch (_) {
      return ScanDeviceProfile.unknown;
    }
  }

  Future<Uint8List?> fetchEmbeddedArtwork(String uri) async {
    try {
      return await _channel.invokeMethod<Uint8List>('fetchEmbeddedArtwork', {
        'uri': uri,
      });
    } on PlatformException catch (e) {
      throw StorageException('Failed to fetch album art: ${e.message}');
    }
  }

  /// Last-modified/size fingerprint for a SAF document, used to invalidate
  /// cached artwork when the underlying audio file or sibling cover changes.
  Future<String?> getContentUriFingerprint(String uri) async {
    try {
      return await _channel.invokeMethod<String>('getContentUriFingerprint', {
        'uri': uri,
      });
    } catch (_) {
      return null;
    }
  }

  /// Reads a folder-cover image (cover.jpg, folder.png, …) sitting next to
  /// [uri]. Needed for SAF `content://` sources, whose sibling files dart:io
  /// cannot enumerate. Returns null when no cover exists.
  Future<Uint8List?> fetchSiblingArtwork(String uri) async {
    try {
      return await _channel.invokeMethod<Uint8List>('readSiblingArtwork', {
        'uri': uri,
      });
    } on PlatformException catch (e) {
      throw StorageException('Failed to fetch sibling artwork: ${e.message}');
    }
  }

  /// Stages a content URI into the shared playback cache and returns the
  /// absolute staged path. [maxSizeBytes] optionally refuses to copy
  /// oversized sources (returns null) — used by metadata enrichment, not
  /// playback. [maxStagingBytes] bounds the whole staging dir (oldest files
  /// pruned after the copy); defaults to the playback cache preference.
  Future<String?> cacheUriForPlayback(
    String uri, {
    String? extensionHint,
    int? maxSizeBytes,
    int? maxStagingBytes,
  }) async {
    try {
      return await stagePlaybackUri(
        uri,
        extensionHint: extensionHint,
        maxSizeBytes: maxSizeBytes,
        maxStagingBytes: maxStagingBytes,
      );
    } catch (e) {
      return null;
    }
  }

  /// Scan all saved folders for audio files.
  Stream<AudioFileInfo> scanAllFolders() async* {
    final folders = await getSavedFolders();
    final scheduledRoots = <String>{};
    for (final folder in folders) {
      final normalized = normalizeFolderIdentifier(folder.uri);
      final overlapsExisting = scheduledRoots.any(
        (root) =>
            isSameOrDescendantFolder(normalized, root) ||
            isSameOrDescendantFolder(root, normalized),
      );
      if (overlapsExisting) {
        continue;
      }
      scheduledRoots.add(normalized);
      final files = await scanFolder(folder.uri);
      for (final file in files) {
        yield file;
      }
    }
  }

  Future<String?> _getDisplayName(String uri) async {
    try {
      return await _channel.invokeMethod<String>('getDocumentDisplayName', {
        'uri': uri,
      });
    } catch (e) {
      return null;
    }
  }

  Future<String?> getDocumentDisplayName(String uri) {
    return _getDisplayName(uri);
  }

  Future<String?> resolveFilesystemPath(String uri) async {
    try {
      if (!uri.startsWith('content://')) {
        return uri;
      }

      return await _channel.invokeMethod<String>('resolveTreeUriToPath', {
        'uri': uri,
      });
    } catch (e) {
      return null;
    }
  }

  /// Resolves storage-volume metadata for a folder URI: filesystem path (if
  /// readable), MediaStore volume name, and whether it's removable (USB/SD).
  /// Used to route scans to the right strategy and target the correct
  /// MediaStore volume for external drives.
  Future<StorageVolumeInfo> resolveStorageInfo(String uri) async {
    try {
      final allFiles = await hasAllFilesAccess();
      if (!uri.startsWith('content://')) {
        return StorageVolumeInfo(
          fsPath: uri,
          isPrimary: true,
          state: 'mounted',
          allFilesAccess: allFiles,
        );
      }

      final result = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'resolveStorageInfo',
        {'uri': uri},
      );
      if (result == null) {
        return StorageVolumeInfo(allFilesAccess: allFiles);
      }
      return StorageVolumeInfo.fromMap(result.cast<String, dynamic>());
    } catch (e) {
      return const StorageVolumeInfo();
    }
  }

  /// Best-effort check that a folder still has usable access. Used before
  /// retrying a transient scan failure so a genuinely revoked grant or an
  /// unplugged removable volume is reported immediately instead of retried.
  Future<bool> isFolderAccessible(String uri) async {
    try {
      final info = await resolveStorageInfo(uri);
      if (uri.startsWith('content://')) {
        if (info.isRemovable && !info.isMounted) return false;
        final grant = info.permissionGrant;
        if (grant != null && grant.contains('read=true')) return true;
        final persisted = await _permissionService.getPersistedFolderUris();
        final key = normalizeFolderIdentifier(uri);
        return persisted.any(
          (candidate) => normalizeFolderIdentifier(candidate) == key,
        );
      }
      return info.fsPath != null && info.fsPath!.isNotEmpty && info.isMounted;
    } catch (_) {
      return false;
    }
  }

  /// Whether the app holds All Files Access (Android 11+) or legacy storage
  /// permission (Android 10-). Unlocks raw-filesystem scanning of all volumes.
  Future<bool> hasAllFilesAccess() async {
    try {
      return await _channel.invokeMethod<bool>('hasAllFilesAccess') ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Opens the system All Files Access settings screen. Returns false when the
  /// screen is unavailable (Android 10-) or launching failed.
  Future<bool> requestAllFilesAccess() async {
    try {
      return await _channel.invokeMethod<bool>('requestAllFilesAccess') ??
          false;
    } catch (e) {
      return false;
    }
  }

  Future<SafAudioScanSession> startSafAudioScan(
    String folderUri, {
    bool filterNonMusicFilesAndFolders = true,
  }) async {
    try {
      final sessionId = await _channel
          .invokeMethod<String>('startSafAudioScan', {
            'uri': folderUri,
            'filterNonMusicFilesAndFolders': filterNonMusicFilesAndFolders,
          });
      if (sessionId == null) {
        throw StorageException(l10n.safScanStartNoSession);
      }
      return SafAudioScanSession(this, sessionId);
    } on PlatformException catch (e) {
      throw StorageException('Failed to start SAF scan: ${e.message}');
    }
  }

  Future<SafAudioScanPage> nextSafAudioPage(
    String sessionId, {
    int limit = 500,
  }) async {
    try {
      final result = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'nextSafAudioPage',
        {'sessionId': sessionId, 'limit': limit},
      );
      if (result == null) {
        return const SafAudioScanPage(
          rootAccessible: false,
          complete: false,
          done: true,
        );
      }
      return SafAudioScanPage.fromMap(result.cast<String, dynamic>());
    } on PlatformException catch (e) {
      throw StorageException('Failed to load SAF scan page: ${e.message}');
    }
  }

  Future<bool> closeSafAudioScan(String sessionId) async {
    try {
      final closed = await _channel.invokeMethod<bool>('closeSafAudioScan', {
        'sessionId': sessionId,
      });
      return closed ?? false;
    } on PlatformException {
      return false;
    }
  }

  Future<MediaStoreAudioScanSession> startMediaStoreAudioScan(
    List<String> folderPaths, {
    String? volumeName,
  }) async {
    try {
      final sessionId = await _channel.invokeMethod<String>(
        'startMediaStoreAudioScan',
        {'folderPaths': folderPaths, 'volumeName': volumeName},
      );
      if (sessionId == null) {
        throw StorageException(l10n.mediaStoreScanStartNoSession);
      }
      return MediaStoreAudioScanSession(this, sessionId);
    } on PlatformException catch (e) {
      throw StorageException('Failed to start MediaStore scan: ${e.message}');
    }
  }

  Future<MediaStoreAudioScanPage> nextMediaStoreAudioPage(
    String sessionId, {
    int limit = 500,
  }) async {
    try {
      final result = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'nextMediaStoreAudioPage',
        {'sessionId': sessionId, 'limit': limit},
      );
      if (result == null) {
        return const MediaStoreAudioScanPage(done: true);
      }
      return MediaStoreAudioScanPage.fromMap(result.cast<String, dynamic>());
    } on PlatformException catch (e) {
      throw StorageException(
        'Failed to load MediaStore scan page: ${e.message}',
      );
    }
  }

  Future<bool> closeMediaStoreAudioScan(String sessionId) async {
    try {
      final closed = await _channel.invokeMethod<bool>(
        'closeMediaStoreAudioScan',
        {'sessionId': sessionId},
      );
      return closed ?? false;
    } on PlatformException {
      return false;
    }
  }

  Future<List<AudioFileInfo>> queryMediaStoreAudio(
    List<String> folderPaths, {
    String? volumeName,
  }) async {
    try {
      final result = await _channel.invokeMethod<List<dynamic>>(
        'queryMediaStoreAudio',
        {'folderPaths': folderPaths, 'volumeName': volumeName},
      );
      if (result == null) return [];
      return result
          .cast<Map<dynamic, dynamic>>()
          .map((map) => AudioFileInfo.fromMap(map.cast<String, dynamic>()))
          .toList();
    } on PlatformException catch (e) {
      throw StorageException('Failed to query MediaStore: ${e.message}');
    }
  }

  Future<List<Map<String, dynamic>>> queryMediaStoreNonAudio(
    List<String> folderPaths, {
    String? volumeName,
  }) async {
    try {
      final result = await _channel.invokeMethod<List<dynamic>>(
        'queryMediaStoreNonAudio',
        {'folderPaths': folderPaths, 'volumeName': volumeName},
      );
      if (result == null) return [];
      return result
          .cast<Map<dynamic, dynamic>>()
          .map((map) => map.cast<String, dynamic>())
          .toList();
    } on PlatformException catch (e) {
      throw StorageException(
        'Failed to query MediaStore non-audio: ${e.message}',
      );
    }
  }

  Future<List<String>> queryMediaStoreDeletions(
    List<String> filePaths, {
    String? volumeName,
  }) async {
    try {
      final result = await _channel.invokeMethod<List<dynamic>>(
        'queryMediaStoreDeletions',
        {'filePaths': filePaths, 'volumeName': volumeName},
      );
      if (result == null) return [];
      return result.cast<String>();
    } on PlatformException catch (e) {
      throw StorageException(
        'Failed to check MediaStore deletions: ${e.message}',
      );
    }
  }

  Stream<Map<String, dynamic>> get mediaStoreChanges {
    return _mediastoreEventChannel.receiveBroadcastStream().map(
      (event) => (event as Map<dynamic, dynamic>).cast<String, dynamic>(),
    );
  }

  Future<void> _saveFolderToPrefs(MusicFolder folder) async {
    final prefs = await SharedPreferences.getInstance();
    final foldersJson = prefs.getStringList(_prefKey) ?? [];

    // Check if folder already exists
    final existingIndex = foldersJson.indexWhere((json) {
      try {
        final map = _parseJsonString(json);
        return map['uri'] == folder.uri;
      } catch (e) {
        return false;
      }
    });

    final folderJson = _toJsonString(folder.toJson());

    if (existingIndex >= 0) {
      foldersJson[existingIndex] = folderJson;
    } else {
      foldersJson.add(folderJson);
    }

    await prefs.setStringList(_prefKey, foldersJson);
  }

  Future<void> _removeFolderFromPrefs(String uri) async {
    final prefs = await SharedPreferences.getInstance();
    final foldersJson = prefs.getStringList(_prefKey) ?? [];

    foldersJson.removeWhere((json) {
      try {
        final map = _parseJsonString(json);
        return map['uri'] == uri;
      } catch (e) {
        return false;
      }
    });

    await prefs.setStringList(_prefKey, foldersJson);
  }

  // dart:convert handles booleans, nullables, and proper backslash escaping
  // (the prior hand-rolled code only escaped `"` and couldn't parse bool/null).
  String _toJsonString(Map<String, dynamic> map) => jsonEncode(map);

  Map<String, dynamic> _parseJsonString(String json) =>
      jsonDecode(json) as Map<String, dynamic>;

  Future<void> _saveFolderToDatabase(MusicFolder folder) async {
    final repository = FolderRepository();
    final entity = FolderEntity()
      ..uri = folder.uri
      ..displayName = folder.displayName
      ..dateAdded = folder.dateAdded
      ..songCount = 0
      ..isRemovable = folder.isRemovable
      ..mediaStoreVolume = folder.mediaStoreVolume
      ..volumeState = folder.volumeState;
    await repository.upsertFolder(entity);
  }

  Future<void> _removeFolderFromDatabase(String uri) async {
    final repository = FolderRepository();
    await repository.deleteFolder(uri);
  }

  static Future<bool> deleteDocument({
    required String folderTreeUri,
    required String filePath,
  }) async {
    try {
      return await _channel.invokeMethod<bool>('deleteDocument', {
            'folderTreeUri': folderTreeUri,
            'filePath': filePath,
          }) ??
          false;
    } catch (e) {
      devLog('deleteDocument failed: $e');
      return false;
    }
  }

  static Future<bool> removeFromMediaStore(String filePath) async {
    try {
      return await _channel.invokeMethod<bool>('removeFromMediaStore', {
            'filePath': filePath,
          }) ??
          false;
    } catch (e) {
      devLog('removeFromMediaStore failed: $e');
      return false;
    }
  }
}
