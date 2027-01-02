import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

/// Thrown when a write began before an explicit cache clear and must not
/// repopulate the cache after the clear completed.
class ArtworkWriteCancelledException implements Exception {
  const ArtworkWriteCancelledException();
}

class ArtworkDiskUsage {
  const ArtworkDiskUsage({
    required this.bytes,
    required this.files,
    this.failedFiles = 0,
    this.error,
  });

  final int bytes;
  final int files;
  final int failedFiles;

  /// Non-null when some entries could not be measured. [bytes] then covers
  /// only the entries that were readable and must not be presented as an
  /// exact zero/size.
  final String? error;

  bool get isReliable => error == null;
}

class ArtworkClearResult {
  const ArtworkClearResult({
    required this.deletedBytes,
    required this.deletedFiles,
    required this.failedNames,
  });

  final int deletedBytes;
  final int deletedFiles;
  final List<String> failedNames;

  bool get hasFailures => failedNames.isNotEmpty;
}

class LegacyArtworkKey {
  const LegacyArtworkKey({
    required this.kind,
    required this.fingerprint,
    required this.digest,
  });

  final String kind;
  final String fingerprint;
  final String digest;
}

/// Owns the managed artwork directory. Files are content-addressed by image
/// digest (`embedded-artwork:v4:<md5>`) so identical covers extracted from
/// different tracks share one durable file. Source-specific validation data
/// lives in the database, not in the filename.
class ArtworkDiskStore {
  ArtworkDiskStore({Future<Directory> Function()? directoryProvider})
    : _directoryProvider = directoryProvider ?? _defaultDirectory;

  static const String v4Prefix = 'embedded-artwork:v4:';
  static const String v3Prefix = 'embedded-artwork:v3:';
  static const String legacyPrefix = 'embedded-artwork:';
  static const String tempPrefix = '.artwork-tmp-';

  final Future<Directory> Function() _directoryProvider;
  Directory? _directory;
  int _writeCounter = 0;
  int _clearGeneration = 0;
  Future<void> _mutations = Future<void>.value();
  final Map<String, Future<String>> _inFlightWrites = {};
  final Set<String> _activeTempFiles = {};
  final Map<String, DateTime> _recentTouches = {};

  /// Monotonic counter advanced by [clear]. Callers can capture it before an
  /// operation and pass it to [store] so a clear that races with the write
  /// cancels it instead of repopulating the cache.
  int get clearGeneration => _clearGeneration;

  static Future<Directory> _defaultDirectory() async {
    final support = await getApplicationSupportDirectory();
    return Directory('${support.path}/artwork');
  }

  static String md5Hex(List<int> bytes) => md5.convert(bytes).toString();

  static String v4Name(String digest) => '$v4Prefix$digest';

  static String? v4DigestOf(String path) {
    final name = nameOf(path);
    if (!name.startsWith(v4Prefix)) return null;
    final digest = name.substring(v4Prefix.length);
    return _isMd5(digest) ? digest : null;
  }

  static LegacyArtworkKey? parseV3Key(String path) {
    final name = nameOf(path);
    if (!name.startsWith(v3Prefix)) return null;
    final parts = name.substring(v3Prefix.length).split(':');
    if (parts.length != 3) return null;
    final kind = parts[0];
    final fingerprint = parts[1];
    final digest = parts[2];
    if (kind.length != 1 || !_isMd5(fingerprint) || !_isMd5(digest)) {
      return null;
    }
    return LegacyArtworkKey(
      kind: kind,
      fingerprint: fingerprint,
      digest: digest,
    );
  }

  static bool _isMd5(String value) =>
      value.length == 32 && RegExp(r'^[0-9a-f]+$').hasMatch(value);

  static String nameOf(String path) {
    final normalized = path.replaceAll('\\', '/');
    final slash = normalized.lastIndexOf('/');
    return slash < 0 ? normalized : normalized.substring(slash + 1);
  }

  /// True for v4 and legacy managed cache files. Custom overrides live in a
  /// separate directory and never match.
  static bool isManagedPath(String? path) {
    if (path == null || path.isEmpty) return false;
    return nameOf(path).startsWith(legacyPrefix);
  }

  static bool isV4Path(String? path) => v4DigestOf(path ?? '') != null;

  /// Older (lossy v1/v2) entries remain usable as fallbacks until re-extracted.
  static bool isLossyLegacyPath(String? path) {
    if (!isManagedPath(path)) return false;
    final name = nameOf(path!);
    return name.startsWith(legacyPrefix) &&
        !name.startsWith(v4Prefix) &&
        !name.startsWith(v3Prefix);
  }

  static bool isManagedName(String name) => name.startsWith(legacyPrefix);

  static bool isTempName(String name) => name.startsWith(tempPrefix);

  set debugDirectoryOverride(Directory? dir) {
    _directory = dir;
  }

  Future<Directory> ensureDirectory() async {
    final dir = _directory ?? await _directoryProvider();
    if (!await dir.exists()) await dir.create(recursive: true);
    _directory = dir;
    return dir;
  }

  Future<String> pathForDigest(String digest) async {
    final dir = _directory ?? await ensureDirectory();
    return '${dir.path}/${v4Name(digest)}';
  }

  /// Store [bytes] at their canonical v4 path. Existing identical files are
  /// reused, concurrent writes of the same digest share one operation, and
  /// writes that started before [clear] are discarded.
  Future<String> store(
    List<int> bytes, {
    String? digest,
    int? expectedGeneration,
  }) {
    final generation = expectedGeneration ?? _clearGeneration;
    if (generation != _clearGeneration) {
      return Future.error(const ArtworkWriteCancelledException());
    }
    final resolvedDigest = digest ?? md5Hex(bytes);
    final pending = _inFlightWrites[resolvedDigest];
    if (pending != null) return pending;
    final data = bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
    final future = _mutate(() async {
      try {
        return await _storeBytes(data, resolvedDigest, generation);
      } finally {
        if (generation == _clearGeneration) {
          _inFlightWrites.remove(resolvedDigest);
        }
      }
    });
    _inFlightWrites[resolvedDigest] = future;
    return future;
  }

  Future<T> _mutate<T>(Future<T> Function() action) {
    final result = _mutations.then((_) => action());
    _mutations = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  void _throwIfCleared(int generation) {
    if (generation != _clearGeneration) {
      throw const ArtworkWriteCancelledException();
    }
  }

  Future<String> _storeBytes(
    Uint8List bytes,
    String digest,
    int generation,
  ) async {
    _throwIfCleared(generation);
    final dir = await ensureDirectory();
    _throwIfCleared(generation);
    final target = File('${dir.path}/${v4Name(digest)}');
    if (await _matchesBytes(target, bytes)) {
      _throwIfCleared(generation);
      return target.path;
    }

    _throwIfCleared(generation);
    final temp = File('${dir.path}/$tempPrefix$digest-$pid-${_writeCounter++}');
    final tempName = nameOf(temp.path);
    _activeTempFiles.add(tempName);
    try {
      await temp.writeAsBytes(bytes, flush: true);
      _throwIfCleared(generation);
      await temp.rename(target.path);
      // A queued clear removes anything renamed before it starts and runs
      // before any post-clear writes. Never unlink the canonical path here.
      _throwIfCleared(generation);
      return target.path;
    } finally {
      _activeTempFiles.remove(tempName);
      try {
        if (await temp.exists()) await temp.delete();
      } catch (_) {}
    }
  }

  Future<bool> _matchesBytes(File file, Uint8List bytes) async {
    try {
      if (await file.length() != bytes.length) return false;
      final existing = await file.readAsBytes();
      if (existing.length != bytes.length) return false;
      for (var i = 0; i < bytes.length; i++) {
        if (existing[i] != bytes[i]) return false;
      }
      return true;
    } on FileSystemException {
      return false;
    }
  }

  /// Update the LRU timestamp used by eviction. Throttled because image
  /// widgets call this on every mount.
  Future<void> touch(String path, {bool force = false}) async {
    if (!isV4Path(path)) return;
    final now = DateTime.now();
    if (!force) {
      final recent = _recentTouches[path];
      if (recent != null &&
          now.difference(recent) < const Duration(minutes: 5)) {
        return;
      }
    }
    _recentTouches.remove(path);
    _recentTouches[path] = now;
    if (_recentTouches.length > 2048) {
      _recentTouches.remove(_recentTouches.keys.first);
    }
    try {
      final dir = _directory ?? await ensureDirectory();
      if (path != '${dir.path}/${nameOf(path)}') {
        _recentTouches.remove(path);
        return;
      }
      await File(path).setLastModified(now);
    } catch (_) {
      if (_recentTouches[path] == now) _recentTouches.remove(path);
    }
  }

  /// Remove temporary files left by interrupted writes. Active writes are
  /// always skipped. Older-than-zero thresholds let startup clean stale files
  /// without racing a first-frame write.
  Future<int> cleanupAbandonedTempFiles({
    Duration minimumAge = const Duration(hours: 1),
  }) async {
    final generation = _clearGeneration;
    final now = DateTime.now();
    var removed = 0;
    try {
      final dir = await ensureDirectory();
      await for (final entity in dir.list(followLinks: false)) {
        if (generation != _clearGeneration) break;
        if (entity is! File) continue;
        final name = nameOf(entity.path);
        if (!isTempName(name) || _activeTempFiles.contains(name)) continue;
        try {
          final stat = await entity.stat();
          if (minimumAge > Duration.zero &&
              now.difference(stat.modified) < minimumAge) {
            continue;
          }
          if (generation != _clearGeneration ||
              _activeTempFiles.contains(name)) {
            continue;
          }
          await entity.delete();
          removed++;
        } catch (_) {}
      }
    } catch (_) {}
    return removed;
  }

  Future<ArtworkDiskUsage> measure() async {
    var bytes = 0;
    var files = 0;
    var failed = 0;
    try {
      final dir = await ensureDirectory();
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is! File) continue;
        final name = nameOf(entity.path);
        if (!isManagedName(name) && !isTempName(name)) continue;
        if (isTempName(name) && _activeTempFiles.contains(name)) continue;
        try {
          bytes += await entity.length();
          files++;
        } catch (_) {
          failed++;
        }
      }
    } catch (error) {
      return ArtworkDiskUsage(
        bytes: bytes,
        files: files,
        failedFiles: failed,
        error: error.toString(),
      );
    }
    return ArtworkDiskUsage(
      bytes: bytes,
      files: files,
      failedFiles: failed,
      error: failed == 0 ? null : '$failed entries could not be read',
    );
  }

  /// Returns the number of bytes deleted, or null if skipped or absent.
  /// [canDelete] is checked immediately before submitting the unlink.
  Future<int?> deleteManagedPath(
    String path, {
    required int expectedGeneration,
    required bool Function() canDelete,
  }) {
    return _mutate(() async {
      if (expectedGeneration != _clearGeneration || !isManagedPath(path)) {
        return null;
      }
      final dir = await ensureDirectory();
      if (path != '${dir.path}/${nameOf(path)}') return null;
      final file = File(path);
      final stat = await file.stat();
      if (stat.type != FileSystemEntityType.file ||
          expectedGeneration != _clearGeneration ||
          !canDelete()) {
        return null;
      }
      await file.delete();
      _recentTouches.remove(path);
      return stat.size;
    });
  }

  /// Remove every managed file and abandoned temp file. Active speculative
  /// writes are cancelled by advancing the generation and clean themselves up.
  Future<ArtworkClearResult> clear() {
    _clearGeneration++;
    // Post-clear writes must start fresh instead of joining a cancelled
    // pre-clear future.
    _inFlightWrites.clear();
    return _mutate(_clearFiles);
  }

  Future<ArtworkClearResult> _clearFiles() async {
    var bytes = 0;
    var files = 0;
    final failed = <String>[];
    try {
      final dir = await ensureDirectory();
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is! File) continue;
        final name = nameOf(entity.path);
        final isManaged = isManagedName(name);
        final isInactiveTemp =
            isTempName(name) && !_activeTempFiles.contains(name);
        if (!isManaged && !isInactiveTemp) continue;
        try {
          final length = await entity.length();
          await entity.delete();
          bytes += length;
          files++;
          _recentTouches.remove(entity.path);
        } catch (_) {
          failed.add(name);
        }
      }
    } catch (_) {
      failed.add(_directory?.path ?? 'artwork');
    }
    return ArtworkClearResult(
      deletedBytes: bytes,
      deletedFiles: files,
      failedNames: failed,
    );
  }
}
