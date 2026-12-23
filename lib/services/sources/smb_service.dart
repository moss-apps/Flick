import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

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
import '../../src/rust/api/smb_api.dart';
import 'network_credential_store.dart';
import 'network_browse.dart';
import 'network_server_capabilities.dart';
import 'network_source_service.dart';
import 'smb_failure.dart';
import 'package:flick/l10n/english_l10n.dart';

/// SMB2/3 client backed by the pure-Rust `smb2` crate (via flutter_rust_bridge).
///
/// Auth: NTLM needs the recoverable password. The protocol-specific
/// `base64(password)` secret lives in Keystore-backed secure storage, never in
/// Isar; [NetworkServerEntity] only holds its opaque `credentialRef`.
///
/// Metadata limitation: SMB exposes only filename + size + mtime. Title is
/// derived from the filename, album from the parent folder, artist from the
/// grandparent (or Unknown). Full tag extraction would require downloading each
/// file. Duration/format are backfilled after a track is cached for playback.
typedef SmbDownloader =
    Stream<SmbProgress> Function({
      required String host,
      required int port,
      required String share,
      required String path,
      required String user,
      required String pass,
      required String destPath,
    });

typedef SmbConnectionTest =
    Future<void> Function({
      required String host,
      required int port,
      required String share,
      required String user,
      required String pass,
      required String rootPath,
    });

typedef SmbLister =
    Stream<SmbEntry> Function({
      required String host,
      required int port,
      required String share,
      required String user,
      required String pass,
      required String rootPath,
    });

typedef SmbShareLister =
    Future<List<String>> Function({
      required String host,
      required int port,
      required String user,
      required String pass,
    });

typedef SmbDirectoryLister =
    Future<List<SmbEntry>> Function({
      required String host,
      required int port,
      required String share,
      required String path,
      required String user,
      required String pass,
    });

class SmbService
    implements
        NetworkSourceService,
        NetworkBrowseService,
        NetworkCapabilityProvider {
  SmbService._({
    SongRepository? songRepository,
    NetworkCacheService? networkCache,
    SmbDownloader? downloader,
    SmbConnectionTest? connectionTest,
    SmbLister? lister,
    SmbShareLister? shareLister,
    SmbDirectoryLister? directoryLister,
    NetworkCredentialStore? credentialStore,
  }) : _songRepository = songRepository,
       _networkCache = networkCache,
       _downloader = downloader ?? smbDownloadFile,
       _connectionTest = connectionTest ?? smbPing,
       _lister = lister ?? smbListShare,
       _shareLister = shareLister ?? smbListShares,
       _directoryLister = directoryLister ?? smbListDirectory,
       _credentials = credentialStore ?? NetworkCredentialStore.instance;

  static SmbService instance = SmbService._();

  @visibleForTesting
  factory SmbService.create({
    required NetworkCacheService networkCache,
    required SmbDownloader downloader,
    SmbConnectionTest? connectionTest,
    SmbLister? lister,
    SmbShareLister? shareLister,
    SmbDirectoryLister? directoryLister,
    NetworkCredentialStore? credentialStore,
    SongRepository? songRepository,
  }) => SmbService._(
    songRepository: songRepository,
    networkCache: networkCache,
    downloader: downloader,
    connectionTest: connectionTest,
    lister: lister,
    shareLister: shareLister,
    directoryLister: directoryLister,
    credentialStore: credentialStore,
  );

  final SmbDownloader _downloader;
  final SmbConnectionTest _connectionTest;
  final SmbLister _lister;
  final SmbShareLister _shareLister;
  final SmbDirectoryLister _directoryLister;
  final NetworkCredentialStore _credentials;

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
  static const _coverNames = ['cover', 'folder', 'album', 'albumart', 'front'];

  SongRepository? _songRepository;
  NetworkCacheService? _networkCache;

  SongRepository get _repo => _songRepository ??= SongRepository();
  NetworkCacheService get _cache => _networkCache ??= NetworkCacheService();

  String? _lastPingError;

  @override
  String? get lastPingError => _lastPingError;

  @override
  String get protocol => NetworkProtocol.smb;

  @override
  String get coverScheme => 'smb-cover://';

  // --- Auth + URL parsing -------------------------------------------------

  @override
  Future<String?> resolveToken(
    NetworkServerEntity server,
    String password,
  ) async {
    // NTLM needs the recoverable password.
    return password.isEmpty ? null : base64Encode(utf8.encode(password));
  }

  Future<String> _password(NetworkServerEntity server) async {
    final credential = await _credentials.read(server);
    final stored = credential?.secret;
    if (stored == null || stored.isEmpty) return '';
    try {
      return utf8.decode(base64Decode(stored));
    } on FormatException {
      throw NetworkCredentialException(l10n.credentialStorageUnreadable);
    }
  }

  /// Recover the saved SMB password for an edit-screen folder browse when the
  /// password field was left empty.
  Future<String> storedPassword(NetworkServerEntity server) =>
      _password(server);

  /// List disk shares on a server for the onboarding browser.
  Future<List<String>> listShares({
    required String host,
    required int port,
    required String user,
    required String password,
  }) async {
    try {
      final names = await _shareLister(
        host: host,
        port: port,
        user: user,
        pass: password,
      );
      names.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      return names;
    } catch (e) {
      final failure = SmbFailure.from(e, stage: 'browse');
      AppLog.instance.add('$failure result=failed');
      throw failure;
    }
  }

  /// List directories one level below [path] inside [share].
  Future<List<SmbEntry>> listDirectories({
    required String host,
    required int port,
    required String share,
    required String path,
    required String user,
    required String password,
  }) async {
    try {
      final entries = await _directoryLister(
        host: host,
        port: port,
        share: share,
        path: path,
        user: user,
        pass: password,
      );
      final directories = entries.where((entry) => entry.isDir).toList();
      directories.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
      return directories;
    } catch (e) {
      final failure = SmbFailure.from(e, stage: 'browse');
      AppLog.instance.add('$failure result=failed');
      throw failure;
    }
  }

  ({String host, int port, String share, String rootPath}) _parseServer(
    NetworkServerEntity server,
  ) => parseServerUrl(server.baseUrl);

  /// Parse a saved server URL into host/port/share/root. Accepts both
  /// `smb://host/share/path` and the Windows form `\\host\share\path`.
  /// Throws [FormatException] with user-facing text when the host or share is
  /// missing; the edit screen shows it in the failure banner.
  static ({String host, int port, String share, String rootPath})
  parseServerUrl(String url) {
    var source = url.trim();
    if (source.startsWith(r'\\')) {
      source = 'smb://${source.substring(2).replaceAll(r'\', '/')}';
    }
    // Uri's FormatException can echo the entire input (including credentials).
    // Replace it rather than forwarding parser text to a banner or scan log.
    late Uri uri;
    late List<String> segments;
    late int port;
    try {
      uri = Uri.parse(source);
      segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
      port = uri.hasPort ? uri.port : 445;
    } on FormatException {
      throw _SmbUrlException(l10n.smbInvalidServerUrl);
    }
    if (uri.scheme != 'smb' ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        port < 1 ||
        port > 65535) {
      throw _SmbUrlException(l10n.smbInvalidServerUrl);
    }
    if (uri.host.isEmpty) {
      throw _SmbUrlException(l10n.smbMissingServerAddress);
    }
    if (segments.isEmpty) {
      throw _SmbUrlException(l10n.smbMissingShareName);
    }
    return (
      host: uri.host,
      port: port,
      share: segments.first,
      rootPath: segments.length > 1 ? segments.skip(1).join('/') : '',
    );
  }

  // --- ping ---------------------------------------------------------------

  @override
  Future<NetworkServerCapabilities> capabilities(
    NetworkServerEntity server,
  ) async => const NetworkServerCapabilities(
    serverType: 'SMB',
    playlists: NetworkCapabilityState.unsupported,
    editablePlaylists: NetworkCapabilityState.unsupported,
    favorites: NetworkCapabilityState.unsupported,
    playbackReporting: NetworkCapabilityState.unsupported,
    rangeRequests: NetworkCapabilityState.supported,
    metadataExtraction: NetworkCapabilityState.supported,
    differentialSync: NetworkCapabilityState.unsupported,
  );

  @override
  Future<bool> ping(NetworkServerEntity server) async {
    _lastPingError = null;
    final clock = Stopwatch()..start();
    try {
      final s = _parseServer(server);
      await _connectionTest(
        host: s.host,
        port: s.port,
        share: s.share,
        user: server.username ?? '',
        pass: await _password(server),
        rootPath: s.rootPath,
      );
      AppLog.instance.add(
        'SMB stage=root result=ok elapsed_ms=${clock.elapsedMilliseconds}',
      );
      return true;
    } catch (e) {
      _lastPingError = e is _SmbUrlException ? e.message : describePingError(e);
      final failure = e is FormatException
          ? const SmbFailure('url', 'protocol')
          : SmbFailure.from(e, stage: 'connect');
      AppLog.instance.add(
        '$failure result=failed elapsed_ms=${clock.elapsedMilliseconds}',
      );
      return false;
    }
  }

  @override
  Future<NetworkConnectionResult> diagnoseConnection(
    NetworkServerEntity server,
  ) async {
    final clock = Stopwatch()..start();
    try {
      final s = _parseServer(server);
      await _connectionTest(
        host: s.host,
        port: s.port,
        share: s.share,
        user: server.username ?? '',
        pass: await _password(server),
        rootPath: s.rootPath,
      );
      return NetworkConnectionResult(
        checkedAt: DateTime.now(),
        elapsed: clock.elapsed,
      );
    } catch (e) {
      final detail = e is _SmbUrlException ? e.message : describePingError(e);
      if (e is _SmbUrlException || e is FormatException) {
        return NetworkConnectionResult(
          checkedAt: DateTime.now(),
          elapsed: clock.elapsed,
          failureCode: NetworkSyncFailureCode.invalidResponse,
          failedStage: NetworkConnectionStage.endpoint,
          detail: detail,
        );
      }
      if (e is NetworkCredentialException) {
        return connectionFailureFrom(
          e,
          clock: clock,
          stage: NetworkConnectionStage.authenticating,
          detail: detail,
        );
      }
      return connectionFailureFrom(
        SmbFailure.from(e, stage: 'connect'),
        clock: clock,
        stage: NetworkConnectionStage.connecting,
        detail: detail,
      );
    }
  }

  /// Turn a native error into safe, actionable guidance (never raw text).
  static String describePingError(Object error) {
    if (error is NetworkCredentialException) return error.message;
    final raw = error.toString();
    final lower = raw.toLowerCase();
    if (lower.contains('authentication failed') ||
        lower.contains('logon_failure')) {
      return l10n.smbAuthFailed;
    }
    if (lower.contains('bad_network_name') ||
        lower.contains('name_not_found')) {
      return l10n.smbShareNotFound;
    }
    if (lower.contains('access_denied') || lower.contains('access denied')) {
      return l10n.smbAccessDenied;
    }
    if (lower.contains('lookup') ||
        lower.contains('resolve') ||
        lower.contains('name or service not known')) {
      return l10n.smbHostNotResolved;
    }
    if (lower.contains('timed out')) {
      return l10n.smbTimedOut;
    }
    if (lower.contains('connection refused')) {
      return l10n.smbConnectionRefused;
    }
    if (lower.contains('could not connect') ||
        lower.contains('unreachable') ||
        lower.contains('no route')) {
      return l10n.smbCouldNotReach;
    }
    if (lower.contains('server stopped answering') ||
        lower.contains('unresponsive')) {
      return l10n.smbServerUnresponsive;
    }
    return SmbFailure.from(error, stage: 'connect').message;
  }

  // --- Cover art + stream -------------------------------------------------

  @override
  Future<List<int>> getCoverArt(
    NetworkServerEntity server,
    String marker,
  ) async {
    final path = utf8.decode(base64Decode(marker));
    final s = _parseServer(server);
    return await smbReadFile(
      host: s.host,
      port: s.port,
      share: s.share,
      path: path,
      user: server.username ?? '',
      pass: await _password(server),
    );
  }

  /// Positioned read for bounded remote metadata extraction.
  Future<List<int>> readRange(
    NetworkServerEntity server,
    String remoteId, {
    int offset = 0,
    int length = 512 * 1024,
  }) async {
    if (offset < 0 || length <= 0) return const [];
    final s = _parseServer(server);
    final bytes = await smbReadRange(
      host: s.host,
      port: s.port,
      share: s.share,
      path: remoteId,
      user: server.username ?? '',
      pass: await _password(server),
      offset: BigInt.from(offset),
      length: BigInt.from(length),
    );
    return bytes;
  }

  @override
  Future<String> stream(
    NetworkServerEntity server,
    String remoteId, {
    String? extension,
    void Function(double progress)? onProgress,
    NetworkTransferCancelToken? cancelToken,
    bool durable = false,
  }) {
    // Playback, prefetch, gapless preparation, and permanent downloads share
    // the same coordinator writer.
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
      start: (jobToken, report) =>
          _download(server, remoteId, extension, jobToken, report),
    );
  }

  Future<String> _download(
    NetworkServerEntity server,
    String remoteId,
    String? extension,
    NetworkTransferCancelToken cancelToken,
    void Function(NetworkTransferProgress progress) report,
  ) async {
    // Old versions wrote interrupted transfers to the final filename. A new
    // SMB-only key bypasses those entries without wiping other protocols/data.
    final cacheId = 'smb-v2:$remoteId';
    // Callers may omit the extension (prefetch) or pass a different case.
    // Derive it from the remote name so every caller resolves the same file.
    final cacheExtension = _cacheExtension(extension, remoteId);
    String? destPath;
    final clock = Stopwatch()..start();
    var received = 0;
    var total = 0;
    try {
      final cached = await _cache.getPath(
        server.id,
        cacheId,
        extension: cacheExtension,
      );
      if (cached != null) return cached;
      final s = _parseServer(server);
      destPath = await _cache.pathFor(
        server.id,
        cacheId,
        extension: cacheExtension,
      );
      var complete = false;
      await for (final p in _downloader(
        host: s.host,
        port: s.port,
        share: s.share,
        path: remoteId,
        user: server.username ?? '',
        pass: await _password(server),
        destPath: destPath,
      )) {
        received = p.received.toInt();
        total = p.total.toInt();
        if (complete || received < 0 || received > total) {
          throw const SmbFailure('download', 'incomplete');
        }
        cancelToken.throwIfCancelled();
        complete = p.isComplete && received == total && total > 0;
        if (total > 0) {
          report(
            NetworkTransferProgress(receivedBytes: received, totalBytes: total),
          );
        }
      }
      cancelToken.throwIfCancelled();
      if (!complete || await File(destPath).length() != total) {
        throw const SmbFailure('download', 'incomplete');
      }
      // The download is already complete and playable. Cache accounting is
      // best-effort: a failure to evict old entries must not turn a successful
      // transfer into a failed playback.
      try {
        await _cache.completeDownload(destPath);
      } catch (_) {
        AppLog.instance.add('SMB stage=cache code=storage result=failed');
      }
      AppLog.instance.add(
        'SMB stage=download result=ok received=$received total=$total elapsed_ms=${clock.elapsedMilliseconds}',
      );
      return destPath;
    } catch (e) {
      if (destPath != null) {
        try {
          final file = File(destPath);
          if (await file.exists()) await file.delete();
        } on FileSystemException {
          /* Best effort: native staging already isolates partials. */
        }
      }
      if (e is NetworkCredentialException) rethrow;
      final failure = e is FileSystemException
          ? const SmbFailure('cache', 'storage')
          : SmbFailure.from(e);
      AppLog.instance.add(
        '$failure result=failed received=$received total=$total elapsed_ms=${clock.elapsedMilliseconds}',
      );
      throw failure;
    }
  }

  @override
  Future<({String url, Map<String, String> headers})?> streamDescriptor(
    NetworkServerEntity server,
    String remoteId, {
    String? extension,
  }) async => null;

  // --- Library walk -------------------------------------------------------

  @override
  Stream<ScanProgress> syncLibrary(
    NetworkServerEntity server, {
    NetworkSyncContext? context,
  }) async* {
    final ctx = _resolveContext(server, context);
    _parseServer(server);
    final user = server.username ?? '';
    final pass = await _password(server);
    await ctx.checkCancelled();
    ctx.reportProgress(
      const NetworkSyncProgressUpdate(stage: NetworkSyncStage.fetchingTracks),
    );

    // Remember the sizes of already-listed rows so a replaced file invalidates
    // its cached bytes as well as its metadata. SMB listings expose size only.
    final previousSizes = <String, int>{};
    for (final song in await _repo.getSongsByRemoteServer(server.id)) {
      final remoteId = song.remoteId;
      final size = song.fileSize;
      if (remoteId != null && size != null) previousSizes[remoteId] = size;
    }

    final parsedServer = _parseServer(server);
    final selectedRoots = ctx.selectedRootIds;
    final scopeRoots = <({String? rootId, String rootPath})>[
      if (selectedRoots == null || selectedRoots.isEmpty)
        (rootId: null, rootPath: parsedServer.rootPath)
      else
        for (final root in selectedRoots.toList()..sort())
          (
            rootId: root,
            rootPath: _joinSharePath(
              parsedServer.rootPath,
              _normalizeBrowsePath(root).replaceAll(RegExp(r'^/+'), ''),
            ),
          ),
    ];
    var totalEntries = 0;
    var songsFound = 0;
    var completedDirs = 0;
    var skippedCount = 0;
    String? streamFailureCode;
    var allRootsDone = true;

    for (final scopeRoot in scopeRoots) {
      final pendingByDir = <String, List<SmbEntry>>{};
      var rootEntries = 0;
      var sawDone = false;
      try {
        await for (final event in _lister(
          host: parsedServer.host,
          port: parsedServer.port,
          share: parsedServer.share,
          user: user,
          pass: pass,
          rootPath: scopeRoot.rootPath,
        )) {
          await ctx.checkCancelled();
          switch (event.eventKind) {
            case 'entry':
              rootEntries++;
              if (!event.isDir) {
                final parent = _parentDir(event.path);
                (pendingByDir[parent] ??= <SmbEntry>[]).add(event);
              }
            case 'directoryComplete':
              final dirPath = event.path;
              final entries =
                  pendingByDir.remove(dirPath) ?? const <SmbEntry>[];
              final added = await _writeSmbDirectory(
                server: server,
                dirPath: dirPath,
                entries: entries,
                ctx: ctx,
                previousSizes: previousSizes,
                rootId: scopeRoot.rootId,
              );
              songsFound += added;
              completedDirs++;
              ctx.reportProgress(
                NetworkSyncProgressUpdate(
                  stage: NetworkSyncStage.fetchingTracks,
                  currentItem: _lastPathSegment(dirPath),
                  songsFoundDelta: added,
                  itemsProcessedDelta: entries.length,
                  totalItems: totalEntries + rootEntries,
                ),
              );
              yield ScanProgress(
                songsFound: songsFound,
                totalFiles: totalEntries + rootEntries,
                filesProcessed: completedDirs,
                currentFile: _lastPathSegment(dirPath),
                phase: 'Syncing ${server.label}',
              );
            case 'skipped':
              skippedCount++;
              ctx.markIncomplete(
                const NetworkSyncFailure(
                  NetworkSyncFailureCode.incompleteTraversal,
                ),
              );
            case 'done':
              sawDone = true;
              final skippedFromDone = event.size.toInt();
              if (skippedFromDone > 0) {
                skippedCount = skippedFromDone;
                ctx.markIncomplete(
                  const NetworkSyncFailure(
                    NetworkSyncFailureCode.incompleteTraversal,
                  ),
                );
              }
            default:
              rootEntries++;
              if (!event.isDir) {
                final parent = _parentDir(event.path);
                (pendingByDir[parent] ??= <SmbEntry>[]).add(event);
              }
          }
        }
      } on NetworkSyncCancelledException {
        rethrow;
      } catch (e) {
        final failure = classifyNetworkSyncFailure(e, protocol: protocol);
        streamFailureCode = failure.code.name;
        ctx.markIncomplete(failure);
        AppLog.instance.add(
          'SMB stage=root result=partial skipped=$skippedCount code=$streamFailureCode',
        );
      }
      totalEntries += rootEntries;
      if (!sawDone) allRootsDone = false;
      if (!sawDone && !ctx.incomplete) {
        ctx.markIncomplete(
          const NetworkSyncFailure(NetworkSyncFailureCode.incompleteTraversal),
        );
      }
    }

    await ctx.checkCancelled();
    await ctx.flushSongs();
    if (!allRootsDone && !ctx.incomplete) {
      ctx.markIncomplete(
        const NetworkSyncFailure(NetworkSyncFailureCode.incompleteTraversal),
      );
    }
    if (skippedCount > 0) {
      AppLog.instance.add(
        'SMB stage=root result=partial skipped=$skippedCount',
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
      totalFiles: totalEntries,
      filesProcessed: completedDirs,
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
    final s = _parseServer(server);
    final user = server.username ?? '';
    final pass = await _password(server);
    final rel = _normalizeBrowsePath(parentId);
    final sharePath = _joinSharePath(s.rootPath, rel);
    final entries = await _directoryLister(
      host: s.host,
      port: s.port,
      share: s.share,
      path: sharePath,
      user: user,
      pass: pass,
    );
    final offset = int.tryParse(cursor ?? '') ?? 0;
    final sorted = [...entries]
      ..sort((a, b) {
        if (a.isDir != b.isDir) return a.isDir ? -1 : 1;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    final page = sorted.skip(offset).take(limit).toList();
    final items = page.map((entry) {
      final childRel = rel == '/' ? '/${entry.name}' : '$rel/${entry.name}';
      if (entry.isDir) {
        return NetworkBrowseItem(
          id: childRel,
          name: entry.name,
          type: NetworkBrowseItemType.folder,
          canBrowse: true,
          selectableRootId: childRel,
        );
      }
      return NetworkBrowseItem(
        id: childRel,
        name: entry.name,
        type: NetworkBrowseItemType.track,
      );
    }).toList();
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
        .where((s) => s.isNotEmpty && s != '.' && s != '..')
        .toList();
    return parts.isEmpty ? '/' : '/${parts.join('/')}';
  }

  String _joinSharePath(String rootPath, String browsePath) {
    final base = rootPath.replaceAll(RegExp(r'^/+|/+$'), '');
    final rel = browsePath.replaceAll(RegExp(r'^/+|/+$'), '');
    if (base.isEmpty) return rel;
    if (rel.isEmpty) return base;
    return '$base/$rel';
  }

  Future<int> _writeSmbDirectory({
    required NetworkServerEntity server,
    required String dirPath,
    required List<SmbEntry> entries,
    required NetworkSyncContext ctx,
    required Map<String, int> previousSizes,
    String? rootId,
  }) async {
    if (entries.isEmpty) return 0;
    String? coverPath;
    final songEntries = <SmbEntry>[];
    for (final e in entries) {
      if (_isCoverName(e.name)) {
        coverPath ??= e.path;
      } else if (_isAudio(e.name)) {
        songEntries.add(e);
      }
    }
    if (songEntries.isEmpty) return 0;

    final album = _lastPathSegment(dirPath);
    final artist = _grandparentSegment(dirPath);
    final observations = <NetworkSongObservation>[];
    for (final e in songEntries) {
      final size = e.size.toInt();
      final previous = previousSizes[e.path];
      if (previous != null && previous != size) {
        try {
          await _cache.remove(server.id, 'smb-v2:${e.path}');
        } catch (_) {
          AppLog.instance.add('SMB stage=cache code=storage result=failed');
        }
      }
      observations.add(
        NetworkSongObservation(
          entity: _songEntity(
            server: server,
            entry: e,
            remoteId: e.path,
            album: album,
            artist: artist,
            coverPath: coverPath,
          ),
          revision: 'size:$size:mtime:${e.modifiedMs ?? ''}',
          rootId: rootId,
        ),
      );
    }
    await ctx.writeSongs(observations);
    return observations.length;
  }

  SongEntity _songEntity({
    required NetworkServerEntity server,
    required SmbEntry entry,
    required String remoteId,
    required String album,
    required String artist,
    required String? coverPath,
  }) {
    final fileName = entry.name;
    final dot = fileName.lastIndexOf('.');
    final baseName = dot > 0 ? fileName.substring(0, dot) : fileName;
    final ext = dot > 0 ? fileName.substring(dot + 1).toLowerCase() : null;
    return SongEntity()
      ..filePath = '${NetworkProtocol.smb}://${server.id}/$remoteId'
      ..title = baseName.replaceAll(RegExp(r'^\d+[.\-\s]+'), '')
      ..artist = artist
      ..album = album.isEmpty ? null : album
      ..fileSize = entry.size.toInt()
      ..fileType = ext
      ..albumArtPath = coverPath != null
          ? '$coverScheme${base64Encode(utf8.encode(coverPath))}'
          : null
      ..sourceType = NetworkProtocol.smb
      ..remoteId = remoteId
      ..remoteServerId = server.id
      ..metadataComplete = true
      ..dateAdded = DateTime.now()
      ..lastModified = DateTime.now();
  }

  String _parentDir(String path) {
    final slash = path.lastIndexOf('/');
    return slash >= 0 ? path.substring(0, slash) : '';
  }

  bool _isAudio(String name) {
    final ext = _extension(name);
    return ext != null && _audioExtensions.contains(ext);
  }

  bool _isCoverName(String name) {
    final ext = _extension(name);
    if (ext == null || !_imageExtensions.contains(ext)) return false;
    final dot = name.lastIndexOf('.');
    final stem = dot > 0
        ? name.substring(0, dot).toLowerCase()
        : name.toLowerCase();
    return _coverNames.any((c) => stem == c || stem.startsWith('$c.'));
  }

  String? _extension(String name) {
    final dot = name.lastIndexOf('.');
    if (dot <= 0 || dot == name.length - 1) return null;
    return name.substring(dot + 1).toLowerCase();
  }

  /// Prefer the caller's extension, but normalize it and fall back to the
  /// remote filename. This keeps `.bin` out of the cache when a caller omits
  /// the hint, and lets callers that pass `FLAC` share the file cached as
  /// `flac` instead of downloading it twice.
  String? _cacheExtension(String? extension, String remoteId) {
    String? clean(String? value) {
      var candidate = value?.trim().toLowerCase();
      if (candidate == null) return null;
      candidate = candidate.replaceFirst(RegExp(r'^\.+'), '');
      if (candidate.isEmpty ||
          candidate == 'unknown' ||
          !RegExp(r'^[a-z0-9]+$').hasMatch(candidate)) {
        return null;
      }
      return candidate;
    }

    final provided = clean(extension);
    if (provided != null) return provided;
    final slash = remoteId.lastIndexOf('/');
    final name = slash >= 0 ? remoteId.substring(slash + 1) : remoteId;
    return clean(_extension(name));
  }

  String _lastPathSegment(String path) {
    var p = path;
    while (p.endsWith('/') && p.length > 1) {
      p = p.substring(0, p.length - 1);
    }
    final slash = p.lastIndexOf('/');
    return slash >= 0 ? p.substring(slash + 1) : p;
  }

  String _grandparentSegment(String path) {
    var p = path;
    while (p.endsWith('/') && p.length > 1) {
      p = p.substring(0, p.length - 1);
    }
    final slash = p.lastIndexOf('/');
    if (slash <= 0) return 'Unknown';
    final parent = p.substring(0, slash);
    final artist = _lastPathSegment(parent);
    return artist.isEmpty ? 'Unknown' : artist;
  }
}

/// Only constructed with fixed localized copy, never with parser/native text.
class _SmbUrlException extends FormatException {
  _SmbUrlException(super.message);
}
