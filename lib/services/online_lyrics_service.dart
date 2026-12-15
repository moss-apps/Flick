import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'online_lyrics_parser.dart';

enum OnlineLyricsProvider {
  lrclib,
  lyricsPlus,
  lyricsOvh,
  betterLyrics,
  kugou,
  qqMusic;

  String get displayName => switch (this) {
    OnlineLyricsProvider.lrclib => 'LRCLIB',
    OnlineLyricsProvider.lyricsPlus => 'LyricsPlus',
    OnlineLyricsProvider.lyricsOvh => 'lyrics.ovh',
    OnlineLyricsProvider.betterLyrics => 'Better Lyrics',
    OnlineLyricsProvider.kugou => 'KuGou',
    OnlineLyricsProvider.qqMusic => 'QQ Music',
  };

  String? get betterLyricsPath => switch (this) {
    OnlineLyricsProvider.betterLyrics => '/getLyrics',
    OnlineLyricsProvider.kugou => '/kugou/getLyrics',
    OnlineLyricsProvider.qqMusic => '/qq/getLyrics',
    _ => null,
  };

  bool get isBetterLyricsBacked => betterLyricsPath != null;

  bool get supportsCatalogSearch => this == OnlineLyricsProvider.lrclib;
}

enum OnlineLyricsFailure { timeout, network, http, keyRequired }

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
  bool get isKeyRequired => failure == OnlineLyricsFailure.keyRequired;
  bool get isCacheOnly => statusCode == 503;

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
  static const String _betterLyricsBaseUrl = 'https://api.betterlyrics.org';
  // Canonical public backend. Override for a self-hosted instance with
  // --dart-define=FLICK_LYRICSPLUS_URL=https://your-host
  static const String _lyricsPlusBaseUrl = String.fromEnvironment(
    'FLICK_LYRICSPLUS_URL',
    defaultValue: 'https://lyricsplus.prjktla.my.id',
  );
  static const Duration _requestTimeout = Duration(seconds: 8);
  // LyricsPlus aggregates several upstream catalogs and scrapes cold misses,
  // so it gets a little more room. Loading is progressive, so this only bounds
  // the final "search finished" state.
  static const Duration _lyricsPlusTimeout = Duration(seconds: 10);
  static const int _maxCacheEntries = 50;

  // Static so state survives per-sheet instance recreation — same singleton
  // idiom as album_art_import_service.
  static final http.Client _sharedClient = http.Client();
  static final Map<String, OnlineLyricsResult?> _exactCache = {};
  static final Map<String, List<OnlineLyricsResult>> _searchCache = {};
  static final Map<String, Future<OnlineLyricsResult?>> _inflightExact = {};
  static final Map<String, Future<List<OnlineLyricsResult>>> _inflightSearch =
      {};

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

  /// Returns a previously cached exact lookup, including cached misses.
  ///
  /// [cached] distinguishes "we already know the answer" from "never asked",
  /// so callers can render optimistic results and skip a redundant request.
  ({bool cached, OnlineLyricsResult? value}) exactCacheEntry({
    required String artist,
    required String title,
    String? album,
    Duration? duration,
    OnlineLyricsProvider provider = OnlineLyricsProvider.lrclib,
  }) {
    final cacheKey = _exactCacheKey(
      provider: provider,
      artist: artist,
      title: title,
      album: album,
      duration: duration,
    );
    if (!_exactCache.containsKey(cacheKey)) {
      return (cached: false, value: null);
    }
    return (cached: true, value: _exactCache[cacheKey]);
  }

  /// Returns a previously cached catalog search, if any.
  List<OnlineLyricsResult>? cachedSearch({
    String? query,
    String? artist,
    String? title,
    String? album,
    OnlineLyricsProvider provider = OnlineLyricsProvider.lrclib,
  }) {
    final cacheKey = _searchCacheKey(
      provider: provider,
      query: query,
      artist: artist,
      title: title,
      album: album,
    );
    return _searchCache[cacheKey];
  }

  Future<OnlineLyricsResult?> fetchExact({
    required String artist,
    required String title,
    String? album,
    Duration? duration,
    OnlineLyricsProvider provider = OnlineLyricsProvider.lrclib,
  }) {
    final cacheKey = _exactCacheKey(
      provider: provider,
      artist: artist,
      title: title,
      album: album,
      duration: duration,
    );
    if (_exactCache.containsKey(cacheKey)) {
      return Future.value(_exactCache[cacheKey]);
    }
    final inflight = _inflightExact[cacheKey];
    if (inflight != null) return inflight;

    final request =
        _fetchExactUncached(
          artist: artist,
          title: title,
          album: album,
          duration: duration,
          provider: provider,
        ).then((value) {
          // A definitive miss is safe to cache. Thrown provider errors are not.
          _put(_exactCache, cacheKey, value);
          return value;
        });
    _inflightExact[cacheKey] = request;
    return request.whenComplete(() => _inflightExact.remove(cacheKey));
  }

  Future<OnlineLyricsResult?> _fetchExactUncached({
    required String artist,
    required String title,
    String? album,
    Duration? duration,
    required OnlineLyricsProvider provider,
  }) {
    return switch (provider) {
      OnlineLyricsProvider.lrclib => _fetchLrclibExact(
        artist: artist,
        title: title,
        album: album,
        duration: duration,
      ),
      OnlineLyricsProvider.lyricsPlus => _fetchLyricsPlus(
        artist: artist,
        title: title,
        album: album,
        duration: duration,
      ),
      OnlineLyricsProvider.lyricsOvh => _fetchLyricsOvh(
        artist: artist,
        title: title,
      ),
      OnlineLyricsProvider.betterLyrics ||
      OnlineLyricsProvider.kugou ||
      OnlineLyricsProvider.qqMusic => _fetchBetterLyrics(
        provider: provider,
        artist: artist,
        title: title,
        album: album,
        duration: duration,
      ),
    };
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

  Future<OnlineLyricsResult?> _fetchLyricsPlus({
    required String artist,
    required String title,
    String? album,
    Duration? duration,
  }) async {
    final cleanArtist = artist.trim();
    final cleanTitle = title.trim();
    if (cleanArtist.isEmpty && cleanTitle.isEmpty) return null;

    final queryParams = <String, String>{};
    if (cleanTitle.isNotEmpty) queryParams['title'] = cleanTitle;
    if (cleanArtist.isNotEmpty) queryParams['artist'] = cleanArtist;
    if (album != null && album.trim().isNotEmpty) {
      queryParams['album'] = album.trim();
    }
    if (duration != null && duration.inSeconds > 0) {
      final seconds = duration.inMilliseconds / 1000.0;
      queryParams['duration'] = seconds == seconds.roundToDouble()
          ? seconds.toInt().toString()
          : seconds.toStringAsFixed(3);
    }

    final uri = Uri.parse(
      '$_lyricsPlusBaseUrl/v1/ttml/get',
    ).replace(queryParameters: queryParams);
    final response = await _get(
      uri,
      OnlineLyricsProvider.lyricsPlus,
      timeout: _lyricsPlusTimeout,
    );
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) {
      throw _statusException(
        OnlineLyricsProvider.lyricsPlus,
        response.statusCode,
      );
    }

    final body = utf8.decode(response.bodyBytes).trim();
    if (body.isEmpty) return null;

    // The documented response is {"ttml": "..."} but a proxy may hand back
    // the raw TTML body; accept both.
    final ParsedOnlineLyrics parsed;
    if (body.startsWith('{')) {
      final json = jsonDecode(body) as Map<String, dynamic>;
      final ttml = json['ttml'] as String?;
      if (ttml == null || ttml.trim().isEmpty) return null;
      parsed = OnlineLyricsParser.parseTtml(ttml);
    } else {
      parsed = OnlineLyricsParser.parseTtml(body);
    }
    if (parsed.isEmpty) return null;

    return OnlineLyricsResult(
      id: _stableId(
        '${OnlineLyricsProvider.lyricsPlus.name}|${_norm(cleanArtist)}|'
        '${_norm(cleanTitle)}|${_norm(album)}|${duration?.inSeconds ?? 0}',
      ),
      provider: OnlineLyricsProvider.lyricsPlus,
      trackName: cleanTitle.isEmpty ? null : cleanTitle,
      artistName: cleanArtist.isEmpty ? null : cleanArtist,
      albumName: album,
      duration: duration?.inSeconds.toDouble(),
      instrumental: false,
      plainLyrics: parsed.plainLyrics,
      syncedLyrics: parsed.syncedLyrics,
    );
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

  Future<OnlineLyricsResult?> _fetchBetterLyrics({
    required OnlineLyricsProvider provider,
    required String artist,
    required String title,
    String? album,
    Duration? duration,
  }) async {
    final cleanArtist = artist.trim();
    final cleanTitle = title.trim();
    if (cleanArtist.isEmpty && cleanTitle.isEmpty) return null;

    final path = provider.betterLyricsPath;
    if (path == null) return null;

    final queryParams = <String, String>{};
    if (cleanTitle.isNotEmpty) queryParams['s'] = cleanTitle;
    if (cleanArtist.isNotEmpty) queryParams['a'] = cleanArtist;
    if (album != null && album.trim().isNotEmpty) {
      queryParams['al'] = album.trim();
    }
    if (duration != null && duration.inSeconds > 0) {
      queryParams['d'] = duration.inSeconds.toString();
    }

    final uri = Uri.https(
      Uri.parse(_betterLyricsBaseUrl).host,
      path,
      queryParams.isEmpty ? null : queryParams,
    );
    final response = await _get(uri, provider);
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) {
      throw _statusException(provider, response.statusCode);
    }

    final body = utf8.decode(response.bodyBytes);
    ParsedOnlineLyrics parsed;
    final trimmed = body.trim();
    if (trimmed.startsWith('{')) {
      final json = jsonDecode(trimmed) as Map<String, dynamic>;
      if (provider == OnlineLyricsProvider.betterLyrics) {
        final ttml = json['ttml'] as String?;
        if (ttml == null || ttml.trim().isEmpty) return null;
        parsed = OnlineLyricsParser.parseTtml(ttml);
      } else if (provider == OnlineLyricsProvider.kugou) {
        final lyrics = json['lyrics'] as String?;
        if (lyrics == null || lyrics.trim().isEmpty) return null;
        parsed = OnlineLyricsParser.parseLrc(lyrics);
      } else if (provider == OnlineLyricsProvider.qqMusic) {
        final lyrics = json['lyrics'] as String?;
        if (lyrics == null || lyrics.trim().isEmpty) return null;
        parsed = OnlineLyricsParser.parseQrc(lyrics);
      } else {
        return null;
      }
    } else {
      parsed = switch (provider) {
        OnlineLyricsProvider.betterLyrics => OnlineLyricsParser.parseTtml(body),
        OnlineLyricsProvider.kugou => OnlineLyricsParser.parseLrc(body),
        OnlineLyricsProvider.qqMusic => OnlineLyricsParser.parseQrc(body),
        _ => const ParsedOnlineLyrics(),
      };
    }

    if (parsed.isEmpty) return null;

    final artistLabel = cleanArtist.isEmpty ? null : cleanArtist;
    final titleLabel = cleanTitle.isEmpty ? null : cleanTitle;
    return OnlineLyricsResult(
      id: _stableId(
        '${provider.name}|${_norm(artistLabel)}|${_norm(titleLabel)}|'
        '${_norm(album)}|${duration?.inSeconds ?? 0}',
      ),
      provider: provider,
      trackName: titleLabel,
      artistName: artistLabel,
      albumName: album,
      duration: duration?.inSeconds.toDouble(),
      instrumental: false,
      plainLyrics: parsed.plainLyrics,
      syncedLyrics: parsed.syncedLyrics,
    );
  }

  Future<List<OnlineLyricsResult>> search({
    String? query,
    String? artist,
    String? title,
    String? album,
    OnlineLyricsProvider provider = OnlineLyricsProvider.lrclib,
  }) {
    final cacheKey = _searchCacheKey(
      provider: provider,
      query: query,
      artist: artist,
      title: title,
      album: album,
    );
    final cached = _searchCache[cacheKey];
    if (cached != null) return Future.value(cached);
    final inflight = _inflightSearch[cacheKey];
    if (inflight != null) return inflight;

    final request =
        _searchUncached(
          query: query,
          artist: artist,
          title: title,
          album: album,
          provider: provider,
        ).then((value) {
          _put(_searchCache, cacheKey, value);
          return value;
        });
    _inflightSearch[cacheKey] = request;
    return request.whenComplete(() => _inflightSearch.remove(cacheKey));
  }

  Future<List<OnlineLyricsResult>> _searchUncached({
    String? query,
    String? artist,
    String? title,
    String? album,
    required OnlineLyricsProvider provider,
  }) {
    return switch (provider) {
      OnlineLyricsProvider.lrclib => _searchLrclib(
        query: query,
        artist: artist,
        title: title,
        album: album,
      ),
      OnlineLyricsProvider.lyricsPlus => _searchLyricsPlus(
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
      OnlineLyricsProvider.betterLyrics ||
      OnlineLyricsProvider.kugou ||
      OnlineLyricsProvider.qqMusic => _searchBetterLyrics(
        provider: provider,
        query: query,
        artist: artist,
        title: title,
        album: album,
      ),
    };
  }

  Future<List<OnlineLyricsResult>> _searchLyricsPlus({
    String? query,
    String? artist,
    String? title,
    String? album,
  }) async {
    var lookupArtist = artist?.trim() ?? '';
    var lookupTitle = title?.trim() ?? '';
    final rawQuery = query?.trim() ?? '';
    if (rawQuery.isNotEmpty) {
      final separator = RegExp(r'\s+[-–—|]\s+').firstMatch(rawQuery);
      if (separator != null) {
        lookupArtist = rawQuery.substring(0, separator.start).trim();
        lookupTitle = rawQuery.substring(separator.end).trim();
      } else {
        lookupTitle = rawQuery;
      }
    }
    if (lookupTitle.isEmpty && lookupArtist.isEmpty) return const [];

    final result = await fetchExact(
      artist: lookupArtist,
      title: lookupTitle,
      album: album,
      provider: OnlineLyricsProvider.lyricsPlus,
    );
    return result == null ? const [] : [result];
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

  Future<List<OnlineLyricsResult>> _searchBetterLyrics({
    required OnlineLyricsProvider provider,
    String? query,
    String? artist,
    String? title,
    String? album,
  }) async {
    var lookupArtist = artist?.trim() ?? '';
    var lookupTitle = title?.trim() ?? '';
    final rawQuery = query?.trim() ?? '';
    if (rawQuery.isNotEmpty) {
      final separator = RegExp(r'\s+[-–—|]\s+').firstMatch(rawQuery);
      if (separator != null) {
        lookupArtist = rawQuery.substring(0, separator.start).trim();
        lookupTitle = rawQuery.substring(separator.end).trim();
      } else {
        lookupTitle = rawQuery;
      }
    }
    if (lookupTitle.isEmpty) return const [];

    final result = await fetchExact(
      artist: lookupArtist,
      title: lookupTitle,
      album: album,
      provider: provider,
    );
    return result == null ? const [] : [result];
  }

  Future<http.Response> _get(
    Uri uri,
    OnlineLyricsProvider provider, {
    Duration timeout = _requestTimeout,
  }) async {
    try {
      return await _client.get(uri).timeout(timeout);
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
      failure: statusCode == 401
          ? OnlineLyricsFailure.keyRequired
          : OnlineLyricsFailure.http,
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
