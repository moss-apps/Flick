import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'network_storage_preferences.dart';

/// Bounded LRU download cache for network-sourced songs.
///
/// Layout: `<appCache>/network_cache/<serverId>/<md5(serverId:remoteId)>.<ext>`.
/// LRU by file mtime; eviction runs after each [stash] or [completeDownload] once the total exceeds
/// [sizeCapBytes].
class NetworkCacheUsage {
  const NetworkCacheUsage({required this.bytes, required this.files});

  final int bytes;
  final int files;
}

/// A playback lease that prevents cache eviction from deleting a file while
/// the Rust decoder or gapless preparation is still using it.
class NetworkCacheLease {
  NetworkCacheLease._(this.path);

  final String path;
  bool _released = false;

  void release() {
    if (_released) return;
    _released = true;
    NetworkCacheService._releaseLease(path);
  }
}

class NetworkCacheService {
  NetworkCacheService({int? sizeCapBytes, Directory? rootDirectory})
    : _explicitSizeCapBytes = sizeCapBytes,
      _rootDirectory = rootDirectory;

  /// Default cap: 2 GiB.
  static const defaultSizeCapBytes =
      NetworkStoragePreferences.defaultCacheLimitBytes;

  static const _dirName = 'network_cache';

  static final Map<String, int> _leases = {};

  /// Test seam; an explicit cap overrides the persisted app preference.
  final int? _explicitSizeCapBytes;

  int get sizeCapBytes =>
      _explicitSizeCapBytes ?? NetworkStoragePreferences.cacheLimitBytes;

  /// Protect [path] from LRU eviction until [NetworkCacheLease.release].
  static NetworkCacheLease retainPath(String path) {
    final key = p.normalize(p.absolute(path));
    _leases[key] = (_leases[key] ?? 0) + 1;
    return NetworkCacheLease._(key);
  }

  static bool isPathRetained(String path) =>
      _leases.containsKey(p.normalize(p.absolute(path)));

  static void _releaseLease(String path) {
    final count = _leases[path] ?? 0;
    if (count <= 1) {
      _leases.remove(path);
    } else {
      _leases[path] = count - 1;
    }
  }

  /// Test seam; when null, resolves the platform app cache directory.
  final Directory? _rootDirectory;

  Future<Directory> _root() async {
    if (_rootDirectory != null) return _rootDirectory;
    final cacheDir = await getApplicationCacheDirectory();
    final root = Directory(p.join(cacheDir.path, _dirName));
    await root.create(recursive: true);
    return root;
  }

  static String _hash(int remoteServerId, String remoteId) =>
      md5.convert(utf8.encode('$remoteServerId:$remoteId')).toString();

  /// Path of the cached file for (server, song), or null if not cached.
  /// Touches the file's mtime to keep it warm in the LRU order.
  Future<String?> getPath(
    int remoteServerId,
    String remoteId, {
    String? extension,
  }) async {
    final serverDir = Directory(
      p.join((await _root()).path, '$remoteServerId'),
    );
    if (!await serverDir.exists()) return null;

    final hash = _hash(remoteServerId, remoteId);
    final fileName = extension != null
        ? '$hash.$extension'
        : await _findByHash(serverDir, hash);
    if (fileName == null) return null;

    final file = File(p.join(serverDir.path, fileName));
    if (!await file.exists()) return null;

    // The file can be evicted (or removed by Android's cache manager) between
    // the existence check and the LRU touch. Treat that as a miss so callers
    // re-download instead of handing playback a path that no longer exists.
    final now = DateTime.now();
    try {
      if (file.lastModifiedSync() != now) {
        await file.setLastModified(now);
      }
    } on FileSystemException {
      return null;
    }
    return file.path;
  }

  /// Current cached audio size and file count for [remoteServerId]. Staging
  /// (`.part`/dot) files are excluded, matching lookup and eviction rules.
  Future<NetworkCacheUsage> usageForServer(int remoteServerId) async {
    final serverDir = Directory(
      p.join((await _root()).path, '$remoteServerId'),
    );
    if (!await serverDir.exists()) {
      return const NetworkCacheUsage(bytes: 0, files: 0);
    }
    var bytes = 0;
    var files = 0;
    try {
      await for (final entry in serverDir.list()) {
        if (entry is! File) continue;
        final name = p.basename(entry.path);
        if (name.startsWith('.') || name.endsWith('.part')) continue;
        try {
          bytes += await entry.length();
          files++;
        } on FileSystemException {
          // A concurrent eviction can remove a file mid-scan; skip it.
        }
      }
    } on FileSystemException {
      return const NetworkCacheUsage(bytes: 0, files: 0);
    }
    return NetworkCacheUsage(bytes: bytes, files: files);
  }

  /// Total evictable cache usage across all servers.
  Future<NetworkCacheUsage> usageTotal() async {
    final root = await _root();
    if (!await root.exists()) {
      return const NetworkCacheUsage(bytes: 0, files: 0);
    }
    var bytes = 0;
    var files = 0;
    try {
      await for (final serverDir in root.list()) {
        if (serverDir is! Directory) continue;
        final serverId = int.tryParse(p.basename(serverDir.path));
        if (serverId == null) continue;
        final usage = await usageForServer(serverId);
        bytes += usage.bytes;
        files += usage.files;
      }
    } on FileSystemException {
      // Cache manager can remove entries during the scan; show what remains.
    }
    return NetworkCacheUsage(bytes: bytes, files: files);
  }

  /// Remove every evictable cached original. Permanent downloads live outside
  /// this directory and are never touched; files currently held by playback
  /// keep their lease until release.
  Future<void> clearAll() async {
    final root = await _root();
    if (!await root.exists()) return;
    await for (final entry in root.list()) {
      if (entry is Directory) {
        await for (final child in entry.list()) {
          final name = p.basename(child.path);
          if (child is! File ||
              name.startsWith('.') ||
              name.endsWith('.part') ||
              isPathRetained(child.path)) {
            continue;
          }
          try {
            await child.delete();
          } on FileSystemException {
            // Skip a file currently being removed by the OS or another caller.
          }
        }
        try {
          await entry.delete();
        } on FileSystemException {
          // Still holds a leased file; leave the directory for release/eviction.
        }
      } else if (entry is File && !isPathRetained(entry.path)) {
        try {
          await entry.delete();
        } on FileSystemException {
          // Ignore concurrently removed entries.
        }
      }
    }
  }

  /// Delete every cached download for [remoteServerId].
  ///
  /// Used when a network source is removed so its audio does not linger in the
  /// cache. Missing directories are a no-op.
  Future<void> purgeServer(int remoteServerId) async {
    final serverDir = Directory(
      p.join((await _root()).path, '$remoteServerId'),
    );
    if (await serverDir.exists()) {
      await serverDir.delete(recursive: true);
    }
  }

  /// Write [bytes] to the cache and evict oldest entries if over the cap.
  /// Returns the cached file path.
  Future<String> stash(
    int remoteServerId,
    String remoteId,
    List<int> bytes, {
    String? extension,
  }) async {
    final serverDir = Directory(
      p.join((await _root()).path, '$remoteServerId'),
    );
    await serverDir.create(recursive: true);
    final file = File(
      p.join(
        serverDir.path,
        '${_hash(remoteServerId, remoteId)}.${extension ?? 'bin'}',
      ),
    );
    final staging = File(
      p.join(
        serverDir.path,
        '.${p.basename(file.path)}.${DateTime.now().microsecondsSinceEpoch}.part',
      ),
    );
    try {
      await staging.writeAsBytes(bytes, flush: true);
      if (await file.exists()) await file.delete();
      await staging.rename(file.path);
    } finally {
      if (await staging.exists()) {
        try {
          await staging.delete();
        } catch (_) {}
      }
    }
    await _evictIfOverCap(protect: file);
    return file.path;
  }

  /// Resolve (and create) the canonical cache path for a (server, song) entry
  /// without writing bytes. Lets a native downloader stream straight to disk,
  /// avoiding a full-file FFI buffer round-trip for large FLACs.
  Future<String> pathFor(
    int remoteServerId,
    String remoteId, {
    String? extension,
  }) async {
    final serverDir = Directory(
      p.join((await _root()).path, '$remoteServerId'),
    );
    await serverDir.create(recursive: true);
    return p.join(
      serverDir.path,
      '${_hash(remoteServerId, remoteId)}.${extension ?? 'bin'}',
    );
  }

  Future<String?> _findByHash(Directory serverDir, String hash) async {
    await for (final entry in serverDir.list()) {
      final name = p.basename(entry.path);
      if (entry is File &&
          !name.endsWith('.part') &&
          name.startsWith('$hash.')) {
        return name;
      }
    }
    return null;
  }

  /// Called only after the native downloader has atomically published a file.
  /// Staging files are hidden and excluded from lookup and eviction.
  Future<void> completeDownload(String path) =>
      _evictIfOverCap(protect: File(path));

  /// Re-key a cached original after a protocol identity migration (for example
  /// UPnP URL-based ids becoming stable object ids). Existing hidden resume
  /// files are deliberately left to their original transfer.
  Future<void> migrateRemoteIdentity(
    int remoteServerId,
    String oldRemoteId,
    String newRemoteId,
  ) async {
    if (oldRemoteId == newRemoteId) return;
    final serverDir = Directory(
      p.join((await _root()).path, '$remoteServerId'),
    );
    if (!await serverDir.exists()) return;
    final oldPrefix = '${_hash(remoteServerId, oldRemoteId)}.';
    final newPrefix = '${_hash(remoteServerId, newRemoteId)}.';
    await for (final entry in serverDir.list()) {
      if (entry is! File) continue;
      final name = p.basename(entry.path);
      if (name.startsWith('.') || !name.startsWith(oldPrefix)) continue;
      final extension = name.substring(oldPrefix.length);
      final target = File(p.join(serverDir.path, '$newPrefix$extension'));
      try {
        if (await target.exists()) await target.delete();
        await entry.rename(target.path);
      } on FileSystemException {
        // Best effort: a missing cached copy is re-downloaded safely.
      }
    }
  }

  /// Drop cached copies for (server, remoteId), across all extensions. Used
  /// when a remote file changes so the next play cannot reuse stale bytes.
  /// Staging files are left alone: they belong to an in-flight downloader and
  /// are never lookup candidates.
  Future<void> remove(int remoteServerId, String remoteId) async {
    final serverDir = Directory(
      p.join((await _root()).path, '$remoteServerId'),
    );
    if (!await serverDir.exists()) return;

    final prefix = '${_hash(remoteServerId, remoteId)}.';
    await for (final entry in serverDir.list()) {
      if (entry is! File) continue;
      if (!p.basename(entry.path).startsWith(prefix)) continue;
      try {
        await entry.delete();
      } on FileSystemException {
        /* Another caller may have removed or locked it; best effort. */
      }
    }
  }

  // ponytail: full O(n) size scan per eviction; track running totals only
  // if a server with a huge cache ever shows up on profile.
  Future<void> _evictIfOverCap({File? protect}) async {
    final root = await _root();
    final files = <File>[];
    var total = 0;
    await for (final serverDir in root.list()) {
      if (serverDir is! Directory) continue;
      await for (final entry in serverDir.list()) {
        if (entry is! File) continue;
        if (p.basename(entry.path).startsWith('.') ||
            entry.path.endsWith('.part')) {
          continue;
        }
        files.add(entry);
        total += await entry.length();
      }
    }
    if (total <= sizeCapBytes) return;

    files.sort((a, b) => a.lastModifiedSync().compareTo(b.lastModifiedSync()));
    for (final file in files) {
      if (total <= sizeCapBytes) break;
      if (file.path == protect?.path || isPathRetained(file.path)) continue;
      try {
        final length = await file.length();
        await file.delete();
        total -= length;
      } on FileSystemException {
        // The file may have been removed or be in use by the OS cache manager.
      }
    }
  }
}
