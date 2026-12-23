import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

import '../../core/utils/app_log.dart';
import '../../data/entities/network_server_entity.dart';
import '../../data/entities/song_entity.dart';
import '../../data/repositories/song_repository.dart';
import '../../l10n/english_l10n.dart';
import '../library_scanner_service.dart' show ScanProgress;
import '../network_cache_service.dart';
import '../network_transfer_service.dart';
import '../resumable_download.dart';
import '../network_connection/connection_result.dart';
import '../network_sync/context.dart';
import '../network_sync/failure.dart';
import '../network_sync/network_sync_models.dart';
import 'network_credential_store.dart';
import 'network_browse.dart';
import 'network_endpoint_policy.dart';
import 'network_server_capabilities.dart';
import 'network_source_service.dart';

/// WebDAV client. Recursive PROPFIND walk of the share, HTTP Basic auth.
///
/// Auth: HTTP Basic needs the recoverable password. The protocol-specific
/// `base64(password)` secret lives in Keystore-backed secure storage, never in
/// Isar; [NetworkServerEntity] only holds its opaque `credentialRef`.
///
/// Metadata limitation: WebDAV exposes only filename + size + mtime. Title is
/// derived from the filename, album from the parent folder, artist from the
/// grandparent (or Unknown). Full tag extraction would require downloading each
/// file, out of scope for the first cut.
class WebdavService
    implements
        NetworkSourceService,
        NetworkBrowseService,
        NetworkCapabilityProvider {
  WebdavService._({
    http.Client? client,
    SongRepository? songRepository,
    NetworkCacheService? networkCache,
    NetworkCredentialStore? credentialStore,
  }) : _client = NetworkEndpointPolicy.secureClient(client),
       _songRepository = songRepository,
       _networkCache = networkCache,
       _credentials = credentialStore ?? NetworkCredentialStore.instance;

  static WebdavService instance = WebdavService._();

  @visibleForTesting
  static WebdavService create({
    http.Client? client,
    SongRepository? songRepository,
    NetworkCacheService? networkCache,
    NetworkCredentialStore? credentialStore,
  }) => WebdavService._(
    client: client,
    songRepository: songRepository,
    networkCache: networkCache,
    credentialStore: credentialStore,
  );

  static const String _coverMarkerScheme = 'webdav-cover://';

  static const _audioExtensions = {
    'flac',
    'mp3',
    'm4a',
    'wav',
    'ogg',
    'opus',
    'aac',
    'wv',
    'ape',
    'mpc',
    'aiff',
    'dsf',
    'dff',
  };
  static const _imageExtensions = {'jpg', 'jpeg', 'png', 'webp', 'gif', 'bmp'};
  // Cover filenames scanned per folder, in priority order.
  static const _coverNames = ['cover', 'folder', 'album', 'albumart', 'front'];

  final http.Client _client;
  final NetworkCredentialStore _credentials;
  SongRepository? _songRepository;
  NetworkCacheService? _networkCache;

  SongRepository get _repo => _songRepository ??= SongRepository();
  NetworkCacheService get _cache => _networkCache ??= NetworkCacheService();

  @override
  String get protocol => NetworkProtocol.webdav;

  @override
  String get coverScheme => _coverMarkerScheme;

  @override
  String? get lastPingError => null;

  // --- Auth ---------------------------------------------------------------

  @override
  Future<String?> resolveToken(
    NetworkServerEntity server,
    String password,
  ) async {
    // Local transform: HTTP Basic needs the recoverable password.
    return base64Encode(utf8.encode(password));
  }

  Future<String> _basicAuth(NetworkServerEntity server) async {
    NetworkEndpointPolicy.requireAllowed(server);
    final user = server.username ?? '';
    final password = await _password(server);
    final credentials = base64Encode(utf8.encode('$user:$password'));
    return 'Basic $credentials';
  }

  Future<String> _password(NetworkServerEntity server) async {
    final credential = await _credentials.read(server);
    final stored = credential?.secret;
    if (stored == null || stored.isEmpty) return '';
    try {
      return utf8.decode(base64Decode(stored));
    } catch (_) {
      throw NetworkCredentialException(l10n.credentialStorageUnreadable);
    }
  }

  // --- Path encoding ------------------------------------------------------
  //
  // Invariant: every path inside this service is stored decoded exactly once
  // (at PROPFIND parse time) and re-encoded only when building a request URL.
  // Decoding twice throws ArgumentError on non-ASCII or literal `%` names,
  // which used to abort sync; skipping the re-encode lets `#`/`?` in names be
  // reparsed as fragment/query.

  /// Single-pass decode. Falls back to the raw string when the server returns
  /// non-conformant hrefs (raw UTF-8, bare `%`), so one odd entry can't abort
  /// a whole directory walk.
  static String _tryDecode(String value) {
    try {
      return Uri.decodeComponent(value);
    } on ArgumentError {
      return value;
    }
  }

  /// Percent-encodes each path segment, preserving `/` separators.
  static String _encodePath(String decodedPath) =>
      decodedPath.split('/').map(Uri.encodeComponent).join('/');

  Uri _requestUri(NetworkServerEntity server, String decodedPath) {
    final endpoint = NetworkEndpointPolicy.requireAllowed(server);
    final path = decodedPath.startsWith('/') ? decodedPath : '/$decodedPath';
    // Authority always comes from the configured endpoint.
    return endpoint.replace(path: _encodePath(path));
  }

  // --- PROPFIND -----------------------------------------------------------

  static const _propfindBody =
      '<?xml version="1.0" encoding="utf-8"?>'
      '<D:propfind xmlns:D="DAV:"><D:prop>'
      '<D:resourcetype/><D:getcontentlength/><D:getlastmodified/>'
      '<D:getetag/><D:displayname/>'
      '</D:prop></D:propfind>';

  Future<http.Response> _propfind(
    NetworkServerEntity server,
    Uri uri, {
    int depth = 1,
    String body = _propfindBody,
  }) async {
    final request = http.Request('PROPFIND', uri)
      ..headers['Depth'] = '$depth'
      ..headers['Content-Type'] = 'application/xml; charset=utf-8'
      ..headers['Authorization'] = await _basicAuth(server)
      ..body = body;
    final streamed = await _client
        .send(request)
        .timeout(const Duration(seconds: 30));
    return http.Response.fromStream(streamed);
  }

  List<_DavEntry> _parseMultistatus(String body, String requestedHref) {
    if (body.trim().isEmpty) {
      throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
    }
    XmlDocument doc;
    try {
      doc = XmlDocument.parse(body);
    } catch (_) {
      throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
    }
    final root = doc.rootElement;
    if (root.name.local != 'multistatus') {
      throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
    }
    final results = <_DavEntry>[];
    final responses = root.childElements
        .where((e) => e.name.local == 'response')
        .toList(growable: false);
    for (final response in responses) {
      final directStatus = _childText(response, 'status');
      if (directStatus != null && !_isAcceptableStatus(directStatus)) {
        throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
      }
      final href = _childText(response, 'href');
      if (href == null || href.isEmpty) {
        throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
      }
      final decoded = _tryDecode(href);
      // Skip the self entry (the requested collection itself).
      if (_samePath(decoded, requestedHref)) continue;

      var collectionFromProps = false;
      int? size;
      String? etag;
      String? lastModified;
      var sawUsablePropstat = false;
      final propstats = response.childElements.where(
        (e) => e.name.local == 'propstat',
      );
      for (final propstat in propstats) {
        final statusText = _childText(propstat, 'status');
        if (statusText != null && !_isAcceptableStatus(statusText)) {
          if (_statusCode(statusText) == 404) {
            // One property group (e.g. unsupported getetag) missing is fine.
            continue;
          }
          throw const NetworkSyncFailure(
            NetworkSyncFailureCode.invalidResponse,
          );
        }
        final prop = propstat.childElements
            .where((e) => e.name.local == 'prop')
            .firstOrNull;
        if (prop == null) continue;
        sawUsablePropstat = true;
        if (prop.childElements.any(
          (e) =>
              e.name.local == 'resourcetype' &&
              e.childElements.any((c) => c.name.local == 'collection'),
        )) {
          collectionFromProps = true;
        }
        final sizeText = prop.childElements
            .where((e) => e.name.local == 'getcontentlength')
            .firstOrNull
            ?.innerText
            .trim();
        if (sizeText != null && sizeText.isNotEmpty) {
          final parsed = int.tryParse(sizeText);
          if (parsed == null || parsed < 0) {
            throw const NetworkSyncFailure(
              NetworkSyncFailureCode.invalidResponse,
            );
          }
          size = parsed;
        }
        final etagText = prop.childElements
            .where((e) => e.name.local == 'getetag')
            .firstOrNull
            ?.innerText
            .trim();
        if (etagText != null && etagText.isNotEmpty) etag = etagText;
        final modifiedText = prop.childElements
            .where((e) => e.name.local == 'getlastmodified')
            .firstOrNull
            ?.innerText
            .trim();
        if (modifiedText != null && modifiedText.isNotEmpty) {
          lastModified = modifiedText;
        }
      }
      if (propstats.isEmpty) {
        throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
      }
      final isCollection =
          collectionFromProps || (decoded.endsWith('/') && !sawUsablePropstat);
      results.add(
        _DavEntry(
          href: decoded,
          isCollection: isCollection,
          size: size,
          revision: etag ?? lastModified,
        ),
      );
    }
    return results;
  }

  _DavSyncResult? _parseSyncCollection(String body, String requestedHref) {
    if (body.trim().isEmpty) return null;
    XmlDocument doc;
    try {
      doc = XmlDocument.parse(body);
    } catch (_) {
      return null;
    }
    final root = doc.rootElement;
    if (root.name.local != 'multistatus') return null;
    final token = root.childElements
        .where((e) => e.name.local == 'sync-token')
        .firstOrNull
        ?.innerText
        .trim();
    if (token == null || token.isEmpty) return null;
    final entries = <_DavEntry>[];
    final deleted = <String>[];
    for (final response in root.childElements.where(
      (e) => e.name.local == 'response',
    )) {
      final href = _childText(response, 'href');
      if (href == null || href.isEmpty) return null;
      final decoded = _tryDecode(href);
      final directStatus = _childText(response, 'status');
      if (_samePath(decoded, requestedHref)) {
        // RFC 6578 §3.6: a 507 on the request URI means the report was
        // truncated and the returned interim token is only a continuation.
        // Fall back to a complete bounded walk instead of treating this page
        // as a finished delta.
        if (directStatus != null) {
          final code = _statusCode(directStatus);
          if (code == null || code < 200 || code >= 300) return null;
        }
        for (final propstat in response.childElements.where(
          (e) => e.name.local == 'propstat',
        )) {
          final statusText = _childText(propstat, 'status');
          if (statusText == null) continue;
          final code = _statusCode(statusText);
          if (code == null ||
              (code < 200 && code != 404) ||
              (code >= 300 && code != 404)) {
            return null;
          }
        }
        continue;
      }
      if (directStatus != null) {
        final code = _statusCode(directStatus);
        if (code == 404 || code == 410) {
          deleted.add(decoded);
          continue;
        }
        if (code == null || code < 200 || code >= 300) return null;
      }
      var isCollection = false;
      int? size;
      String? revision;
      var usable = false;
      for (final propstat in response.childElements.where(
        (e) => e.name.local == 'propstat',
      )) {
        final statusText = _childText(propstat, 'status');
        final code = statusText == null ? 200 : _statusCode(statusText);
        if (code == null || code < 200 || code >= 300) {
          if (code == 404) continue;
          return null;
        }
        final prop = propstat.childElements
            .where((e) => e.name.local == 'prop')
            .firstOrNull;
        if (prop == null) continue;
        usable = true;
        if (prop.childElements.any(
          (e) =>
              e.name.local == 'resourcetype' &&
              e.childElements.any((c) => c.name.local == 'collection'),
        )) {
          isCollection = true;
        }
        final sizeText = prop.childElements
            .where((e) => e.name.local == 'getcontentlength')
            .firstOrNull
            ?.innerText
            .trim();
        if (sizeText != null && sizeText.isNotEmpty) {
          final parsed = int.tryParse(sizeText);
          if (parsed == null || parsed < 0) return null;
          size = parsed;
        }
        final etag = prop.childElements
            .where((e) => e.name.local == 'getetag')
            .firstOrNull
            ?.innerText
            .trim();
        final modified = prop.childElements
            .where((e) => e.name.local == 'getlastmodified')
            .firstOrNull
            ?.innerText
            .trim();
        if (etag != null && etag.isNotEmpty) revision = etag;
        if (revision == null && modified != null && modified.isNotEmpty) {
          revision = modified;
        }
      }
      if (directStatus == null && !usable) return null;
      if (isCollection) {
        // A new/changed/deleted collection may contain unseen children. Only a
        // full bounded walk can prove the subtree inventory.
        return null;
      }
      entries.add(
        _DavEntry(
          href: decoded,
          isCollection: false,
          size: size,
          revision: revision,
        ),
      );
    }
    return _DavSyncResult(
      token: token,
      entries: entries,
      deletedHrefs: deleted,
    );
  }

  static const _syncTokenBody =
      '<?xml version="1.0" encoding="utf-8"?>'
      '<D:propfind xmlns:D="DAV:"><D:prop><D:sync-token/></D:prop>'
      '</D:propfind>';

  Future<String?> _fetchSyncToken(NetworkServerEntity server, Uri uri) async {
    try {
      final response = await _propfind(
        server,
        uri,
        depth: 0,
        body: _syncTokenBody,
      );
      if (response.statusCode != 207 && response.statusCode != 200) {
        return null;
      }
      final doc = XmlDocument.parse(response.body);
      for (final element in doc.findAllElements('sync-token', namespace: '*')) {
        final token = element.innerText.trim();
        if (token.isNotEmpty) return token;
      }
    } catch (_) {
      // Servers without RFC 6578 simply keep using bounded PROPFIND walks.
    }
    return null;
  }

  Future<http.Response> _syncCollection(
    NetworkServerEntity server,
    Uri uri,
    String token,
  ) async {
    final escaped = token
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;');
    final body =
        '<?xml version="1.0" encoding="utf-8"?>'
        '<D:sync-collection xmlns:D="DAV:">'
        '<D:sync-token>$escaped</D:sync-token>'
        '<D:sync-level>infinite</D:sync-level>'
        '<D:prop><D:getcontentlength/><D:getlastmodified/>'
        '<D:getetag/><D:resourcetype/></D:prop>'
        '</D:sync-collection>';
    final request = http.Request('REPORT', uri)
      ..headers['Depth'] = 'infinity'
      ..headers['Content-Type'] = 'application/xml; charset=utf-8'
      ..headers['Authorization'] = await _basicAuth(server)
      ..body = body;
    final streamed = await _client
        .send(request)
        .timeout(const Duration(seconds: 30));
    return http.Response.fromStream(streamed);
  }

  String? _childText(XmlElement parent, String localName) {
    final element = parent.childElements
        .where((e) => e.name.local == localName)
        .firstOrNull;
    final text = element?.innerText.trim();
    return text == null || text.isEmpty ? null : text;
  }

  int? _statusCode(String statusLine) {
    final match = RegExp(r'\s(\d{3})(?:\s|$)').firstMatch(statusLine.trim());
    return match == null ? null : int.tryParse(match[1]!);
  }

  bool _isAcceptableStatus(String statusLine) {
    final code = _statusCode(statusLine);
    return code != null && code >= 200 && code < 300;
  }

  bool _samePath(String a, String b) {
    String norm(String s) =>
        s.endsWith('/') && s.length > 1 ? s.substring(0, s.length - 1) : s;
    return norm(a) == norm(b);
  }

  // --- Test surface (pure parse helpers, no network) ----------------------

  @visibleForTesting
  static List<({String href, bool isCollection, int? size})>
  parseMultistatusForTest(String body, String requestedHref) {
    final svc = WebdavService._();
    return svc
        ._parseMultistatus(body, requestedHref)
        .map((e) => (href: e.href, isCollection: e.isCollection, size: e.size))
        .toList();
  }

  @visibleForTesting
  static bool isAudioPath(String href) => WebdavService._()._isAudio(href);

  @visibleForTesting
  static bool isCoverPath(String href) => WebdavService._()._isCoverName(href);

  // --- ping ---------------------------------------------------------------

  @override
  Future<NetworkServerCapabilities> capabilities(
    NetworkServerEntity server,
  ) async {
    final endpoint = NetworkEndpointPolicy.requireAllowed(server);
    final request = http.Request('OPTIONS', endpoint)
      ..followRedirects = false
      ..headers['Authorization'] = await _basicAuth(server);
    final response = await _client
        .send(request)
        .timeout(const Duration(seconds: 20));
    await response.stream.listen(null).cancel();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _statusFailure(response.statusCode, response.headers);
    }
    final dav = (response.headers['dav'] ?? '')
        .split(',')
        .map((value) => value.trim().toLowerCase())
        .toSet();
    final allow = (response.headers['allow'] ?? '').toUpperCase();
    final range = (response.headers['accept-ranges'] ?? '').toLowerCase();
    return NetworkServerCapabilities(
      serverType: 'WebDAV',
      playlists: NetworkCapabilityState.unsupported,
      editablePlaylists: NetworkCapabilityState.unsupported,
      favorites: NetworkCapabilityState.unsupported,
      playbackReporting: NetworkCapabilityState.unsupported,
      rangeRequests: range.contains('bytes') || allow.contains('GET')
          ? NetworkCapabilityState.supported
          : NetworkCapabilityState.unknown,
      metadataExtraction: NetworkCapabilityState.supported,
      differentialSync: dav.contains('sync-collection')
          ? NetworkCapabilityState.supported
          : dav.contains('1')
          ? NetworkCapabilityState.unsupported
          : NetworkCapabilityState.unknown,
    );
  }

  @override
  Future<bool> ping(NetworkServerEntity server) async {
    try {
      final endpoint = NetworkEndpointPolicy.requireAllowed(server);
      final response = await _propfind(server, endpoint, depth: 0);
      return response.statusCode == 207 || response.statusCode == 200;
    } catch (e) {
      AppLog.instance.add('WebDAV ping failed (${e.runtimeType})');
      return false;
    }
  }

  @override
  Future<NetworkConnectionResult> diagnoseConnection(
    NetworkServerEntity server,
  ) async {
    final clock = Stopwatch()..start();
    Uri endpoint;
    try {
      endpoint = NetworkEndpointPolicy.requireAllowed(server);
    } on NetworkCredentialException catch (e) {
      return connectionFailureFrom(
        e,
        clock: clock,
        stage: NetworkConnectionStage.endpoint,
        detail: e.message,
      );
    }
    try {
      final response = await _propfind(server, endpoint, depth: 0);
      final status = response.statusCode;
      if (status != 200 && status != 207) {
        throw _statusFailure(status, response.headers);
      }
    } catch (e) {
      AppLog.instance.add('WebDAV connection check failed (${e.runtimeType})');
      return connectionFailureFrom(
        e,
        clock: clock,
        stage: NetworkConnectionStage.connecting,
        detail: e is NetworkCredentialException ? e.message : null,
      );
    }
    return NetworkConnectionResult(
      checkedAt: DateTime.now(),
      elapsed: clock.elapsed,
    );
  }

  // --- Cover art + stream -------------------------------------------------

  @override
  Future<List<int>> getCoverArt(
    NetworkServerEntity server,
    String marker,
  ) async {
    final href = utf8.decode(base64Decode(marker));
    final uri = _requestUri(server, href);
    final response = await _client
        .get(uri, headers: {'Authorization': await _basicAuth(server)})
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw WebdavNetworkException('HTTP ${response.statusCode} for cover');
    }
    return response.bodyBytes;
  }

  @override
  Future<String> stream(
    NetworkServerEntity server,
    String remoteId, {
    String? extension,
    void Function(double progress)? onProgress,
    NetworkTransferCancelToken? cancelToken,
    bool durable = false,
  }) async {
    return NetworkTransferCoordinator.instance.download(
      serverId: server.id,
      remoteId: remoteId,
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
          remoteId,
          extension: extension,
        );
        if (cached != null) return cached;
        jobToken.throwIfCancelled();

        // remoteId is stored url-encoded so the cache key is filesystem-safe;
        // decode once, then re-encode at the request boundary.
        final href = _tryDecode(remoteId);
        final uri = _requestUri(server, href);
        return ResumableAudioDownload.download(
          cache: _cache,
          serverId: server.id,
          remoteId: remoteId,
          resources: [uri],
          extension: extension,
          cancelToken: jobToken,
          onProgress: report,
          open: (resource, {rangeStart, ifRange}) async {
            final request = http.Request('GET', resource)
              ..followRedirects = false
              ..headers['Authorization'] = await _basicAuth(server);
            if (rangeStart != null) {
              request.headers['Range'] = 'bytes=$rangeStart-';
            }
            if (ifRange != null) request.headers['If-Range'] = ifRange;
            return _client.send(request).timeout(const Duration(minutes: 5));
          },
        );
      },
    );
  }

  @override
  Future<({String url, Map<String, String> headers})?> streamDescriptor(
    NetworkServerEntity server,
    String remoteId, {
    String? extension,
  }) async {
    // remoteId is stored url-encoded (cache-key-safe); decode once, then
    // re-encode at the request boundary.
    final href = _tryDecode(remoteId);
    final uri = _requestUri(server, href);
    return (
      url: uri.toString(),
      headers: {'Authorization': await _basicAuth(server)},
    );
  }

  /// Fetch at most [maxBytes] from the start of a remote file for metadata
  /// enrichment. Never downloads an entire large original when Range works.
  Future<List<int>> readPrefix(
    NetworkServerEntity server,
    String remoteId, {
    int maxBytes = 512 * 1024,
    NetworkTransferCancelToken? cancelToken,
  }) async {
    if (maxBytes <= 0) return const [];
    cancelToken?.throwIfCancelled();
    final href = _tryDecode(remoteId);
    final uri = _requestUri(server, href);
    final auth = await _basicAuth(server);
    cancelToken?.throwIfCancelled();
    final abort = Completer<void>();
    void abortRequest() {
      if (!abort.isCompleted) abort.complete();
    }

    final request =
        http.AbortableRequest('GET', uri, abortTrigger: abort.future)
          ..followRedirects = false
          ..headers['Authorization'] = auth
          ..headers['Range'] = 'bytes=0-${maxBytes - 1}';
    const timeout = Duration(seconds: 30);
    final timer = Timer(timeout, abortRequest);
    cancelToken?.onCancel(abortRequest);
    try {
      final response = await _client.send(request).timeout(timeout);
      if (response.statusCode != 200 && response.statusCode != 206) {
        await response.stream.listen(null).cancel();
        throw WebdavNetworkException(
          'HTTP ${response.statusCode} for metadata range',
        );
      }
      final bytes = <int>[];
      await for (final chunk in response.stream.timeout(timeout)) {
        cancelToken?.throwIfCancelled();
        final remaining = maxBytes - bytes.length;
        bytes.addAll(chunk.length <= remaining ? chunk : chunk.take(remaining));
        if (bytes.length >= maxBytes) break;
      }
      cancelToken?.throwIfCancelled();
      return bytes;
    } finally {
      timer.cancel();
      cancelToken?.removeCancelListener(abortRequest);
      abortRequest();
    }
  }

  // --- Library walk -------------------------------------------------------

  static const int _maxDirectories = 100000;
  static const int _directoryConcurrency = 2;

  @override
  Stream<ScanProgress> syncLibrary(
    NetworkServerEntity server, {
    NetworkSyncContext? context,
  }) async* {
    final ctx = _resolveContext(server, context);
    final endpoint = NetworkEndpointPolicy.requireAllowed(server);
    await ctx.checkCancelled();
    ctx.reportProgress(
      const NetworkSyncProgressUpdate(stage: NetworkSyncStage.fetchingTracks),
    );

    final existingSizes = <String, int?>{};
    if (ctx.isDirect) {
      final existing = await _repo.getSongsByRemoteServer(server.id);
      for (final song in existing) {
        final remoteId = song.remoteId;
        if (remoteId != null) existingSizes[remoteId] = song.fileSize;
      }
    }

    final rootPath = _tryDecode(endpoint.path);
    final visited = <String>{};
    String normDir(String path) {
      var p = path;
      while (p.endsWith('/') && p.length > 1) {
        p = p.substring(0, p.length - 1);
      }
      return p.isEmpty ? '/' : p;
    }

    final selectedRoots = ctx.selectedRootIds;
    final initialDirs = <_DavDir>[
      if (selectedRoots == null || selectedRoots.isEmpty)
        _DavDir(uri: endpoint, path: rootPath, isRoot: true)
      else
        for (final root in selectedRoots.toList()..sort())
          _DavDir(
            uri: _requestUri(
              server,
              _joinDavPath(
                rootPath,
                _normalizeBrowsePath(root).replaceAll(RegExp(r'^/+'), ''),
              ),
            ),
            path: _joinDavPath(
              rootPath,
              _normalizeBrowsePath(root).replaceAll(RegExp(r'^/+'), ''),
            ),
            isRoot: true,
            rootId: root,
          ),
    ];
    for (final dir in initialDirs) {
      visited.add('${dir.rootId ?? ''}|${normDir(dir.path)}');
    }
    final queue = <_DavDir>[...initialDirs];
    var queueIndex = 0;
    var songsFound = 0;
    var filesProcessed = 0;
    var totalDirs = 1;

    bool withinRoot(String href) {
      if (rootPath == '/') return true;
      final normalizedRoot = normDir(rootPath);
      final normalizedHref = normDir(href);
      return normalizedHref == normalizedRoot ||
          normalizedHref.startsWith('$normalizedRoot/');
    }

    // RFC 6578 fast path: only a previously validated token and an entire-server
    // scope may use deltas. Any expiry, changed collection, unexpected status
    // or malformed token falls through to the existing full PROPFIND walk.
    if (ctx.mode == NetworkSyncMode.incremental &&
        ctx.hasCompletedCheckpoint &&
        ctx.initialCursor != null &&
        ctx.initialCursor!.isNotEmpty &&
        selectedRoots == null) {
      _DavSyncResult? delta;
      try {
        await ctx.checkCancelled();
        final response = await _syncCollection(
          server,
          endpoint,
          ctx.initialCursor!,
        );
        if (response.statusCode == 207 || response.statusCode == 200) {
          delta = _parseSyncCollection(response.body, rootPath);
        }
      } on NetworkSyncCancelledException {
        rethrow;
      } catch (_) {
        delta = null;
      }
      if (delta != null) {
        final inScope =
            delta.entries.every((e) => withinRoot(e.href)) &&
            delta.deletedHrefs.every(withinRoot);
        if (inScope) {
          await ctx.checkCancelled();
          final observations = <NetworkSongObservation>[];
          for (final entry in delta.entries) {
            if (!_isAudio(entry.href)) continue;
            final remoteId = Uri.encodeComponent(entry.href);
            observations.add(
              NetworkSongObservation(
                entity: _songEntity(
                  server: server,
                  href: entry.href,
                  remoteId: remoteId,
                  size: entry.size,
                  album: _lastPathSegment(_parentPath(entry.href)),
                  artist: _grandparentSegment(_parentPath(entry.href)),
                  coverHref: null,
                ),
                revision: entry.revision,
              ),
            );
          }
          if (observations.isNotEmpty) await ctx.writeSongs(observations);
          await ctx.flushSongs();
          ctx.markDelta(
            deletedRemoteIds: [
              for (final href in delta.deletedHrefs) Uri.encodeComponent(href),
            ],
            deletedPrefixes: delta.deletedHrefs,
          );
          ctx.setCursor(delta.token);
          ctx.reportProgress(
            NetworkSyncProgressUpdate(
              stage: NetworkSyncStage.fetchingTracks,
              songsFoundDelta: observations.length,
              itemsProcessedDelta: observations.length,
            ),
          );
          if (observations.isNotEmpty) {
            yield ScanProgress(
              songsFound: observations.length,
              totalFiles: observations.length,
              filesProcessed: observations.length,
              phase: 'Syncing ${server.label}',
              isComplete: true,
            );
          }
          ctx.reportProgress(
            const NetworkSyncProgressUpdate(
              stage: NetworkSyncStage.reconciling,
            ),
          );
          await ctx.checkCancelled();
          return;
        }
      }
    }

    // Capture the collection state before walking it. Asking for a token after
    // the crawl can advance past changes made to directories already visited,
    // causing the next delta to omit them permanently.
    String? baselineSyncToken;
    if (selectedRoots == null) {
      try {
        await ctx.checkCancelled();
        baselineSyncToken = await _fetchSyncToken(server, endpoint);
      } on NetworkSyncCancelledException {
        rethrow;
      } catch (_) {
        baselineSyncToken = null;
      }
    }

    while (queueIndex < queue.length) {
      await ctx.checkCancelled();
      final batch = <_DavDir>[];
      final end = (queueIndex + _directoryConcurrency).clamp(0, queue.length);
      while (queueIndex < end) {
        batch.add(queue[queueIndex++]);
      }
      final outcomes = await Future.wait(
        batch.map((dir) async {
          try {
            return await _processDavDir(server, dir, ctx);
          } on NetworkSyncCancelledException {
            rethrow;
          } catch (e) {
            final failure = classifyNetworkSyncFailure(e, protocol: protocol);
            if (dir.isRoot ||
                failure.code == NetworkSyncFailureCode.auth ||
                failure.code == NetworkSyncFailureCode.permissionDenied) {
              ctx.markIncomplete(failure);
              rethrow;
            }
            ctx.markIncomplete(failure);
            return _DavDirOutcome.failed(dir);
          }
        }),
      );

      for (final outcome in outcomes) {
        if (outcome.failed) {
          filesProcessed++;
          yield _progress(
            server,
            songsFound,
            totalDirs,
            filesProcessed,
            outcome.dir.path,
          );
          continue;
        }
        final entries = outcome.entries;
        String? coverHref;
        final songEntries = <_DavEntry>[];
        for (final e in entries) {
          if (e.isCollection) {
            final key = '${outcome.dir.rootId ?? ''}|${normDir(e.href)}';
            if (visited.add(key)) {
              if (visited.length > _maxDirectories) {
                ctx.markIncomplete(
                  const NetworkSyncFailure(
                    NetworkSyncFailureCode.incompleteTraversal,
                  ),
                );
                continue;
              }
              queue.add(
                _DavDir(
                  uri: _requestUri(server, e.href),
                  path: e.href,
                  isRoot: false,
                  rootId: outcome.dir.rootId,
                ),
              );
              totalDirs++;
            }
          } else if (_isCoverName(e.href)) {
            coverHref ??= e.href;
          } else if (_isAudio(e.href)) {
            songEntries.add(e);
          }
        }

        if (songEntries.isNotEmpty) {
          final albumName = _lastPathSegment(outcome.dir.path);
          final artist = _grandparentSegment(outcome.dir.path);
          final observations = <NetworkSongObservation>[];
          for (final e in songEntries) {
            final remoteId = Uri.encodeComponent(e.href);
            if (ctx.isDirect) {
              final previousSize = existingSizes[remoteId];
              if (existingSizes.containsKey(remoteId) &&
                  previousSize != e.size) {
                await _cache.remove(server.id, remoteId);
              }
            }
            observations.add(
              NetworkSongObservation(
                entity: _songEntity(
                  server: server,
                  href: e.href,
                  remoteId: remoteId,
                  size: e.size,
                  album: albumName,
                  artist: artist,
                  coverHref: coverHref,
                ),
                revision: e.revision,
                rootId: outcome.dir.rootId,
              ),
            );
          }
          await ctx.writeSongs(observations);
          songsFound += observations.length;
          ctx.reportProgress(
            NetworkSyncProgressUpdate(
              stage: NetworkSyncStage.fetchingTracks,
              currentItem: _lastPathSegment(outcome.dir.path),
              songsFoundDelta: observations.length,
              itemsProcessedDelta: 1,
              totalItems: totalDirs,
            ),
          );
        } else {
          ctx.reportProgress(
            NetworkSyncProgressUpdate(
              stage: NetworkSyncStage.fetchingTracks,
              currentItem: _lastPathSegment(outcome.dir.path),
              itemsProcessedDelta: 1,
              totalItems: totalDirs,
            ),
          );
        }
        filesProcessed++;
        yield _progress(
          server,
          songsFound,
          totalDirs,
          filesProcessed,
          outcome.dir.path,
        );
      }
    }

    await ctx.flushSongs();
    if (!ctx.incomplete &&
        selectedRoots == null &&
        baselineSyncToken != null &&
        baselineSyncToken.isNotEmpty) {
      ctx.setCursor(baselineSyncToken);
    }
    if (!ctx.incomplete) {
      ctx.reportProgress(
        const NetworkSyncProgressUpdate(stage: NetworkSyncStage.reconciling),
      );
      await ctx.checkCancelled();
    }
    yield ScanProgress(
      songsFound: songsFound,
      totalFiles: totalDirs,
      filesProcessed: filesProcessed,
      phase: 'Syncing ${server.label}',
      isComplete: true,
    );
    if (context == null) {
      ctx.directPurgeAndStamp = () => purgeAndStampNetworkSync(
        server,
        ctx.directObservedIds,
        repo: _songRepository,
      );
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
    final endpoint = NetworkEndpointPolicy.requireAllowed(server);
    final rootPath = _tryDecode(endpoint.path);
    final rel = _normalizeBrowsePath(parentId);
    final fullPath = _joinDavPath(rootPath, rel);
    final response = await _propfind(server, _requestUri(server, fullPath));
    if (response.statusCode != 207 && response.statusCode != 200) {
      throw _statusFailure(response.statusCode, response.headers);
    }
    final entries = _parseMultistatus(response.body, fullPath);
    final normalizedRoot = _normalizeDir(rootPath);
    final sorted = [...entries]
      ..sort((a, b) {
        if (a.isCollection != b.isCollection) return a.isCollection ? -1 : 1;
        return _lastPathSegment(
          a.href,
        ).toLowerCase().compareTo(_lastPathSegment(b.href).toLowerCase());
      });
    final offset = int.tryParse(cursor ?? '') ?? 0;
    final page = sorted.skip(offset).take(limit).toList();
    final items = <NetworkBrowseItem>[];
    for (final e in page) {
      final normalized = _normalizeDir(e.href);
      String childRel;
      if (normalizedRoot == '/' && normalized.startsWith('/')) {
        childRel = normalized;
      } else if (normalized.startsWith('$normalizedRoot/')) {
        childRel = '/${normalized.substring(normalizedRoot.length + 1)}';
      } else {
        continue;
      }
      if (e.isCollection) {
        items.add(
          NetworkBrowseItem(
            id: childRel,
            name: _lastPathSegment(e.href),
            type: NetworkBrowseItemType.folder,
            canBrowse: true,
            selectableRootId: childRel,
          ),
        );
      } else if (_isAudio(e.href)) {
        items.add(
          NetworkBrowseItem(
            id: childRel,
            name: _lastPathSegment(e.href),
            type: NetworkBrowseItemType.track,
          ),
        );
      }
    }
    final next = offset + page.length;
    return NetworkBrowsePage(
      items: items,
      nextCursor: next < sorted.length ? '$next' : null,
    );
  }

  String _normalizeBrowsePath(String? value) {
    if (value == null || value.isEmpty || value == '/') return '/';
    final parts = value
        .split('/')
        .where((part) => part.isNotEmpty && part != '.' && part != '..')
        .toList();
    return parts.isEmpty ? '/' : '/${parts.join('/')}';
  }

  String _normalizeDir(String path) {
    var p = path;
    while (p.endsWith('/') && p.length > 1) {
      p = p.substring(0, p.length - 1);
    }
    return p.isEmpty ? '/' : (p.startsWith('/') ? p : '/$p');
  }

  String _joinDavPath(String rootPath, String rel) {
    final root = _normalizeDir(rootPath);
    final child = rel.replaceAll(RegExp(r'^/+|/+$'), '');
    if (child.isEmpty) return root;
    if (root == '/') return '/$child';
    return '$root/$child';
  }

  Future<_DavDirOutcome> _processDavDir(
    NetworkServerEntity server,
    _DavDir dir,
    NetworkSyncContext ctx,
  ) async {
    await ctx.checkCancelled();
    final response = await ctx.runWithRetry(() async {
      await ctx.checkCancelled();
      final result = await _propfind(server, dir.uri);
      if (result.statusCode != 207 && result.statusCode != 200) {
        throw _statusFailure(result.statusCode, result.headers);
      }
      return result;
    });
    await ctx.checkCancelled();
    final entries = _parseMultistatus(response.body, dir.path);
    return _DavDirOutcome.success(dir, entries);
  }

  NetworkSyncFailure _statusFailure(
    int status, [
    Map<String, String>? headers,
  ]) {
    if (status == 401) {
      return const NetworkSyncFailure(NetworkSyncFailureCode.auth);
    }
    if (status == 403) {
      return const NetworkSyncFailure(NetworkSyncFailureCode.permissionDenied);
    }
    if (status == 408) {
      return const NetworkSyncFailure(NetworkSyncFailureCode.timeout);
    }
    if (status == 429) {
      return NetworkSyncFailure(
        NetworkSyncFailureCode.rateLimited,
        statusCode: status,
        retryAfter: headers == null ? null : retryAfterFromHeaders(headers),
      );
    }
    if (status >= 500) {
      return NetworkSyncFailure(
        NetworkSyncFailureCode.serverError,
        statusCode: status,
        retryAfter: headers == null ? null : retryAfterFromHeaders(headers),
      );
    }
    return const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
  }

  ScanProgress _progress(
    NetworkServerEntity server,
    int songsFound,
    int totalDirs,
    int filesProcessed,
    String currentPath,
  ) {
    return ScanProgress(
      songsFound: songsFound,
      totalFiles: totalDirs,
      filesProcessed: filesProcessed,
      phase: 'Syncing ${server.label}',
      currentFile: _lastPathSegment(currentPath),
    );
  }

  SongEntity _songEntity({
    required NetworkServerEntity server,
    required String href,
    required String remoteId,
    required int? size,
    required String album,
    required String artist,
    required String? coverHref,
  }) {
    final fileName = _lastPathSegment(href);
    final dot = fileName.lastIndexOf('.');
    final baseName = dot > 0 ? fileName.substring(0, dot) : fileName;
    final ext = dot > 0 ? fileName.substring(dot + 1).toLowerCase() : null;
    return SongEntity()
      ..filePath = '${NetworkProtocol.webdav}://${server.id}/$remoteId'
      ..title = baseName.replaceAll(RegExp(r'^\d+[.\-\s]+'), '')
      ..artist = artist
      ..album = album.isEmpty ? null : album
      ..fileSize = size
      ..fileType = ext
      ..albumArtPath = coverHref != null
          ? '$_coverMarkerScheme${base64Encode(utf8.encode(coverHref))}'
          : null
      ..sourceType = NetworkProtocol.webdav
      ..remoteId = remoteId
      ..remoteServerId = server.id
      ..metadataComplete = true
      ..dateAdded = DateTime.now()
      ..lastModified = DateTime.now();
  }

  bool _isAudio(String href) {
    final ext = _extension(href);
    return ext != null && _audioExtensions.contains(ext);
  }

  bool _isCoverName(String href) {
    final ext = _extension(href);
    if (ext == null || !_imageExtensions.contains(ext)) return false;
    final name = _lastPathSegment(href);
    final dot = name.lastIndexOf('.');
    final stem = dot > 0
        ? name.substring(0, dot).toLowerCase()
        : name.toLowerCase();
    return _coverNames.any((c) => stem == c || stem.startsWith('$c.'));
  }

  String? _extension(String href) {
    final name = _lastPathSegment(href);
    final dot = name.lastIndexOf('.');
    if (dot <= 0) return null;
    return name.substring(dot + 1).toLowerCase();
  }

  String _lastPathSegment(String path) {
    var p = path;
    while (p.endsWith('/') && p.length > 1) {
      p = p.substring(0, p.length - 1);
    }
    final slash = p.lastIndexOf('/');
    return slash >= 0 ? p.substring(slash + 1) : p;
  }

  String _parentPath(String href) {
    var p = href;
    while (p.endsWith('/') && p.length > 1) {
      p = p.substring(0, p.length - 1);
    }
    final slash = p.lastIndexOf('/');
    return slash <= 0 ? '/' : p.substring(0, slash);
  }

  String _grandparentSegment(String path) {
    var p = path;
    while (p.endsWith('/') && p.length > 1) {
      p = p.substring(0, p.length - 1);
    }
    // Drop the last segment (album folder) and read the new last (artist).
    final slash = p.lastIndexOf('/');
    if (slash <= 0) return 'Unknown';
    final parent = p.substring(0, slash);
    final artist = _lastPathSegment(parent);
    return artist.isEmpty ? 'Unknown' : artist;
  }
}

class _DavSyncResult {
  const _DavSyncResult({
    required this.token,
    required this.entries,
    required this.deletedHrefs,
  });

  final String token;
  final List<_DavEntry> entries;
  final List<String> deletedHrefs;
}

class _DavEntry {
  const _DavEntry({
    required this.href,
    required this.isCollection,
    this.size,
    this.revision,
  });
  final String href;
  final bool isCollection;
  final int? size;
  final String? revision;
}

class _DavDir {
  const _DavDir({
    required this.uri,
    required this.path,
    required this.isRoot,
    this.rootId,
  });
  final Uri uri;
  final String path;
  final bool isRoot;
  final String? rootId;
}

class _DavDirOutcome {
  _DavDirOutcome.success(this.dir, this.entries) : failed = false;
  _DavDirOutcome.failed(this.dir) : entries = const [], failed = true;
  final _DavDir dir;
  final List<_DavEntry> entries;
  final bool failed;
}

class WebdavNetworkException implements Exception {
  final String message;
  WebdavNetworkException(this.message);
  @override
  String toString() => 'WebDAV error: $message';
}
