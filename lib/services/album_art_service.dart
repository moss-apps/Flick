import 'dart:async';
import 'dart:convert';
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
  static const String _cacheKeyPrefix = 'embedded-artwork:v3:';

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

  // Recently validated artwork paths for display callers (image widgets and
  // Orbit lookahead). Metadata-only index; decoded images stay in Flutter's
  // ImageCache. This avoids re-running source fingerprint checks during a
  // burst of mounts while scrolling, and is invalidated after resets/changes.
  static const int _recentValidationMaxEntries = 512;
  static const Duration _recentValidationTtl = Duration(seconds: 60);
  final Map<String, _RecentArtworkValidation> _recentValidations = {};

  // Legacy cache path -> upgraded path. Lets tiles that still hold the old DB
  // pointer resolve instantly instead of re-extracting the same cover.
  final Map<String, String> _upgradedLegacyPaths = {};
  final Map<String, DateTime> _failedLegacyUpgrades = {};

  // ponytail: album tracks share one folder cover; cache the raw bytes so a
  // 20-track album reads cover.jpg once, not 20 times.
  final Map<String, _FolderCoverEntry> _folderCoverCache = {};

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

  static String _cacheKeyNameOf(String path) {
    final normalized = path.replaceAll('\\', '/');
    final slash = normalized.lastIndexOf('/');
    return slash < 0 ? normalized : normalized.substring(slash + 1);
  }

  /// True for any auto-extracted artwork file this service owns. Custom
  /// overrides and network markers deliberately do not match. Accepts both the
  /// absolute cache-file path stored in the DB and bare legacy cache keys.
  static bool isManagedArtworkPath(String? path) {
    if (path == null || path.isEmpty) return false;
    final name = _cacheKeyNameOf(path);
    return name.startsWith(_legacyCacheKeyPrefix) ||
        name.startsWith(_cacheKeyPrefix);
  }

  /// True for artwork written by an older cache version. These remain usable
  /// as fallbacks but should be re-extracted from the source when possible.
  static bool isLegacyArtworkPath(String? path) {
    if (path == null || path.isEmpty) return false;
    final name = _cacheKeyNameOf(path);
    return name.startsWith(_legacyCacheKeyPrefix) &&
        !name.startsWith(_cacheKeyPrefix);
  }

  String? _fingerprintFromCacheKey(String? path) {
    if (path == null) return null;
    final name = _cacheKeyNameOf(path);
    if (!name.startsWith(_cacheKeyPrefix)) return null;
    final parts = name.substring(_cacheKeyPrefix.length).split(':');
    if (parts.length != 3) return null;
    return '${parts[0]}:${parts[1]}';
  }

  String? _kindFromCacheKey(String? path) {
    if (path == null) return null;
    final name = _cacheKeyNameOf(path);
    if (!name.startsWith(_cacheKeyPrefix)) return null;
    final parts = name.substring(_cacheKeyPrefix.length).split(':');
    if (parts.length != 3) return null;
    return parts[0];
  }

  static String _md5Hex(List<int> bytes) => md5.convert(bytes).toString();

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

  /// Whether the existing v3 cache entry still matches its source. Returns
  /// null when the source cannot be inspected (unmounted card, unavailable
  /// provider) so callers retain the last usable artwork instead of clearing.
  Future<bool?> _isCacheEntryFresh(
    String? existingPath,
    String audioSourcePath,
  ) async {
    final kind = _kindFromCacheKey(existingPath);
    final stored = _fingerprintFromCacheKey(existingPath);
    if (kind == null || stored == null) return null;
    if (kind == 'x' || kind == 'n') return true;
    if (kind == 'e') {
      final current = await _audioFileFingerprint(audioSourcePath);
      if (current == null) return null;
      return stored == 'e:${_md5Hex(utf8.encode(current))}';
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
      return stored == 'f:${_md5Hex(utf8.encode(current))}';
    }
    return false;
  }

  Future<String?> resolveArtworkPath({
    String? existingPath,
    required String audioSourcePath,
    ExtractionPriority priority = ExtractionPriority.interactive,
    ExtractionCancellationToken? token,
    bool useValidationCache = false,
  }) async {
    if (audioSourcePath.isEmpty) {
      return null;
    }

    if (useValidationCache) {
      final recent = _recentValidations[audioSourcePath];
      if (recent != null &&
          recent.existingPath == existingPath &&
          DateTime.now().difference(recent.validatedAt) <=
              _recentValidationTtl) {
        return recent.path;
      }
      _recentValidations.remove(audioSourcePath);
    }

    final existingUsable = await _isUsableImagePath(existingPath);
    final needsUpgrade = isLegacyArtworkPath(existingPath);
    final isManaged = isManagedArtworkPath(existingPath);
    // Manual overrides and network images are authoritative. Managed cache
    // entries need validation because their source (folder cover or embedded
    // art) may have been replaced or removed since extraction.
    if (existingUsable && !isManaged) {
      return existingPath;
    }
    var knownStale = false;
    if (existingUsable && !needsUpgrade && existingPath != null) {
      final fresh = await _isCacheEntryFresh(existingPath, audioSourcePath);
      if (fresh == true) {
        _rememberRecentValidation(audioSourcePath, existingPath, existingPath);
        return existingPath;
      }
      // A known-stale source (cover removed or file changed) clears a pointer
      // that no longer resolves. A null result means the source could not be
      // inspected (unmounted card, unavailable provider); keep the last
      // usable artwork as a fallback in that case.
      knownStale = fresh == false;
    }

    if (needsUpgrade && existingPath != null) {
      final upgradeKey = '$existingPath\u0000$audioSourcePath';
      final upgraded = _upgradedLegacyPaths[upgradeKey];
      if (upgraded != null) {
        if (await _isUsableImagePath(upgraded)) {
          _rememberRecentValidation(audioSourcePath, existingPath, upgraded);
          return upgraded;
        }
        _upgradedLegacyPaths.remove(upgradeKey);
      }
      final failedAt = _failedLegacyUpgrades[upgradeKey];
      if (failedAt != null &&
          DateTime.now().difference(failedAt) < _legacyUpgradeRetryDelay) {
        return existingPath;
      }
    }

    final future = _inFlightResolutions.putIfAbsent(audioSourcePath, () async {
      final source = await _loadArtworkSource(
        audioSourcePath,
        existingPath: existingPath,
        priority: priority,
        token: token,
      );
      if (source == null) {
        if (existingUsable && !knownStale) {
          // Keep showing the old cover when the source is unavailable (removed
          // SD card, offline network, staging refusal). Only a genuine miss
          // with no fallback clears the stored pointer.
          if (needsUpgrade && existingPath != null) {
            _failedLegacyUpgrades['$existingPath\u0000$audioSourcePath'] =
                DateTime.now();
          }
          return existingPath;
        }
        return await _persistArtworkPath(
          audioSourcePath,
          null,
          expectedPath: existingPath,
        );
      }

      final cachedPath = await _cacheArtworkSource(source);
      if (needsUpgrade && existingPath != null) {
        _upgradedLegacyPaths['$existingPath\u0000$audioSourcePath'] =
            cachedPath;
        _failedLegacyUpgrades.remove('$existingPath\u0000$audioSourcePath');
      }
      final persisted = await _persistArtworkPath(
        audioSourcePath,
        cachedPath,
        expectedPath: existingPath,
      );
      if (persisted != null &&
          persisted != cachedPath &&
          await _isUsableImagePath(persisted)) {
        return persisted;
      }
      return persisted;
    });

    try {
      final resolved = await future;
      if (resolved == null) {
        _recentValidations.remove(audioSourcePath);
      } else {
        _rememberRecentValidation(audioSourcePath, existingPath, resolved);
      }
      return resolved;
    } finally {
      _inFlightResolutions.remove(audioSourcePath);
    }
  }

  /// Last validated local artwork path for [audioSourcePath], if recent.
  /// Display code can use this while expensive revalidation is paused.
  String? peekRecentlyResolvedPath(String audioSourcePath) {
    final recent = _recentValidations[audioSourcePath];
    if (recent == null) return null;
    if (DateTime.now().difference(recent.validatedAt) > _recentValidationTtl) {
      _recentValidations.remove(audioSourcePath);
      return null;
    }
    return recent.path;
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
    _recentValidations.remove(audioSourcePath);
    _recentValidations[audioSourcePath] = _RecentArtworkValidation(
      existingPath: existingPath,
      path: path,
      validatedAt: DateTime.now(),
    );
    while (_recentValidations.length > _recentValidationMaxEntries) {
      _recentValidations.remove(_recentValidations.keys.first);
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
  Future<String> _cacheArtworkBytes(
    Uint8List raw, {
    String kind = 'x',
    String fingerprint = '0',
  }) {
    final cacheKey = _cacheKey(raw, kind: kind, fingerprint: fingerprint);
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

  Future<String> _cacheArtworkSource(_ArtworkSource source) {
    return _cacheArtworkBytes(
      source.bytes,
      kind: source.kind,
      fingerprint: _md5Hex(utf8.encode(source.fingerprint)),
    );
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
    _recentValidations.clear();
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

  Future<_ArtworkSource?> _loadArtworkSource(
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
        final bytes = Uint8List.fromList(
          await service.getCoverArt(server, marker),
        );
        if (!_isValidArtworkBytes(bytes)) return null;
        return _ArtworkSource(
          bytes: bytes,
          kind: 'n',
          fingerprint: audioSourcePath,
        );
      } catch (_) {
        return null;
      }
    }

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

  Future<String?> _persistArtworkPath(
    String audioSourcePath,
    String? albumArtPath, {
    String? expectedPath,
  }) async {
    try {
      // Network songs keep their cover-art marker in the DB so a cache
      // eviction can always re-resolve; only the in-memory playlist is
      // updated with the resolved local path.
      final isNetwork = isSupportedNetworkProtocol(
        Uri.tryParse(audioSourcePath)?.scheme,
      );
      if (!isNetwork) {
        final saved = await _songRepository.updateAlbumArtPathIfUnchanged(
          audioSourcePath,
          expectedPath: expectedPath,
          albumArtPath: albumArtPath,
        );
        if (!saved) {
          // A manual selection (or another resolver) won the race. Never
          // overwrite it with this stale automatic result.
          final current = await _songRepository.getAlbumArtPath(
            audioSourcePath,
          );
          if (current != null) return current;
          return null;
        }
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
    return albumArtPath;
  }

  String _cacheKey(
    Uint8List bytes, {
    String kind = 'x',
    String fingerprint = '0',
  }) {
    final digest = md5.convert(bytes);
    return '$_cacheKeyPrefix$kind:$fingerprint:$digest';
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
