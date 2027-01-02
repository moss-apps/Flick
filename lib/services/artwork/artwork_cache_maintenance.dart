import 'dart:async';
import 'dart:io';

import 'artwork_cache_policy.dart';
import 'artwork_cache_preferences.dart';
import 'artwork_disk_store.dart';

class ArtworkCacheRunResult {
  const ArtworkCacheRunResult({
    required this.usage,
    required this.deletedBytes,
    required this.deletedFiles,
    required this.protectedBytes,
    required this.overLimit,
  });

  final ArtworkDiskUsage usage;
  final int deletedBytes;
  final int deletedFiles;

  /// Bytes still present in protected entries when the trim finished.
  final int protectedBytes;

  /// True when measured usage still exceeds the configured limit.
  final bool overLimit;
}

/// Serializes byte-budget maintenance, removes abandoned temp files first,
/// and never evicts protected/displayed/current-playback files.
class ArtworkCacheMaintenance {
  ArtworkCacheMaintenance({
    required ArtworkDiskStore store,
    required Future<Set<String>> Function() referencedProvider,
    required Set<String> Function() protectedProvider,
    bool Function(String path)? isProtected,
    Future<void> Function()? beforeEviction,
    void Function(ArtworkDiskUsage usage)? onUsage,
    void Function()? onEvicted,
    ArtworkCachePreferencesService? preferences,
    Duration throttle = const Duration(seconds: 20),
  }) : _store = store,
       _referencedProvider = referencedProvider,
       _protectedProvider = protectedProvider,
       _isProtected =
           isProtected ?? ((path) => protectedProvider().contains(path)),
       _beforeEviction = beforeEviction,
       _onUsage = onUsage,
       _onEvicted = onEvicted,
       _preferences = preferences ?? ArtworkCachePreferencesService(),
       _throttle = throttle;

  final ArtworkDiskStore _store;
  final Future<Set<String>> Function() _referencedProvider;
  final Set<String> Function() _protectedProvider;
  final bool Function(String path) _isProtected;
  final Future<void> Function()? _beforeEviction;
  final void Function(ArtworkDiskUsage usage)? _onUsage;
  final void Function()? _onEvicted;
  final ArtworkCachePreferencesService _preferences;
  final Duration _throttle;

  Future<void> _queue = Future<void>.value();
  Timer? _scheduled;
  DateTime? _lastRun;
  Set<String>? _passProtections;
  bool _retryOnRelease = false;
  bool _releasedDuringPass = false;

  /// Protect a file being published even if its last writer finishes before
  /// this pass stops using its older database snapshot.
  void protectDuringPass(String path) => _passProtections?.add(path);

  void protectionReleased() {
    if (_passProtections != null) _releasedDuringPass = true;
    if (_retryOnRelease) {
      _retryOnRelease = false;
      schedule();
    }
  }

  /// Debounced background pass after a cache write. Multiple writes share one
  /// eventual tree scan.
  void schedule({Duration? delay}) {
    if (_scheduled != null) return;
    final now = DateTime.now();
    final last = _lastRun;
    var wait = delay ?? _throttle;
    if (wait <= Duration.zero && last != null) {
      final since = now.difference(last);
      if (since < _throttle) {
        wait = _throttle - since;
      }
    }
    _scheduled = Timer(wait, () {
      _scheduled = null;
      unawaited(runNow().then<void>((_) {}, onError: (Object _) {}));
    });
  }

  void cancelScheduled() {
    _scheduled?.cancel();
    _scheduled = null;
    _retryOnRelease = false;
  }

  /// Runs a pass immediately (serialized with any other pass). [limitBytes]
  /// overrides persisted settings when supplied.
  Future<ArtworkCacheRunResult> runNow({int? limitBytes}) {
    final generation = _store.clearGeneration;
    final result = _queue.then((_) => _run(generation, limitBytes));
    _queue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<ArtworkCacheRunResult> _run(int generation, int? limitBytes) async {
    _lastRun = DateTime.now();
    final limit = limitBytes ?? await _preferences.getMaxCacheBytes();
    if (generation == _store.clearGeneration) await _beforeEviction?.call();
    if (generation != _store.clearGeneration) {
      return _result(generation, limit);
    }
    _retryOnRelease = false;
    _releasedDuringPass = false;
    final protected = {..._protectedProvider()};
    _passProtections = protected;
    try {
      await _store.cleanupAbandonedTempFiles();
      return await _trim(generation, limit, protected);
    } finally {
      _passProtections = null;
      if (_releasedDuringPass &&
          _retryOnRelease &&
          generation == _store.clearGeneration) {
        protectionReleased();
      }
    }
  }

  Future<ArtworkCacheRunResult> _trim(
    int generation,
    int limit,
    Set<String> protected,
  ) async {
    if (generation != _store.clearGeneration) return _result(generation, limit);
    final referenced = await _referencedProvider();
    final candidates = <ArtworkCacheCandidate>[];
    try {
      final dir = await _store.ensureDirectory();
      await for (final entity in dir.list(followLinks: false)) {
        if (generation != _store.clearGeneration) {
          return await _result(generation, limit);
        }
        if (entity is! File) continue;
        final name = ArtworkDiskStore.nameOf(entity.path);
        if (!ArtworkDiskStore.isManagedName(name)) continue;
        try {
          final stat = await entity.stat();
          if (stat.type != FileSystemEntityType.file) continue;
          candidates.add(
            ArtworkCacheCandidate(
              path: entity.path,
              bytes: stat.size,
              lastModified: stat.modified,
              referenced: referenced.contains(entity.path),
            ),
          );
        } catch (_) {
          // An unreadable file cannot be safely evicted; measure reports it.
        }
      }
    } catch (_) {
      // Measurement below reports the error to the UI instead of claiming 0.
    }

    final evictions = ArtworkCachePolicy.selectEvictions(
      candidates: candidates,
      limitBytes: limit,
      protectedPaths: protected,
    );
    var deletedBytes = 0;
    var deletedFiles = 0;
    for (final path in evictions) {
      if (generation != _store.clearGeneration) break;
      try {
        final length = await _store.deleteManagedPath(
          path,
          expectedGeneration: generation,
          canDelete: () => !protected.contains(path) && !_isProtected(path),
        );
        if (length != null) {
          deletedBytes += length;
          deletedFiles++;
        }
      } catch (_) {}
    }

    var protectedBytes = 0;
    for (final entry in candidates) {
      if (protected.contains(entry.path) || _isProtected(entry.path)) {
        protectedBytes += entry.bytes;
      }
    }
    if (deletedFiles > 0 && generation == _store.clearGeneration) {
      _onEvicted?.call();
    }
    final result = await _result(
      generation,
      limit,
      deletedBytes: deletedBytes,
      deletedFiles: deletedFiles,
      protectedBytes: protectedBytes,
    );
    if (generation == _store.clearGeneration) {
      _retryOnRelease = result.overLimit && protectedBytes > 0;
    }
    return result;
  }

  Future<ArtworkCacheRunResult> _result(
    int generation,
    int limit, {
    int deletedBytes = 0,
    int deletedFiles = 0,
    int protectedBytes = 0,
  }) async {
    final usage = await _store.measure();
    if (generation == _store.clearGeneration) _onUsage?.call(usage);
    return ArtworkCacheRunResult(
      usage: usage,
      deletedBytes: deletedBytes,
      deletedFiles: deletedFiles,
      protectedBytes: protectedBytes,
      overLimit: limit > 0 && usage.bytes > limit,
    );
  }
}
