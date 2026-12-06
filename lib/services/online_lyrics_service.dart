import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

enum OnlineLyricsProvider {
  lrclib,
  lyricsOvh;

  String get displayName => switch (this) {
    OnlineLyricsProvider.lrclib => 'LRCLIB',
    OnlineLyricsProvider.lyricsOvh => 'lyrics.ovh',
  };
}

enum OnlineLyricsFailure { timeout, network, http }

class OnlineLyricsException implements Exception {
  final OnlineLyricsProvider provider;
  final OnlineLyricsFailure failure;
  final int? statusCode;

  const OnlineLyricsException({
    required this.provider,
    required this.failure,
    this.statusCode,
  });

  bool get isRateLimited => statusCode == 429;

  @override
  String toString() =>
      'Online lyrics request failed: ${failure.name} (${provider.name})';
}

class OnlineLyricsResult {
  final int id;
  final OnlineLyricsProvider provider;
  final String? trackName;
  final String? artistName;
  final String? albumName;
  final double? duration;
  final bool instrumental;
  final String? plainLyrics;
  final String? syncedLyrics;

  const OnlineLyricsResult({
    required this.id,
    this.provider = OnlineLyricsProvider.lrclib,
    this.trackName,
    this.artistName,
    this.albumName,
    this.duration,
    required this.instrumental,
    this.plainLyrics,
    this.syncedLyrics,
  });

  factory OnlineLyricsResult.fromJson(
    Map<String, dynamic> json, {
    OnlineLyricsProvider provider = OnlineLyricsProvider.lrclib,
  }) {
    return OnlineLyricsResult(
      id: json['id'] as int,
      provider: provider,
      trackName: json['trackName'] as String?,
      artistName: json['artistName'] as String?,
      albumName: json['albumName'] as String?,
      duration: (json['duration'] as num?)?.toDouble(),
      instrumental: json['instrumental'] as bool? ?? false,
      plainLyrics: json['plainLyrics'] as String?,
      syncedLyrics: json['syncedLyrics'] as String?,
    );
  }

  bool get hasSyncedLyrics =>
      syncedLyrics != null && syncedLyrics!.trim().isNotEmpty;
  bool get hasPlainLyrics =>
      plainLyrics != null && plainLyrics!.trim().isNotEmpty;

  String get bestLyrics => syncedLyrics ?? plainLyrics ?? '';

  int get lineCount {
    final text = bestLyrics;
    if (text.isEmpty) return 0;
    return text.split('\n').where((l) => l.trim().isNotEmpty).length;
  }

  String? get snippet {
    final text = bestLyrics;
    if (text.isEmpty) return null;
    final lines = text.split('\n').where((l) => l.trim().isNotEmpty).toList();
    if (lines.isEmpty) return null;
    // Strip LRC tags for snippet
    final clean = lines
        .map(
          (l) => l.replaceAll(RegExp(r'\[\d{2}:\d{2}\.\d{2,3}\]'), '').trim(),
        )
        .where((l) => l.isNotEmpty)
        .toList();
    if (clean.isEmpty) return null;
    if (clean.length <= 2) return clean.join('\n');
    return clean.take(3).join('\n');
  }

  bool get isSyncedOnly => hasSyncedLyrics && !hasPlainLyrics;
  bool get isPlainOnly => hasPlainLyrics && !hasSyncedLyrics;

  String get formatLabel {
    if (instrumental) return 'Instrumental';
    if (hasSyncedLyrics) return 'Synced LRC';
    if (hasPlainLyrics) return 'Plain Text';
    return 'Unknown';
  }

  String get shortFormatLabel {
    if (instrumental) return 'Inst';
    if (hasSyncedLyrics) return 'LRC';
    if (hasPlainLyrics) return 'TXT';
    return '?';
  }
}

class OnlineLyricsService {
  static const String _lrclibBaseUrl = 'https://lrclib.net/api';
  static const String _lyricsOvhBaseUrl = 'https://api.lyrics.ovh/v1';
  static const Duration _requestTimeout = Duration(seconds: 8);
  static const int _maxCacheEntries = 50;

  // Static so state survives per-sheet instance recreation — same singleton
  // idiom as album_art_import_service.
  static final http.Client _sharedClient = http.Client();
  static final Map<String, OnlineLyricsResult?> _exactCache = {};
  static final Map<String, List<OnlineLyricsResult>> _searchCache = {};

  final http.Client _client;

  OnlineLyricsService({http.Client? client})
    : _client = client ?? _sharedClient;

  static String _norm(String? s) =>
      (s ?? '').trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  String _exactCacheKey({
    required OnlineLyricsProvider provider,
    required String artist,
    required String title,
    String? album,
    Duration? duration,
  }) {
    return '${provider.name}|exact|${_norm(artist)}|${_norm(title)}|'
        '${_norm(album)}|${duration?.inSeconds ?? 0}';
  }

  String _searchCacheKey({
    required OnlineLyricsProvider provider,
    String? query,
    String? artist,
    String? title,
    String? album,
  }) {
    final parts = <String>[provider.name, 'search'];
    if (query != null && query.isNotEmpty) parts.add('q=${_norm(query)}');
    if (artist != null && artist.isNotEmpty) parts.add('a=${_norm(artist)}');
    if (title != null && title.isNotEmpty) parts.add('t=${_norm(title)}');
    if (album != null && album.isNotEmpty) parts.add('al=${_norm(album)}');
    return parts.join('|');
  }

  void _put<T>(Map<String, T> cache, String key, T value) {
    cache[key] = value;
    // ponytail: FIFO eviction, not true LRU — fine at this volume.
    while (cache.length > _maxCacheEntries) {
      cache.remove(cache.keys.first);
    }
  }

  Future<OnlineLyricsResult?> fetchExact({
    required String artist,
    required String title,
    String? album,
    Duration? duration,
    OnlineLyricsProvider provider = OnlineLyricsProvider.lrclib,
  }) async {
    final cacheKey = _exactCacheKey(
      provider: provider,
      artist: artist,
      title: title,
      album: album,
      duration: duration,
    );
    if (_exactCache.containsKey(cacheKey)) return _exactCache[cacheKey];

    final result = switch (provider) {
      OnlineLyricsProvider.lrclib => _fetchLrclibExact(
        artist: artist,
        title: title,
        album: album,
        duration: duration,
      ),
      OnlineLyricsProvider.lyricsOvh => _fetchLyricsOvh(
        artist: artist,
        title: title,
      ),
    };

    final value = await result;
    // A definitive miss is safe to cache. Thrown provider errors are not.
    _put(_exactCache, cacheKey, value);
    return value;
  }

  Future<OnlineLyricsResult?> _fetchLrclibExact({
    required String artist,
    required String title,
    String? album,
    Duration? duration,
  }) async {
    final queryParams = <String, String>{
      'track_name': title,
      'artist_name': artist,
    };
    if (album != null && album.isNotEmpty) {
      queryParams['album_name'] = album;
    }
    if (duration != null && duration.inSeconds > 0) {
      queryParams['duration'] = duration.inSeconds.toString();
    }

    final uri = Uri.parse(
      '$_lrclibBaseUrl/get',
    ).replace(queryParameters: queryParams);
    final response = await _get(uri, OnlineLyricsProvider.lrclib);
    if (response.statusCode == 200) {
      final json =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return OnlineLyricsResult.fromJson(json);
    }
    if (response.statusCode == 404) return null;
    throw _statusException(OnlineLyricsProvider.lrclib, response.statusCode);
  }

  Future<OnlineLyricsResult?> _fetchLyricsOvh({
    required String artist,
    required String title,
  }) async {
    final cleanArtist = artist.trim();
    final cleanTitle = title.trim();
    if (cleanArtist.isEmpty || cleanTitle.isEmpty) return null;

    final uri = Uri.parse(
      '$_lyricsOvhBaseUrl/${Uri.encodeComponent(cleanArtist)}/'
      '${Uri.encodeComponent(cleanTitle)}',
    );
    final response = await _get(uri, OnlineLyricsProvider.lyricsOvh);
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) {
      throw _statusException(
        OnlineLyricsProvider.lyricsOvh,
        response.statusCode,
      );
    }

    final json =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final lyrics = (json['lyrics'] as String?)?.replaceAll('\r\n', '\n').trim();
    if (lyrics == null || lyrics.isEmpty) return null;

    return OnlineLyricsResult(
      id: _stableId('$cleanArtist|$cleanTitle'),
      provider: OnlineLyricsProvider.lyricsOvh,
      trackName: cleanTitle,
      artistName: cleanArtist,
      instrumental: false,
      plainLyrics: lyrics,
    );
  }

  Future<List<OnlineLyricsResult>> search({
    String? query,
    String? artist,
    String? title,
    String? album,
    OnlineLyricsProvider provider = OnlineLyricsProvider.lrclib,
  }) async {
    final cacheKey = _searchCacheKey(
      provider: provider,
      query: query,
      artist: artist,
      title: title,
      album: album,
    );
    if (_searchCache.containsKey(cacheKey)) return _searchCache[cacheKey]!;

    final results = switch (provider) {
      OnlineLyricsProvider.lrclib => _searchLrclib(
        query: query,
        artist: artist,
        title: title,
        album: album,
      ),
      OnlineLyricsProvider.lyricsOvh => _searchLyricsOvh(
        query: query,
        artist: artist,
        title: title,
      ),
    };

    final value = await results;
    _put(_searchCache, cacheKey, value);
    return value;
  }

  Future<List<OnlineLyricsResult>> _searchLrclib({
    String? query,
    String? artist,
    String? title,
    String? album,
  }) async {
    final queryParams = <String, String>{};
    if (query != null && query.isNotEmpty) {
      queryParams['q'] = query;
    }
    if (artist != null && artist.isNotEmpty) {
      queryParams['artist_name'] = artist;
    }
    if (title != null && title.isNotEmpty) {
      queryParams['track_name'] = title;
    }
    if (album != null && album.isNotEmpty) {
      queryParams['album_name'] = album;
    }

    final uri = Uri.parse(
      '$_lrclibBaseUrl/search',
    ).replace(queryParameters: queryParams);
    final response = await _get(uri, OnlineLyricsProvider.lrclib);
    if (response.statusCode == 200) {
      final list = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
      return list
          .map((e) => OnlineLyricsResult.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    if (response.statusCode == 404) return const [];
    throw _statusException(OnlineLyricsProvider.lrclib, response.statusCode);
  }

  Future<List<OnlineLyricsResult>> _searchLyricsOvh({
    String? query,
    String? artist,
    String? title,
  }) async {
    var lookupArtist = artist?.trim() ?? '';
    var lookupTitle = title?.trim() ?? '';
    if (lookupTitle.isEmpty && query != null && query.trim().isNotEmpty) {
      final raw = query.trim();
      final separator = raw.indexOf(' - ');
      if (separator > 0) {
        lookupArtist = raw.substring(0, separator).trim();
        lookupTitle = raw.substring(separator + 3).trim();
      } else {
        lookupTitle = raw;
      }
    }
    if (lookupTitle.isEmpty) {
      if (query == null || query.trim().isEmpty) return const [];
      lookupTitle = query.trim();
    }
    if (lookupArtist.isEmpty) {
      // lyrics.ovh needs both artist and title. Without an artist there is no
      // useful request to make, so report a miss rather than a bogus query.
      return const [];
    }

    final result = await _fetchLyricsOvh(
      artist: lookupArtist,
      title: lookupTitle,
    );
    return result == null ? const [] : [result];
  }

  Future<http.Response> _get(Uri uri, OnlineLyricsProvider provider) async {
    try {
      return await _client.get(uri).timeout(_requestTimeout);
    } on TimeoutException {
      throw OnlineLyricsException(
        provider: provider,
        failure: OnlineLyricsFailure.timeout,
      );
    } catch (_) {
      throw OnlineLyricsException(
        provider: provider,
        failure: OnlineLyricsFailure.network,
      );
    }
  }

  OnlineLyricsException _statusException(
    OnlineLyricsProvider provider,
    int statusCode,
  ) {
    return OnlineLyricsException(
      provider: provider,
      failure: OnlineLyricsFailure.http,
      statusCode: statusCode,
    );
  }

  static int _stableId(String value) {
    var hash = 0x811c9dc5;
    for (final unit in value.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }
}
