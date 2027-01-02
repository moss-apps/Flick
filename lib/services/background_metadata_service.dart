import 'dart:async';
import 'library_scanner_service.dart';
import 'music_folder_service.dart';
import '../core/constants/metadata_inspection.dart';
import 'scanner/extraction_scheduler.dart';
import 'scanner/metadata_merge_policy.dart';
import 'scanner/metadata_planner.dart';
import 'scanner/scheduled_metadata_probe.dart';
import '../data/repositories/song_repository.dart';
import '../data/entities/song_entity.dart';
import 'uac2_preferences_service.dart';
import 'package:flick/core/utils/dev_log.dart';

class BackgroundMetadataService {
  final MusicFolderService _musicFolderService;
  final SongRepository _songRepository;
  final DateTime Function() _now;
  final ExtractionScheduler _scheduler;
  late final ScheduledMetadataProbe _metadataProbe = ScheduledMetadataProbe(
    folderService: _musicFolderService,
    scheduler: _scheduler,
  );

  bool _isRunning = false;
  Timer? _timer;
  Timer? _artistTagRefresh;
  bool _refreshingArtistTags = false;
  ExtractionCancellationToken? _activeToken;
  ExtractionCancellationToken? _artistRefreshToken;

  BackgroundMetadataService({
    MusicFolderService? musicFolderService,
    SongRepository? songRepository,
    DateTime Function()? now,
    ExtractionScheduler? scheduler,
  }) : _musicFolderService = musicFolderService ?? MusicFolderService(),
       _songRepository = songRepository ?? SongRepository(),
       _now = now ?? DateTime.now,
       _scheduler = scheduler ?? ExtractionScheduler.instance;

  void startPeriodicExtraction({
    Duration interval = const Duration(minutes: 5),
  }) {
    stop();
    _timer = Timer.periodic(interval, (_) => extractPendingMetadata());

    // Walk existing DB rows in small batches. This does not enumerate folders
    // or stage audio in the playback cache just to rebuild artist groups.
    var afterId = 0;
    _artistTagRefresh = Timer.periodic(const Duration(seconds: 10), (
      timer,
    ) async {
      if (_isRunning || _refreshingArtistTags) return;
      _refreshingArtistTags = true;
      final token = ExtractionCancellationToken();
      _artistRefreshToken = token;
      try {
        afterId = await _refreshArtistTagBatch(afterId, timer, token);
      } on ExtractionCancelledException {
        // Cancelled by stop(); no failure bookkeeping.
      } catch (error) {
        devLog('[BackgroundMetadata] Artist tag refresh failed: $error');
        timer.cancel();
      } finally {
        if (identical(_artistRefreshToken, token)) {
          _artistRefreshToken = null;
        }
        _refreshingArtistTags = false;
      }
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _artistTagRefresh?.cancel();
    _artistTagRefresh = null;
    _activeToken?.cancel();
    _artistRefreshToken?.cancel();
  }

  Future<int> _refreshArtistTagBatch(
    int afterId,
    Timer timer,
    ExtractionCancellationToken token,
  ) async {
    final songs = await _songRepository.getSongsMissingNativeArtistTags(
      afterId: afterId,
      limit: 24,
    );
    if (songs.isEmpty) {
      timer.cancel();
      return afterId;
    }

    final results = <({SongEntity song, List<String> artists})>[];
    for (final song in songs) {
      if (!timer.isActive || token.isCancelled) break;
      final fileType = song.fileType ?? '';
      if (!LibraryScannerService.supportsNativeArtistTags(fileType)) continue;
      final metadata = await LibraryScannerService.extractRustMetadataForUri(
        song.filePath,
        folderService: _musicFolderService,
        allowStaging: () => false,
        scheduler: _scheduler,
        token: token,
        priority: ExtractionPriority.enrichment,
      );
      if (token.isCancelled) break;
      if (metadata != null) {
        results.add((song: song, artists: metadata.artists));
      }
    }
    if (timer.isActive && !token.isCancelled) {
      await _songRepository.saveRefreshedNativeArtistTags(results);
    }
    return songs.last.id;
  }

  void _logTiming(String label, Duration elapsed) {
    if (!Uac2PreferencesService.isDeveloperModeEnabledSync) return;
    devLog('[BackgroundMetadata] $label: ${elapsed.inMilliseconds}ms');
  }

  String _lookupUri(SongEntity song) {
    final mediaStoreUri = song.mediaStoreUri;
    if (mediaStoreUri != null &&
        mediaStoreUri.isNotEmpty &&
        mediaStoreUri.startsWith('content://')) {
      return mediaStoreUri;
    }
    return song.filePath;
  }

  String? _rawPathForSong(SongEntity song) {
    return LibraryScannerService.rawPathFromFileUri(song.filePath) ??
        LibraryScannerService.rawPathFromSafUri(song.filePath) ??
        (song.filePath.startsWith('/') ? song.filePath : null);
  }

  bool _needsRustFallback(
    SongEntity song,
    AudioFileInfo? meta,
    MetadataPlan plan,
  ) {
    if (meta == null || !meta.metadataRead) return true;
    if (plan.requestsGroup(MetadataInspectionGroup.technical) &&
        !MetadataPlanner.isTechnicalMetadataSufficient(
          meta,
          requireMetadataRead: true,
        )) {
      return true;
    }
    final extension = song.fileType ?? meta.extension;
    if (MetadataPlanner.isRustPreferredFormat(extension)) return true;
    if (plan.action == MetadataAction.fullExtraction) {
      if (meta.trackTotal == null || meta.discTotal == null) return true;
      if (meta.nativeArtists == null &&
          LibraryScannerService.supportsNativeArtistTags(extension)) {
        return true;
      }
    }
    return false;
  }

  Future<AudioFileInfo?> _extractRustFallback(
    SongEntity song,
    String lookupUri,
    AudioFileInfo? base, {
    required ExtractionCancellationToken token,
  }) async {
    final extension = song.fileType ?? '';
    final rust = await LibraryScannerService.extractRustMetadataForUri(
      lookupUri,
      folderService: _musicFolderService,
      rawPath: _rawPathForSong(song),
      extensionHint: extension,
      allowStaging: () => !token.isCancelled,
      scheduler: _scheduler,
      token: token,
      priority: ExtractionPriority.enrichment,
    );
    if (token.isCancelled) throw const ExtractionCancelledException();
    if (rust == null) return base;
    return LibraryScannerService.mergeRustMetadata(base, lookupUri, rust);
  }

  bool _applyResult({
    required SongEntity song,
    required AudioFileInfo? meta,
    required MetadataPlan plan,
    required DateTime now,
  }) {
    if (meta != null &&
        MetadataMergePolicy.applyExtraction(
          song: song,
          meta: meta,
          plan: plan,
          fingerprintUnchanged: true,
          now: now,
        )) {
      return true;
    }
    MetadataMergePolicy.markFailure(song: song, plan: plan, now: now);
    return false;
  }

  int get _metadataBatchSize {
    if (_scheduler.profile.lowRam) return 25;
    if (_scheduler.baseBudget <= 2) return 50;
    return 100;
  }

  Future<int> extractPendingMetadata() async {
    if (_isRunning) return 0;
    _isRunning = true;
    final token = ExtractionCancellationToken();
    _activeToken = token;

    try {
      final totalStopwatch = Stopwatch()..start();
      final batchSize = _metadataBatchSize;
      var afterId = 0;
      var totalUpdated = 0;
      var totalFailed = 0;
      var chunkIndex = 0;

      while (true) {
        if (token.isCancelled) break;
        final dbStopwatch = Stopwatch()..start();
        final batch = await _songRepository.getIncompleteMetadataSongsChunk(
          afterId: afterId,
          limit: batchSize,
        );
        if (token.isCancelled) break;
        _logTiming(
          'DB query incomplete page ${chunkIndex + 1} '
          '(${batch.length} songs)',
          dbStopwatch.elapsed,
        );
        if (batch.isEmpty) break;
        chunkIndex++;
        afterId = batch.last.id;

        final now = _now();
        final plans = <SongEntity, MetadataPlan>{};
        for (final song in batch) {
          final plan = MetadataPlanner.planForExisting(
            song,
            allowFailedRetry: true,
            now: now,
          );
          if (plan.needsExtraction) plans[song] = plan;
        }
        if (plans.isEmpty) continue;

        final contentAndroidSongs = <SongEntity>[];
        final contentUris = <String, bool>{}; // uri -> technicalOnly
        final directRustSongs = <SongEntity>[];
        for (final entry in plans.entries) {
          final song = entry.key;
          final uri = _lookupUri(song);
          if (uri.startsWith('content://') &&
              entry.value.engine == MetadataEngine.android) {
            contentAndroidSongs.add(song);
            final technicalOnly = entry.value.technicalOnly;
            contentUris[uri] = contentUris.containsKey(uri)
                ? contentUris[uri]! && technicalOnly
                : technicalOnly;
          } else {
            directRustSongs.add(song);
          }
        }

        final metaByUri = <String, AudioFileInfo>{};
        for (final technicalOnly in const [true, false]) {
          final uris = [
            for (final entry in contentUris.entries)
              if (entry.value == technicalOnly) entry.key,
          ];
          if (uris.isEmpty) continue;
          try {
            final chunkStopwatch = Stopwatch()..start();
            final metadataList = await _metadataProbe.fetch(
              uris,
              technicalOnly: technicalOnly,
              priority: ExtractionPriority.enrichment,
              token: token,
            );
            for (final meta in metadataList) {
              metaByUri[meta.uri] = meta;
            }
            _logTiming(
              'Android ${technicalOnly ? 'technical' : 'full'} fetch '
              '(${uris.length} URIs, ${metadataList.length} rows)',
              chunkStopwatch.elapsed,
            );
          } on ExtractionCancelledException {
            break;
          } catch (e) {
            if (token.isCancelled) break;
            devLog('BackgroundMetadataService batch failed: $e');
          }
          if (token.isCancelled) break;
        }
        if (token.isCancelled) break;

        final updateBatch = <SongEntity>[];
        var cancelledMidBatch = false;
        for (final song in contentAndroidSongs) {
          if (token.isCancelled) {
            cancelledMidBatch = true;
            break;
          }
          final plan = plans[song]!;
          final uri = _lookupUri(song);
          var meta = metaByUri[uri];
          if (_needsRustFallback(song, meta, plan)) {
            try {
              meta = await _extractRustFallback(
                song,
                uri,
                meta,
                token: token,
              );
            } on ExtractionCancelledException {
              cancelledMidBatch = true;
              break;
            }
          }
          if (token.isCancelled) {
            cancelledMidBatch = true;
            break;
          }
          final success = _applyResult(
            song: song,
            meta: meta,
            plan: plan,
            now: now,
          );
          if (success) {
            totalUpdated++;
          } else {
            totalFailed++;
          }
          updateBatch.add(song);
        }
        if (cancelledMidBatch) break;

        for (final song in directRustSongs) {
          if (token.isCancelled) {
            cancelledMidBatch = true;
            break;
          }
          final plan = plans[song]!;
          final uri = _lookupUri(song);
          AudioFileInfo? meta;
          try {
            meta = await _extractRustFallback(
              song,
              uri,
              null,
              token: token,
            );
          } on ExtractionCancelledException {
            cancelledMidBatch = true;
            break;
          }
          if (token.isCancelled) {
            cancelledMidBatch = true;
            break;
          }
          final success = _applyResult(
            song: song,
            meta: meta,
            plan: plan,
            now: now,
          );
          if (success) {
            totalUpdated++;
          } else {
            totalFailed++;
          }
          updateBatch.add(song);
        }
        if (cancelledMidBatch || token.isCancelled) break;

        if (updateBatch.isNotEmpty) {
          try {
            final chunkStopwatch = Stopwatch()..start();
            await _songRepository.upsertScannedSongs(updateBatch);
            _logTiming(
              'batch $chunkIndex (${batch.length} songs, '
              '${updateBatch.length} updated)',
              chunkStopwatch.elapsed,
            );
          } catch (e) {
            devLog('BackgroundMetadataService upsert failed: $e');
          }
        }
      }

      _logTiming(
        'extract pending metadata total '
        '($totalUpdated updated, $totalFailed failed)',
        totalStopwatch.elapsed,
      );

      return totalUpdated;
    } finally {
      if (identical(_activeToken, token)) {
        _activeToken = null;
      }
      _isRunning = false;
    }
  }
}
