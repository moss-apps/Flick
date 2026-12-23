import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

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
import 'network_browse.dart';
import 'network_source_service.dart';
import 'package:flick/l10n/english_l10n.dart';

/// UPnP / DLNA MediaServer client (ContentDirectory:1 over SOAP).
///
/// The user provides the device description URL (typically `rootDesc.xml`).
/// Pure Dart: device description + SOAP Browse over HTTP, audio streamed via
/// plain HTTP GET of the item's `<res>` url. No auth — home DLNA servers are
/// open on the LAN by convention.
///
/// No token is stored; [NetworkServerEntity.token] stays null.
class UpnpService implements NetworkSourceService, NetworkBrowseService {
  UpnpService._({
    http.Client? client,
    SongRepository? songRepository,
    NetworkCacheService? networkCache,
  }) : _client = client ?? http.Client(),
       _songRepository = songRepository,
       _networkCache = networkCache;

  static UpnpService instance = UpnpService._();

  @visibleForTesting
  static UpnpService create({
    http.Client? client,
    SongRepository? songRepository,
    NetworkCacheService? networkCache,
  }) => UpnpService._(
    client: client,
    songRepository: songRepository,
    networkCache: networkCache,
  );

  static const String _coverMarkerScheme = 'upnp-cover://';
  static const String _cdServiceType =
      'urn:schemas-upnp-org:service:ContentDirectory:1';
  static const String _soapAction =
      '"urn:schemas-upnp-org:service:ContentDirectory:1#Browse"';

  final http.Client _client;
  SongRepository? _songRepository;
  NetworkCacheService? _networkCache;

  SongRepository get _repo => _songRepository ??= SongRepository();
  NetworkCacheService get _cache => _networkCache ??= NetworkCacheService();

  @override
  String get protocol => NetworkProtocol.upnp;

  @override
  String get coverScheme => _coverMarkerScheme;

  @override
  String? get lastPingError => null;

  @override
  Future<String?> resolveToken(
    NetworkServerEntity server,
    String password,
  ) async {
    // DLNA home servers are anonymous on the LAN; nothing to store.
    return null;
  }

  // --- Device description -------------------------------------------------

  /// Resolve the ContentDirectory control URL from the device description, or
  /// null if it can't be found / the server is unreachable.
  Future<String?> resolveControlUrl(NetworkServerEntity server) async {
    try {
      return await _resolveControlUrlRequired(server);
    } catch (e) {
      AppLog.instance.add('UPnP description fetch failed (${e.runtimeType})');
      return null;
    }
  }

  Future<String> _resolveControlUrlRequired(NetworkServerEntity server) async {
    final base = Uri.tryParse(server.baseUrl.trim());
    if (base == null ||
        !base.hasScheme ||
        base.host.isEmpty ||
        (base.scheme != 'http' && base.scheme != 'https')) {
      throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
    }
    final response = await _client
        .get(base)
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw _upnpStatusFailure(response.statusCode, response.headers);
    }
    final XmlDocument doc;
    try {
      doc = XmlDocument.parse(response.body);
    } catch (_) {
      throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
    }
    // Find the ContentDirectory service element (case varies across servers).
    XmlNode? serviceNode;
    for (final svc in doc.findAllElements('service', namespace: '*')) {
      final st = svc
          .findElements('serviceType', namespace: '*')
          .firstOrNull
          ?.innerText;
      if (st != null && st.contains('ContentDirectory')) {
        serviceNode = svc;
        break;
      }
    }
    if (serviceNode == null) {
      throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
    }
    final controlUrl = serviceNode
        .findElements('controlURL', namespace: '*')
        .firstOrNull
        ?.innerText
        .trim();
    if (controlUrl == null || controlUrl.isEmpty) {
      throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
    }
    final parsedControl = Uri.tryParse(controlUrl);
    if (parsedControl == null) {
      throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
    }
    return base.resolveUri(parsedControl).toString();
  }

  @override
  Future<bool> ping(NetworkServerEntity server) async {
    final controlUrl = await resolveControlUrl(server);
    return controlUrl != null;
  }

  @override
  Future<NetworkConnectionResult> diagnoseConnection(
    NetworkServerEntity server,
  ) async {
    final clock = Stopwatch()..start();
    String controlUrl;
    try {
      controlUrl = await _resolveControlUrlRequired(server);
    } catch (e) {
      AppLog.instance.add('UPnP description check failed (${e.runtimeType})');
      return connectionFailureFrom(
        e,
        clock: clock,
        stage: NetworkConnectionStage.connecting,
      );
    }
    // Browse the root container to confirm the ContentDirectory service can
    // answer queries, not just that the description XML exists.
    try {
      await _browsePage(
        controlUrl,
        '0',
        startingIndex: 0,
        requestedCount: 1,
        timeoutSeconds: 15,
      );
    } catch (e) {
      AppLog.instance.add('UPnP library check failed (${e.runtimeType})');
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

  // --- SOAP Browse --------------------------------------------------------

  static const int _browsePageSize = 200;

  Future<_UpnpBrowsePage> _browsePage(
    String controlUrl,
    String objectId, {
    required int startingIndex,
    int requestedCount = _browsePageSize,
    int timeoutSeconds = 30,
  }) async {
    final body =
        '<?xml version="1.0" encoding="utf-8"?>'
        '<s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/" '
        's:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/">'
        '<s:Body>'
        '<u:Browse xmlns:u="$_cdServiceType">'
        '<ObjectID>${_escape(objectId)}</ObjectID>'
        '<BrowseFlag>BrowseDirectChildren</BrowseFlag>'
        '<Filter>*</Filter>'
        '<StartingIndex>$startingIndex</StartingIndex>'
        '<RequestedCount>$requestedCount</RequestedCount>'
        '<SortCriteria></SortCriteria>'
        '</u:Browse>'
        '</s:Body>'
        '</s:Envelope>';
    final request = http.Request('POST', Uri.parse(controlUrl))
      ..headers['Content-Type'] = 'text/xml; charset="utf-8"'
      ..headers['SOAPAction'] = _soapAction
      ..body = body;
    final streamed = await _client
        .send(request)
        .timeout(Duration(seconds: timeoutSeconds));
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode != 200) {
      throw _upnpStatusFailure(response.statusCode, response.headers);
    }
    XmlDocument doc;
    try {
      doc = XmlDocument.parse(response.body);
    } catch (_) {
      throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
    }
    if (doc.rootElement.name.local != 'Envelope') {
      throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
    }
    final resultElement = doc
        .findAllElements('Result', namespace: '*')
        .firstOrNull;
    if (resultElement == null) {
      throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
    }
    final didl = resultElement.innerText;
    final numberReturned = _requiredBrowseInt(doc, 'NumberReturned');
    final totalMatches = _requiredBrowseInt(doc, 'TotalMatches');
    final updateIdText = doc
        .findAllElements('UpdateID', namespace: '*')
        .firstOrNull
        ?.innerText
        .trim();
    int? updateId;
    if (updateIdText != null && updateIdText.isNotEmpty) {
      updateId = int.tryParse(updateIdText);
      if (updateId == null || updateId < 0) {
        throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
      }
    }
    if (numberReturned < 0 ||
        totalMatches < 0 ||
        numberReturned > requestedCount ||
        startingIndex + numberReturned > totalMatches) {
      throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
    }
    return _UpnpBrowsePage(
      didl: didl,
      numberReturned: numberReturned,
      totalMatches: totalMatches,
      updateId: updateId,
    );
  }

  int _requiredBrowseInt(XmlDocument doc, String localName) {
    final text = doc
        .findAllElements(localName, namespace: '*')
        .firstOrNull
        ?.innerText
        .trim();
    final value = text == null ? null : int.tryParse(text);
    if (value == null || value < 0) {
      throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
    }
    return value;
  }

  NetworkSyncFailure _upnpStatusFailure(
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

  String _escape(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');

  // --- Cover art + stream -------------------------------------------------

  @override
  Future<List<int>> getCoverArt(
    NetworkServerEntity server,
    String marker,
  ) async {
    final url = Uri.decodeFull(marker);
    final response = await _client
        .get(Uri.parse(url))
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw UpnpNetworkException('HTTP ${response.statusCode} for cover');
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

        final url = Uri.decodeFull(remoteId);
        final request = http.Request('GET', Uri.parse(url))
          ..followRedirects = false;
        final response = await _client
            .send(request)
            .timeout(const Duration(minutes: 5));
        if (response.statusCode != 200) {
          await response.stream.listen(null).cancel();
          throw UpnpNetworkException('HTTP ${response.statusCode} for stream');
        }
        return streamAudioResponseToCache(
          response: response,
          cache: _cache,
          serverId: server.id,
          remoteId: remoteId,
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
    String remoteId, {
    String? extension,
  }) async {
    // remoteId is the url-encoded <res> stream URL. DLNA MediaServer spec
    // mandates byte-range support; no auth on LAN by convention.
    return (url: Uri.decodeFull(remoteId), headers: const <String, String>{});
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
    final controlUrl = await resolveControlUrl(server);
    if (controlUrl == null) {
      throw const NetworkSyncFailure(NetworkSyncFailureCode.unreachable);
    }
    final start = int.tryParse(cursor ?? '') ?? 0;
    final page = await _browsePage(
      controlUrl,
      parentId == null || parentId.isEmpty ? '0' : parentId,
      startingIndex: start,
      requestedCount: limit,
    );
    final parsed = _parseDidlPage(page.didl, page.numberReturned);
    final items = <NetworkBrowseItem>[
      for (final c in parsed.containers)
        NetworkBrowseItem(
          id: c.id,
          name: c.title,
          type: NetworkBrowseItemType.container,
          canBrowse: true,
          selectableRootId: c.id,
        ),
      for (final it in parsed.items)
        NetworkBrowseItem(
          id: it.resUrl,
          name: it.title,
          type: NetworkBrowseItemType.track,
          artist: it.artist.isEmpty ? null : it.artist,
          album: it.album.isEmpty ? null : it.album,
          durationMs: it.durationMs,
          artworkMarker: it.coverUrl,
        ),
    ];
    final next = start + page.numberReturned;
    return NetworkBrowsePage(
      items: items,
      nextCursor: page.numberReturned > 0 && next < page.totalMatches
          ? '$next'
          : null,
    );
  }

  // --- Library walk -------------------------------------------------------

  static const int _maxContainers = 100000;

  @override
  Stream<ScanProgress> syncLibrary(
    NetworkServerEntity server, {
    NetworkSyncContext? context,
  }) async* {
    final ctx = _resolveContext(server, context);
    await ctx.checkCancelled();
    ctx.reportProgress(
      const NetworkSyncProgressUpdate(stage: NetworkSyncStage.discovering),
    );
    final controlUrl = await resolveControlUrl(server);
    if (controlUrl == null) {
      throw const NetworkSyncFailure(NetworkSyncFailureCode.unreachable);
    }
    ctx.reportProgress(
      const NetworkSyncProgressUpdate(stage: NetworkSyncStage.fetchingTracks),
    );

    var songsFound = 0;
    var filesProcessed = 0;
    final rootTitle = l10n.root;
    final selectedRoots = ctx.selectedRootIds;
    final initialContainers = <_UpnpContainer>[
      if (selectedRoots == null || selectedRoots.isEmpty)
        _UpnpContainer(id: '0', title: rootTitle, isRoot: true)
      else
        for (final root in selectedRoots.toList()..sort())
          _UpnpContainer(id: root, title: root, isRoot: true, rootId: root),
    ];
    final queue = <_UpnpContainer>[...initialContainers];
    final visited = <String>{
      for (final c in initialContainers) '${c.rootId ?? ''}|${c.id}',
    };
    var totalContainers = 1;
    var queueIndex = 0;
    var incompleteBreak = false;
    int? rootUpdateId;

    while (queueIndex < queue.length) {
      await ctx.checkCancelled();
      final container = queue[queueIndex++];
      final isRoot = container.isRoot;
      var startingIndex = 0;
      int? totalMatches;
      int? containerUpdateId;
      final seenPageSignatures = <String>{};

      while (totalMatches == null || startingIndex < totalMatches) {
        await ctx.checkCancelled();
        final pageStart = startingIndex;
        _UpnpBrowsePage page;
        try {
          page = await ctx.runWithRetry(() async {
            await ctx.checkCancelled();
            return _browsePage(
              controlUrl,
              container.id,
              startingIndex: pageStart,
              requestedCount: _browsePageSize,
            );
          });
        } on NetworkSyncCancelledException {
          rethrow;
        } catch (e) {
          final failure = classifyNetworkSyncFailure(e, protocol: protocol);
          if (isRoot ||
              failure.code == NetworkSyncFailureCode.auth ||
              failure.code == NetworkSyncFailureCode.permissionDenied) {
            ctx.markIncomplete(failure);
            rethrow;
          }
          ctx.markIncomplete(failure);
          incompleteBreak = true;
          break;
        }

        if (totalMatches == null) {
          totalMatches = page.totalMatches;
          containerUpdateId = page.updateId;
          if (isRoot) rootUpdateId = page.updateId;
        } else {
          if (page.totalMatches != totalMatches) {
            ctx.markIncomplete(
              const NetworkSyncFailure(
                NetworkSyncFailureCode.incompleteTraversal,
              ),
            );
            incompleteBreak = true;
            break;
          }
          if (page.updateId != containerUpdateId) {
            ctx.markIncomplete(
              const NetworkSyncFailure(
                NetworkSyncFailureCode.incompleteTraversal,
              ),
            );
            incompleteBreak = true;
            break;
          }
        }

        _DidlParseResult parsed;
        try {
          parsed = _parseDidlPage(page.didl, page.numberReturned);
        } on NetworkSyncFailure catch (e) {
          if (isRoot) {
            ctx.markIncomplete(e);
            rethrow;
          }
          ctx.markIncomplete(e);
          incompleteBreak = true;
          break;
        }

        final objectIds = <String>[];
        if (parsed.containers.isNotEmpty || parsed.items.isNotEmpty) {
          // Raw object count in the DIDL payload must agree with the
          // ContentDirectory page metadata.
          final rawCount = _countDidlObjects(page.didl);
          if (rawCount != page.numberReturned) {
            final failure = const NetworkSyncFailure(
              NetworkSyncFailureCode.invalidResponse,
            );
            if (isRoot) {
              ctx.markIncomplete(failure);
              throw failure;
            }
            ctx.markIncomplete(failure);
            incompleteBreak = true;
            break;
          }
          for (final c in parsed.containers) {
            objectIds.add('c:${c.id}');
          }
          for (final it in parsed.items) {
            objectIds.add('i:${it.resUrl}');
          }
        }
        if (page.numberReturned == 0) {
          if (startingIndex < page.totalMatches) {
            ctx.markIncomplete(
              const NetworkSyncFailure(
                NetworkSyncFailureCode.incompleteTraversal,
              ),
            );
            incompleteBreak = true;
            break;
          }
          break;
        }
        final signature =
            '${pageStart}:${page.numberReturned}:${objectIds.join('|')}';
        if (!seenPageSignatures.add(signature)) {
          ctx.markIncomplete(
            const NetworkSyncFailure(
              NetworkSyncFailureCode.incompleteTraversal,
            ),
          );
          incompleteBreak = true;
          break;
        }

        if (parsed.items.isNotEmpty) {
          final observations = parsed.items
              .map(
                (item) => NetworkSongObservation(
                  entity: _songEntity(server: server, item: item),
                  revision: item.size?.toString(),
                  rootId: container.rootId,
                ),
              )
              .toList();
          await ctx.writeSongs(observations);
          songsFound += observations.length;
          ctx.reportProgress(
            NetworkSyncProgressUpdate(
              stage: NetworkSyncStage.fetchingTracks,
              currentItem: container.title,
              songsFoundDelta: observations.length,
              itemsProcessedDelta: page.numberReturned,
              totalItems: totalContainers,
            ),
          );
        } else {
          ctx.reportProgress(
            NetworkSyncProgressUpdate(
              stage: NetworkSyncStage.fetchingTracks,
              currentItem: container.title,
              itemsProcessedDelta: page.numberReturned,
              totalItems: totalContainers,
            ),
          );
        }

        for (final sub in parsed.containers) {
          final visitKey = '${container.rootId ?? ''}|${sub.id}';
          if (!visited.add(visitKey)) continue;
          if (visited.length > _maxContainers) {
            ctx.markIncomplete(
              const NetworkSyncFailure(
                NetworkSyncFailureCode.incompleteTraversal,
              ),
            );
            incompleteBreak = true;
            break;
          }
          queue.add(
            _UpnpContainer(
              id: sub.id,
              title: sub.title,
              rootId: container.rootId,
            ),
          );
          totalContainers++;
        }
        if (incompleteBreak) break;

        startingIndex = pageStart + page.numberReturned;
        if (startingIndex >= page.totalMatches) break;
      }

      filesProcessed++;
      yield _progress(
        server,
        songsFound,
        totalContainers,
        filesProcessed,
        container.title,
      );
      if (incompleteBreak) {
        // Stop traversal once the server gave an invalid/incomplete page;
        // entirely valid containers already imported remain without any
        // destructive reconciliation.
        break;
      }
    }

    await ctx.flushSongs();
    if (!ctx.incomplete && totalContainers > 0) {
      ctx.setRevision(rootUpdateId?.toString());
      ctx.reportProgress(
        const NetworkSyncProgressUpdate(stage: NetworkSyncStage.reconciling),
      );
      await ctx.checkCancelled();
    }
    yield ScanProgress(
      songsFound: songsFound,
      totalFiles: totalContainers,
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

  int _countDidlObjects(String didl) {
    if (didl.trim().isEmpty) return 0;
    final doc = XmlDocument.parse(didl);
    var count = 0;
    for (final child in doc.rootElement.childElements) {
      if (child.name.local == 'container' || child.name.local == 'item') {
        count++;
      }
    }
    return count;
  }

  _DidlParseResult _parseDidlPage(String didl, int numberReturned) {
    if (didl.trim().isEmpty) {
      if (numberReturned == 0) return const _DidlParseResult([], []);
      throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
    }
    return _parseDidl(didl);
  }

  ScanProgress _progress(
    NetworkServerEntity server,
    int songsFound,
    int totalContainers,
    int filesProcessed,
    String currentTitle,
  ) {
    return ScanProgress(
      songsFound: songsFound,
      totalFiles: totalContainers,
      filesProcessed: filesProcessed,
      phase: 'Syncing ${server.label}',
      currentFile: currentTitle,
    );
  }

  _DidlParseResult _parseDidl(String didl) {
    final containers = <_UpnpContainer>[];
    final items = <_DidlItem>[];
    if (didl.trim().isEmpty) {
      throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
    }

    XmlDocument doc;
    try {
      doc = XmlDocument.parse(didl);
    } catch (_) {
      throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
    }
    if (doc.rootElement.name.local != 'DIDL-Lite') {
      throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
    }

    for (final c in doc.findAllElements('container', namespace: '*')) {
      final id = c.getAttribute('id');
      if (id == null || id.isEmpty) continue;
      final title = _text(c, 'title');
      final klass = _text(c, 'class');
      // Only recurse into containers that look like music navigation nodes;
      // this bounds the walk on servers with non-music subtrees.
      if (klass.isEmpty || !klass.contains('object.container')) continue;
      containers.add(_UpnpContainer(id: id, title: title.isEmpty ? id : title));
    }

    for (final it in doc.findAllElements('item', namespace: '*')) {
      final klass = _text(it, 'class');
      if (!klass.startsWith('object.item.audioItem')) continue;
      final resElement = it.findElements('res', namespace: '*').firstOrNull;
      if (resElement == null) continue;
      final resUrl = resElement.innerText.trim();
      if (resUrl.isEmpty) continue;
      final protocolInfo = resElement.getAttribute('protocolInfo') ?? '';
      final ext =
          _audioExtensionFromProtocolInfo(protocolInfo) ??
          _audioExtensionFromUrl(resUrl);
      final rawSize = resElement.getAttribute('size');
      final size = rawSize == null ? null : int.tryParse(rawSize);
      if (rawSize != null && size == null) {
        throw const NetworkSyncFailure(NetworkSyncFailureCode.invalidResponse);
      }
      items.add(
        _DidlItem(
          title: _text(it, 'title').isEmpty ? 'Unknown' : _text(it, 'title'),
          artist: _text(it, 'artist'),
          album: _text(it, 'album'),
          albumArtist: _text(it, 'albumArtist'),
          trackNumber: int.tryParse(_text(it, 'originalTrackNumber')),
          genre: _text(it, 'genre'),
          year: _yearFrom(_text(it, 'date')),
          durationMs: _parseDurationMs(resElement.getAttribute('duration')),
          size: size,
          fileType: ext,
          resUrl: resUrl,
          coverUrl: _text(it, 'albumArtURI').isEmpty
              ? null
              : _text(it, 'albumArtURI'),
          protocolInfo: protocolInfo,
        ),
      );
    }

    return _DidlParseResult(containers, items);
  }

  // --- Test surface (pure DIDL-Lite parse, no network) --------------------

  @visibleForTesting
  static List<
    ({
      String title,
      String artist,
      String album,
      int? trackNumber,
      int? durationMs,
      String? fileType,
      String resUrl,
      String? coverUrl,
      int? year,
    })
  >
  parseDidlItemsForTest(String didl) {
    final svc = UpnpService._();
    return svc
        ._parseDidl(didl)
        .items
        .map(
          (i) => (
            title: i.title,
            artist: i.artist,
            album: i.album,
            trackNumber: i.trackNumber,
            durationMs: i.durationMs,
            fileType: i.fileType,
            resUrl: i.resUrl,
            coverUrl: i.coverUrl,
            year: i.year,
          ),
        )
        .toList();
  }

  String _text(XmlElement parent, String localName) {
    return parent
            .findElements(localName, namespace: '*')
            .firstOrNull
            ?.innerText
            .trim() ??
        '';
  }

  int? _yearFrom(String date) {
    if (date.length >= 4) {
      final year = int.tryParse(date.substring(0, 4));
      if (year != null && year > 1000 && year < 3000) return year;
    }
    return null;
  }

  // Duration "H:MM:SS.fraction" → milliseconds.
  int? _parseDurationMs(String? duration) {
    if (duration == null || duration.isEmpty) return null;
    final parts = duration.split(':');
    if (parts.length != 3) return null;
    final h = double.tryParse(parts[0]) ?? 0;
    final m = double.tryParse(parts[1]) ?? 0;
    final s = double.tryParse(parts[2]) ?? 0;
    return ((h * 3600 + m * 60 + s) * 1000).round();
  }

  String? _audioExtensionFromProtocolInfo(String protocolInfo) {
    // Format: http-get:*:<mime>:*
    final fields = protocolInfo.split(':');
    if (fields.length < 3) return null;
    final mime = fields[2].toLowerCase();
    const byMime = {
      'audio/mpeg': 'mp3',
      'audio/mp3': 'mp3',
      'audio/flac': 'flac',
      'audio/x-flac': 'flac',
      'audio/wav': 'wav',
      'audio/x-wav': 'wav',
      'audio/ogg': 'ogg',
      'audio/mp4': 'm4a',
      'audio/m4a': 'm4a',
      'audio/x-m4a': 'm4a',
      'audio/aac': 'aac',
      'audio/aiff': 'aiff',
      'audio/x-aiff': 'aiff',
      'audio/webm': 'weba',
      'audio/dsd': 'dsf',
    };
    return byMime[mime];
  }

  String? _audioExtensionFromUrl(String url) {
    final uri = Uri.parse(url);
    final path = uri.path;
    final dot = path.lastIndexOf('.');
    if (dot <= 0) return null;
    return path.substring(dot + 1).toLowerCase();
  }

  SongEntity _songEntity({
    required NetworkServerEntity server,
    required _DidlItem item,
  }) {
    final remoteId = Uri.encodeComponent(item.resUrl);
    return SongEntity()
      ..filePath = '${NetworkProtocol.upnp}://${server.id}/$remoteId'
      ..title = item.title
      ..artist = item.artist.isEmpty ? 'Unknown' : item.artist
      ..album = item.album.isEmpty ? null : item.album
      ..albumArtist = item.albumArtist.isEmpty ? null : item.albumArtist
      ..durationMs = item.durationMs
      ..trackNumber = item.trackNumber
      ..year = item.year
      ..genre = item.genre.isEmpty ? null : item.genre
      ..fileSize = item.size
      ..fileType = item.fileType
      ..albumArtPath = item.coverUrl != null
          ? '$_coverMarkerScheme${Uri.encodeComponent(item.coverUrl!)}'
          : null
      ..sourceType = NetworkProtocol.upnp
      ..remoteId = remoteId
      ..remoteServerId = server.id
      ..metadataComplete = true
      ..dateAdded = DateTime.now()
      ..lastModified = DateTime.now();
  }
}

class _UpnpContainer {
  const _UpnpContainer({
    required this.id,
    required this.title,
    this.rootId,
    this.isRoot = false,
  });
  final String id;
  final String title;
  final String? rootId;
  final bool isRoot;
}

class _DidlItem {
  const _DidlItem({
    required this.title,
    required this.artist,
    required this.album,
    required this.albumArtist,
    required this.trackNumber,
    required this.genre,
    required this.year,
    required this.durationMs,
    required this.size,
    required this.fileType,
    required this.resUrl,
    required this.coverUrl,
    required this.protocolInfo,
  });
  final String title;
  final String artist;
  final String album;
  final String albumArtist;
  final int? trackNumber;
  final String genre;
  final int? year;
  final int? durationMs;
  final int? size;
  final String? fileType;
  final String resUrl;
  final String? coverUrl;
  final String protocolInfo;
}

class _DidlParseResult {
  const _DidlParseResult(this.containers, this.items);
  final List<_UpnpContainer> containers;
  final List<_DidlItem> items;
}

class _UpnpBrowsePage {
  const _UpnpBrowsePage({
    required this.didl,
    required this.numberReturned,
    required this.totalMatches,
    required this.updateId,
  });
  final String didl;
  final int numberReturned;
  final int totalMatches;
  final int? updateId;
}

class UpnpNetworkException implements Exception {
  final String message;
  UpnpNetworkException(this.message);
  @override
  String toString() => 'UPnP error: $message';
}
