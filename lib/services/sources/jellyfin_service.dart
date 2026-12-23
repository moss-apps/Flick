import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../core/utils/app_log.dart';
import '../../data/entities/network_server_entity.dart';
import '../../data/entities/song_entity.dart';
import '../../data/repositories/song_repository.dart';
import '../library_scanner_service.dart' show ScanProgress;
import '../network_cache_service.dart';
import '../network_transfer_service.dart';
import '../network_connection/connection_result.dart';
import '../network_sync/context.dart';
import '../network_sync/failure.dart';
import '../network_sync/network_sync_models.dart';
import 'network_credential_store.dart';
import 'network_endpoint_policy.dart';
import 'network_browse.dart';
import 'network_source_service.dart';
import 'package:flick/l10n/english_l10n.dart';

/// Jellyfin / Emby REST client (JSON).
///
/// Auth: `POST /Users/AuthenticateByName` exchanges a plaintext password for
/// an access token. The access-token JSON blob `{"userId":..., "token":...}`
/// lives in Keystore-backed secure storage; [NetworkServerEntity] only holds
/// its opaque `credentialRef`. A password entered in Flick is part of the
/// same endpoint-bound bundle so a dead token can be renewed on the next 401.
class JellyfinService implements NetworkSourceService, NetworkBrowseService {
  JellyfinService._({
    http.Client? client,
    SongRepository? songRepository,
    NetworkCacheService? networkCache,
    NetworkCredentialStore? credentialStore,
  }) : _client = NetworkEndpointPolicy.secureClient(client),
       _songRepository = songRepository,
       _networkCache = networkCache,
       _credentials = credentialStore ?? NetworkCredentialStore.instance;

  static JellyfinService instance = JellyfinService._();

  @visibleForTesting
  static JellyfinService create({
    http.Client? client,
    SongRepository? songRepository,
    NetworkCacheService? networkCache,
    NetworkCredentialStore? credentialStore,
  }) => JellyfinService._(
    client: client,
    songRepository: songRepository,
    networkCache: networkCache,
    credentialStore: credentialStore,
  );

  static const String _clientName = 'flick';
  static const String _device = 'flick';
  // ponytail: fixed DeviceId. Jellyfin lists one device row per distinct id;
  // a per-install persisted UUID only matters if the server device list gets
  // noisy. Upgrade then.
  static const String _deviceId = 'flick-player-0001';
  static const String _clientVersion = '0.20.5';
  static const String _coverMarkerScheme = 'jellyfin-cover://';

  final http.Client _client;
  final NetworkCredentialStore _credentials;
  SongRepository? _songRepository;
  NetworkCacheService? _networkCache;

  SongRepository get _repo => _songRepository ??= SongRepository();
  NetworkCacheService get _cache => _networkCache ??= NetworkCacheService();

  @override
  String get protocol => NetworkProtocol.jellyfin;

  @override
  String get coverScheme => _coverMarkerScheme;

  @override
  String? get lastPingError => null;

  String _base(NetworkServerEntity server) =>
      NetworkEndpointPolicy.requireAllowed(
        server,
      ).toString().replaceAll(RegExp(r'/+$'), '');

  String _authHeader(String? accessToken) {
    final base =
        'MediaBrowser Client="$_clientName", Device="$_device", DeviceId="$_deviceId", Version="$_clientVersion"';
    if (accessToken != null && accessToken.isNotEmpty) {
      return '$base, Token="$accessToken"';
    }
    return base;
  }

  _JellyfinCredentials? _creds(String? token) {
    if (token == null || token.isEmpty) return null;
    try {
      final j = jsonDecode(token) as Map<String, dynamic>;
      final uid = j['userId'] as String?;
      final tok = j['token'] as String?;
      if (uid == null || tok == null) return null;
      return _JellyfinCredentials(uid, tok);
    } catch (_) {
      return null;
    }
  }

  Future<_JellyfinCredentials?> _credsFor(NetworkServerEntity server) async {
    final credential = await _credentials.read(server);
    return _creds(credential?.secret);
  }

  /// Retry a rejected token with the newest session, signing in only if the
  /// rejected token is still current and we have a password for this endpoint.
  Future<String?> _reauth(NetworkServerEntity server, String? rejected) async {
    try {
      final fresh = await _credentials.refresh(server, (current) async {
        final token = _creds(current.secret)?.token;
        if (token != null && token != rejected) return current.secret;
        final password = current.password;
        if (password == null || password.isEmpty) return null;
        return resolveToken(server, password);
      });
      return _creds(fresh?.secret)?.token;
    } catch (e) {
      AppLog.instance.add('Jellyfin re-auth failed (${e.runtimeType})');
      return null;
    }
  }

  // --- Auth + ping --------------------------------------------------------

  @override
  Future<String?> resolveToken(
    NetworkServerEntity server,
    String password,
  ) async {
    final uri = Uri.parse('${_base(server)}/Users/AuthenticateByName');
    final response = await _client
        .post(
          uri,
          headers: {
            'Authorization': _authHeader(null),
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'Username': server.username ?? '', 'Pw': password}),
        )
        // ponytail: 60s ceiling for LDAP/SSO backends (Authentik et al);
        // wrong-credential 401s still return as fast as the server sends them.
        .timeout(const Duration(seconds: 60));
    if (response.statusCode != 200) {
      throw JellyfinNetworkException(
        'Authentication failed (HTTP ${response.statusCode})',
      );
    }
    try {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final user = (body['User'] as Map<String, dynamic>?) ?? const {};
      final userId = user['Id'] as String? ?? body['UserId'] as String?;
      final accessToken =
          (body['AccessToken'] as String?) ??
          ((body['SessionInfo'] as Map<String, dynamic>?)?['AccessToken']
              as String?);
      if (userId != null && accessToken != null) {
        return jsonEncode({'userId': userId, 'token': accessToken});
      }
    } catch (_) {
      // Malformed authentication responses can contain part of a token.
    }
    throw JellyfinNetworkException(l10n.authenticationResponseMissingToken);
  }

  @override
  Future<bool> ping(NetworkServerEntity server) async {
    _JellyfinCredentials? creds;
    try {
      creds = await _credsFor(server);
    } on NetworkCredentialException catch (e) {
      AppLog.instance.add('Jellyfin ping failed: ${e.message}');
      return false;
    }
    if (creds == null) {
      AppLog.instance.add('Jellyfin ping failed: no stored token');
      return false;
    }
    try {
      await _getJson(server, '/system/Info', accessToken: creds.token);
      return true;
    } catch (e) {
      AppLog.instance.add('Jellyfin ping failed (${e.runtimeType})');
      return false;
    }
  }

  @override
  Future<NetworkConnectionResult> diagnoseConnection(
    NetworkServerEntity server,
  ) async {
    final clock = Stopwatch()..start();
    _JellyfinCredentials? creds;
    try {
      creds = await _credsFor(server);
    } on NetworkCredentialException catch (e) {
      return connectionFailureFrom(
        e,
        clock: clock,
        stage: NetworkConnectionStage.authenticating,
        detail: e.message,
      );
    }
    if (creds == null) {
      return NetworkConnectionResult(
        checkedAt: DateTime.now(),
        elapsed: clock.elapsed,
        failureCode: NetworkSyncFailureCode.auth,
        failedStage: NetworkConnectionStage.authenticating,
        detail: l10n.credentialMissing(server.label),
      );
    }
    try {
      await _getJson(server, '/system/Info', accessToken: creds.token);
    } catch (e) {
      AppLog.instance.add(
        'Jellyfin connection check failed (${e.runtimeType})',
      );
      return connectionFailureFrom(
        e,
        clock: clock,
        stage: NetworkConnectionStage.connecting,
      );
    }
    try {
      await _getJson(
        server,
        '/Users/${Uri.encodeComponent(creds.userId)}/Items',
        query: const {'Limit': '1', 'Recursive': 'true'},
        accessToken: creds.token,
      );
    } catch (e) {
      AppLog.instance.add('Jellyfin library check failed (${e.runtimeType})');
      return connectionFailureFrom(
        e,
        clock: clock,
        stage: NetworkConnectionStage.library,
      );
    }
    return NetworkConnectionResult(
      checkedAt: DateTime.now(),
      elapsed: clock.elapsed,
    );
  }

  // --- Library ------------------------------------------------------------

  Future<Map<String, dynamic>> _getJson(
    NetworkServerEntity server,
    String path, {
    Map<String, String>? query,
    String? accessToken,
    Duration timeout = const Duration(seconds: 20),
  }) async {
    var token = accessToken;
    for (var attempt = 0; ; attempt++) {
      var uri = Uri.parse('${_base(server)}$path');
      if (query != null) uri = uri.replace(queryParameters: query);
      final response = await _client
          .get(
            uri,
            headers: {
              'Authorization': _authHeader(token),
              'Accept': 'application/json',
            },
          )
          .timeout(timeout);
      if (response.statusCode == 200) {
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic>) return decoded;
        } on FormatException {
          // The response can contain credentials, even if decoding failed.
        }
        throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
      }
      if (response.statusCode == 401 && attempt == 0) {
        final fresh = await _reauth(server, token);
        if (fresh != null) {
          token = fresh;
          continue;
        }
      }
      final status = response.statusCode;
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
          retryAfter: retryAfterFromHeaders(response.headers),
        );
      }
      if (status >= 500) {
        throw NetworkSyncFailure(
          NetworkSyncFailureCode.serverError,
          statusCode: status,
          retryAfter: retryAfterFromHeaders(response.headers),
        );
      }
      throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
    }
  }

  // --- Cover art + stream -------------------------------------------------

  @override
  Future<List<int>> getCoverArt(
    NetworkServerEntity server,
    String marker,
  ) async {
    final creds = await _credsFor(server);
    var token = creds?.token;
    for (var attempt = 0; ; attempt++) {
      final uri = Uri.parse('${_base(server)}/Items/$marker/Images/Primary');
      final response = await _client
          .get(uri, headers: {'Authorization': _authHeader(token)})
          .timeout(const Duration(seconds: 30));
      if (response.statusCode == 200) return response.bodyBytes;
      if (response.statusCode == 401 && attempt == 0) {
        final fresh = await _reauth(server, token);
        if (fresh != null) {
          token = fresh;
          continue;
        }
      }
      throw JellyfinNetworkException(
        'HTTP ${response.statusCode} for cover $marker',
      );
    }
  }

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

        final creds = await _credsFor(server);
        if (creds == null) {
          throw NetworkCredentialException(
            l10n.credentialMissing(server.label),
          );
        }
        var token = creds.token;
        http.StreamedResponse response;
        for (var attempt = 0; ; attempt++) {
          final uri = Uri.parse(
            '${_base(server)}/Audio/$songId/stream',
          ).replace(queryParameters: const {'static': 'true'});
          final request = http.Request('GET', uri)
            ..followRedirects = false
            ..headers['Authorization'] = _authHeader(token);
          response = await _client
              .send(request)
              .timeout(const Duration(minutes: 5));
          if (response.statusCode != 401 || attempt > 0) break;
          final fresh = await _reauth(server, token);
          if (fresh == null) break;
          await response.stream.listen(null).cancel();
          token = fresh;
        }
        if (response.statusCode != 200) {
          await response.stream.listen(null).cancel();
          throw JellyfinNetworkException(
            'HTTP ${response.statusCode} for stream $songId',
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
    final creds = await _credsFor(server);
    if (creds == null) return null;
    final uri = Uri.parse(
      '${_base(server)}/Audio/$songId/stream',
    ).replace(queryParameters: const {'static': 'true'});
    return (
      url: uri.toString(),
      headers: {'Authorization': _authHeader(creds.token)},
    );
  }

  @override
  Future<NetworkBrowseCapabilities> browseCapabilities(
    NetworkServerEntity server,
  ) async => const NetworkBrowseCapabilities(
    supportsRemoteBrowsing: true,
    supportsSelectiveSync: true,
    supportsFolderSelection: true,
  );

  @override
  Future<NetworkBrowsePage> browse(
    NetworkServerEntity server, {
    String? parentId,
    String? cursor,
    int limit = 100,
  }) async {
    final creds = await _credsFor(server);
    if (creds == null) {
      throw NetworkCredentialException(l10n.credentialMissing(server.label));
    }
    final offset = int.tryParse(cursor ?? '') ?? 0;
    if (parentId == null || parentId.isEmpty) {
      final payload = await _getJson(
        server,
        '/Users/${creds.userId}/Views',
        accessToken: creds.token,
      );
      final rawItems = payload['Items'];
      final items = <NetworkBrowseItem>[];
      if (rawItems is List) {
        for (final raw in rawItems) {
          if (raw is! Map) continue;
          final map = Map<String, dynamic>.from(raw);
          final id = map['Id']?.toString();
          if (id == null || id.isEmpty) continue;
          final collectionType = map['CollectionType']?.toString();
          if (collectionType != null &&
              collectionType != 'music' &&
              collectionType != 'folders') {
            continue;
          }
          items.add(
            NetworkBrowseItem(
              id: id,
              name: map['Name']?.toString() ?? id,
              type: NetworkBrowseItemType.library,
              canBrowse: true,
              selectableRootId: id,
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

    final payload = await _getJson(
      server,
      '/Users/${creds.userId}/Items',
      query: {
        'ParentId': parentId,
        'Recursive': 'false',
        'IncludeItemTypes':
            'Audio,MusicAlbum,Folder,CollectionFolder,MusicArtist',
        'Fields': 'MediaSources,Genres,ProductionYear',
        'SortBy': 'SortName',
        'SortOrder': 'Ascending',
        'StartIndex': '$offset',
        'Limit': '$limit',
      },
      accessToken: creds.token,
    );
    final rawItems = payload['Items'];
    final rawTotal = payload['TotalRecordCount'];
    final items = <NetworkBrowseItem>[];
    if (rawItems is List) {
      for (final raw in rawItems) {
        if (raw is! Map) continue;
        final map = Map<String, dynamic>.from(raw);
        final id = map['Id']?.toString();
        if (id == null || id.isEmpty) continue;
        final type = map['Type']?.toString();
        final name = map['Name']?.toString() ?? id;
        if (type == 'Audio') {
          final ticks = _toInt(map['RunTimeTicks']);
          items.add(
            NetworkBrowseItem(
              id: id,
              name: name,
              type: NetworkBrowseItemType.track,
              artist:
                  map['Artists'] is List && (map['Artists'] as List).isNotEmpty
                  ? (map['Artists'] as List).first?.toString()
                  : map['AlbumArtist']?.toString(),
              album: map['Album']?.toString(),
              durationMs: ticks == null ? null : ticks ~/ 10000,
              artworkMarker: id,
            ),
          );
        } else {
          items.add(
            NetworkBrowseItem(
              id: id,
              name: name,
              type: type == 'MusicAlbum'
                  ? NetworkBrowseItemType.album
                  : NetworkBrowseItemType.folder,
              canBrowse: true,
              selectableRootId: id,
            ),
          );
        }
      }
    }
    final total = rawTotal is num ? rawTotal.toInt() : items.length;
    final next = offset + items.length;
    return NetworkBrowsePage(
      items: items,
      nextCursor: next < total ? '$next' : null,
    );
  }

  // --- Sync ---------------------------------------------------------------

  static const int _syncPageSize = 500;

  @override
  Stream<ScanProgress> syncLibrary(
    NetworkServerEntity server, {
    NetworkSyncContext? context,
  }) async* {
    final ctx = _resolveContext(server, context);
    final creds = await _credsFor(server);
    if (creds == null) {
      throw NetworkCredentialException(l10n.credentialMissing(server.label));
    }

    await ctx.checkCancelled();
    ctx.reportProgress(
      const NetworkSyncProgressUpdate(stage: NetworkSyncStage.fetchingTracks),
    );

    final selectedRoots = ctx.selectedRootIds;
    final scopeTargets = <({String? rootId})>[
      if (selectedRoots == null || selectedRoots.isEmpty)
        (rootId: null)
      else
        for (final root in selectedRoots.toList()..sort()) (rootId: root),
    ];
    var startIndex = 0;
    int? totalExpected;
    int itemsProcessed = 0;
    int songsFound = 0;
    var incompletePageBreak = false;

    for (final scope in scopeTargets) {
      startIndex = 0;
      totalExpected = null;
      incompletePageBreak = false;
      Set<String> previousPageIds = const {};
      while (totalExpected == null || startIndex < totalExpected) {
        await ctx.checkCancelled();
        final pageStart = startIndex;
        final Map<String, dynamic> payload;
        try {
          payload = await ctx.runWithRetry(() async {
            await ctx.checkCancelled();
            return _getJson(
              server,
              '/Users/${creds.userId}/Items',
              query: {
                'Recursive': 'true',
                if (scope.rootId != null) 'ParentId': scope.rootId!,
                'IncludeItemTypes': 'Audio',
                'Fields': 'MediaSources,Genres,ProductionYear',
                'SortBy': 'SortName',
                'SortOrder': 'Ascending',
                'StartIndex': '$pageStart',
                'Limit': '$_syncPageSize',
              },
              accessToken: creds.token,
            );
          });
        } on NetworkSyncCancelledException {
          rethrow;
        } catch (e) {
          final failure = classifyNetworkSyncFailure(e);
          if (pageStart == 0 ||
              failure.code == NetworkSyncFailureCode.auth ||
              failure.code == NetworkSyncFailureCode.permissionDenied) {
            if (failure.code == NetworkSyncFailureCode.auth ||
                failure.code == NetworkSyncFailureCode.permissionDenied) {
              ctx.markIncomplete(failure);
            }
            rethrow;
          }
          ctx.markIncomplete(failure);
          incompletePageBreak = true;
          break;
        }

        final rawTotal = payload['TotalRecordCount'];
        final rawItems = payload['Items'];
        if (rawTotal is! num || rawItems is! List) {
          const failure = NetworkSyncFailure(
            NetworkSyncFailureCode.invalidResponse,
          );
          if (pageStart == 0) throw failure;
          ctx.markIncomplete(failure);
          incompletePageBreak = true;
          break;
        }
        final total = rawTotal.toInt();
        if (total < 0 || (totalExpected != null && total != totalExpected)) {
          const failure = NetworkSyncFailure(
            NetworkSyncFailureCode.invalidResponse,
          );
          if (pageStart == 0) throw failure;
          ctx.markIncomplete(failure);
          incompletePageBreak = true;
          break;
        }
        totalExpected ??= total;
        if (rawItems.isEmpty) {
          if (startIndex < total) {
            ctx.markIncomplete(
              const NetworkSyncFailure(
                NetworkSyncFailureCode.incompleteTraversal,
              ),
            );
            incompletePageBreak = true;
          }
          break;
        }
        if (rawItems.length > _syncPageSize ||
            pageStart + rawItems.length > total + _syncPageSize) {
          ctx.markIncomplete(
            const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse),
          );
          incompletePageBreak = true;
          break;
        }

        final pageIds = <String>{};
        final observations = <NetworkSongObservation>[];
        var newIdsOnPage = 0;
        var pageMalformed = false;
        for (final raw in rawItems) {
          await ctx.checkCancelled();
          if (raw is! Map<String, dynamic>) {
            pageMalformed = true;
            continue;
          }
          final rawId = raw['Id'];
          if (rawId is! String || rawId.isEmpty) {
            pageMalformed = true;
            continue;
          }
          if (!pageIds.add(rawId) || previousPageIds.contains(rawId)) {
            pageMalformed = true;
            continue;
          }
          newIdsOnPage++;
          try {
            final entity = _songEntityFromTrack(server, raw);
            observations.add(
              NetworkSongObservation(
                entity: entity,
                revision: _revisionFromTrack(raw),
              ),
            );
          } catch (e) {
            pageMalformed = true;
            AppLog.instance.add(
              'Jellyfin sync skipped a track (${e.runtimeType})',
            );
          }
        }
        if (pageMalformed) {
          ctx.markIncomplete(
            const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse),
          );
        }
        if (newIdsOnPage == 0 && rawItems.isNotEmpty) {
          // Server repeated an identical/stale page; keep imported rows and
          // refuse to reconcile.
          ctx.markIncomplete(
            const NetworkSyncFailure(
              NetworkSyncFailureCode.incompleteTraversal,
            ),
          );
          incompletePageBreak = true;
          break;
        }

        if (observations.isNotEmpty) {
          await ctx.writeSongs(observations);
          songsFound += observations.length;
        }
        previousPageIds = pageIds;
        startIndex = pageStart + rawItems.length;
        itemsProcessed = startIndex;
        ctx.reportProgress(
          NetworkSyncProgressUpdate(
            stage: NetworkSyncStage.fetchingTracks,
            currentItem: '${server.label}: $itemsProcessed/$total',
            songsFoundDelta: observations.length,
            itemsProcessedDelta: rawItems.length,
            totalItems: total,
          ),
        );
        yield ScanProgress(
          songsFound: songsFound,
          totalFiles: total,
          filesProcessed: itemsProcessed,
          currentFile: '${server.label}: $itemsProcessed/$total',
          phase: 'Syncing ${server.label}',
        );
      }
    }
    await ctx.flushSongs();
    if (!incompletePageBreak &&
        !ctx.incomplete &&
        totalExpected != null &&
        startIndex < totalExpected) {
      ctx.markIncomplete(
        const NetworkSyncFailure(NetworkSyncFailureCode.incompleteTraversal),
      );
    }

    if (!ctx.incomplete) {
      ctx.reportProgress(
        const NetworkSyncProgressUpdate(stage: NetworkSyncStage.reconciling),
      );
      await ctx.checkCancelled();
    }
    yield ScanProgress(
      songsFound: songsFound,
      totalFiles: totalExpected ?? songsFound,
      filesProcessed: itemsProcessed,
      phase: 'Syncing ${server.label}',
      isComplete: true,
    );
    if (context == null) {
      ctx.directPurgeAndStamp = () =>
          purgeAndStampNetworkSync(server, ctx.directObservedIds, repo: _repo);
      await ctx.finishDirectSync();
    }
  }

  NetworkSyncContext _resolveContext(
    NetworkServerEntity server,
    NetworkSyncContext? context,
  ) {
    if (context != null) return context;
    return NetworkSyncContext.direct(
      server: server,
      protocol: protocol,
      repo: _repo,
    );
  }

  String? _revisionFromTrack(Map<String, dynamic> s) {
    final etag = s['Etag'];
    if (etag is String && etag.isNotEmpty) return etag;
    final sources = s['MediaSources'];
    if (sources is List && sources.isNotEmpty) {
      final first = sources.first;
      if (first is Map) {
        final sourceEtag = first['Etag'];
        if (sourceEtag is String && sourceEtag.isNotEmpty) return sourceEtag;
      }
    }
    final size = s['Size'];
    if (size is num) return 'size:${size.toInt()}';
    return null;
  }

  SongEntity _songEntityFromTrack(
    NetworkServerEntity server,
    Map<String, dynamic> s,
  ) {
    final rawId = s['Id'];
    if (rawId is! String || rawId.isEmpty) {
      throw StateError('malformedJellyfinTrackId');
    }
    final remoteId = rawId;
    final runTimeTicks = _toInt(s['RunTimeTicks']);
    final rawMediaSources = s['MediaSources'];
    final mediaSources = rawMediaSources is List<dynamic>
        ? rawMediaSources
        : null;
    final mediaSource =
        mediaSources != null &&
            mediaSources.isNotEmpty &&
            mediaSources.first is Map
        ? Map<String, dynamic>.from(mediaSources.first as Map)
        : null;
    final rawArtists = s['Artists'];
    final artists = rawArtists is List
        ? rawArtists.map((e) => e is String ? e : null).toList()
        : null;
    final rawGenres = s['Genres'];
    final genres = rawGenres is List
        ? rawGenres.map((e) => e is String ? e : null).toList()
        : null;
    final bitrateBps = _toInt(mediaSource?['Bitrate']);
    final albumName = (s['Album'] as String?) ?? '';
    final albumId = (s['AlbumId'] as String?) ?? '';
    final albumArtist =
        (s['AlbumArtist'] as String?) ??
        (artists != null && artists.isNotEmpty ? (artists.first ?? '') : '');
    return SongEntity()
      ..filePath = '${NetworkProtocol.jellyfin}://${server.id}/$remoteId'
      ..title = (s['Name'] as String?) ?? 'Unknown'
      ..artist = (artists != null && artists.isNotEmpty)
          ? (artists.first ?? 'Unknown')
          : (s['AlbumArtist'] as String?) ?? 'Unknown'
      ..album = albumName.isNotEmpty ? albumName : null
      ..albumArtist = albumArtist.isNotEmpty ? albumArtist : null
      ..durationMs = runTimeTicks != null ? runTimeTicks ~/ 10000 : null
      ..trackNumber = _toInt(s['IndexNumber'])
      ..discNumber = _toInt(s['ParentIndexNumber'])
      ..year = _toInt(s['ProductionYear'])
      ..genre = genres != null && genres.isNotEmpty ? genres.join(', ') : null
      ..fileSize = _toInt(s['Size'])
      ..fileType =
          (mediaSource?['Container'] as String?) ?? (s['Container'] as String?)
      ..bitrate = bitrateBps == null ? null : bitrateBps ~/ 1000
      ..sampleRate = _toInt(mediaSource?['SampleRate'])
      ..albumArtPath =
          '$_coverMarkerScheme${albumId.isNotEmpty ? albumId : remoteId}'
      ..sourceType = NetworkProtocol.jellyfin
      ..remoteId = remoteId
      ..remoteServerId = server.id
      ..metadataComplete = true
      ..dateAdded = DateTime.now()
      ..lastModified = DateTime.now();
  }
}

int? _toInt(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toInt();
  throw FormatException('malformedJellyfinNumericField');
}

class _JellyfinCredentials {
  const _JellyfinCredentials(this.userId, this.token);
  final String userId;
  final String token;
}

class JellyfinNetworkException implements Exception {
  final String message;
  JellyfinNetworkException(this.message);
  @override
  String toString() => 'Jellyfin error: $message';
}
