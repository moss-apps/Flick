import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../data/entities/network_server_entity.dart';
import '../../data/repositories/network_sync_repository.dart';

/// Tri-state capability result. A permission failure or a transient network
/// error is never collapsed into [unsupported].
enum NetworkCapabilityState { unknown, supported, unsupported }

/// Protocol features that affect sync, browsing and server-integration UI.
///
/// Capabilities are advisory: adapters still validate every response and fall
/// back when a server advertises a feature it does not implement correctly.
class NetworkServerCapabilities {
  const NetworkServerCapabilities({
    this.serverType,
    this.serverVersion,
    this.protocolVersion,
    this.openSubsonic = false,
    this.extensions = const {},
    this.playlists = NetworkCapabilityState.unknown,
    this.editablePlaylists = NetworkCapabilityState.unknown,
    this.favorites = NetworkCapabilityState.unknown,
    this.playbackReporting = NetworkCapabilityState.unknown,
    this.rangeRequests = NetworkCapabilityState.unknown,
    this.metadataExtraction = NetworkCapabilityState.unknown,
    this.differentialSync = NetworkCapabilityState.unknown,
  });

  final String? serverType;
  final String? serverVersion;
  final String? protocolVersion;
  final bool openSubsonic;
  final Set<String> extensions;
  final NetworkCapabilityState playlists;
  final NetworkCapabilityState editablePlaylists;
  final NetworkCapabilityState favorites;
  final NetworkCapabilityState playbackReporting;
  final NetworkCapabilityState rangeRequests;
  final NetworkCapabilityState metadataExtraction;
  final NetworkCapabilityState differentialSync;

  bool supports(NetworkCapabilityState state) =>
      state == NetworkCapabilityState.supported;

  bool get supportsPlaylists => supports(playlists);
  bool get supportsEditablePlaylists => supports(editablePlaylists);
  bool get supportsFavorites => supports(favorites);
  bool get supportsPlaybackReporting => supports(playbackReporting);
  bool get supportsRangeRequests => supports(rangeRequests);
  bool get supportsMetadataExtraction => supports(metadataExtraction);
  bool get supportsDifferentialSync => supports(differentialSync);
  bool hasExtension(String name) => extensions.contains(name);

  Map<String, dynamic> toJson() => {
    'serverType': serverType,
    'serverVersion': serverVersion,
    'protocolVersion': protocolVersion,
    'openSubsonic': openSubsonic,
    'extensions': extensions.toList()..sort(),
    'playlists': playlists.name,
    'editablePlaylists': editablePlaylists.name,
    'favorites': favorites.name,
    'playbackReporting': playbackReporting.name,
    'rangeRequests': rangeRequests.name,
    'metadataExtraction': metadataExtraction.name,
    'differentialSync': differentialSync.name,
  };

  static NetworkServerCapabilities fromJson(Map<String, dynamic> json) {
    NetworkCapabilityState state(String key) =>
        NetworkCapabilityState.values.firstWhere(
          (value) => value.name == json[key],
          orElse: () => NetworkCapabilityState.unknown,
        );
    final rawExtensions = json['extensions'];
    return NetworkServerCapabilities(
      serverType: json['serverType'] as String?,
      serverVersion: json['serverVersion'] as String?,
      protocolVersion: json['protocolVersion'] as String?,
      openSubsonic: json['openSubsonic'] == true,
      extensions: rawExtensions is List
          ? rawExtensions.whereType<String>().toSet()
          : const {},
      playlists: state('playlists'),
      editablePlaylists: state('editablePlaylists'),
      favorites: state('favorites'),
      playbackReporting: state('playbackReporting'),
      rangeRequests: state('rangeRequests'),
      metadataExtraction: state('metadataExtraction'),
      differentialSync: state('differentialSync'),
    );
  }
}

/// Optional service interface for features that require negotiation.
abstract interface class NetworkCapabilityProvider {
  /// May contact the server. Throwing preserves the previous cached entry and
  /// lets the caller keep [NetworkCapabilityState.unknown] instead of
  /// incorrectly treating a failed probe as "unsupported".
  Future<NetworkServerCapabilities> capabilities(NetworkServerEntity server);
}

/// Fingerprint-aware, non-secret capability cache. Server edits (endpoint,
/// account, protocol, credential handle) automatically select a new entry.
class NetworkCapabilityCache {
  NetworkCapabilityCache({SharedPreferences? preferences})
    : _preferences = preferences;

  static final NetworkCapabilityCache instance = NetworkCapabilityCache();

  static const _prefix = 'network_capabilities_v1:';
  final SharedPreferences? _preferences;
  final Map<String, NetworkServerCapabilities> _memory = {};

  static String _key(NetworkServerEntity server) =>
      '$_prefix${server.id}:${NetworkSyncRepository.configFingerprint(server)}';

  NetworkServerCapabilities? peek(NetworkServerEntity server) =>
      _memory[_key(server)];

  Future<NetworkServerCapabilities?> read(NetworkServerEntity server) async {
    final key = _key(server);
    final cached = _memory[key];
    if (cached != null) return cached;
    final prefs = _preferences ?? await SharedPreferences.getInstance();
    final encoded = prefs.getString(key);
    if (encoded == null) return null;
    try {
      final value = NetworkServerCapabilities.fromJson(
        jsonDecode(encoded) as Map<String, dynamic>,
      );
      _memory[key] = value;
      return value;
    } catch (_) {
      await prefs.remove(key);
      return null;
    }
  }

  Future<void> write(
    NetworkServerEntity server,
    NetworkServerCapabilities capabilities,
  ) async {
    final key = _key(server);
    _memory[key] = capabilities;
    final prefs = _preferences ?? await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(capabilities.toJson()));
  }

  Future<void> invalidate(NetworkServerEntity server) async {
    final key = _key(server);
    _memory.remove(key);
    final prefs = _preferences ?? await SharedPreferences.getInstance();
    await prefs.remove(key);
  }
}

/// Resolve cached capabilities, refreshing from [provider] when available.
/// Failed probes return cached data (or unknown values) rather than falsely
/// disabling account features.
Future<NetworkServerCapabilities> resolveNetworkCapabilities(
  NetworkServerEntity server, {
  NetworkCapabilityProvider? provider,
  NetworkCapabilityCache? cache,
}) async {
  final store = cache ?? NetworkCapabilityCache.instance;
  final cached = await store.read(server);
  if (provider == null) {
    return cached ?? const NetworkServerCapabilities();
  }
  try {
    final fresh = await provider.capabilities(server);
    await store.write(server, fresh);
    return fresh;
  } catch (_) {
    return cached ?? const NetworkServerCapabilities();
  }
}
