import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../core/utils/dev_log.dart';
import '../data/database.dart';
import '../data/repositories/artist_repository.dart';
import '../data/repositories/song_repository.dart';
import '../src/rust/api/scanner.dart' as rust_scanner;
import 'artwork/artwork_cache_maintenance.dart';
import 'artwork/artwork_cache_migration.dart';
import 'artwork/artwork_cache_preferences.dart';
import 'artwork/artwork_disk_store.dart';
import 'music_folder_service.dart';
import 'player_service.dart';
import 'scanner/extraction_scheduler.dart';
import 'sources/network_source_service.dart';

class AlbumArtService {
  AlbumArtService._();

  static final AlbumArtService instance = AlbumArtService._();

  /// Re-attempt a failed legacy upgrade after this delay (e.g. an SD card was
  /// remounted) without retrying on every widget mount in between.
  static const Duration _legacyUpgradeRetryDelay = Duration(minutes: 30);

  // Lazy so constructing the singleton (or resolving for skipped songs) does
  // not require an initialized database.
  late final SongRepository _songRepository = SongRepository();
  late final ArtistRepository _artistRepository = ArtistRepository();
  late final ArtworkDiskStore _diskStore = ArtworkDiskStore();
  final ArtworkCachePreferencesService _cachePreferences =
      ArtworkCachePreferencesService();
  final MusicFolderService _musicFolderService = MusicFolderService();
  final ExtractionScheduler _scheduler = ExtractionScheduler.instance;
  final Map<
    (String, String?, ExtractionCancellationToken?, String?),
    Future<String?>
  >
  _inFlightResolutions = {};
  final Map<(String, bool), Future<String?>> _inFlightPathRecoveries = {};
  // Standalone files (outside the library) don't have a row for this metadata.
  final Map<(String, String), ({String kind, String fingerprint})>
  _standaloneMetadata = {};
  final Map<String, int> _displayedArtworkReferences = {};
  final Map<String, int> _writingArtworkReferences = {};
  int _usageRevision = 0;
  Future<void>? _startupMigration;

  int get cacheGeneration => _diskStore.clearGeneration;

  /// Latest measured cache usage for live settings updates. Null until a
  /// measurement completes; check [ArtworkDiskUsage.isReliable] before showing
  /// an exact size.
  final ValueNotifier<ArtworkDiskUsage?> cacheUsage = ValueNotifier(null);

  late final ArtworkCacheMaintenance _maintenance = ArtworkCacheMaintenance(
    store: _diskStore,
    referencedProvider: _referencedArtworkPaths,
    protectedProvider: _protectedArtworkPaths,
    isProtected: _isArtworkProtected,
    beforeEviction: () => _startupMigration ??= _runMigration(),
    onUsage: (usage) {
      _usageRevision++;
      cacheUsage.value = usage;
    },
    onEvicted: () {
      // Evicted shared paths must not be served from validation/recent-path
      // caches; on-demand display re-resolves and rebuilds them.
      _recentValidations.clear();
    },
  );

  late final ArtworkCacheMigration _migration = ArtworkCacheMigration(
    store: _diskStore,
    songRepository: _songRepository,
    artistRepository: _artistRepository,
    isProtected: _isArtworkProtected,
  );

  // Recently validated artwork paths for display callers (image widgets and
  // Orbit lookahead). Metadata-only index; decoded images stay in Flutter's
  // ImageCache. This avoids re-running source fingerprint checks during a
  // burst of mounts while scrolling, and is invalidated after resets/changes.
  static const int _recentValidationMaxEntries = 512;
  static const Duration _recentValidationTtl = Duration(seconds: 60);
  final Map<String, _RecentArtworkValidation> _recentValidations = {};

  final Map<(String, String), DateTime> _failedLegacyUpgrades = {};

  // ponytail: album tracks share one folder cover; cache the raw bytes so a
  // 20-track album reads cover.jpg once, not 20 times.
  final Map<String, _FolderCoverEntry> _folderCoverCache = {};

  /// Points the cache at [dir]. Test-only: avoids platform channels and the
  /// database when verifying byte preservation.
  @visibleForTesting
  set debugArtworkDirectoryOverride(Directory? dir) {
    _diskStore.debugDirectoryOverride = dir;
    _maintenance.cancelScheduled();
    _startupMigration = null;
    _inFlightResolutions.clear();
    _inFlightPathRecoveries.clear();
    _failedLegacyUpgrades.clear();
    _recentValidations.clear();
    _standaloneMetadata.clear();
    _folderCoverCache.clear();
    _displayedArtworkReferences.clear();
    _writingArtworkReferences.clear();
    _usageRevision++;
    cacheUsage.value = null;
  }

  @visibleForTesting
  Future<String> cacheArtworkBytesForTest(Uint8List raw) async {
    return (await _writeAndPublish(
      raw,
      cacheGeneration,
      (path) async => path,
    ))!;
  }

  /// True for any auto-extracted artwork file this service owns. Custom
  /// overrides and network markers deliberately do not match. Accepts both the
  /// absolute cache-file path stored in the DB and bare legacy cache keys.
  static bool isManagedArtworkPath(String? path) =>
      ArtworkDiskStore.isManagedPath(path);

  /// Protocol cover markers (e.g. `subsonic-cover://...`) stored in the DB are
  /// inputs to the cache, not displayable image files.
  static bool isNetworkCoverPath(String? path) {
    if (path == null || path.isEmpty) return false;
    final scheme = Uri.tryParse(path)?.scheme;
    return scheme != null && scheme.endsWith('-cover');
  }

  /// True for artwork written by an older lossy cache version (v1/v2). These
  /// remain usable as fallbacks but should be re-extracted when possible.
  static bool isLegacyArtworkPath(String? path) =>
      ArtworkDiskStore.isLossyLegacyPath(path);

  static String _md5Hex(List<int> bytes) => md5.convert(bytes).toString();

  Future<({String? kind, String? fingerprint})> _sourceMetadataFor(
    String audioSourcePath,
    String existingPath, {
    String? sourceKind,
    String? sourceFingerprint,
  }) async {
    if (sourceKind != null && sourceFingerprint != null) {
      return (kind: sourceKind, fingerprint: sourceFingerprint);
    }
    final parsed = ArtworkDiskStore.parseV3Key(existingPath);
    if (parsed != null) {
      return (kind: parsed.kind, fingerprint: parsed.fingerprint);
    }
    try {
      final stored = await _songRepository.getArtworkSourceMetadata(
        audioSourcePath,
        existingPath,
      );
      if (stored != null) return stored;
    } catch (_) {}
    return _standaloneMetadata[(audioSourcePath, existingPath)] ??
        (kind: null, fingerprint: null);
  }

  Future<String?> _audioFileFingerprint(String audioSourcePath) async {
    if (audioSourcePath.startsWith('content://')) {
      return _musicFolderService.getContentUriFingerprint(audioSourcePath);
    }
    try {
      final stat = await File(_plainPathOf(audioSourcePath)).stat();
      if (stat.type == FileSystemEntityType.notFound) return null;
      return '${stat.size}:${stat.modified.millisecondsSinceEpoch}';
    } catch (_) {
      return null;
    }
  }

  Future<String?> _folderFileFingerprint(
    String plainAudioPath,
    String? coverPath,
  ) async {
    try {
      final dir = File(plainAudioPath).parent;
      if (!await dir.exists()) return null;
      if (coverPath == null) {
        final selected = await _findFolderCoverFile(plainAudioPath);
        if (selected == null) return null;
        final stat = await selected.stat();
        if (stat.type == FileSystemEntityType.notFound) return null;
        return '${selected.path}:${stat.size}:${stat.modified.millisecondsSinceEpoch}';
      }
      final stat = await File(coverPath).stat();
      if (stat.type == FileSystemEntityType.notFound) return null;
      return '$coverPath:${stat.size}:${stat.modified.millisecondsSinceEpoch}';
    } catch (_) {
      return null;
    }
  }

  /// Whether the managed cache entry still matches its source. Returns null
  /// when no source metadata exists or the source cannot be inspected (unmounted
  /// card, unavailable provider) so callers retain the last usable artwork
  /// instead of clearing.
  Future<bool?> _isCacheEntryFresh(
    String audioSourcePath, {
    required String? kind,
    required String? storedFingerprint,
  }) async {
    if (kind == null || storedFingerprint == null) return null;
    if (kind == 'x' || kind == 'n') return true;
    if (kind == 'e') {
      final current = await _audioFileFingerprint(audioSourcePath);
      if (current == null) return null;
      return storedFingerprint == _md5Hex(utf8.encode(current));
    }
    if (kind == 'f') {
      String? current;
      if (audioSourcePath.startsWith('content://')) {
        current = await _audioFileFingerprint(audioSourcePath);
      } else {
        final plain = _plainPathOf(audioSourcePath);
        final dir = File(plain).parent;
        if (!await dir.exists()) return null;
        current = await _folderFileFingerprint(plain, null) ?? 'missing';
      }
      if (current == null) return null;
      return storedFingerprint == _md5Hex(utf8.encode(current));
    }
    return false;
  }

  Future<String?> resolveArtworkPath({
    String? existingPath,
    required String audioSourcePath,
    String? sourceKind,
    String? sourceFingerprint,
    ExtractionPriority priority = ExtractionPriority.interactive,
    ExtractionCancellationToken? token,
    bool useValidationCache = false,
    int? expectedCacheGeneration,
  }) => _resolveArtwork(
    existingPath: existingPath,
    audioSourcePath: audioSourcePath,
    sourceKind: sourceKind,
    sourceFingerprint: sourceFingerprint,
    priority: priority,
    token: token,
    useValidationCache: useValidationCache,
    generation: expectedCacheGeneration ?? cacheGeneration,
  );

  Future<String?> _resolveArtwork({
    required String? existingPath,
    required String audioSourcePath,
    required int generation,
    String? sourceKind,
    String? sourceFingerprint,
    ExtractionPriority priority = ExtractionPriority.interactive,
    ExtractionCancellationToken? token,
    bool useValidationCache = false,
    String? failedPath,
  }) async {
    bool isCurrent() =>
        generation == cacheGeneration && token?.isCancelled != true;
    if (audioSourcePath.isEmpty || !isCurrent()) return null;
    final uri = Uri.tryParse(audioSourcePath);
    final isNetwork = uri != null && isSupportedNetworkProtocol(uri.scheme);
    if (useValidationCache && !isNetwork && failedPath == null) {
      final recent = peekRecentlyResolvedPath(
        audioSourcePath,
        existingPath: existingPath,
      );
      if (recent != null && await _isUsableImagePath(recent) && isCurrent()) {
        unawaited(_diskStore.touch(recent));
        return recent;
      }
    }

    if (!isCurrent()) return null;
    final key = (audioSourcePath, existingPath, token, failedPath);
    final future = _inFlightResolutions.putIfAbsent(
      key,
      () => isNetwork
          ? _resolveNetworkArtwork(
              audioSourcePath,
              uri,
              existingPath: existingPath,
              failedPath: failedPath,
              generation: generation,
              isCurrent: isCurrent,
            )
          : _resolveLocalArtwork(
              audioSourcePath,
              existingPath: existingPath,
              failedPath: failedPath,
              sourceKind: sourceKind,
              sourceFingerprint: sourceFingerprint,
              priority: priority,
              token: token,
              generation: generation,
              isCurrent: isCurrent,
            ),
    );
    try {
      final resolved = await future;
      if (!isCurrent()) return null;
      if (!isNetwork) {
        if (resolved != null) {
          _rememberRecentValidation(audioSourcePath, existingPath, resolved);
        } else if (_recentValidations[audioSourcePath]?.existingPath ==
            existingPath) {
          _recentValidations.remove(audioSourcePath);
        }
      }
      if (resolved != null) unawaited(_diskStore.touch(resolved));
      return resolved;
    } finally {
      if (identical(_inFlightResolutions[key], future)) {
        _inFlightResolutions.remove(key);
      }
    }
  }

  Future<String?> _resolveLocalArtwork(
    String audioSourcePath, {
    required String? existingPath,
    required String? failedPath,
    required String? sourceKind,
    required String? sourceFingerprint,
    required ExtractionPriority priority,
    required ExtractionCancellationToken? token,
    required int generation,
    required bool Function() isCurrent,
  }) async {
    final managed = isManagedArtworkPath(existingPath);
    final usable =
        existingPath != failedPath && await _isUsableImagePath(existingPath);
    if (!isCurrent()) return null;
    if (usable && !managed) return existingPath;

    var knownStale = false;
    if (managed && existingPath != null) {
      final metadata = await _sourceMetadataFor(
        audioSourcePath,
        existingPath,
        sourceKind: sourceKind,
        sourceFingerprint: sourceFingerprint,
      );
      final fresh = await _isCacheEntryFresh(
        audioSourcePath,
        kind: metadata.kind,
        storedFingerprint: metadata.fingerprint,
      );
      if (!isCurrent()) return null;
      if (usable && fresh == true) return existingPath;
      knownStale = fresh == false;
      if (!knownStale && !usable) {
        final alias = await _migratedPath(existingPath);
        if (alias != null &&
            alias != failedPath &&
            await _isUsableImagePath(alias) &&
            isCurrent()) {
          return alias;
        }
      }
    }

    final legacy = isLegacyArtworkPath(existingPath);
    final legacyKey = (audioSourcePath, existingPath ?? '');
    if (legacy && usable) {
      final failedAt = _failedLegacyUpgrades[legacyKey];
      if (failedAt != null &&
          DateTime.now().difference(failedAt) < _legacyUpgradeRetryDelay) {
        return existingPath;
      }
    }
    if (!isCurrent()) return null;
    final source = await _loadArtworkSource(
      audioSourcePath,
      priority: priority,
      token: token,
    );
    if (!isCurrent()) return null;
    if (source == null) {
      if (!knownStale && managed) {
        // An unavailable source must not discard a recoverable pointer.
        if (legacy && usable) {
          _putRecent(_failedLegacyUpgrades, legacyKey, DateTime.now());
        }
        return usable ? existingPath : null;
      }
      if (existingPath == null) return null;
      return _persistLocalArtwork(
        audioSourcePath,
        null,
        expectedPath: existingPath,
        isCurrent: isCurrent,
      );
    }
    _failedLegacyUpgrades.remove(legacyKey);
    return _writeAndPublish(
      source.bytes,
      generation,
      (path) => _persistLocalArtwork(
        audioSourcePath,
        path,
        expectedPath: existingPath,
        sourceKind: source.kind,
        sourceFingerprint: _md5Hex(utf8.encode(source.fingerprint)),
        isCurrent: isCurrent,
      ),
      isCurrent: isCurrent,
    );
  }

  Future<String?> _resolveNetworkArtwork(
    String audioPath,
    Uri uri, {
    required String? existingPath,
    required String? failedPath,
    required int generation,
    required bool Function() isCurrent,
  }) async {
    final row = await _songRepository.getSongForNetworkArtwork(audioPath);
    if (!isCurrent()) return null;
    final marker = row == null ? existingPath : row.albumArtPath;
    if (marker == null || marker.isEmpty) return null;
    final service = networkSourceServiceFor(uri.scheme);
    if (!marker.startsWith(service.coverScheme)) {
      return !isManagedArtworkPath(marker) && await _isUsableImagePath(marker)
          ? marker
          : null;
    }

    final previousPath = row?.cachedNetworkArtworkPath;
    void sync(String path) => _syncPlaybackArtwork(audioPath, path, {
      marker,
      ?previousPath,
      if (isManagedArtworkPath(existingPath)) existingPath,
    });
    if (previousPath != null &&
        previousPath != failedPath &&
        await _isUsableImagePath(previousPath) &&
        isCurrent()) {
      sync(previousPath);
      return previousPath;
    }

    if (!isCurrent()) return null;
    final serverId = int.tryParse(uri.host);
    if (serverId == null) return null;
    final server = await Database.networkServers.get(serverId);
    if (server == null || !isCurrent()) return null;
    final coverId = marker.substring(service.coverScheme.length);
    if (coverId.isEmpty) return null;
    final Uint8List bytes;
    try {
      bytes = Uint8List.fromList(await service.getCoverArt(server, coverId));
    } catch (_) {
      return null;
    }
    if (!isCurrent() || !_isValidArtworkBytes(bytes)) return null;
    return _writeAndPublish(bytes, generation, (path) async {
      if (row != null &&
          !await _songRepository.saveNetworkArtwork(
            row,
            path,
            isCurrent: isCurrent,
          )) {
        final current = await _songRepository.getSongForNetworkArtwork(
          audioPath,
        );
        final currentPath = current?.cachedNetworkArtworkPath;
        return isCurrent() && await _isUsableImagePath(currentPath)
            ? currentPath
            : null;
      }
      if (!isCurrent()) return null;
      sync(path);
      return path;
    }, isCurrent: isCurrent);
  }

  /// Last validated local artwork path for [audioSourcePath], if recent.
  /// Display code can use this while expensive revalidation is paused.
  String? peekRecentlyResolvedPath(
    String audioSourcePath, {
    String? existingPath,
  }) {
    final recent = _recentValidations[audioSourcePath];
    if (recent == null) return null;
    if (DateTime.now().difference(recent.validatedAt) > _recentValidationTtl) {
      _recentValidations.remove(audioSourcePath);
      return null;
    }
    return recent.existingPath == existingPath ? recent.path : null;
  }

  /// Drop a cached validation result after a decode failure, reset, or explicit
  /// artwork replacement so the next resolution re-checks the source.
  void invalidateRecentArtworkValidation(String audioSourcePath) {
    _recentValidations.remove(audioSourcePath);
  }

  void _rememberRecentValidation(
    String audioSourcePath,
    String? existingPath,
    String path,
  ) {
    _putRecent(
      _recentValidations,
      audioSourcePath,
      _RecentArtworkValidation(
        existingPath: existingPath,
        path: path,
        validatedAt: DateTime.now(),
      ),
    );
  }

  void _putRecent<K, V>(Map<K, V> entries, K key, V value) {
    entries.remove(key);
    entries[key] = value;
    while (entries.length > _recentValidationMaxEntries) {
      entries.remove(entries.keys.first);
    }
  }

  /// Resolve an explicitly tagged artist portrait from [audioSourcePath].
  /// Only ID3/APE picture types 7, 8 and 10 qualify; album covers and folder
  /// images are intentionally not used here.
  Future<String?> resolveArtistArtworkPath({
    required String artistName,
    required ArtistEntity? expected,
    required String audioSourcePath,
    ExtractionPriority priority = ExtractionPriority.interactive,
    int? expectedCacheGeneration,
    String? requiredDigest,
  }) async {
    final generation = expectedCacheGeneration ?? cacheGeneration;
    bool isCurrent() => generation == cacheGeneration;
    if (audioSourcePath.isEmpty || !isCurrent()) return null;
    final raw = await _loadArtistArtworkBytes(
      audioSourcePath,
      priority: priority,
    );
    if (raw == null || !_isValidArtworkBytes(raw) || !isCurrent()) return null;
    if (requiredDigest != null && _md5Hex(raw) != requiredDigest) {
      return null;
    }
    return _writeAndPublish(raw, generation, (path) async {
      final saved = await _artistRepository.setArtIfUnchanged(
        artistName,
        path,
        expected: expected,
        isCurrent: isCurrent,
        source: ArtistArtSource.embeddedArtist,
        audioSourcePath: audioSourcePath,
        checkedAt: DateTime.now(),
      );
      return saved ? path : null;
    }, isCurrent: isCurrent);
  }

  /// Keep the canonical file pinned from before the write until its new
  /// reference has been published. Maintenance may be using an older DB view.
  Future<String?> _writeAndPublish(
    Uint8List raw,
    int generation,
    Future<String?> Function(String) publish, {
    bool Function()? isCurrent,
  }) async {
    bool canPublish() =>
        generation == cacheGeneration && (isCurrent?.call() ?? true);
    if (!canPublish()) return null;
    final digest = _md5Hex(raw);
    final path = await _diskStore.pathForDigest(digest);
    if (!canPublish()) return null;
    _writingArtworkReferences[path] =
        (_writingArtworkReferences[path] ?? 0) + 1;
    _maintenance.protectDuringPass(path);
    try {
      final written = await _diskStore.store(
        raw,
        digest: digest,
        expectedGeneration: generation,
      );
      if (!canPublish()) return null;
      final published = await publish(written);
      return canPublish() ? published : null;
    } on ArtworkWriteCancelledException {
      return null;
    } finally {
      final next = (_writingArtworkReferences[path] ?? 0) - 1;
      if (next <= 0) {
        _writingArtworkReferences.remove(path);
        if (generation == cacheGeneration) _maintenance.protectionReleased();
      } else {
        _writingArtworkReferences[path] = next;
      }
      if (generation == cacheGeneration) _maintenance.schedule();
    }
  }

  /// Resolves artwork for [songs] that have no usable pointer yet. Safe to
  /// run detached after a scan: already-resolved songs short-circuit on the
  /// [resolveArtworkPath] existence check, network songs are skipped (their
  /// covers resolve lazily via the marker).
  ///
  /// In [ArtworkLoadingMode.smart], background extraction is skipped entirely
  /// and visible/playing tiles resolve on demand. In full-library mode,
  /// never-extracted songs are backfilled; evicted pointers are left for
  /// on-demand recovery so unchanged scans do not re-extract and evict in a
  /// loop.
  ///
  /// [onProgress] reports `(completed, total)` after every song, including
  /// skipped and failed ones, so callers can show a deterministic count.
  Future<void> resolveMissingArtwork(
    List<SongEntity> songs, {
    void Function(int completed, int total)? onProgress,
    ExtractionPriority priority = ExtractionPriority.maintenance,
    ExtractionCancellationToken? token,
    int? expectedCacheGeneration,
  }) async {
    final generation = expectedCacheGeneration ?? cacheGeneration;
    final total = songs.length;
    var completed = 0;
    onProgress?.call(completed, total);
    final loadingMode = await _cachePreferences.getLoadingMode();
    for (final song in songs) {
      if (token?.isCancelled == true || generation != cacheGeneration) break;
      try {
        final path = song.filePath;
        if (path.isEmpty) continue;
        final scheme = Uri.tryParse(path)?.scheme;
        if (isSupportedNetworkProtocol(scheme)) continue;
        if (loadingMode == ArtworkLoadingMode.smart) continue;
        // Legacy lossy cache files are upgraded when the cover is actually
        // displayed, not during a whole-library backfill: SAF extraction may
        // stage each file and this pass is detached from user-visible work.
        if (isLegacyArtworkPath(song.albumArtPath)) continue;
        // An evicted v4 pointer is intentionally left for on-demand recovery.
        if (ArtworkDiskStore.isV4Path(song.albumArtPath) &&
            !await _isUsableImagePath(song.albumArtPath)) {
          continue;
        }
        // One unreadable/corrupt file must not abort artwork backfill for the
        // rest of the folder.
        try {
          await resolveArtworkPath(
            existingPath: song.albumArtPath,
            audioSourcePath: path,
            sourceKind: song.artworkSourceKind,
            sourceFingerprint: song.artworkSourceFingerprint,
            priority: priority,
            token: token,
            expectedCacheGeneration: generation,
          );
        } on ExtractionCancelledException {
          break;
        } catch (error) {
          if (token?.isCancelled == true) break;
          debugPrint('Artwork resolve failed for $path: $error');
        }
      } finally {
        completed++;
        onProgress?.call(completed, total);
      }
    }
  }

  Future<ArtworkDiskUsage> refreshCacheUsage() async {
    final generation = cacheGeneration;
    final revision = ++_usageRevision;
    final usage = await _diskStore.measure();
    if (generation == cacheGeneration && revision == _usageRevision) {
      cacheUsage.value = usage;
    }
    return usage;
  }

  /// Legacy numeric accessor: -1 when measurement was partial so callers do
  /// not present a false exact size.
  Future<int> getCacheSize() async {
    final usage = await refreshCacheUsage();
    return usage.isReliable ? usage.bytes : -1;
  }

  /// Removes managed cache files. DB pointers are deliberately retained so
  /// mounts recover art on demand. In-flight writes that began before this
  /// call are discarded rather than repopulating the cleared cache.
  Future<ArtworkClearResult> clearCache() async {
    final clearing = _diskStore.clear();
    _maintenance.cancelScheduled();
    _inFlightResolutions.clear();
    _inFlightPathRecoveries.clear();
    _failedLegacyUpgrades.clear();
    _recentValidations.clear();
    _folderCoverCache.clear();
    try {
      return await clearing;
    } finally {
      await refreshCacheUsage();
    }
  }

  /// Re-extracts and atomically rewrites a managed cache entry that failed to
  /// decode. Content-addressed files may be shared by many songs, so this
  /// repairs the canonical file instead of deleting it out from under other
  /// displays. Only callers that resolved [failedPath] as cache output should
  /// use this path; custom artwork is never touched.
  Future<String?> recoverManagedArtworkAfterDecodeFailure({
    required String failedPath,
    required String audioSourcePath,
    required String? existingPath,
  }) async {
    invalidateRecentArtworkValidation(audioSourcePath);
    if (!isManagedArtworkPath(failedPath) || audioSourcePath.isEmpty) {
      return null;
    }
    try {
      return await _resolveArtwork(
        audioSourcePath: audioSourcePath,
        existingPath: existingPath,
        failedPath: failedPath,
        generation: cacheGeneration,
      );
    } catch (error) {
      devLog('Artwork decode recovery failed for $audioSourcePath: $error');
      return null;
    }
  }

  Future<void> _runMigration() async {
    final generation = cacheGeneration;
    try {
      final migration = await _migration.run();
      if (generation == cacheGeneration && migration.migratedRows > 0) {
        _recentValidations.clear();
        PlayerService().syncMigratedAlbumArtPaths(migration.replacements);
      }
    } catch (error) {
      devLog('Artwork cache migration failed: $error');
    }
  }

  /// Runs the initial migration and trim after the first frame.
  Future<void> runStartupMaintenance() async {
    try {
      await runCacheMaintenance();
    } catch (error) {
      devLog('Artwork cache maintenance failed: $error');
    }
  }

  Future<ArtworkCacheRunResult> runCacheMaintenance({int? limitBytes}) =>
      _maintenance.runNow(limitBytes: limitBytes);

  Future<String?> _migratedPath(String path) async {
    final key = ArtworkDiskStore.parseV3Key(path);
    if (key == null) return null;
    final canonical = await _diskStore.pathForDigest(key.digest);
    return path ==
            '${File(canonical).parent.path}/${ArtworkDiskStore.nameOf(path)}'
        ? canonical
        : null;
  }

  /// A path-only preview can recover the exact image even when it has no song
  /// or artist information of its own. Never substitute a different cover
  /// just because one of the original references has since changed.
  Future<String?> resolveManagedArtworkPath(
    String path, {
    bool repair = false,
  }) async {
    if (!isManagedArtworkPath(path)) return null;
    final generation = cacheGeneration;
    if (!repair && await _isUsableImagePath(path)) {
      return generation == cacheGeneration ? path : null;
    }
    if (generation != cacheGeneration) return null;
    final key = (path, repair);
    final future = _inFlightPathRecoveries.putIfAbsent(
      key,
      () => _recoverPath(path, repair, generation),
    );
    try {
      final resolved = await future;
      return generation == cacheGeneration ? resolved : null;
    } catch (error) {
      devLog('Could not recover artwork at $path: $error');
      return null;
    } finally {
      if (identical(_inFlightPathRecoveries[key], future)) {
        _inFlightPathRecoveries.remove(key);
      }
    }
  }

  Future<String?> _recoverPath(String path, bool repair, int generation) async {
    final alias = await _migratedPath(path);
    if (alias != null && await _isUsableImagePath(alias)) return alias;
    final digest =
        ArtworkDiskStore.v4DigestOf(path) ??
        ArtworkDiskStore.parseV3Key(path)?.digest;
    for (final reference in {path, ?alias}) {
      if (generation != cacheGeneration) return null;
      final resolved = await _recoverReferencedArtwork(
        reference,
        failedPath: repair && reference == path ? path : null,
        digest: digest,
        generation: generation,
      );
      if (resolved != null) return resolved;
    }
    return null;
  }

  Future<String?> _recoverReferencedArtwork(
    String reference, {
    required String? failedPath,
    required String? digest,
    required int generation,
  }) async {
    final sources = await _songRepository.findAudioSourcePathsForArtworkPath(
      reference,
    );
    for (final source in sources) {
      if (generation != cacheGeneration) return null;
      try {
        final resolved = await _resolveArtwork(
          audioSourcePath: source,
          existingPath: reference,
          failedPath: failedPath,
          generation: generation,
        );
        if (resolved != null &&
            (resolved == reference ||
                (digest != null &&
                    ArtworkDiskStore.v4DigestOf(resolved) == digest) ||
                (digest == null && isLegacyArtworkPath(reference)))) {
          return resolved;
        }
      } catch (error) {
        devLog('Album artwork recovery failed for $source: $error');
      }
    }

    final artists = await _artistRepository.findEmbeddedArtistsByArtPath(
      reference,
    );
    for (final artist in artists) {
      if (generation != cacheGeneration) return null;
      final origin = artist.artworkAudioSourcePath;
      final candidates = origin == null
          ? await _songRepository.findLocalArtworkSourcesForArtist(artist.name)
          : {origin};
      for (final source in candidates) {
        if (generation != cacheGeneration) return null;
        try {
          final resolved = await resolveArtistArtworkPath(
            artistName: artist.name,
            expected: artist,
            audioSourcePath: source,
            expectedCacheGeneration: generation,
            requiredDigest: digest,
          );
          if (resolved != null) return resolved;
        } catch (error) {
          devLog('Artist artwork recovery failed for $source: $error');
        }
      }
    }
    return null;
  }

  /// Pin an image while it is painted so maintenance does not evict it.
  void trackArtworkDisplay(String? path) {
    if (!isManagedArtworkPath(path)) return;
    final key = path!;
    _displayedArtworkReferences[key] =
        (_displayedArtworkReferences[key] ?? 0) + 1;
    unawaited(_diskStore.touch(key));
  }

  void untrackArtworkDisplay(String? path) {
    if (!isManagedArtworkPath(path)) return;
    final key = path!;
    final next = (_displayedArtworkReferences[key] ?? 0) - 1;
    if (next <= 0) {
      _displayedArtworkReferences.remove(key);
      _maintenance.protectionReleased();
    } else {
      _displayedArtworkReferences[key] = next;
    }
  }

  Set<String> _protectedArtworkPaths() {
    final protected = <String>{
      ..._displayedArtworkReferences.keys,
      ..._writingArtworkReferences.keys,
    };
    if (Database.isOpen) {
      final current = PlayerService().currentSongNotifier.value?.albumArt;
      if (current != null && isManagedArtworkPath(current)) {
        protected.add(current);
      }
    }
    return protected;
  }

  bool _isArtworkProtected(String path) =>
      _displayedArtworkReferences.containsKey(path) ||
      _writingArtworkReferences.containsKey(path) ||
      (Database.isOpen &&
          PlayerService().currentSongNotifier.value?.albumArt == path);

  Future<Set<String>> _referencedArtworkPaths() async {
    final referenced = await _songRepository.getReferencedAlbumArtPaths();
    referenced.addAll(await _artistRepository.getReferencedArtPaths());
    return referenced;
  }

  Future<bool> _isUsableImagePath(String? path) async {
    if (path == null || path.isEmpty || isNetworkCoverPath(path)) {
      return false;
    }

    if (path.startsWith('http')) {
      return true;
    }

    return File(path).exists();
  }

  Future<T> _scheduledExtraction<T>({
    required ExtractionWorkType type,
    required ExtractionPriority priority,
    required ExtractionCancellationToken? token,
    required Future<T> Function() task,
  }) async {
    var attempts = 0;
    while (true) {
      token?.throwIfCancelled();
      try {
        return await _scheduler.run<T>(
          type: type,
          priority: priority,
          token: token,
          task: (permit) async {
            permit.throwIfCancelled();
            final value = await task();
            permit.throwIfCancelled();
            return value;
          },
        );
      } on ExtractionQueueFullException {
        attempts++;
        if (attempts >= 20) rethrow;
        await Future<void>.delayed(Duration(milliseconds: 10 * attempts));
      }
    }
  }

  Future<_ArtworkSource?> _loadArtworkSource(
    String audioSourcePath, {
    required ExtractionPriority priority,
    ExtractionCancellationToken? token,
  }) async {
    final embedded = await _loadEmbeddedArtworkBytes(
      audioSourcePath,
      priority: priority,
      token: token,
    );
    if (embedded != null && _isValidArtworkBytes(embedded)) {
      final fingerprint =
          await _audioFileFingerprint(audioSourcePath) ?? 'content';
      return _ArtworkSource(
        bytes: embedded,
        kind: 'e',
        fingerprint: fingerprint,
      );
    }

    // No usable embedded cover: many libraries ship a sibling cover/folder image.
    if (audioSourcePath.startsWith('content://')) {
      final bytes = await _loadContentUriFolderCoverBytes(
        audioSourcePath,
        priority: priority,
        token: token,
      );
      if (bytes == null || !_isValidArtworkBytes(bytes)) return null;
      final fingerprint =
          await _audioFileFingerprint(audioSourcePath) ?? 'content';
      return _ArtworkSource(bytes: bytes, kind: 'f', fingerprint: fingerprint);
    }
    return _loadFolderCoverSource(
      audioSourcePath,
      priority: priority,
      token: token,
    );
  }

  /// Reject obviously corrupt/non-image bytes before they enter the cache.
  /// Header validation avoids platform codec calls in background extraction.
  static bool _isValidArtworkBytes(Uint8List bytes) {
    if (bytes.isEmpty) return false;
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A) {
      if (bytes.length < 24) return false;
      final width =
          (bytes[16] << 24) | (bytes[17] << 16) | (bytes[18] << 8) | bytes[19];
      final height =
          (bytes[20] << 24) | (bytes[21] << 16) | (bytes[22] << 8) | bytes[23];
      return width > 0 && height > 0;
    }
    if (bytes.length >= 4 && bytes[0] == 0xFF && bytes[1] == 0xD8) {
      return bytes[bytes.length - 2] == 0xFF &&
              bytes[bytes.length - 1] == 0xD9 ||
          bytes.length >= 4;
    }
    if (bytes.length >= 6 &&
        (String.fromCharCodes(bytes.sublist(0, 6)) == 'GIF87a' ||
            String.fromCharCodes(bytes.sublist(0, 6)) == 'GIF89a')) {
      return bytes.length >= 10;
    }
    if (bytes.length >= 12 &&
        String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
      return true;
    }
    if (bytes.length >= 14 && bytes[0] == 0x42 && bytes[1] == 0x4D) {
      return true;
    }
    return false;
  }

  Future<Uint8List?> _loadEmbeddedArtworkBytes(
    String audioSourcePath, {
    required ExtractionPriority priority,
    ExtractionCancellationToken? token,
  }) async {
    if (Platform.isAndroid && audioSourcePath.startsWith('content://')) {
      return _loadContentUriArtworkBytes(
        audioSourcePath,
        priority: priority,
        token: token,
      );
    }

    // Synthesized scan rows are keyed `file:///storage/...`; Rust needs the
    // plain path or fs::open fails on the scheme. A corrupt/unsupported file
    // must fall through to the folder-cover attempt, not abort the caller.
    try {
      return await _scheduledExtraction<Uint8List?>(
        type: ExtractionWorkType.artwork,
        priority: priority,
        token: token,
        task: () => rust_scanner.extractEmbeddedArtwork(
          path: _plainPathOf(audioSourcePath),
        ),
      );
    } on ExtractionCancelledException {
      rethrow;
    } catch (_) {
      return null;
    }
  }

  Future<Uint8List?> _loadArtistArtworkBytes(
    String audioSourcePath, {
    required ExtractionPriority priority,
    ExtractionCancellationToken? token,
  }) async {
    if (Platform.isAndroid && audioSourcePath.startsWith('content://')) {
      return _loadStagedRustArtworkBytes(
        audioSourcePath,
        artistOnly: true,
        priority: priority,
        token: token,
      );
    }

    try {
      return await _scheduledExtraction<Uint8List?>(
        type: ExtractionWorkType.artwork,
        priority: priority,
        token: token,
        task: () => rust_scanner.extractArtistArtwork(
          path: _plainPathOf(audioSourcePath),
        ),
      );
    } on ExtractionCancelledException {
      rethrow;
    } catch (_) {
      return null;
    }
  }

  /// Embedded-art lookup for SAF `content://` rows. The Rust tag parser runs
  /// first because it deterministically prefers CoverFront; Android's
  /// MediaMetadataRetriever may return any picture when several exist. The
  /// retriever remains a fallback for files too large to stage or formats
  /// Rust cannot parse.
  Future<Uint8List?> _loadContentUriArtworkBytes(
    String audioSourcePath, {
    required ExtractionPriority priority,
    ExtractionCancellationToken? token,
  }) async {
    final staged = await _loadStagedRustArtworkBytes(
      audioSourcePath,
      priority: priority,
      token: token,
    );
    if (staged != null && staged.isNotEmpty) return staged;

    Future<Uint8List?> fetchRetriever() => _scheduledExtraction<Uint8List?>(
      type: ExtractionWorkType.artwork,
      priority: priority,
      token: token,
      task: () => _musicFolderService.fetchEmbeddedArtwork(audioSourcePath),
    );
    try {
      final direct = await fetchRetriever();
      if (direct != null && direct.isNotEmpty) return direct;
    } on ExtractionCancelledException {
      rethrow;
    } catch (_) {
      // Retriever errors are treated as no embedded artwork.
    }
    devLog(
      '[Artwork] no embedded cover for $audioSourcePath '
      '(Rust parser + retriever)',
    );
    return null;
  }

  /// Stages [audioSourcePath] into the shared playback cache and parses its
  /// embedded art with the Rust tag reader. Null when staging is refused
  /// (size cap) or the parser finds nothing.
  ///
  /// Staging and extraction acquire separate permits sequentially (never one
  /// while holding the other) so artwork cannot deadlock with the staging
  /// cap.
  Future<Uint8List?> _loadStagedRustArtworkBytes(
    String audioSourcePath, {
    bool artistOnly = false,
    required ExtractionPriority priority,
    ExtractionCancellationToken? token,
  }) async {
    final String? staged;
    try {
      staged = await _scheduledExtraction<String?>(
        type: ExtractionWorkType.staging,
        priority: priority,
        token: token,
        task: () => _musicFolderService.cacheUriForPlayback(
          audioSourcePath,
          extensionHint: _extensionOf(audioSourcePath),
          maxSizeBytes: _artworkStagingMaxBytes,
        ),
      );
    } on ExtractionCancelledException {
      rethrow;
    } catch (_) {
      return null;
    }
    if (staged == null) return null;
    final stagedPath = staged;
    try {
      return await _scheduledExtraction<Uint8List?>(
        type: ExtractionWorkType.artwork,
        priority: priority,
        token: token,
        task: () => artistOnly
            ? rust_scanner.extractArtistArtwork(path: stagedPath)
            : rust_scanner.extractEmbeddedArtwork(path: stagedPath),
      );
    } on ExtractionCancelledException {
      rethrow;
    } catch (_) {
      return null;
    }
  }

  /// Bounded memory cache for per-folder cover bytes.
  static const int _folderCoverCacheMaxEntries = 64;

  Future<Uint8List?> _loadContentUriFolderCoverBytes(
    String audioSourcePath, {
    required ExtractionPriority priority,
    ExtractionCancellationToken? token,
  }) async {
    if (!Platform.isAndroid) return null;
    try {
      return await _scheduledExtraction<Uint8List?>(
        type: ExtractionWorkType.artwork,
        priority: priority,
        token: token,
        task: () => _musicFolderService.fetchSiblingArtwork(audioSourcePath),
      );
    } on ExtractionCancelledException {
      rethrow;
    } catch (_) {
      return null;
    }
  }

  Future<_ArtworkSource?> _loadFolderCoverSource(
    String audioSourcePath, {
    required ExtractionPriority priority,
    ExtractionCancellationToken? token,
  }) async {
    final plainPath = _plainPathOf(audioSourcePath);
    final parent = File(plainPath).parent;
    final dir = parent.path;
    try {
      if (!await parent.exists()) return null;
      final file = await _findFolderCoverFile(plainPath);
      if (file == null) {
        _folderCoverCache.remove(dir);
        return null;
      }
      final stat = await file.stat();
      if (stat.type == FileSystemEntityType.notFound) {
        _folderCoverCache.remove(dir);
        return null;
      }
      final fingerprint =
          '${file.path}:${stat.size}:${stat.modified.millisecondsSinceEpoch}';
      final cached = _folderCoverCache[dir];
      if (cached != null &&
          cached.fingerprint == fingerprint &&
          cached.bytes != null) {
        return _ArtworkSource(
          bytes: cached.bytes!,
          kind: 'f',
          fingerprint: fingerprint,
        );
      }
      final bytes = await _scheduledExtraction<Uint8List?>(
        type: ExtractionWorkType.artwork,
        priority: priority,
        token: token,
        task: file.readAsBytes,
      );
      if (bytes == null || !_isValidArtworkBytes(bytes)) return null;
      _rememberFolderCover(
        dir,
        _FolderCoverEntry(fingerprint: fingerprint, bytes: bytes),
      );
      return _ArtworkSource(bytes: bytes, kind: 'f', fingerprint: fingerprint);
    } on ExtractionCancelledException {
      rethrow;
    } catch (_) {
      // Transient I/O error (e.g. SD card not ready): do not poison the
      // folder cache with a miss, so the next attempt can still find cover.
      return null;
    }
  }

  /// Drops cached sibling-cover bytes for [audioSourcePath]'s folder so a
  /// reset re-reads a replaced `cover.jpg`. SAF rows are not cached here, so
  /// this only matters for filesystem paths.
  void evictFolderCoverCache(String audioSourcePath) {
    _recentValidations.remove(audioSourcePath);
    if (audioSourcePath.startsWith('content://')) return;
    _folderCoverCache.remove(File(_plainPathOf(audioSourcePath)).parent.path);
  }

  void _rememberFolderCover(String dir, _FolderCoverEntry entry) {
    if (_folderCoverCache.length >= _folderCoverCacheMaxEntries &&
        !_folderCoverCache.containsKey(dir)) {
      _folderCoverCache.remove(_folderCoverCache.keys.first);
    }
    _folderCoverCache[dir] = entry;
  }

  Future<File?> _findFolderCoverFile(String audioPath) async {
    if (audioPath.isEmpty) return null;
    final parent = File(audioPath).parent;
    if (!await parent.exists()) return null;

    final matches = <File>[];
    await for (final entity in parent.list(followLinks: false)) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.last.toLowerCase();
      if (!isFolderCoverImageName(name)) continue;
      matches.add(entity);
    }
    if (matches.isEmpty) return null;
    matches.sort((a, b) => a.path.compareTo(b.path));
    return matches.first;
  }

  /// Upper bound for staging a document just to extract its cover (256 MB).
  static const _artworkStagingMaxBytes = 256 * 1024 * 1024;

  String _plainPathOf(String source) {
    if (source.startsWith('file://')) {
      return Uri.tryParse(source)?.toFilePath() ?? source;
    }
    return source;
  }

  String _extensionOf(String path) {
    final dot = path.lastIndexOf('.');
    if (dot < 0 || dot == path.length - 1) return '';
    return path.substring(dot + 1).toLowerCase();
  }

  Future<String?> _persistLocalArtwork(
    String audioSourcePath,
    String? albumArtPath, {
    required String? expectedPath,
    String? sourceKind,
    String? sourceFingerprint,
    required bool Function() isCurrent,
  }) async {
    if (!isCurrent()) return null;
    if (Database.isOpen) {
      final saved = await _songRepository.updateAlbumArtPathIfUnchanged(
        audioSourcePath,
        expectedPath: expectedPath,
        albumArtPath: albumArtPath,
        sourceKind: sourceKind,
        sourceFingerprint: sourceFingerprint,
        isCurrent: isCurrent,
      );
      if (!saved.applied) {
        return isCurrent() && await _isUsableImagePath(saved.path)
            ? saved.path
            : null;
      }
    }
    if (!isCurrent()) return null;
    if (albumArtPath != null &&
        sourceKind != null &&
        sourceFingerprint != null) {
      _putRecent(
        _standaloneMetadata,
        (audioSourcePath, albumArtPath),
        (kind: sourceKind, fingerprint: sourceFingerprint),
      );
    }
    _syncPlaybackArtwork(audioSourcePath, albumArtPath, {expectedPath});
    return albumArtPath;
  }

  void _syncPlaybackArtwork(
    String audioSourcePath,
    String? albumArtPath,
    Set<String?> previousPaths,
  ) {
    if (!Database.isOpen) return;
    final player = PlayerService();
    final previousArtwork = player.currentSongNotifier.value?.albumArt;
    player.syncAlbumArtPaths(
      filePaths: [audioSourcePath],
      albumArtPath: albumArtPath,
      previousPaths: previousPaths,
    );
    if (previousArtwork != player.currentSongNotifier.value?.albumArt) {
      _maintenance.protectionReleased();
    }
  }
}

/// Sibling cover stems, matching the SMB/WebDAV scanners so local folders
/// behave the same.
const List<String> _folderCoverStems = [
  'cover',
  'folder',
  'album',
  'albumart',
  'front',
];

const Set<String> _folderCoverExtensions = {
  'jpg',
  'jpeg',
  'png',
  'webp',
  'gif',
  'bmp',
};

/// Whether [name] looks like a folder-cover image: `cover.jpg`, `folder.png`,
/// `front.webp`, `album.1.jpg`, …. Case-insensitive.
bool isFolderCoverImageName(String name) {
  final lower = name.toLowerCase();
  final dot = lower.lastIndexOf('.');
  if (dot <= 0) return false;
  final stem = lower.substring(0, dot);
  if (!_folderCoverExtensions.contains(lower.substring(dot + 1))) {
    return false;
  }
  return _folderCoverStems.any((c) => stem == c || stem.startsWith('$c.'));
}

class _ArtworkSource {
  const _ArtworkSource({
    required this.bytes,
    required this.kind,
    required this.fingerprint,
  });

  final Uint8List bytes;
  final String kind;
  final String fingerprint;
}

class _FolderCoverEntry {
  const _FolderCoverEntry({required this.fingerprint, required this.bytes});

  final String fingerprint;
  final Uint8List? bytes;
}

class _RecentArtworkValidation {
  const _RecentArtworkValidation({
    required this.existingPath,
    required this.path,
    required this.validatedAt,
  });

  final String? existingPath;
  final String path;
  final DateTime validatedAt;
}
