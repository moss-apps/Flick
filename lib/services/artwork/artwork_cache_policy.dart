/// One managed cache file considered for eviction.
class ArtworkCacheCandidate {
  const ArtworkCacheCandidate({
    required this.path,
    required this.bytes,
    required this.lastModified,
    required this.referenced,
  });

  final String path;
  final int bytes;
  final DateTime lastModified;
  final bool referenced;
}

/// Pure byte-budget policy. Unreferenced files go first, then least-recently
/// accessed referenced files. Once the limit is exceeded we trim to ~85% so
/// small writes do not trigger a full tree scan on every cover.
class ArtworkCachePolicy {
  const ArtworkCachePolicy._();

  static const double trimTargetFraction = 0.85;

  static int trimTargetBytes(int limitBytes) {
    if (limitBytes <= 0) return 0;
    return (limitBytes * trimTargetFraction).floor();
  }

  /// Returns paths to delete, in eviction order.
  static List<String> selectEvictions({
    required Iterable<ArtworkCacheCandidate> candidates,
    required int limitBytes,
    Set<String> protectedPaths = const {},
  }) {
    final entries = candidates.toList(growable: false);
    var remaining = 0;
    for (final entry in entries) {
      remaining += entry.bytes;
    }
    final ordered =
        entries
            .where((entry) => !protectedPaths.contains(entry.path))
            .toList(growable: false)
          ..sort((a, b) {
            if (a.referenced != b.referenced) {
              return a.referenced ? 1 : -1;
            }
            final byAge = a.lastModified.compareTo(b.lastModified);
            if (byAge != 0) return byAge;
            return a.path.compareTo(b.path);
          });

    // Unreferenced legacy/orphaned files are reclaimed even under the limit
    // (or with an unlimited cap); referenced files are only evicted when the
    // byte budget is exceeded.
    if (limitBytes <= 0 || remaining <= limitBytes) {
      return [
        for (final entry in ordered)
          if (!entry.referenced) entry.path,
      ];
    }

    final target = trimTargetBytes(limitBytes);
    final evictions = <String>[];
    for (final entry in ordered) {
      if (remaining <= target) break;
      evictions.add(entry.path);
      remaining -= entry.bytes;
    }
    return evictions;
  }
}
