import 'package:shared_preferences/shared_preferences.dart';

/// Unlimited is represented as -1; limits <= 0 disable eviction.
const int kArtworkCacheUnlimited = -1;

const int kArtworkCacheDefaultMaxBytes = 512 * 1024 * 1024; // 512 MiB

/// Ordered presets shown under Library → Storage.
const List<(String, int)> kArtworkCacheCapPresets = [
  ('128 MB', 128 * 1024 * 1024),
  ('256 MB', 256 * 1024 * 1024),
  ('512 MB', kArtworkCacheDefaultMaxBytes),
  ('1 GB', 1024 * 1024 * 1024),
  ('2 GB', 2 * 1024 * 1024 * 1024),
  ('Unlimited', kArtworkCacheUnlimited),
];

/// Smart loading resolves covers on demand for visible/playing content and
/// skips exhaustive post-scan extraction. Full library preserves the old
/// background backfill behavior, still bounded by the cache limit.
enum ArtworkLoadingMode { smart, fullLibrary }

class ArtworkCachePreferencesService {
  static const _maxBytesKey = 'artwork_cache_max_bytes';
  static const _loadingModeKey = 'artwork_cache_loading_mode';

  static int? _cachedMaxBytes;
  static ArtworkLoadingMode? _cachedLoadingMode;

  /// Invalidates in-memory copies so tests and other isolates read fresh
  /// SharedPreferences values.
  static void invalidateCache() {
    _cachedMaxBytes = null;
    _cachedLoadingMode = null;
  }

  Future<int> getMaxCacheBytes() async {
    final cached = _cachedMaxBytes;
    if (cached != null) return cached;
    int resolved;
    try {
      final prefs = await SharedPreferences.getInstance();
      resolved = prefs.getInt(_maxBytesKey) ?? kArtworkCacheDefaultMaxBytes;
    } catch (_) {
      return kArtworkCacheDefaultMaxBytes;
    }
    _cachedMaxBytes = resolved;
    return resolved;
  }

  Future<bool> setMaxCacheBytes(int value) async {
    await getMaxCacheBytes();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.setInt(_maxBytesKey, value)) return false;
    } catch (_) {
      return false;
    }
    _cachedMaxBytes = value;
    return true;
  }

  Future<ArtworkLoadingMode> getLoadingMode() async {
    final cached = _cachedLoadingMode;
    if (cached != null) return cached;
    ArtworkLoadingMode resolved;
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString(_loadingModeKey);
      resolved = ArtworkLoadingMode.values.firstWhere(
        (mode) => mode.name == stored,
        orElse: () => ArtworkLoadingMode.smart,
      );
    } catch (_) {
      return ArtworkLoadingMode.smart;
    }
    _cachedLoadingMode = resolved;
    return resolved;
  }

  Future<bool> setLoadingMode(ArtworkLoadingMode mode) async {
    await getLoadingMode();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.setString(_loadingModeKey, mode.name)) return false;
    } catch (_) {
      return false;
    }
    _cachedLoadingMode = mode;
    return true;
  }
}
