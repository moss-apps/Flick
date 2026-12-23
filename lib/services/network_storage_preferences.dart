import 'package:shared_preferences/shared_preferences.dart';

/// Persisted storage preferences for streaming cache and offline downloads.
///
/// The process keeps a synchronous copy so cache eviction and network policy
/// checks never block on platform channels.
class NetworkStoragePreferences {
  NetworkStoragePreferences._();

  static const int defaultCacheLimitBytes = 2 * 1024 * 1024 * 1024;
  static const int minimumFreeBytes = 512 * 1024 * 1024;

  static const _cacheLimitKey = 'network_cache_limit_bytes';
  static const _wifiOnlyDownloadsKey = 'network_wifi_only_downloads';
  static const _wifiOnlyPrefetchKey = 'network_wifi_only_prefetch';
  static const _preferredVolumeKey = 'network_download_volume';

  static int cacheLimitBytes = defaultCacheLimitBytes;
  static bool wifiOnlyDownloads = true;
  static bool wifiOnlyPrefetch = true;
  static String? preferredVolumeId;

  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      cacheLimitBytes =
          prefs.getInt(_cacheLimitKey) ?? defaultCacheLimitBytes;
      wifiOnlyDownloads = prefs.getBool(_wifiOnlyDownloadsKey) ?? true;
      wifiOnlyPrefetch = prefs.getBool(_wifiOnlyPrefetchKey) ?? true;
      preferredVolumeId = prefs.getString(_preferredVolumeKey);
    } catch (_) {
      cacheLimitBytes = defaultCacheLimitBytes;
      wifiOnlyDownloads = true;
      wifiOnlyPrefetch = true;
      preferredVolumeId = null;
    }
  }

  static Future<void> setCacheLimitBytes(int bytes) async {
    cacheLimitBytes = bytes;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_cacheLimitKey, bytes);
    } catch (_) {
      // Keep the in-memory value for this session.
    }
  }

  static Future<void> setWifiOnlyDownloads(bool value) async {
    wifiOnlyDownloads = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_wifiOnlyDownloadsKey, value);
    } catch (_) {}
  }

  static Future<void> setWifiOnlyPrefetch(bool value) async {
    wifiOnlyPrefetch = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_wifiOnlyPrefetchKey, value);
    } catch (_) {}
  }

  static Future<void> setPreferredVolumeId(String? value) async {
    preferredVolumeId = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value == null) {
        await prefs.remove(_preferredVolumeKey);
      } else {
        await prefs.setString(_preferredVolumeKey, value);
      }
    } catch (_) {}
  }
}
