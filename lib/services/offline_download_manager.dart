import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../data/database.dart';
import '../l10n/l10n.dart';
import '../models/song.dart';
import 'network_cache_service.dart';
import 'network_policy.dart';
import 'network_storage_preferences.dart';
import 'network_storage_service.dart';
import 'network_transfer_service.dart';
import 'offline_download_repository.dart';
import 'sources/network_source_service.dart';

class OfflineDownloadProgress {
  const OfflineDownloadProgress({
    required this.identityKey,
    required this.songId,
    required this.receivedBytes,
    required this.totalBytes,
    required this.status,
  });

  final String identityKey;
  final String songId;
  final int receivedBytes;
  final int totalBytes;
  final String status;

  double? get fraction =>
      totalBytes > 0 ? (receivedBytes / totalBytes).clamp(0.0, 1.0) : null;
}

/// In-app queue and transfer owner for permanent offline downloads.
///
/// Android background execution resumes this same coordinator through a
/// platform bridge; both paths share the persisted Isar jobs.
class OfflineDownloadManager extends ChangeNotifier {
  OfflineDownloadManager({
    OfflineDownloadRepository? repository,
    NetworkStorageService? storage,
    NetworkPolicy? policy,
    OfflineDownloadBackgroundBridge? background,
    NetworkSourceService Function(String protocol)? sourceServiceFor,
  }) : _repository = repository,
       _storage = storage ?? NetworkStorageService.instance,
       _policy = policy ?? NetworkPolicy(),
       _backgroundOverride = background,
       _sourceServiceFor = sourceServiceFor ?? networkSourceServiceFor;

  static final OfflineDownloadManager instance = OfflineDownloadManager();

  /// Broadcast after permanent files/jobs change so library watchers refresh
  /// the Downloaded source and availability indicators.
  static final StreamController<void> changes =
      StreamController<void>.broadcast();

  OfflineDownloadRepository? _repository;
  final NetworkStorageService _storage;
  final NetworkPolicy _policy;
  final OfflineDownloadBackgroundBridge? _backgroundOverride;
  final NetworkSourceService Function(String protocol) _sourceServiceFor;

  // In-memory cleanup does not need a Flutter platform channel.
  OfflineDownloadBackgroundBridge get _background =>
      _backgroundOverride ?? OfflineDownloadBackgroundBridge.instance;

  OfflineDownloadRepository get repository =>
      _repository ??= OfflineDownloadRepository();

  final List<OfflineDownloadJobEntity> _jobs = [];
  final Map<String, OfflineDownloadProgress> _progress = {};
  final Map<String, NetworkTransferCancelToken> _tokens = {};
  final Set<String> _preserveOnCancel = {};
  final Map<String, ({bool success, String title})> _runOutcomes = {};
  StreamSubscription<bool>? _connectivitySub;
  Future<void> _backgroundTail = Future<void>.value();

  bool _initialized = false;
  Future<void>? _initializing;
  int _pendingEnqueues = 0;
  bool _draining = false;
  bool _wakeAgain = false;
  bool _disposed = false;

  List<OfflineDownloadJobEntity> get jobs => List.unmodifiable(_jobs);
  Map<String, OfflineDownloadProgress> get progress =>
      Map.unmodifiable(_progress);

  OfflineDownloadProgress? progressForSong(String songId) {
    for (final entry in _progress.values) {
      if (entry.songId == songId) return entry;
    }
    return null;
  }

  bool hasActiveJobForSong(String songId) =>
      _progress.values.any((e) => e.songId == songId);

  Future<void> initialize() {
    if (_initialized) return Future.value();
    final inFlight = _initializing;
    if (inFlight != null) return inFlight;
    final future = _initialize();
    _initializing = future;
    return future.whenComplete(() {
      if (identical(_initializing, future)) _initializing = null;
    });
  }

  Future<void> _initialize() async {
    try {
      await NetworkStoragePreferences.load();
      final loaded = await repository.getJobs();
      _jobs
        ..clear()
        ..addAll(loaded);
      // Last process may have died mid-transfer. The atomic staging file is
      // discarded by the next download; completed files stay untouched.
      for (final job in _jobs) {
        if (job.status == 'running') {
          job
            ..status = 'queued'
            ..updatedAt = DateTime.now();
          await repository.updateJob(job);
        }
      }
      try {
        await _storage.refreshAvailability(repository);
      } catch (_) {
        // A removable card may be missing; rows stay marked unavailable until
        // the same volume returns.
      }
      _connectivitySub = _policy.changes.listen((unmetered) {
        if (unmetered) _resumeWaiting('waiting_wifi');
      });
      _initialized = true;
      _notify();
      unawaited(_schedule(drain: true));
    } catch (_) {
      // A broken storage preference must not prevent app startup.
    }
  }

  /// Re-check SD-card availability and wake jobs that were waiting for storage.
  Future<void> refreshStorage() async {
    await initialize();
    if (!_initialized) return;
    try {
      await _storage.refreshAvailability(repository);
    } catch (_) {
      return;
    }
    final waiting = _jobs
        .where((j) => j.status == 'waiting_sd' || j.status == 'waiting_storage')
        .toList();
    if (waiting.isEmpty) return;
    for (final job in waiting) {
      job.status = 'queued';
      await repository.updateJob(job);
    }
    await _reloadJobs();
    await _schedule(drain: true);
  }

  Future<void> _enqueue(Iterable<Song> songs, {String? ownerKey}) async {
    final eligible = songs.where(
      (song) =>
          song.remoteId?.isNotEmpty == true &&
          song.remoteServerId != null &&
          song.sourceType != null,
    );
    if (eligible.isEmpty) return;

    _pendingEnqueues++;
    try {
      await initialize();
      for (final song in eligible) {
        await repository.queueJob(
          song: song,
          serverId: song.remoteServerId!,
          protocol: song.sourceType!,
          ownerKey: ownerKey,
        );
      }
    } finally {
      try {
        // Make even a partially submitted batch visible to the drain.
        await _reloadJobs();
      } finally {
        _pendingEnqueues--;
      }
      await _schedule(drain: true);
    }
  }

  Future<void> enqueueTrack(Song song, {String? ownerKey}) =>
      _enqueue([song], ownerKey: ownerKey);

  Future<void> enqueueAlbum({
    required int serverId,
    required String albumName,
    required List<Song> songs,
  }) => _enqueue(
    songs.where((song) => song.remoteServerId == serverId),
    ownerKey: OfflineDownloadRepository.albumOwner(serverId, albumName),
  );

  Future<void> enqueuePlaylist({
    required String playlistId,
    required List<Song> songs,
  }) => _enqueue(
    songs.where((song) => song.isNetworkSource),
    ownerKey: OfflineDownloadRepository.playlistOwner(playlistId),
  );

  Future<void> removeOwner(String ownerKey) async {
    await initialize();
    final before = _jobs.map((job) => job.identityKey).toSet();
    await repository.removeOwner(ownerKey);
    final remaining = await repository.getJobs();
    final remainingKeys = remaining.map((job) => job.identityKey).toSet();
    for (final key in _tokens.keys.toList()) {
      if (!remainingKeys.contains(key)) {
        _tokens.remove(key)?.cancel();
      }
    }
    for (final key in before.difference(remainingKeys)) {
      _runOutcomes.remove(key);
    }
    await _reloadJobs();
    _notify();
    await _scheduleBackground();
  }

  Future<void> removeTrackDownload(Song song) async {
    final serverId = song.remoteServerId;
    final remoteId = song.remoteId;
    if (serverId == null || remoteId == null) return;
    await initialize();
    final key = OfflineDownloadRepository.familyKey(serverId, remoteId);
    _tokens.remove(key)?.cancel();
    _runOutcomes.remove(key);
    await repository.removeDownload(serverId, remoteId);
    await _reloadJobs();
    _notify();
    await _scheduleBackground();
  }

  Future<void> retry(String identityKey) async {
    final job = await repository.isar.offlineDownloadJobEntitys
        .getByIdentityKey(identityKey);
    if (job == null) return;
    _runOutcomes.remove(identityKey);
    job
      ..status = 'queued'
      ..failureCode = null
      ..attempts = 0;
    await repository.updateJob(job);
    await _reloadJobs();
    await _schedule(drain: true);
  }

  /// Cancel in-memory work before server rows/files are removed.
  void cancelServerTransfers(int serverId) {
    final removedKeys = _jobs
        .where((job) => job.serverId == serverId)
        .map((job) => job.identityKey)
        .toSet();
    for (final key in _tokens.keys.toList()) {
      final job = _jobs.where((j) => j.identityKey == key).firstOrNull;
      if (job?.serverId == serverId) {
        _tokens.remove(key)?.cancel();
      }
    }
    for (final key in removedKeys) {
      _runOutcomes.remove(key);
      _progress.remove(key);
    }
    _jobs.removeWhere((job) => job.serverId == serverId);
    _notify();
  }

  /// Drop in-memory rows after the server and its persisted jobs are gone so
  /// an in-progress drain cannot recreate or retry them.
  void forgetServer(int serverId) {
    final removedKeys = _jobs
        .where((job) => job.serverId == serverId)
        .map((job) => job.identityKey)
        .toSet();
    _jobs.removeWhere((job) => job.serverId == serverId);
    for (final key in removedKeys) {
      _tokens.remove(key)?.cancel();
      _progress.remove(key);
      _runOutcomes.remove(key);
    }
    changes.add(null);
    _notify();
  }

  Future<void> cancel(String identityKey) async {
    _tokens.remove(identityKey)?.cancel();
    _runOutcomes.remove(identityKey);
    await repository.deleteJob(identityKey);
    _progress.remove(identityKey);
    await _reloadJobs();
    _notify();
    await _scheduleBackground();
  }

  Future<void> clearFailed() async {
    for (final job in List.of(_jobs)) {
      if (job.status == 'failed' || job.status == 'paused') {
        _runOutcomes.remove(job.identityKey);
        await repository.deleteJob(job.identityKey);
      }
    }
    await _reloadJobs();
    _notify();
  }

  Future<void> _reloadJobs() async {
    final loaded = await repository.getJobs();
    _jobs
      ..clear()
      ..addAll(loaded);
    changes.add(null);
    _notify();
  }

  void _resumeWaiting(String status) {
    final changed = _jobs.where((j) => j.status == status).toList();
    for (final job in changed) {
      job.status = 'queued';
      unawaited(repository.updateJob(job));
    }
    if (changed.isNotEmpty) {
      _notify();
      unawaited(_schedule(drain: true));
    }
  }

  Future<void> _schedule({bool drain = false}) async {
    await _scheduleBackground();
    if (drain) unawaited(_drain());
  }

  Future<void> _drain() async {
    if (_draining || _disposed) return;
    _draining = true;
    try {
      while (!_disposed) {
        final next = _nextQueued();
        if (next == null) break;
        await _processJob(next);
      }
      _draining = false;
      if (_wakeAgain) {
        _wakeAgain = false;
        unawaited(_drain());
      }
    } finally {
      _draining = false;
    }
  }

  OfflineDownloadJobEntity? _nextQueued() {
    for (final job in _jobs) {
      if (job.status == 'queued' || job.status == 'running') return job;
    }
    return null;
  }

  Future<void> _processJob(OfflineDownloadJobEntity job) async {
    if (NetworkStoragePreferences.wifiOnlyDownloads) {
      final unmetered = await _policy.isUnmetered();
      if (!unmetered) {
        await _setStatus(job, 'waiting_wifi');
        return;
      }
    }
    final server = await Database.networkServers.get(job.serverId);
    if (server == null) {
      _tokens.remove(job.identityKey);
      _progress.remove(job.identityKey);
      await repository.deleteJob(job.identityKey);
      await _reloadJobs();
      await _scheduleBackground();
      return;
    }
    final volume = await _destinationVolume();
    if (volume == null) {
      if (NetworkStoragePreferences.preferredVolumeId != null) {
        await _setStatus(job, 'waiting_sd');
      } else {
        await _fail(job, 'storage_unavailable');
      }
      return;
    }
    final hasSpace = await _storage.hasSpaceFor(volume, job.totalBytes);
    if (!hasSpace) {
      await _setStatus(job, 'waiting_storage');
      return;
    }

    job
      ..status = 'running'
      ..receivedBytes = 0
      ..attempts = job.attempts + 1
      ..failureCode = null;
    await repository.updateJob(job);
    _setProgress(
      OfflineDownloadProgress(
        identityKey: job.identityKey,
        songId: job.songId,
        receivedBytes: 0,
        totalBytes: 0,
        status: 'running',
      ),
    );

    final token = NetworkTransferCancelToken();
    _tokens[job.identityKey] = token;
    var lastWrite = DateTime.fromMillisecondsSinceEpoch(0);
    var lastBridgeReport = DateTime.fromMillisecondsSinceEpoch(0);
    unawaited(_reportBackgroundProgress(job, 0, 0));
    try {
      final service = _sourceServiceFor(server.protocol);
      final cachePath = await service.stream(
        server,
        job.remoteId,
        extension: job.extension,
        cancelToken: token,
        durable: true,
        onProgress: (fraction) {
          final transfer = NetworkTransferCoordinator.instance.progressFor(
            server.id,
            job.remoteId,
          );
          // The coordinator's validation marker carries no measured bytes.
          if (transfer?.phase == NetworkTransferPhase.validating) return;
          final total = transfer?.totalBytes ?? job.totalBytes;
          final received = transfer != null
              ? transfer.receivedBytes
              : (total > 0 ? (total * fraction).round() : 0);
          job
            ..receivedBytes = received
            ..totalBytes = total > 0 ? total : job.totalBytes;
          _setProgress(
            OfflineDownloadProgress(
              identityKey: job.identityKey,
              songId: job.songId,
              receivedBytes: received,
              totalBytes: total,
              status: 'running',
            ),
          );
          final now = DateTime.now();
          if (now.difference(lastBridgeReport) >
              const Duration(milliseconds: 500)) {
            lastBridgeReport = now;
            unawaited(_reportBackgroundProgress(job, received, total));
          }
          if (now.difference(lastWrite) > const Duration(milliseconds: 500)) {
            lastWrite = now;
            unawaited(repository.updateJob(job));
          }
        },
      );
      token.throwIfCancelled();
      final sourceFile = File(cachePath);
      final size = await sourceFile.length();
      if (size <= 0) throw const NetworkTransferException('empty_body');
      if (!await _storage.hasSpaceFor(volume, size)) {
        _progress.remove(job.identityKey);
        _tokens.remove(job.identityKey);
        await _setStatus(job, 'waiting_storage');
        return;
      }
      final allocated = await _storage.allocatePath(
        volume: volume,
        serverId: server.id,
        remoteId: job.remoteId,
        extension: job.extension,
      );
      final finalFile = File(allocated.absolutePath);
      await finalFile.parent.create(recursive: true);
      final staging = File(
        p.join(
          finalFile.parent.path,
          '.${p.basename(finalFile.path)}.${DateTime.now().microsecondsSinceEpoch}.part',
        ),
      );
      final cacheLease = NetworkCacheService.retainPath(cachePath);
      try {
        final sink = staging.openWrite();
        try {
          await for (final chunk in sourceFile.openRead()) {
            token.throwIfCancelled();
            sink.add(chunk);
            await sink.flush();
          }
          await sink.flush();
        } finally {
          await sink.close();
        }
        token.throwIfCancelled();
        if (await staging.length() != size) {
          throw const NetworkTransferException('incomplete_copy');
        }
        try {
          await staging.rename(finalFile.path);
        } on FileSystemException {
          if (await finalFile.exists()) await finalFile.delete();
          await staging.rename(finalFile.path);
        }
      } finally {
        cacheLease.release();
        if (await staging.exists()) {
          try {
            await staging.delete();
          } catch (_) {}
        }
      }
      // The cache copy is only a transfer source once the permanent file is
      // published. Keep it if playback currently holds a lease.
      if (!NetworkCacheService.isPathRetained(cachePath)) {
        try {
          final cached = File(cachePath);
          if (await cached.exists()) await cached.delete();
        } catch (_) {}
      }
      // A server removed mid-transfer must not be resurrected by completion.
      if (await Database.networkServers.get(server.id) == null) {
        try {
          if (await finalFile.exists()) await finalFile.delete();
        } catch (_) {}
        await repository.deleteJob(job.identityKey);
        _progress.remove(job.identityKey);
        _tokens.remove(job.identityKey);
        _runOutcomes.remove(job.identityKey);
        await _reloadJobs();
        await _scheduleBackground();
        return;
      }
      String? revision;
      try {
        final entry = await repository.isar.networkSyncEntryEntitys
            .getByServerIdRemoteId(server.id, job.remoteId);
        revision = entry?.contentRevision;
      } catch (_) {}
      await repository.completeJob(
        job: job,
        localPath: finalFile.path,
        volumeId: volume.id,
        relativePath: allocated.relativePath,
        sizeBytes: size,
        extension: job.extension,
        downloadedRevision: revision,
      );
      _runOutcomes[job.identityKey] = (success: true, title: _jobTitle(job));
      _progress.remove(job.identityKey);
      _tokens.remove(job.identityKey);
      await _reloadJobs();
      await _scheduleBackground();
    } on NetworkTransferCancelled {
      final preserve = _preserveOnCancel.remove(job.identityKey);
      _tokens.remove(job.identityKey);
      _progress.remove(job.identityKey);
      _runOutcomes.remove(job.identityKey);
      if (preserve) {
        // Android stopped the background job (or interrupted the process).
        // Keep the durable job queued so the system or next app start resumes.
        job
          ..status = 'queued'
          ..receivedBytes = 0
          ..failureCode = null;
        await repository.updateJob(job);
        await _reloadJobs();
        _notify();
      } else {
        await repository.deleteJob(job.identityKey);
        await _reloadJobs();
        _notify();
      }
    } catch (e) {
      _tokens.remove(job.identityKey);
      _progress.remove(job.identityKey);
      // Server removal can race an unrelated socket failure: never rewrite a
      // failed job for a server that no longer exists.
      if (await Database.networkServers.get(job.serverId) == null) {
        _runOutcomes.remove(job.identityKey);
        await repository.deleteJob(job.identityKey);
        await _reloadJobs();
        await _scheduleBackground();
        return;
      }
      final preferredId = NetworkStoragePreferences.preferredVolumeId;
      if (e is FileSystemException &&
          preferredId != null &&
          await _storage.findById(preferredId) == null) {
        await _setStatus(job, 'waiting_sd');
        return;
      }
      await _fail(job, _failureCodeFor(e));
    }
  }

  Future<OfflineStorageVolume?> _destinationVolume() async {
    final preferredId = NetworkStoragePreferences.preferredVolumeId;
    if (preferredId != null) {
      return _storage.findById(preferredId);
    }
    return _storage.internalVolume();
  }

  Future<void> _fail(OfflineDownloadJobEntity job, String code) async {
    job
      ..status = 'failed'
      ..failureCode = code;
    await repository.updateJob(job);
    _runOutcomes[job.identityKey] = (success: false, title: _jobTitle(job));
    await _reloadJobs();
    await _scheduleBackground();
  }

  String _failureCodeFor(Object error) {
    if (error is FileSystemException) return 'storage';
    if (error is NetworkTransferException) return error.code;
    final text = error.toString();
    if (text.contains('password') || text.contains('credential')) {
      return 'auth';
    }
    if (text.contains('Socket') || text.contains('Timeout')) return 'network';
    return 'unknown';
  }

  Future<void> _setStatus(OfflineDownloadJobEntity job, String status) async {
    job.status = status;
    await repository.updateJob(job);
    await _reloadJobs();
    final statusText = switch (status) {
      'waiting_wifi' => l10n.waitingForWifi,
      'waiting_storage' => l10n.waitingForStorage,
      'waiting_sd' => l10n.waitingForSdCard,
      _ => l10n.downloadQueued,
    };
    unawaited(_reportBackgroundStatus(job, statusText));
    await _scheduleBackground();
  }

  void _setProgress(OfflineDownloadProgress value) {
    _progress[value.identityKey] = value;
    _notify();
  }

  String _jobTitle(OfflineDownloadJobEntity job) {
    try {
      final decoded = jsonDecode(job.metadataJson);
      if (decoded is Map) {
        final title = decoded['title']?.toString().trim();
        if (title != null && title.isNotEmpty) return title;
      }
    } catch (_) {}
    return l10n.downloadedMusic;
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024 * 1024) {
      return l10n.kb((bytes / 1024).toStringAsFixed(1));
    }
    if (bytes < 1024 * 1024 * 1024) {
      return l10n.mb((bytes / (1024 * 1024)).toStringAsFixed(1));
    }
    return l10n.gb((bytes / (1024 * 1024 * 1024)).toStringAsFixed(2));
  }

  String _progressText(int receivedBytes, int totalBytes) {
    if (totalBytes <= 0) return l10n.downloadInProgress;
    final received = receivedBytes.clamp(0, totalBytes);
    final percent = (received * 100) ~/ totalBytes;
    return '${l10n.downloadInProgress} · $percent% · '
        '${_formatBytes(received)} / ${_formatBytes(totalBytes)}';
  }

  Future<void> _reportBackgroundProgress(
    OfflineDownloadJobEntity job,
    int receivedBytes,
    int totalBytes,
  ) async {
    try {
      await _background.reportProgress(
        title: _jobTitle(job),
        text: _progressText(receivedBytes, totalBytes),
        receivedBytes: receivedBytes,
        totalBytes: totalBytes,
      );
    } catch (_) {}
  }

  Future<void> _reportBackgroundStatus(
    OfflineDownloadJobEntity job,
    String text,
  ) async {
    try {
      await _background.reportProgress(
        title: _jobTitle(job),
        text: text,
        receivedBytes: 0,
        totalBytes: 0,
      );
    } catch (_) {}
  }

  bool get _hasWork => _jobs.any(
    (j) =>
        j.status == 'queued' ||
        j.status == 'running' ||
        j.status == 'waiting_wifi' ||
        j.status == 'waiting_storage' ||
        j.status == 'waiting_sd',
  );

  Future<void> _scheduleBackground() {
    final next = _backgroundTail.then((_) => _syncBackground());
    _backgroundTail = next.catchError((_) {});
    return next;
  }

  Future<void> _syncBackground() async {
    if (_hasWork) {
      // Scheduling is best-effort: Android may defer or deny background work,
      // in which case the in-app queue remains authoritative.
      try {
        await _background.schedule(
          wifiOnly: NetworkStoragePreferences.wifiOnlyDownloads,
        );
      } catch (_) {}
      return;
    }
    if (_pendingEnqueues > 0) return;

    final outcomes = _runOutcomes.values.toList();
    _runOutcomes.clear();
    try {
      await _background.cancel();
    } catch (_) {}
    final completed = outcomes.where((outcome) => outcome.success).toList();
    if (completed.isEmpty) return;
    final failed = outcomes.length - completed.length;
    try {
      if (failed > 0) {
        await _background.notifyComplete(
          title: l10n.downloadsFinishedTitle,
          body: l10n.downloadsFinishedBody(completed.length, failed),
        );
      } else if (completed.length == 1) {
        await _background.notifyComplete(
          title: l10n.downloadCompleteTitle,
          body: l10n.downloadCompleteBody(completed.single.title),
        );
      } else {
        await _background.notifyComplete(
          title: l10n.downloadsCompleteTitle,
          body: l10n.downloadsCompleteBody(completed.length),
        );
      }
    } catch (_) {}
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Called by the Android background bridge while a job service is active.
  Future<void> runFromBackground() async {
    await initialize();
    await _reloadJobs();
    await _drain();
  }

  /// Stop active transfers without deleting durable queue jobs. Used when
  /// Android stops background execution and expects a retry later.
  void interruptActiveTransfers() {
    for (final entry in _tokens.entries) {
      _preserveOnCancel.add(entry.key);
      entry.value.cancel();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _connectivitySub?.cancel();
    super.dispose();
  }
}

/// Platform channel that asks Android to keep a download run alive.
class OfflineDownloadBackgroundBridge {
  OfflineDownloadBackgroundBridge._({
    MethodChannel? channel,
    void Function()? onStart,
    void Function()? onStop,
    void Function()? onInterrupt,
  }) : _channel =
           channel ??
           const MethodChannel('com.mossapps.flick/network_downloads') {
    if (onStart != null || onStop != null || onInterrupt != null) {
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'start') {
          onStart?.call();
          return true;
        }
        if (call.method == 'stop') {
          onStop?.call();
          return true;
        }
        if (call.method == 'interrupt') {
          onInterrupt?.call();
          return true;
        }
        return null;
      });
    }
  }

  static final OfflineDownloadBackgroundBridge instance =
      OfflineDownloadBackgroundBridge._(
        onStart: () =>
            unawaited(OfflineDownloadManager.instance.runFromBackground()),
        onStop: () => unawaited(
          OfflineDownloadBackgroundBridge.instance._stopFromSystem(),
        ),
        onInterrupt: () =>
            OfflineDownloadManager.instance.interruptActiveTransfers(),
      );

  final MethodChannel _channel;

  Future<void> _stopFromSystem() async {
    // Let active atomic staging cleanup run, then keep jobs resumable.
    for (final entry in OfflineDownloadManager.instance._tokens.values) {
      entry.cancel();
    }
  }

  Future<void> schedule({required bool wifiOnly}) async {
    try {
      await _channel.invokeMethod<void>('schedule', {'wifiOnly': wifiOnly});
    } on MissingPluginException {
      // Tests and non-Android builds have no background scheduler.
    } on PlatformException {
      // The app process still runs the queue while visible.
    }
  }

  Future<void> cancel() async {
    try {
      await _channel.invokeMethod<void>('cancel');
    } on MissingPluginException {
      // Ignore in tests.
    } on PlatformException {
      // Ignore platform scheduling failures.
    }
  }

  Future<void> reportProgress({
    required String title,
    required String text,
    required int receivedBytes,
    required int totalBytes,
  }) async {
    try {
      await _channel.invokeMethod<void>('progress', {
        'title': title,
        'text': text,
        'receivedBytes': receivedBytes,
        'totalBytes': totalBytes,
      });
    } on MissingPluginException {
      // Ignore in tests.
    } on PlatformException {
      // Notification updates are best-effort.
    }
  }

  Future<void> notifyComplete({
    required String title,
    required String body,
  }) async {
    try {
      await _channel.invokeMethod<void>('complete', {
        'title': title,
        'body': body,
      });
    } on MissingPluginException {
      // Ignore in tests.
    } on PlatformException {
      // Notification updates are best-effort.
    }
  }
}
