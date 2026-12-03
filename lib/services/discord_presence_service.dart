import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'package:flick/models/song.dart';

/// Public Flick mark used as the small Discord presence image.
///
/// Discord can only render remote images in rich presence, so this points at
/// the copy bundled in the repository rather than a local asset path.
/// `flicklogo.png` is the square app icon; a non-square logo gets cropped in
/// Discord's circular small-image slot.
const String kFlickPresenceLogoUrl =
    'https://raw.githubusercontent.com/moss-apps/Flick/main/assets/icons/flicklogo.png';

/// Everything the native Discord bridge needs to publish one activity.
class DiscordPresencePayload {
  const DiscordPresencePayload({
    required this.title,
    required this.subtitle,
    required this.startMillis,
    this.largeImageUrl,
    this.smallImageUrl,
  });

  final String title;
  final String subtitle;
  final int startMillis;
  final String? largeImageUrl;
  final String? smallImageUrl;

  /// Builds a payload from the current player state.
  ///
  /// `details` is the track title, `state` is `Artist • Album`, and the start
  /// timestamp is `now - position` so Discord renders a count-up elapsed timer
  /// that always matches the real playback position.
  factory DiscordPresencePayload.fromSong({
    required Song song,
    required Duration position,
    required DateTime now,
    String? artworkUrl,
    String? smallImageUrl,
  }) {
    final title = _clampText(song.title, fallback: 'Unknown track');
    final subtitle = _subtitle(song);
    final elapsed = position.isNegative ? Duration.zero : position;
    final start = now.millisecondsSinceEpoch - elapsed.inMilliseconds;
    final large =
        _remoteArtworkUrl(artworkUrl) ??
        _remoteArtworkUrl(smallImageUrl) ??
        _remoteArtworkUrl(kFlickPresenceLogoUrl);

    return DiscordPresencePayload(
      title: title,
      subtitle: subtitle,
      startMillis: start < 0 ? 0 : start,
      largeImageUrl: large,
      smallImageUrl:
          _remoteArtworkUrl(smallImageUrl) ??
          _remoteArtworkUrl(kFlickPresenceLogoUrl),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'title': title,
      'subtitle': subtitle,
      'startMillis': startMillis,
      'largeImageUrl': largeImageUrl,
      'smallImageUrl': smallImageUrl,
    };
  }

  static String _subtitle(Song song) {
    final artist = _normalize(song.artist);
    final album = _normalize(song.album);
    if (artist.isNotEmpty && album.isNotEmpty) {
      return _clampText('$artist • $album');
    }
    if (artist.isNotEmpty) return _clampText(artist);
    if (album.isNotEmpty) return _clampText(album);
    return 'Flick';
  }

  /// Discord requires details/state to be 2-128 characters.
  static String _clampText(String? value, {String fallback = 'Flick'}) {
    final normalized = _normalize(value);
    final safe = normalized.isEmpty ? fallback : normalized;
    final runes = safe.runes.toList(growable: false);
    if (runes.length < 2) {
      return '${String.fromCharCodes(runes)} ';
    }
    if (runes.length > 128) {
      return String.fromCharCodes(runes.take(128));
    }
    return safe;
  }

  static String _normalize(String? value) {
    return value?.replaceAll(RegExp(r'\s+'), ' ').trim() ?? '';
  }

  /// Discord only fetches remote images. Local artwork paths and content URIs
  /// cannot be used, so anything that is not an HTTPS URL is dropped.
  static String? _remoteArtworkUrl(String? value) {
    final raw = value?.trim();
    if (raw == null || raw.isEmpty || raw.length > 300) return null;

    final uri = Uri.tryParse(raw);
    if (uri == null || uri.host.isEmpty) return null;
    if (uri.scheme == 'https') return uri.toString();
    if (uri.scheme == 'http') return uri.replace(scheme: 'https').toString();
    return null;
  }
}

/// Method-channel wrapper for the native Discord Social SDK bridge.
///
/// Android only. Every call degrades to `false` when the proprietary SDK was
/// not compiled in or no Discord application ID was configured.
class DiscordPresenceService {
  const DiscordPresenceService();

  static const MethodChannel _channel = MethodChannel(
    'com.mossapps.flick/discord_presence',
  );

  Future<bool> initialize() async {
    try {
      return await _channel.invokeMethod<bool>('initialize') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> setActivity(DiscordPresencePayload payload) async {
    try {
      return await _channel.invokeMethod<bool>('update', payload.toMap()) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> clear() async {
    try {
      return await _channel.invokeMethod<bool>('clear') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> shutdown() async {
    try {
      await _channel.invokeMethod<void>('shutdown');
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }
}

/// Finds a remote HTTPS album-art URL for Discord.
///
/// Local library artwork stays on the device, so when the song has no remote
/// art this falls back to the public iTunes Search API, mirroring the artwork
/// lookup Flick already uses for metadata imports.
class DiscordArtworkResolver {
  DiscordArtworkResolver({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;
  final Map<String, String?> _cache = {};

  Future<String?> resolve(Song song) async {
    final direct = DiscordPresencePayload._remoteArtworkUrl(song.albumArt);
    if (direct != null) return direct;

    final album = song.album?.trim() ?? '';
    if (album.isEmpty) return null;

    final artist = (song.albumArtist?.trim().isNotEmpty ?? false)
        ? song.albumArtist!.trim()
        : song.artist.trim();
    final key = '${artist.toLowerCase()}|${album.toLowerCase()}';
    if (_cache.containsKey(key)) return _cache[key];

    String? resolved;
    try {
      final uri = Uri.parse('https://itunes.apple.com/search').replace(
        queryParameters: {
          'term': '$artist $album'.trim(),
          'entity': 'album',
          'limit': '1',
        },
      );
      final response = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final decoded = _jsonDecode(response.body);
        final results = decoded['results'];
        if (results is List && results.isNotEmpty) {
          final first = results.first;
          if (first is Map) {
            final artwork = first['artworkUrl100'];
            if (artwork is String) {
              resolved = DiscordPresencePayload._remoteArtworkUrl(
                artwork.replaceAll('100x100bb', '600x600bb'),
              );
            }
          }
        }
      }
    } catch (_) {
      resolved = null;
    }

    _cache[key] = resolved;
    return resolved;
  }
}

Map<String, dynamic> _jsonDecode(String body) {
  final decoded = json.decode(body);
  return decoded is Map<String, dynamic> ? decoded : const {};
}
