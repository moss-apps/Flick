import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../core/utils/dev_log.dart';
import '../data/database.dart';
import '../data/repositories/artist_repository.dart';
import '../data/repositories/song_repository.dart';
import '../src/rust/api/scanner.dart' as rust_scanner;
import 'music_folder_service.dart';
import 'player_service.dart';
import 'scanner/extraction_scheduler.dart';
import 'sources/network_source_service.dart';

class AlbumArtService {
  AlbumArtService._();

  static final AlbumArtService instance = AlbumArtService._();

  // ponytail: artwork lives in the app *support* dir (durable) instead of
  // flutter_cache_manager's cache dir (OS-evictable). A DB pointer at a file
  // the OS had evicted was the root cause of art vanishing on reopen. The
  // prune below only ever deletes files no song points at, so stored art is
  // permanent; orphan files stay bounded by the 30-day age + 500-entry cap.
  static const Duration _artworkStalePeriod = Duration(days: 30);
  static const int _artworkMaxEntries = 500;
  static const Duration _pruneInterval = Duration(hours: 6);

  // Versioned cache namespace. Version 1 (`embedded-artwork:<md5>`) stored a
  // 1000px nearest-neighbor JPEG re-encode; version 2 stores the extracted
  // bytes untouched and lets the renderer decode at display size. Bump the
  // prefix for any future change that makes old cache files unusable.
  static const String _legacyCacheKeyPrefix = 'embedded-artwork:';
  static const String _cacheKeyPrefix = 'embedded-artwork:v2:';

  /// Re-attempt a failed legacy upgrade after this delay (e.g. an SD card was
  /// remounted) without retrying on every widget mount in between.
  static const Duration _legacyUpgradeRetryDelay = Duration(minutes: 30);

  Directory? _artworkDir;
  DateTime _lastPrune = DateTime.fromMillisecondsSinceEpoch(0);

  // Lazy so constructing the singleton (or resolving for skipped songs) does
  // not require an initialized database.
  late final SongRepository _songRepository = SongRepository();
  late final ArtistRepository _artistRepository = ArtistRepository();
  final MusicFolderService _musicFolderService = MusicFolderService();
  final ExtractionScheduler _scheduler = ExtractionScheduler.instance;
  final Map<String, Future<String?>> _inFlightResolutions = {};
  final Map<String, Future<String?>> _inFlightArtistResolutions = {};
  final Map<String, Future<String>> _inFlightCacheWrites = {};

  // Legacy cache path -> upgraded path. Lets tiles that still hold the old DB
  // pointer resolve instantly instead of re-extracting the same cover.
  final Map<String, String> _upgradedLegacyPaths = {};
  final Map<String, DateTime> _failedLegacyUpgrades = {};

  // ponytail: album tracks share one folder cover; cache the raw bytes so a
  // 20-track album reads cover.jpg once, not 20 times.
  final Map<String, Uint8List?> _folderCoverCache = {};

  /// Points the cache at [dir] and skips the next prune. Test-only: avoids
  /// platform channels and the database when verifying byte preservation.
  @visibleForTesting
  set debugArtworkDirectoryOverride(Directory? dir) {
    _artworkDir = dir;
    _lastPrune = DateTime.now();
  }

  @visibleForTesting
  Future<String> cacheArtworkBytesForTest(Uint8List raw) {
    return _cacheArtworkBytes(raw);
  }

  /// True for any auto-extracted artwork file this service owns. Custom
  /// overrides and network markers deliberately do not match.
  static bool isManagedArtworkPath(String? path) {
    if (path == null || path.isEmpty) return false;
    return path.startsWith(_legacyCacheKeyPrefix) ||
        path.startsWith(_cacheKeyPrefix);
  }

  /// True for artwork written by the old lossy normalizer. These remain usable
  /// as fallbacks but should be re-extracted from the source when possible.
  static bool isLegacyArtworkPath(String? path) {
    if (path == null || path.isEmpty) return false;
    return path.startsWith(_legacyCacheKeyPrefix) &&
        !path.startsWith(_cacheKeyPrefix);
  }

  Future<String?> resolveArtworkPath({
    String? existingPath,
    required String audioSourcePath,
    ExtractionPriority priority = ExtractionPriority.interactive,
    ExtractionCancellationToken? token,
  }) async {
    if (audioSourcePath.isEmpty) {
      return null;
    }

    final existingUsable = await _isUsableImagePath(existingPath);
    final needsUpgrade = isLegacyArtworkPath(existingPath);
    if (existingUsable && !needsUpgrade) {
      return existingPath;
    }

    if (needsUpgrade && existingPath != null) {
      final upgraded = _upgradedLegacyPaths[existingPath];
      if (upgraded != null) {
        if (await _isUsableImagePath(upgraded)) return upgraded;
        _upgradedLegacyPaths.remove(existingPath);
      }
      final failedAt = _failedLegacyUpgrades[existingPath];
      if (failedAt != null &&
          DateTime.now().difference(failedAt) < _legacyUpgradeRetryDelay) {
        return existingPath;
      }
    }

    final future = _inFlightResolutions.putIfAbsent(audioSourcePath, () async {
      final raw = await _loadArtworkBytes(
        audioSourcePath,
        existingPath: existingPath,
        priority: priority,
        token: token,
      );
      if (raw == null || raw.isEmpty) {
        if (existingUsable) {
          // Keep showing the old cover when the source is unavailable (removed
          // SD card, offline network, staging refusal). Only a genuine miss
          // with no fallback clears the stored pointer.
          if (needsUpgrade && existingPath != null) {
            _failedLegacyUpgrades[existingPath] = DateTime.now();
          }
          return existingPath;
        }
        await _persistArtworkPath(audioSourcePath, null);
        return null;
      }

      final cachedPath = await _cacheArtworkBytes(raw);
      if (needsUpgrade && existingPath != null) {
        _upgradedLegacyPaths[existingPath] = cachedPath;
        _failedLegacyUpgrades.remove(existingPath);
      }
      await _persistArtworkPath(audioSourcePath, cachedPath);
      return cachedPath;
    });

    try {
      return await future;
    } finally {
      _inFlightResolutions.remove(audioSourcePath);
    }
  }

  /// Resolve an explicitly tagged artist portrait from [audioSourcePath].
  /// Only ID3/APE picture types 7, 8 and 10 qualify; album covers and folder
  /// images are intentionally not used here.
  Future<String?> resolveArtistArtworkPath({
    required String audioSourcePath,
    ExtractionPriority priority = ExtractionPriority.interactive,
    ExtractionCancellationToken? token,
  }) async {
    if (audioSourcePath.isEmpty) return null;

    final future = _inFlightArtistResolutions.putIfAbsent(
      audioSourcePath,
      () async {
        final raw = await _loadArtistArtworkBytes(
          audioSourcePath,
          priority: priority,
          token: token,
        );
        if (raw == null || raw.isEmpty) return null;
        return _cacheArtworkBytes(raw);
      },
    );

    try {
      return await future;
    } finally {
      _inFlightArtistResolutions.remove(audioSourcePath);
    }
  }

  /// Store the extracted bytes untouched. The extension is irrelevant:
  /// Flutter's image decoder sniffs magic bytes, and content-addressing keeps
  /// lookup O(1) while deduplicating album tracks that share one picture.
  Future<String> _cacheArtworkBytes(Uint8List raw) {
    final cacheKey = _cacheKey(raw);
    final inFlight = _inFlightCacheWrites[cacheKey];
    if (inFlight != null) return inFlight;

    final future = _writeArtworkBytes(cacheKey, raw);
    _inFlightCacheWrites[cacheKey] = future;
    // Callers still receive the original error; this chain only clears the
    // bookkeeping entry so a failed write does not stick around forever.
    unawaited(
      future.then<void>(
        (_) => _inFlightCacheWrites.remove(cacheKey),
        onError: (Object _) => _inFlightCacheWrites.remove(cacheKey),
      ),
    );
    return future;
  }

  Future<String> _writeArtworkBytes(String cacheKey, Uint8List raw) async {
    final dir = await _ensureArtworkDir();
    final cachedFile = File('${dir.path}/$cacheKey');
    if (!await _isUsableImagePath(cachedFile.path)) {
      // Write-then-rename keeps a half-written cover from ever being visible
      // or lingering as a usable cache entry after an interrupted write.
      final temp = File('${dir.path}/.tmp-$cacheKey');
      try {
        await temp.writeAsBytes(raw, flush: true);
        await temp.rename(cachedFile.path);
      } finally {
        try {
          if (await temp.exists()) await temp.delete();
        } catch (_) {}
      }
    }
    unawaited(_pruneIfNeeded(dir));
    return cachedFile.path;
  }

  /// Resolves artwork for [songs] that have no usable pointer yet. Safe to
  /// run detached after a scan: already-resolved songs short-circuit on the
  /// [resolveArtworkPath] existence check, network songs are skipped (their
  /// covers resolve lazily via the marker).
  ///
  /// [onProgress] reports `(completed, total)` after every song, including
  /// skipped and failed ones, so callers can show a deterministic count.
  Future<void> resolveMissingArtwork(
    List<SongEntity> songs, {
    void Function(int completed, int total)? onProgress,
    ExtractionPriority priority = ExtractionPriority.maintenance,
    ExtractionCancellationToken? token,
  }) async {
    final total = songs.length;
    var completed = 0;
    onProgress?.call(completed, total);
    for (final song in songs) {
      if (token?.isCancelled == true) break;
      try {
        final path = song.filePath;
        if (path.isEmpty) continue;
        final scheme = Uri.tryParse(path)?.scheme;
        if (isSupportedNetworkProtocol(scheme)) continue;
        // Legacy lossy cache files are upgraded when the cover is actually
        // displayed, not during a whole-library backfill: SAF extraction may
        // stage each file and this pass is detached from user-visible work.
        if (isLegacyArtworkPath(song.albumArtPath)) continue;
        // One unreadable/corrupt file must not abort artwork backfill for the
        // rest of the folder.
        try {
          await resolveArtworkPath(
            existingPath: song.albumArtPath,
            audioSourcePath: path,
            priority: priority,
            token: token,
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

  Future<int> getCacheSize() async {
    final dir = await _ensureArtworkDir();
    var total = 0;
    try {
      await for (final entity in dir.list(
        recursive: false,
        followLinks: false,
      )) {
        if (entity is File) total += await entity.length();
      }
    } catch (_) {}
    return total;
  }

  Future<void> clearCache() async {
    _upgradedLegacyPaths.clear();
    _failedLegacyUpgrades.clear();
    final dir = await _ensureArtworkDir();
    try {
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is File) await entity.delete();
      }
    } catch (_) {}
  }

  Future<Directory> _ensureArtworkDir() async {
    final cached = _artworkDir;
    if (cached != null) return cached;
    final support = await getApplicationSupportDirectory();
    final artwork = Directory('${support.path}/artwork');
    if (!await artwork.exists()) {
      await artwork.create(recursive: true);
    }
    _artworkDir = artwork;
    return artwork;
  }

  // ponytail: throttled best-effort prune — files still referenced by a song
  // in the DB never get deleted (art must persist); orphans beyond
  // _artworkMaxEntries or older than _artworkStalePeriod go.
  Future<void> _pruneIfNeeded(Directory dir) async {
    final now = DateTime.now();
    if (now.difference(_lastPrune) < _pruneInterval) return;
    _lastPrune = now;

    try {
      final referenced = await _songRepository.getReferencedAlbumArtPaths();
      referenced.addAll(await _artistRepository.getReferencedArtPaths());

      final files = <({File file, DateTime modified})>[];
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is! File) continue;
        final stat = await entity.stat();
        files.add((file: entity, modified: stat.modified));
      }
      files.sort((a, b) => b.modified.compareTo(a.modified));

      final staleCut = now.subtract(_artworkStalePeriod);
      var kept = 0;
      for (final entry in files) {
        final beyondCap = kept >= _artworkMaxEntries;
        final isStale = entry.modified.isBefore(staleCut);
        if (!referenced.contains(entry.file.path) && (beyondCap || isStale)) {
          try {
            await entry.file.delete();
          } catch (_) {}
        } else {
          kept++;
        }
      }
    } catch (_) {}
  }

  Future<bool> _isUsableImagePath(String? path) async {
    if (path == null || path.isEmpty) {
      return false;
    }

    if (path.startsWith('http')) {
      return true;
    }

    return File(path).exists();
  }

  /// Fetch raw artwork bytes. Network songs resolve through their protocol
  /// service's cover endpoint using the `<proto>-cover://<marker>` stored in
  /// the entity's albumArtPath. Local songs try embedded art first, then fall
  /// back to a nearby folder cover (`cover.jpg`, `folder.png`, …).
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

  Future<Uint8List?> _loadArtworkBytes(
    String audioSourcePath, {
    String? existingPath,
    required ExtractionPriority priority,
    ExtractionCancellationToken? token,
  }) async {
    final uri = Uri.tryParse(audioSourcePath);
    if (uri != null && isSupportedNetworkProtocol(uri.scheme)) {
      final service = networkSourceServiceFor(uri.scheme);
      final marker =
          existingPath != null && existingPath.startsWith(service.coverScheme)
          ? existingPath.substring(service.coverScheme.length)
          : null;
      if (marker == null || marker.isEmpty) return null;

      final serverId = int.tryParse(uri.host);
      if (serverId == null) return null;
      final server = await Database.networkServers.get(serverId);
      if (server == null) return null;

      try {
        final bytes = await service.getCoverArt(server, marker);
        return Uint8List.fromList(bytes);
      } catch (e) {
        return null;
      }
    }

    final embedded = await _loadEmbeddedArtworkBytes(
      audioSourcePath,
      priority: priority,
      token: token,
    );
    if (embedded != null && embedded.isNotEmpty) {
      return embedded;
    }

    // No embedded cover: many libraries ship a sibling cover/folder image.
    return _loadFolderCoverBytes(
      audioSourcePath,
      priority: priority,
      token: token,
    );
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

  /// Embedded-art lookup for SAF `content://` rows. WavPack/DSD skip the
  /// retriever (it cannot decode their covers anywhere); everything else
  /// tries the retriever first and falls back to the Rust tag parser when it
  /// comes up empty (hi-res containers with non-standard tags, for example).
  Future<Uint8List?> _loadContentUriArtworkBytes(
    String audioSourcePath, {
    required ExtractionPriority priority,
    ExtractionCancellationToken? token,
  }) async {
    Future<Uint8List?> fetchRetriever() => _scheduledExtraction<Uint8List?>(
      type: ExtractionWorkType.artwork,
      priority: priority,
      token: token,
      task: () => _musicFolderService.fetchEmbeddedArtwork(audioSourcePath),
    );

    final rustOnly = _isRustOnlyAudioUri(audioSourcePath);
    if (!rustOnly) {
      try {
        final direct = await fetchRetriever();
        if (direct != null && direct.isNotEmpty) return direct;
      } on ExtractionCancelledException {
        rethrow;
      } catch (_) {
        // Retriever errors fall through to the Rust parser.
      }
      final staged = await _loadStagedRustArtworkBytes(
        audioSourcePath,
        priority: priority,
        token: token,
      );
      if (staged != null && staged.isNotEmpty) return staged;
      devLog(
        '[Artwork] no embedded cover for $audioSourcePath '
        '(retriever + Rust parser)',
      );
      return null;
    }

    final staged = await _loadStagedRustArtworkBytes(
      audioSourcePath,
      priority: priority,
      token: token,
    );
    if (staged != null && staged.isNotEmpty) return staged;
    // WavPack/DSD: the retriever is the only remaining option. It usually
    // yields nothing for those containers, but keep it as a last resort.
    try {
      return await fetchRetriever();
    } on ExtractionCancelledException {
      rethrow;
    } catch (_) {
      return null;
    }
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

  Future<Uint8List?> _loadFolderCoverBytes(
    String audioSourcePath, {
    required ExtractionPriority priority,
    ExtractionCancellationToken? token,
  }) async {
    if (audioSourcePath.startsWith('content://')) {
      if (!Platform.isAndroid) return null;
      try {
        return await _scheduledExtraction<Uint8List?>(
          type: ExtractionWorkType.artwork,
          priority: priority,
          token: token,
          task: () =>
              _musicFolderService.fetchSiblingArtwork(audioSourcePath),
        );
      } on ExtractionCancelledException {
        rethrow;
      } catch (_) {
        return null;
      }
    }

    final plainPath = _plainPathOf(audioSourcePath);
    final dir = File(plainPath).parent.path;
    if (_folderCoverCache.containsKey(dir)) {
      return _folderCoverCache[dir];
    }

    Uint8List? bytes;
    var cacheable = true;
    try {
      bytes = await _scheduledExtraction<Uint8List?>(
        type: ExtractionWorkType.artwork,
        priority: priority,
        token: token,
        task: () => _readFolderCoverFromFilesystem(plainPath),
      );
    } on ExtractionCancelledException {
      rethrow;
    } catch (_) {
      // Transient I/O error (e.g. SD card not ready): do not poison the
      // folder cache with a miss, so the next attempt can still find cover.
      cacheable = false;
    }
    if (cacheable) {
      _rememberFolderCover(dir, bytes);
    }
    return bytes;
  }

  /// Drops cached sibling-cover bytes for [audioSourcePath]'s folder so a
  /// reset re-reads a replaced `cover.jpg`. SAF rows are not cached here, so
  /// this only matters for filesystem paths.
  void evictFolderCoverCache(String audioSourcePath) {
    if (audioSourcePath.startsWith('content://')) return;
    _folderCoverCache.remove(File(_plainPathOf(audioSourcePath)).parent.path);
  }

  void _rememberFolderCover(String dir, Uint8List? bytes) {
    if (_folderCoverCache.length >= _folderCoverCacheMaxEntries) {
      _folderCoverCache.remove(_folderCoverCache.keys.first);
    }
    _folderCoverCache[dir] = bytes;
  }

  Future<Uint8List?> _readFolderCoverFromFilesystem(String audioPath) async {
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
    try {
      return await matches.first.readAsBytes();
    } catch (_) {
      return null;
    }
  }

  /// Extensions whose embedded art only the Rust parsers can read.
  static const _rustOnlyArtExtensions = {'wv', 'dsf', 'dff'};

  /// Upper bound for staging a document just to extract its cover (256 MB).
  static const _artworkStagingMaxBytes = 256 * 1024 * 1024;

  bool _isRustOnlyAudioUri(String source) {
    final path = _plainPathOf(source);
    return _rustOnlyArtExtensions.contains(_extensionOf(path));
  }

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

  Future<void> _persistArtworkPath(
    String audioSourcePath,
    String? albumArtPath,
  ) async {
    try {
      // Network songs keep their cover-art marker in the DB so a cache
      // eviction can always re-resolve; only the in-memory playlist is
      // updated with the resolved local path.
      final isNetwork = isSupportedNetworkProtocol(
        Uri.tryParse(audioSourcePath)?.scheme,
      );
      if (!isNetwork) {
        await _songRepository.updateAlbumArtPath(audioSourcePath, albumArtPath);
      }
      if (albumArtPath != null) {
        PlayerService().syncAlbumArtPaths(
          filePaths: [audioSourcePath],
          albumArtPath: albumArtPath,
        );
      }
    } catch (_) {
      // Best-effort cache persistence should not break rendering.
    }
  }

  String _cacheKey(Uint8List bytes) {
    final digest = md5.convert(bytes);
    return '$_cacheKeyPrefix${digest.toString()}';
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
