import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../core/utils/app_log.dart';
import '../../data/database.dart';
import '../../data/repositories/song_repository.dart';
import '../../l10n/english_l10n.dart';
import '../../models/playlist.dart';
import '../library_scanner_service.dart' show ScanProgress;
import '../network_cache_service.dart';
import '../network_transfer_service.dart';
import '../network_connection/connection_result.dart';
import '../network_sync/context.dart';
import '../network_sync/failure.dart';
import '../network_sync/network_sync_models.dart';
import '../playlist_service.dart';
import 'network_credential_store.dart';
import 'network_browse.dart';
import 'network_endpoint_policy.dart';
import 'network_account_features.dart';
import 'network_server_capabilities.dart';
import 'network_source_service.dart';

/// Subsonic API client (JSON variant, no transcoding params).
///
/// Auth: Subsonic token auth, `t = md5(password + salt)`, `s = salt`.
/// The `salt:md5hex` pair lives in Keystore-backed secure storage, so the
/// plaintext password is never persisted or transmitted.
class SubsonicService
    implements
        NetworkSourceService,
        NetworkBrowseService,
        NetworkCapabilityProvider,
        NetworkFavoriteProvider,
        NetworkPlaybackReportingProvider {
  SubsonicService._({
    http.Client? client,
    SongRepository? songRepository,
    NetworkCacheService? networkCache,
    PlaylistService? playlistService,
    NetworkCredentialStore? credentialStore,
  }) : _client = NetworkEndpointPolicy.secureClient(client),
       _songRepository = songRepository,
       _networkCache = networkCache,
       _playlistService = playlistService,
       _credentials = credentialStore ?? NetworkCredentialStore.instance;

  /// Singleton used by the app.
  static SubsonicService instance = SubsonicService._();

  /// Test seam: build an isolated instance with mocked dependencies.
  @visibleForTesting
  static SubsonicService create({
    http.Client? client,
    SongRepository? songRepository,
    NetworkCacheService? networkCache,
    PlaylistService? playlistService,
    NetworkCredentialStore? credentialStore,
  }) {
    return SubsonicService._(
      client: client,
      songRepository: songRepository,
      networkCache: networkCache,
      playlistService: playlistService,
      credentialStore: credentialStore,
    );
  }

  static const String _clientName = 'flick';
  static const String _apiVersion = '1.16.1';
  static const int _pageSize = 500;

  @override
  String get protocol => NetworkProtocol.subsonic;

  @override
  String get coverScheme => networkCoverArtScheme;

  @override
  String? get lastPingError => null;

  @override
  Future<String?> resolveToken(
    NetworkServerEntity server,
    String password,
  ) async {
    // Local transform: salt + md5, no round-trip. The [server] is ignored.
    return buildToken(password);
  }

  final http.Client _client;
  final NetworkCredentialStore _credentials;

  // Lazy: only sync/stream touch these, keep HTTP-only tests DB-free.
  // ponytail: lazy init, eager if tests start needing injection everywhere
  SongRepository? _songRepository;
  NetworkCacheService? _networkCache;
  PlaylistService? _playlistService;

  SongRepository get _repo => _songRepository ??= SongRepository();

  NetworkCacheService get _cache => _networkCache ??= NetworkCacheService();

  PlaylistService get _playlists =>
      _playlistService ??= PlaylistService.instance;

  // --- Auth ---------------------------------------------------------------

  /// Build the shared auth query params. Throws if the server has no token
  /// stored (i.e. it was never saved through the settings screen).
  Future<Map<String, String>> _authParams(NetworkServerEntity server) async {
    final stored = (await _credentials.require(server)).secret;
    if (!stored.contains(':')) {
      throw NetworkCredentialException(l10n.credentialStorageUnreadable);
    }
    final separator = stored.indexOf(':');
    return {
      'u': server.username ?? '',
      't': stored.substring(separator + 1),
      's': stored.substring(0, separator),
      'v': _apiVersion,
      'c': _clientName,
      'f': 'json',
    };
  }

  /// Compute the stored `salt:md5hex` token for [password].
  /// Spec-correct order: md5(password + salt); salt must be >= 6 chars.
  static String buildToken(String password, {String? salt}) {
    final finalSalt = salt ?? _generateSalt();
    final digest = md5.convert(utf8.encode('$password$finalSalt'));
    return '$finalSalt:${digest.toString()}';
  }

  static String _generateSalt() {
    final random = Random.secure();
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(10, (_) => chars[random.nextInt(chars.length)]).join();
  }

  Future<Uri> _endpoint(
    NetworkServerEntity server,
    String method, [
    Map<String, dynamic> extra = const {},
  ]) async {
    final base = NetworkEndpointPolicy.requireAllowed(
      server,
    ).toString().replaceAll(RegExp(r'/+$'), '');
    return Uri.parse(
      '$base/rest/$method.view',
    ).replace(queryParameters: {...await _authParams(server), ...extra});
  }

  Future<Map<String, dynamic>> _getJson(
    NetworkServerEntity server,
    String method, {
    Map<String, dynamic> extra = const {},
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final uri = await _endpoint(server, method, extra);
    final response = await _client.get(uri).timeout(timeout);
    if (response.statusCode != 200) {
      final status = response.statusCode;
      final retryAfter = retryAfterFromHeaders(response.headers);
      if (status == 401) {
        throw const NetworkSyncFailure(NetworkSyncFailureCode.auth);
      }
      if (status == 403) {
        throw const NetworkSyncFailure(NetworkSyncFailureCode.permissionDenied);
      }
      if (status == 408) {
        throw const NetworkSyncFailure(NetworkSyncFailureCode.timeout);
      }
      if (status == 429) {
        throw NetworkSyncFailure(
          NetworkSyncFailureCode.rateLimited,
          statusCode: status,
          retryAfter: retryAfter,
        );
      }
      if (status >= 500) {
        throw NetworkSyncFailure(
          NetworkSyncFailureCode.serverError,
          statusCode: status,
          retryAfter: retryAfter,
        );
      }
      throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
    }
    final Map<String, dynamic> payload;
    try {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      payload = body['subsonic-response'] as Map<String, dynamic>;
    } catch (_) {
      throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
    }
    if (payload['status'] != 'ok') {
      final error = payload['error'];
      final code = error is Map && error['code'] is int
          ? error['code'] as int
          : null;
      if (code != null && code >= 40 && code <= 44) {
        throw const NetworkSyncFailure(NetworkSyncFailureCode.auth);
      }
      if (code == 50) {
        throw const NetworkSyncFailure(NetworkSyncFailureCode.permissionDenied);
      }
      throw NetworkSyncFailure(
        NetworkSyncFailureCode.serverError,
        message: code == null ? null : 'subsonic:$code',
      );
    }
    return payload;
  }

  // --- API ----------------------------------------------------------------

  /// Test connectivity + credentials. Returns true when the server responds
  /// with status ok.
  @override
  Future<bool> ping(NetworkServerEntity server) async {
    try {
      await _getJson(server, 'ping');
      return true;
    } catch (e) {
      AppLog.instance.add('Subsonic ping failed (${e.runtimeType})');
      return false;
    }
  }

  @override
  Future<NetworkServerCapabilities> capabilities(
    NetworkServerEntity server,
  ) async {
    final ping = await _getJson(server, 'ping');
    final extensions = <String>{};
    var openSubsonic =
        ping['openSubsonic'] == true ||
        _nonEmpty(ping['type'])?.toLowerCase() == 'navidrome' &&
            ping['openSubsonic'] != false;
    try {
      final payload = await _getJson(server, 'getOpenSubsonicExtensions');
      openSubsonic = true;
      final raw = payload['openSubsonicExtensions'];
      if (raw is List) {
        for (final entry in raw) {
          if (entry is Map) {
            final name = _nonEmpty(entry['name']);
            if (name != null) extensions.add(name);
          } else if (entry is String && entry.trim().isNotEmpty) {
            extensions.add(entry.trim());
          }
        }
      }
    } on NetworkSyncFailure catch (e) {
      // Legacy Subsonic servers answer an unknown method with a generic
      // Subsonic API error (code 0/70). Auth, permission and transport
      // failures are real errors and must not be cached as "unsupported".
      final code = e.message;
      final unsupported =
          e.code == NetworkSyncFailureCode.invalidResponse ||
          (e.code == NetworkSyncFailureCode.serverError &&
              (code == 'subsonic:0' || code == 'subsonic:70'));
      if (!unsupported) rethrow;
    }
    final playbackExtension =
        extensions.contains('reportPlayback') ||
        extensions.contains('reportPlaybackV1');
    return NetworkServerCapabilities(
      serverType: _nonEmpty(ping['type']),
      serverVersion: _nonEmpty(ping['serverVersion']),
      protocolVersion: _nonEmpty(ping['version']),
      openSubsonic: openSubsonic,
      extensions: extensions,
      playlists: NetworkCapabilityState.supported,
      editablePlaylists: NetworkCapabilityState.supported,
      favorites: NetworkCapabilityState.supported,
      playbackReporting: playbackExtension
          ? NetworkCapabilityState.supported
          : NetworkCapabilityState.unknown,
      rangeRequests: NetworkCapabilityState.unsupported,
      metadataExtraction: NetworkCapabilityState.unsupported,
      differentialSync: NetworkCapabilityState.unsupported,
    );
  }

  @override
  Future<NetworkConnectionResult> diagnoseConnection(
    NetworkServerEntity server,
  ) async {
    final clock = Stopwatch()..start();
    try {
      await _getJson(server, 'ping');
    } catch (e) {
      AppLog.instance.add(
        'Subsonic connection check failed (${e.runtimeType})',
      );
      return connectionFailureFrom(
        e,
        clock: clock,
        stage: NetworkConnectionStage.connecting,
        detail: e is NetworkCredentialException ? e.message : null,
      );
    }
    // ping validates transport and credentials; getMusicFolders confirms the
    // signed-in account can actually read the music library.
    try {
      await _getJson(server, 'getMusicFolders');
    } catch (e) {
      AppLog.instance.add('Subsonic library check failed (${e.runtimeType})');
      return connectionFailureFrom(
        e,
        clock: clock,
        stage: NetworkConnectionStage.library,
        detail: e is NetworkCredentialException ? e.message : null,
      );
    }
    return NetworkConnectionResult(
      checkedAt: DateTime.now(),
      elapsed: clock.elapsed,
    );
  }

  /// All albums from getAlbumList2, paginated over the whole library.
  Future<List<Map<String, dynamic>>> getAlbumList2(
    NetworkServerEntity server,
  ) async {
    final albums = <Map<String, dynamic>>[];
    var offset = 0;
    while (true) {
      final payload = await _getJson(
        server,
        'getAlbumList2',
        extra: {
          'type': 'alphabeticalByName',
          'size': '$_pageSize',
          'offset': '$offset',
        },
      );
      final list =
          ((payload['albumList2'] as Map<String, dynamic>?)?['album']
                  as List<dynamic>?)
              ?.cast<Map<String, dynamic>>() ??
          const [];
      albums.addAll(list);
      if (list.length < _pageSize) break;
      offset += list.length;
    }
    return albums;
  }

  /// Songs inside a single album.
  Future<List<Map<String, dynamic>>> getAlbum(
    NetworkServerEntity server,
    String albumId,
  ) async {
    final payload = await _getJson(server, 'getAlbum', extra: {'id': albumId});
    return ((payload['album'] as Map<String, dynamic>?)?['song']
                as List<dynamic>?)
            ?.cast<Map<String, dynamic>>() ??
        const [];
  }

  @override
  Future<Set<String>> getFavoriteRemoteIds(NetworkServerEntity server) async {
    final payload = await _getJson(server, 'getStarred2');
    final starred = payload['starred2'];
    if (starred is! Map) return const {};
    final songs = starred['song'];
    if (songs == null) return const {};
    if (songs is! List) {
      throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
    }
    final ids = <String>{};
    for (final raw in songs) {
      if (raw is! Map) continue;
      final id = raw['id'];
      if (id is String && id.isNotEmpty) ids.add(id);
    }
    return ids;
  }

  @override
  Future<void> setRemoteFavorite(
    NetworkServerEntity server,
    String remoteId, {
    required bool favorite,
  }) async {
    await _getJson(
      server,
      favorite ? 'star' : 'unstar',
      extra: {'id': remoteId},
    );
  }

  @override
  Future<void> reportPlayback(
    NetworkServerEntity server, {
    required String remoteId,
    required NetworkPlaybackEvent event,
    int positionMs = 0,
  }) async {
    if (event != NetworkPlaybackEvent.started &&
        event != NetworkPlaybackEvent.completed) {
      // Subsonic has no progress endpoint, and scrobble submission=false
      // means "now playing" — never send it for a stopped/skipped track.
      return;
    }
    await _getJson(
      server,
      'scrobble',
      extra: {
        'id': remoteId,
        'submission': event == NetworkPlaybackEvent.completed
            ? 'true'
            : 'false',
        if (event == NetworkPlaybackEvent.completed)
          'time': '${DateTime.now().millisecondsSinceEpoch}',
      },
    );
  }

  // --- Playlists ----------------------------------------------------------

  /// Server-side playlist summaries (Navidrome exposes its .m3u/.m3u8 files
  /// through this endpoint).
  Future<List<Map<String, dynamic>>> getPlaylists(
    NetworkServerEntity server,
  ) async {
    final payload = await _getJson(server, 'getPlaylists');
    return ((payload['playlists'] as Map<String, dynamic>?)?['playlist']
                as List<dynamic>?)
            ?.cast<Map<String, dynamic>>() ??
        const [];
  }

  /// Full song entries inside one playlist, or null when the playlist is
  /// gone. Entries are complete song objects (same shape as getAlbum).
  Future<List<Map<String, dynamic>>?> getPlaylist(
    NetworkServerEntity server,
    String playlistId,
  ) async => (await getPlaylistDetails(server, playlistId))?.entries;

  Future<({String? name, List<Map<String, dynamic>> entries})?>
  getPlaylistDetails(NetworkServerEntity server, String playlistId) async {
    final payload = await _getJson(
      server,
      'getPlaylist',
      extra: {'id': playlistId},
    );
    final playlist = payload['playlist'] as Map<String, dynamic>?;
    if (playlist == null) return null;
    final raw = playlist['entry'] ?? const [];
    final count = playlist['songCount'];
    if (raw is! List || (count is num && count != raw.length)) {
      throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
    }
    final entries = <Map<String, dynamic>>[];
    for (final entry in raw) {
      if (entry is! Map<String, dynamic> ||
          entry['id'] is! String ||
          (entry['id'] as String).isEmpty) {
        throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
      }
      entries.add(entry);
    }
    return (name: _nonEmpty(playlist['name']), entries: entries);
  }

  /// Create a playlist, or replace an existing one's contents when
  /// [playlistId] is given. Returns the created/updated playlist summary.
  Future<Map<String, dynamic>?> createPlaylist(
    NetworkServerEntity server, {
    String? name,
    String? playlistId,
    List<String>? songIds,
  }) async {
    final payload = await _getJson(
      server,
      'createPlaylist',
      extra: {
        'name': ?name,
        'playlistId': ?playlistId,
        if (songIds != null && songIds.isNotEmpty) 'songId': songIds,
      },
    );
    return payload['playlist'] as Map<String, dynamic>?;
  }

  Future<void> updatePlaylist(
    NetworkServerEntity server,
    String playlistId, {
    String? name,
    List<String>? songIdsToAdd,
    List<int>? songIndexesToRemove,
  }) async {
    await _getJson(
      server,
      'updatePlaylist',
      extra: {
        'playlistId': playlistId,
        'name': ?name,
        if (songIdsToAdd != null && songIdsToAdd.isNotEmpty)
          'songIdToAdd': songIdsToAdd,
        if (songIndexesToRemove != null && songIndexesToRemove.isNotEmpty)
          'songIndexToRemove': [
            for (final index in songIndexesToRemove) '$index',
          ],
      },
    );
  }

  Future<void> deletePlaylist(
    NetworkServerEntity server,
    String playlistId,
  ) async {
    await _getJson(server, 'deletePlaylist', extra: {'id': playlistId});
  }

  /// Raw cover art bytes for [coverArtId] (the value of a song's `coverArt`
  /// attribute, e.g. "al-123").
  @override
  Future<List<int>> getCoverArt(
    NetworkServerEntity server,
    String coverArtId,
  ) async {
    final uri = await _endpoint(server, 'getCoverArt', {'id': coverArtId});
    final response = await _client
        .get(uri)
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw SubsonicNetworkException(
        'HTTP ${response.statusCode} for getCoverArt',
      );
    }
    return response.bodyBytes;
  }

  /// Stream a song's audio at original quality: no maxBitRate/format params
  /// so the server returns the stored file, not a transcode. Writes the bytes
  /// into the network cache and returns the local path. When [onProgress] is
  /// given it is called with 0..1 as bytes arrive (streamed download).
  @override
  Future<String> stream(
    NetworkServerEntity server,
    String songId, {
    String? extension,
    void Function(double progress)? onProgress,
    NetworkTransferCancelToken? cancelToken,
    bool durable = false,
  }) async {
    return NetworkTransferCoordinator.instance.download(
      serverId: server.id,
      remoteId: songId,
      durable: durable,
      priority: 1,
      onProgress: onProgress == null
          ? null
          : (progress) {
              final fraction = progress.fraction;
              if (fraction != null) onProgress(fraction);
            },
      cancelToken: cancelToken,
      start: (jobToken, report) async {
        final cached = await _cache.getPath(
          server.id,
          songId,
          extension: extension,
        );
        if (cached != null) return cached;
        jobToken.throwIfCancelled();

        final uri = await _endpoint(server, 'stream', {'id': songId});
        final request = http.Request('GET', uri)..followRedirects = false;
        final response = await _client
            .send(request)
            .timeout(const Duration(minutes: 5));
        if (response.statusCode != 200) {
          await response.stream.listen(null).cancel();
          throw SubsonicNetworkException(
            'HTTP ${response.statusCode} for stream',
          );
        }
        return streamAudioResponseToCache(
          response: response,
          cache: _cache,
          serverId: server.id,
          remoteId: songId,
          extension: extension,
          cancelToken: jobToken,
          onProgress: report,
        );
      },
    );
  }

  @override
  Future<({String url, Map<String, String> headers})?> streamDescriptor(
    NetworkServerEntity server,
    String songId, {
    String? extension,
  }) async {
    // ponytail: Subsonic auth is entirely URL-embedded (u/p/t+s query params),
    // so headers are empty. Range support is universal across servers.
    return (
      url: (await _endpoint(server, 'stream', {'id': songId})).toString(),
      headers: const <String, String>{},
    );
  }

  // --- Library sync -------------------------------------------------------

  NetworkSyncContext _resolveContext(
    NetworkServerEntity server,
    NetworkSyncContext? context,
  ) {
    if (context != null) return context;
    final ctx = NetworkSyncContext.direct(
      server: server,
      protocol: protocol,
      repo: _repo,
    );
    ctx.directPurgeAndStamp = () async {
      await purgeAndStampNetworkSync(
        server,
        ctx.directObservedIds,
        repo: _repo,
      );
    };
    return ctx;
  }

  @override
  Future<NetworkBrowseCapabilities> browseCapabilities(
    NetworkServerEntity server,
  ) async => const NetworkBrowseCapabilities(
    supportsRemoteBrowsing: true,
    supportsSelectiveSync: true,
    supportsFolderSelection: true,
  );

  static List<Map<String, dynamic>> _asMapList(dynamic raw) {
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }

  @override
  Future<NetworkBrowsePage> browse(
    NetworkServerEntity server, {
    String? parentId,
    String? cursor,
    int limit = 100,
  }) async {
    final offset = int.tryParse(cursor ?? '') ?? 0;
    if (parentId == null || parentId.isEmpty) {
      final payload = await _getJson(server, 'getMusicFolders');
      final folders = _asMapList(
        (payload['musicFolders'] as Map?)?['musicFolder'],
      );
      final items = <NetworkBrowseItem>[];
      for (final folder in folders) {
        final id = folder['id']?.toString();
        if (id == null || id.isEmpty) continue;
        final rootId = 'folder:$id';
        items.add(
          NetworkBrowseItem(
            id: rootId,
            name: _nonEmpty(folder['name']) ?? id,
            type: NetworkBrowseItemType.library,
            canBrowse: true,
            selectableRootId: rootId,
          ),
        );
      }
      final page = items.skip(offset).take(limit).toList();
      final next = offset + page.length;
      return NetworkBrowsePage(
        items: page,
        nextCursor: next < items.length ? '$next' : null,
      );
    }

    if (parentId.startsWith('folder:')) {
      final folderId = parentId.substring('folder:'.length);
      final payload = await _getJson(
        server,
        'getIndexes',
        extra: {'musicFolderId': folderId, 'ifModifiedSince': '0'},
      );
      final indexes = layoutAudioIndexes(payload) ?? const [];
      final items = <NetworkBrowseItem>[];
      for (final index in indexes) {
        for (final artist in _asMapList(index['artist'])) {
          final id = artist['id']?.toString();
          if (id == null || id.isEmpty) continue;
          items.add(
            NetworkBrowseItem(
              id: 'artist:$id',
              name: _nonEmpty(artist['name']) ?? id,
              type: NetworkBrowseItemType.folder,
              canBrowse: true,
            ),
          );
        }
      }
      final page = items.skip(offset).take(limit).toList();
      final next = offset + page.length;
      return NetworkBrowsePage(
        items: page,
        nextCursor: next < items.length ? '$next' : null,
      );
    }

    if (parentId.startsWith('artist:')) {
      final artistId = parentId.substring('artist:'.length);
      final payload = await _getJson(
        server,
        'getArtist',
        extra: {'id': artistId},
      );
      final artist = payload['artist'];
      final albums = artist is Map ? _asMapList(artist['album']) : const [];
      final items = <NetworkBrowseItem>[];
      for (final album in albums) {
        final id = album['id']?.toString();
        if (id == null || id.isEmpty) continue;
        items.add(
          NetworkBrowseItem(
            id: 'album:$id',
            name: _nonEmpty(album['name']) ?? _nonEmpty(album['title']) ?? id,
            type: NetworkBrowseItemType.album,
            canBrowse: true,
            artist: _nonEmpty(album['artist']),
            artworkMarker: _nonEmpty(album['coverArt']),
          ),
        );
      }
      final page = items.skip(offset).take(limit).toList();
      final next = offset + page.length;
      return NetworkBrowsePage(
        items: page,
        nextCursor: next < items.length ? '$next' : null,
      );
    }

    final albumId = parentId.startsWith('album:')
        ? parentId.substring('album:'.length)
        : parentId;
    final payload = await _getJson(server, 'getAlbum', extra: {'id': albumId});
    final album = payload['album'];
    final songs = album is Map ? _asMapList(album['song']) : const [];
    final items = <NetworkBrowseItem>[];
    for (final song in songs) {
      final id = song['id']?.toString();
      if (id == null || id.isEmpty) continue;
      items.add(
        NetworkBrowseItem(
          id: 'track:$id',
          name: _nonEmpty(song['title']) ?? id,
          type: NetworkBrowseItemType.track,
          artist: _nonEmpty(song['artist']),
          album: _nonEmpty(song['album']),
          durationMs: (_toInt(song['duration']) ?? 0) * 1000,
          artworkMarker: _nonEmpty(song['coverArt']),
        ),
      );
    }
    final page = items.skip(offset).take(limit).toList();
    final next = offset + page.length;
    return NetworkBrowsePage(
      items: page,
      nextCursor: next < items.length ? '$next' : null,
    );
  }

  static List<Map<String, dynamic>>? layoutAudioIndexes(
    Map<String, dynamic> payload,
  ) {
    final indexes = payload['indexes'];
    if (indexes is! Map) return null;
    return _asMapList(indexes['index']);
  }

  /// Pull the server library into the local DB as SongEntitys.
  ///
  /// Album pages are streamed incrementally and albums are fetched with a
  /// bounded worker pool. Any malformed album/page marks the walk incomplete:
  /// valid batches are still imported, but stale rows are never purged and
  /// [NetworkServerEntity.lastSyncedAt] is never stamped for an incomplete
  /// walk. In coordinator mode reconciliation happens atomically in the runner
  /// after every phase (including playlists and loose-track coverage) succeeds.
  @override
  Stream<ScanProgress> syncLibrary(
    NetworkServerEntity server, {
    NetworkSyncContext? context,
  }) async* {
    final ctx = _resolveContext(server, context);
    var totalAlbums = 0;
    var filesProcessed = 0;
    var songsFound = 0;

    ctx.reportProgress(
      const NetworkSyncProgressUpdate(stage: NetworkSyncStage.authenticating),
    );

    if (ctx.mode == NetworkSyncMode.playlistsOnly) {
      ctx.reportProgress(
        const NetworkSyncProgressUpdate(
          stage: NetworkSyncStage.fetchingPlaylists,
        ),
      );
      try {
        await _syncPlaylistsInternal(server, ctx);
      } catch (e) {
        if (e is NetworkSyncCancelledException) rethrow;
        ctx.markIncomplete(classifyNetworkSyncFailure(e, protocol: protocol));
      }
      await ctx.flushSongs();
      yield ScanProgress(
        songsFound: 0,
        totalFiles: 0,
        filesProcessed: 0,
        phase: 'Syncing playlists on ${server.label}',
        isComplete: !ctx.incomplete,
      );
      if (context == null) await ctx.finishDirectSync();
      return;
    }

    final selectedRoots = ctx.selectedRootIds;
    final scopeTargets = <({String? rootId, String? musicFolderId})>[
      if (selectedRoots == null || selectedRoots.isEmpty)
        (rootId: null, musicFolderId: null)
      else
        for (final root in selectedRoots.toList()..sort())
          (
            rootId: root,
            musicFolderId: root.startsWith('folder:')
                ? root.substring('folder:'.length)
                : root,
          ),
    ];

    var fullInventorySynced = false;
    // OpenSubsonic guarantees that an empty search3 query enumerates the whole
    // selected music folder. This replaces one request per album with bounded
    // pages and includes loose tracks from the first sync. Servers that do not
    // advertise OpenSubsonic (or an unreachable capability probe) use the
    // traditional album walk without marking the sync incomplete.
    NetworkServerCapabilities? caps;
    try {
      caps = await NetworkCapabilityCache.instance.read(server);
      if (caps == null) {
        caps = await capabilities(server);
        await NetworkCapabilityCache.instance.write(server, caps);
      }
    } catch (_) {
      caps = null;
    }
    if (caps?.openSubsonic == true) {
      try {
        for (final scope in scopeTargets) {
          final result = await _syncSearch3Inventory(
            server,
            ctx,
            musicFolderId: scope.musicFolderId,
            rootId: scope.rootId,
            songsFound: songsFound,
          );
          if (result != null) {
            songsFound = result.found;
            filesProcessed = result.pages;
          }
        }
        fullInventorySynced = true;
      } catch (e) {
        if (e is NetworkSyncCancelledException) rethrow;
        // Validation or unsupported-query failures fall back to the album
        // walk. The fallback is still treated as authoritative when it
        // completes, so a malformed search3 response does not block sync.
        fullInventorySynced = false;
      }
    }

    if (!fullInventorySynced) {
      for (final scope in scopeTargets) {
        final seenAlbumIds = <String>{};
        var offset = 0;
        var stall = false;
        while (true) {
          await ctx.checkCancelled();
          ctx.reportProgress(
            const NetworkSyncProgressUpdate(
              stage: NetworkSyncStage.discovering,
            ),
          );
          List<dynamic> rawAlbums;
          try {
            final payload = await ctx.runWithRetry(
              () => _getJson(
                server,
                'getAlbumList2',
                extra: {
                  'type': 'alphabeticalByName',
                  'size': '$_pageSize',
                  'offset': '$offset',
                  if (scope.musicFolderId != null)
                    'musicFolderId': scope.musicFolderId!,
                },
              ),
            );
            final list = payload['albumList2'];
            if (list is! Map) {
              throw const NetworkSyncFailure(
                NetworkSyncFailureCode.invalidResponse,
              );
            }
            final raw = list['album'];
            if (raw == null) {
              rawAlbums = const [];
            } else if (raw is List) {
              rawAlbums = raw;
            } else {
              throw const NetworkSyncFailure(
                NetworkSyncFailureCode.invalidResponse,
              );
            }
          } catch (e) {
            if (e is NetworkSyncCancelledException) rethrow;
            if (offset == 0) rethrow;
            ctx.markIncomplete(
              classifyNetworkSyncFailure(e, protocol: protocol),
            );
            break;
          }
          if (rawAlbums.isEmpty) break;

          final albums = <_SubsonicAlbum>[];
          for (final raw in rawAlbums) {
            if (raw is! Map) {
              ctx.markIncomplete(
                const NetworkSyncFailure(
                  NetworkSyncFailureCode.invalidResponse,
                ),
              );
              continue;
            }
            final map = Map<String, dynamic>.from(raw);
            final idValue = map['id'];
            if (idValue is! String || idValue.trim().isEmpty) {
              ctx.markIncomplete(
                const NetworkSyncFailure(
                  NetworkSyncFailureCode.invalidResponse,
                ),
              );
              continue;
            }
            if (!seenAlbumIds.add(idValue)) {
              ctx.markIncomplete(
                const NetworkSyncFailure(
                  NetworkSyncFailureCode.invalidResponse,
                ),
              );
              stall = true;
              break;
            }
            int? year;
            try {
              year = _toInt(map['year']);
            } catch (_) {
              ctx.markIncomplete(
                const NetworkSyncFailure(
                  NetworkSyncFailureCode.invalidResponse,
                ),
              );
            }
            albums.add(
              _SubsonicAlbum(
                id: idValue,
                name:
                    _nonEmpty(map['name']) ??
                    _nonEmpty(map['album']) ??
                    _nonEmpty(map['title']) ??
                    '',
                albumArtist:
                    _nonEmpty(map['artist']) ??
                    _nonEmpty(map['displayArtist']) ??
                    _nonEmpty(map['albumArtist']),
                coverArt: _nonEmpty(map['coverArt']),
                year: year,
              ),
            );
          }
          totalAlbums += rawAlbums.length;
          ctx.reportProgress(
            NetworkSyncProgressUpdate(
              stage: NetworkSyncStage.fetchingTracks,
              totalItems: totalAlbums,
            ),
          );

          const albumConcurrency = 4;
          for (
            var start = 0;
            start < albums.length;
            start += albumConcurrency
          ) {
            await ctx.checkCancelled();
            final end = (start + albumConcurrency).clamp(0, albums.length);
            final chunk = albums.sublist(start, end);
            final results = await Future.wait(
              chunk.map(
                (album) => _syncAlbum(server, album, ctx, rootId: scope.rootId),
              ),
            );
            for (final result in results) {
              filesProcessed++;
              songsFound += result.songCount;
              ctx.reportProgress(
                NetworkSyncProgressUpdate(
                  stage: NetworkSyncStage.fetchingTracks,
                  currentItem: result.albumName,
                  songsFoundDelta: result.songCount,
                  itemsProcessedDelta: 1,
                  totalItems: totalAlbums,
                ),
              );
              yield ScanProgress(
                songsFound: songsFound,
                totalFiles: totalAlbums,
                filesProcessed: filesProcessed,
                phase: 'Syncing ${server.label}',
                currentFile: result.albumName,
              );
            }
          }

          if (stall) break;
          if (rawAlbums.length < _pageSize) break;
          offset += rawAlbums.length;
        }
      }
    }

    await ctx.flushSongs();
    if (!ctx.incomplete) {
      ctx.reportProgress(
        const NetworkSyncProgressUpdate(
          stage: NetworkSyncStage.fetchingPlaylists,
        ),
      );
      try {
        await _syncPlaylistsInternal(server, ctx);
      } catch (e) {
        if (e is NetworkSyncCancelledException) rethrow;
        ctx.markIncomplete(classifyNetworkSyncFailure(e, protocol: protocol));
        AppLog.instance.add(
          'Subsonic playlist sync incomplete on ${server.label} '
          '(code=${ctx.incompleteFailure?.code.name ?? 'unknown'})',
        );
      }
      await ctx.flushSongs();
    }

    // Subsonic's album list omits loose tracks. Before allowing destructive
    // reconciliation, enumerate all songs via search3 whenever a previously
    // synced row was not observed. Unsupported/malformed search3 marks the
    // walk incomplete so existing rows are preserved.
    if (!ctx.incomplete && !fullInventorySynced) {
      final hasUnobserved = await ctx.hasUnobservedExistingSongs();
      if (hasUnobserved) {
        for (final scope in scopeTargets) {
          if (ctx.incomplete) break;
          try {
            final extraFound = await _syncLooseCoverage(
              server,
              ctx,
              musicFolderId: scope.musicFolderId,
              rootId: scope.rootId,
            );
            songsFound += extraFound;
          } catch (e) {
            if (e is NetworkSyncCancelledException) rethrow;
            ctx.markIncomplete(
              classifyNetworkSyncFailure(e, protocol: protocol),
            );
          }
        }
      }
    }

    await ctx.flushSongs();
    ctx.reportProgress(
      const NetworkSyncProgressUpdate(stage: NetworkSyncStage.reconciling),
    );
    yield ScanProgress(
      songsFound: songsFound,
      totalFiles: totalAlbums,
      filesProcessed: filesProcessed,
      phase: 'Syncing ${server.label}',
      isComplete: !ctx.incomplete,
    );
    if (context == null) {
      await ctx.finishDirectSync();
    }
  }

  Future<_AlbumSyncResult> _syncAlbum(
    NetworkServerEntity server,
    _SubsonicAlbum album,
    NetworkSyncContext ctx, {
    String? rootId,
  }) async {
    try {
      await ctx.checkCancelled();
      final payload = await ctx.runWithRetry(
        () => _getJson(server, 'getAlbum', extra: {'id': album.id}),
      );
      final albumMap = payload['album'];
      if (albumMap is! Map) {
        throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
      }
      final rawSongs = albumMap['song'];
      final List<dynamic> songList;
      if (rawSongs == null) {
        songList = const [];
      } else if (rawSongs is List) {
        songList = rawSongs;
      } else {
        throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
      }

      final observations = <NetworkSongObservation>[];
      for (final raw in songList) {
        if (raw is! Map) {
          ctx.markIncomplete(
            const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse),
          );
          continue;
        }
        try {
          final song = Map<String, dynamic>.from(raw);
          final id = song['id'];
          if (id is! String || id.trim().isEmpty) {
            ctx.markIncomplete(
              const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse),
            );
            continue;
          }
          final entity = buildSongEntity(
            server,
            song,
            albumName: _nonEmpty(album.name),
            albumArtist: album.albumArtist,
            coverArt: album.coverArt,
            year: album.year,
          );
          observations.add(
            NetworkSongObservation(
              entity: entity,
              revision: entity.fileSize?.toString(),
              rootId: rootId,
            ),
          );
        } catch (_) {
          ctx.markIncomplete(
            const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse),
          );
        }
      }
      if (observations.isNotEmpty) {
        await ctx.writeSongs(observations);
      }
      return _AlbumSyncResult(album.name, observations.length);
    } on NetworkSyncCancelledException {
      rethrow;
    } catch (e) {
      final failure = classifyNetworkSyncFailure(e, protocol: protocol);
      if (failure.code == NetworkSyncFailureCode.auth ||
          failure.code == NetworkSyncFailureCode.permissionDenied) {
        ctx.markIncomplete(failure);
        throw failure;
      }
      ctx.markIncomplete(failure);
      return _AlbumSyncResult(album.name, 0);
    }
  }

  Future<({int found, int pages})?> _syncSearch3Inventory(
    NetworkServerEntity server,
    NetworkSyncContext ctx, {
    required int songsFound,
    String? musicFolderId,
    String? rootId,
  }) async {
    final seen = <String>{};
    var offset = 0;
    var pages = 0;
    var found = songsFound;
    while (true) {
      await ctx.checkCancelled();
      final payload = await ctx.runWithRetry(
        () => _getJson(
          server,
          'search3',
          extra: {
            'query': '',
            'songCount': '$_pageSize',
            'songOffset': '$offset',
            'albumCount': '0',
            'artistCount': '0',
            'musicFolderId': ?musicFolderId,
          },
        ),
      );
      final result = payload['searchResult3'];
      if (result is! Map) {
        throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
      }
      final raw = result['song'];
      final List<dynamic> songs;
      if (raw == null) {
        songs = const [];
      } else if (raw is List) {
        songs = raw;
      } else {
        throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
      }
      if (songs.isEmpty) break;
      if (songs.length > _pageSize) {
        throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
      }
      final observations = <NetworkSongObservation>[];
      for (final item in songs) {
        if (item is! Map) {
          throw const NetworkSyncFailure(
            NetworkSyncFailureCode.invalidResponse,
          );
        }
        final map = Map<String, dynamic>.from(item);
        final id = map['id'];
        if (id is! String || id.trim().isEmpty || !seen.add(id)) {
          throw const NetworkSyncFailure(
            NetworkSyncFailureCode.invalidResponse,
          );
        }
        try {
          final entity = buildSongEntity(server, map);
          observations.add(
            NetworkSongObservation(
              entity: entity,
              revision: entity.fileSize?.toString(),
              metadataRevision: _nonEmpty(map['changed']),
              rootId: rootId,
            ),
          );
        } catch (_) {
          throw const NetworkSyncFailure(
            NetworkSyncFailureCode.invalidResponse,
          );
        }
      }
      await ctx.writeSongs(observations);
      pages++;
      found += observations.length;
      ctx.reportProgress(
        NetworkSyncProgressUpdate(
          stage: NetworkSyncStage.fetchingTracks,
          currentItem: '${server.label}: $found songs',
          songsFoundDelta: observations.length,
          itemsProcessedDelta: observations.length,
        ),
      );
      // Only an empty page proves the inventory is exhausted. Servers may cap
      // pages below the requested size.
      offset += songs.length;
    }
    return (found: found, pages: pages);
  }

  Future<int> _syncLooseCoverage(
    NetworkServerEntity server,
    NetworkSyncContext ctx, {
    String? musicFolderId,
    String? rootId,
  }) async {
    final seen = <String>{};
    var offset = 0;
    var found = 0;
    while (true) {
      await ctx.checkCancelled();
      final payload = await ctx.runWithRetry(
        () => _getJson(
          server,
          'search3',
          extra: {
            'query': '',
            'songCount': '$_pageSize',
            'songOffset': '$offset',
            'albumCount': '0',
            'artistCount': '0',
            'musicFolderId': ?musicFolderId,
          },
        ),
      );
      final result = payload['searchResult3'];
      if (result is! Map) {
        throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
      }
      final raw = result['song'];
      final List<dynamic> songs;
      if (raw == null) {
        songs = const [];
      } else if (raw is List) {
        songs = raw;
      } else {
        throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
      }
      if (songs.isEmpty) break;
      final observations = <NetworkSongObservation>[];
      for (final item in songs) {
        if (item is! Map) {
          throw const NetworkSyncFailure(
            NetworkSyncFailureCode.invalidResponse,
          );
        }
        final map = Map<String, dynamic>.from(item);
        final id = map['id'];
        if (id is! String || id.trim().isEmpty || !seen.add(id)) {
          throw const NetworkSyncFailure(
            NetworkSyncFailureCode.invalidResponse,
          );
        }
        try {
          final entity = buildSongEntity(server, map);
          observations.add(
            NetworkSongObservation(
              entity: entity,
              revision: entity.fileSize?.toString(),
              rootId: rootId,
            ),
          );
        } catch (_) {
          throw const NetworkSyncFailure(
            NetworkSyncFailureCode.invalidResponse,
          );
        }
      }
      await ctx.writeSongs(observations);
      found += observations.length;
      ctx.reportProgress(
        NetworkSyncProgressUpdate(
          stage: NetworkSyncStage.fetchingTracks,
          songsFoundDelta: observations.length,
        ),
      );
      // Only an empty page proves the inventory is exhausted. Servers may cap
      // pages below the requested size.
      offset += songs.length;
    }
    return found;
  }

  /// Pull server-side playlists into local mirrors keyed by
  /// `subsonic://<serverId>/<remotePlaylistId>` source paths. Strict
  /// all-or-nothing: any failed/malformed playlist fetch preserves every
  /// existing mirror (never replacing a playlist with an empty list).
  ///
  /// In coordinator mode changes are staged in memory and only published by
  /// the atomic finalization transaction. Direct callers keep the legacy
  /// [PlaylistService] behaviour and still get all-or-nothing semantics.
  Future<int> syncPlaylists(
    NetworkServerEntity server, {
    NetworkSyncContext? context,
  }) async {
    final ctx = context ?? _resolveContext(server, null);
    final count = await _syncPlaylistsInternal(server, ctx);
    if (context == null && ctx.incomplete) {
      throw ctx.incompleteFailure ??
          const NetworkSyncFailure(NetworkSyncFailureCode.incompleteTraversal);
    }
    return count;
  }

  Future<int> _syncPlaylistsInternal(
    NetworkServerEntity server,
    NetworkSyncContext ctx,
  ) async {
    final summaries = await ctx.runWithRetry(() => getPlaylists(server));
    final playlists =
        <
          ({String remoteId, String name, List<Map<String, dynamic>> entries})
        >[];
    for (final summary in summaries) {
      await ctx.checkCancelled();
      final remoteIdRaw = summary['id'];
      if (remoteIdRaw is! String || remoteIdRaw.trim().isEmpty) {
        throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
      }
      final remoteId = remoteIdRaw;
      final nameRaw = summary['name'];
      final name = nameRaw is String && nameRaw.trim().isNotEmpty
          ? nameRaw
          : 'Playlist';
      final payload = await ctx.runWithRetry(
        () => _getJson(server, 'getPlaylist', extra: {'id': remoteId}),
      );
      final playlistMap = payload['playlist'];
      if (playlistMap is! Map) {
        throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
      }
      final rawEntries = playlistMap['entry'];
      final List<dynamic> entryList;
      if (rawEntries == null) {
        entryList = const [];
      } else if (rawEntries is List) {
        entryList = rawEntries;
      } else {
        throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
      }
      final entries = <Map<String, dynamic>>[];
      for (final raw in entryList) {
        if (raw is! Map) {
          throw const NetworkSyncFailure(
            NetworkSyncFailureCode.invalidResponse,
          );
        }
        final entry = Map<String, dynamic>.from(raw);
        final id = entry['id'];
        if (id is! String || id.trim().isEmpty) {
          throw const NetworkSyncFailure(
            NetworkSyncFailureCode.invalidResponse,
          );
        }
        entries.add(entry);
      }
      playlists.add((remoteId: remoteId, name: name, entries: entries));
    }

    if (ctx.isDirect) {
      if (ctx.incomplete) return 0;
      final byRemote = <String, String>{
        for (final e in await _repo.getSongsByRemoteServer(server.id))
          if (e.remoteId != null) e.remoteId!: e.id.toString(),
      };
      final missing = <String, Map<String, dynamic>>{};
      for (final p in playlists) {
        for (final entry in p.entries) {
          final id = entry['id'] as String;
          if (byRemote.containsKey(id)) {
            ctx.markObservedRemoteId(id);
          } else {
            missing[id] = entry;
          }
        }
      }
      // Existing song rows referenced by playlists remain observed.
      for (final existingId in byRemote.keys) {
        final referenced = playlists.any(
          (p) => p.entries.any((e) => e['id'] == existingId),
        );
        if (referenced) ctx.markObservedRemoteId(existingId);
      }
      if (missing.isNotEmpty) {
        final observations = <NetworkSongObservation>[];
        for (final m in missing.entries) {
          try {
            observations.add(
              NetworkSongObservation(entity: buildSongEntity(server, m.value)),
            );
          } catch (_) {
            ctx.markIncomplete(
              const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse),
            );
          }
        }
        await ctx.writeSongs(observations);
      }
      if (ctx.incomplete) return 0;
      final refreshed = <String, String>{
        for (final e in await _repo.getSongsByRemoteServer(server.id))
          if (e.remoteId != null) e.remoteId!: e.id.toString(),
      };
      final songIdsByPlaylist = resolvePlaylistSongIds(playlists, refreshed);
      final syncedPaths = <String>{};
      for (final p in playlists) {
        await _playlists.upsertNetworkPlaylist(
          serverId: server.id,
          remoteId: p.remoteId,
          name: p.name,
          songIds: songIdsByPlaylist[p.remoteId] ?? const [],
          saveAfter: false,
        );
        syncedPaths.add(
          '${Playlist.networkSourceScheme}://${server.id}/${p.remoteId}',
        );
      }
      await _playlists.persist();
      await _playlists.removeStaleNetworkPlaylists('${server.id}', syncedPaths);
      return playlists.length;
    }

    if (ctx.incomplete) return 0;
    final uniqueEntries = <String, Map<String, dynamic>>{};
    for (final p in playlists) {
      for (final entry in p.entries) {
        uniqueEntries.putIfAbsent(entry['id'] as String, () => entry);
      }
    }
    if (uniqueEntries.isNotEmpty) {
      final observations = <NetworkSongObservation>[];
      for (final entry in uniqueEntries.entries) {
        try {
          observations.add(
            NetworkSongObservation(
              entity: buildSongEntity(server, entry.value),
              playlistReference:
                  ctx.isScoped || ctx.mode == NetworkSyncMode.playlistsOnly,
            ),
          );
        } catch (_) {
          ctx.markIncomplete(
            const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse),
          );
        }
      }
      if (observations.isNotEmpty) await ctx.writeSongs(observations);
      await ctx.flushSongs();
    }
    if (ctx.incomplete) return 0;

    final needed = uniqueEntries.keys.toSet();
    final byRemote = <String, String>{};
    final existing = needed.isEmpty
        ? const <SongEntity>[]
        : await _repo.getSongsByRemoteServer(server.id);
    for (final e in existing) {
      final remoteId = e.remoteId;
      if (remoteId != null && needed.contains(remoteId)) {
        byRemote[remoteId] = e.id.toString();
      }
    }
    final songIdsByPlaylist = resolvePlaylistSongIds(playlists, byRemote);
    for (final p in playlists) {
      ctx.stagePlaylist(
        StagedNetworkPlaylist(
          serverId: server.id,
          remoteId: p.remoteId,
          name: p.name,
          songIds: songIdsByPlaylist[p.remoteId] ?? const [],
        ),
      );
    }
    ctx.markPlaylistsAuthoritative();
    return playlists.length;
  }

  /// Pure mapping from raw playlist entries to local song ids. Playlists with
  /// unresolvable entries are skipped per-song (never fail the whole pull).
  @visibleForTesting
  static Map<String, List<String>> resolvePlaylistSongIds(
    List<({String remoteId, String name, List<Map<String, dynamic>> entries})>
    playlists,
    Map<String, String> remoteIdToLocalId,
  ) {
    final result = <String, List<String>>{};
    for (final p in playlists) {
      final ids = <String>[];
      for (final entry in p.entries) {
        final id = entry['id']?.toString();
        if (id == null) continue;
        final localId = remoteIdToLocalId[id];
        if (localId == null) continue;
        ids.add(localId);
      }
      result[p.remoteId] = ids;
    }
    return result;
  }

  /// Map a raw Subsonic song map to a [SongEntity] tagged
  /// `sourceType = 'subsonic'` with a synthetic `subsonic://<serverId>/<remoteId>`
  /// filePath and a `subsonic-cover://<id>` album-art marker. Pure: no instance
  /// state, so [SubsonicService.syncLibrary] and tests share one mapping.
  static SongEntity buildSongEntity(
    NetworkServerEntity server,
    Map<String, dynamic> s, {
    String? albumName,
    String? albumArtist,
    String? coverArt,
    int? year,
  }) {
    final remoteId = s['id'] as String;
    final songCoverArt = _nonEmpty(s['coverArt']) ?? _nonEmpty(coverArt);
    final durationSec = _toInt(s['duration']);
    return SongEntity()
      ..filePath = 'subsonic://${server.id}/$remoteId'
      ..title = (s['title'] as String?) ?? 'Unknown'
      ..artist = (s['artist'] as String?) ?? 'Unknown'
      ..album = _nonEmpty(albumName) ?? _nonEmpty(s['album'])
      ..albumArtist =
          _nonEmpty(albumArtist) ??
          _nonEmpty(s['albumArtist']) ??
          _nonEmpty(s['displayAlbumArtist'])
      ..durationMs = durationSec != null ? durationSec * 1000 : null
      ..trackNumber = _toInt(s['track'])
      ..discNumber = _toInt(s['discNumber'])
      ..year = year ?? _toInt(s['year'])
      ..genre = s['genre'] as String?
      ..fileSize = _toInt(s['size'])
      ..fileType = s['suffix'] as String?
      ..bitrate = _toInt(s['bitRate'])
      ..sampleRate = _toInt(s['sampleRate'])
      ..channels = _toInt(s['channelCount'] ?? s['channels'])
      ..bitDepth = _toInt(s['bitDepth'])
      ..albumArtPath = songCoverArt != null
          ? 'subsonic-cover://$songCoverArt'
          : null
      ..sourceType = 'subsonic'
      ..remoteId = remoteId
      ..remoteServerId = server.id
      ..metadataComplete = true
      ..dateAdded = DateTime.now()
      ..lastModified = DateTime.now();
  }
}

/// Tolerant int cast: accepts JSON int or double, null stays null.
/// ponytail: Subsonic spec says these are integers, but some servers emit
/// floats; this keeps a single off-spec field from aborting the whole sync.
int? _toInt(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toInt();
  throw const FormatException('expectedNumericSubsonicField');
}

class _SubsonicAlbum {
  const _SubsonicAlbum({
    required this.id,
    required this.name,
    required this.albumArtist,
    required this.coverArt,
    required this.year,
  });

  final String id;
  final String name;
  final String? albumArtist;
  final String? coverArt;
  final int? year;
}

class _AlbumSyncResult {
  const _AlbumSyncResult(this.albumName, this.songCount);
  final String albumName;
  final int songCount;
}

String? _nonEmpty(dynamic v) {
  if (v is! String) return null;
  final trimmed = v.trim();
  return trimmed.isEmpty ? null : trimmed;
}

/// Marker scheme for network cover art ids stored in [SongEntity.albumArtPath].
const String networkCoverArtScheme = 'subsonic-cover://';

class SubsonicNetworkException implements Exception {
  final String message;
  final int? code;

  SubsonicNetworkException(this.message, {this.code});

  @override
  String toString() => 'Subsonic error $code: $message';
}
