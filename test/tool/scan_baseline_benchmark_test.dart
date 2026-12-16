import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:flick/data/entities/song_entity.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/providers/songs_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

import '../fixtures/synthetic_scan_library.dart';
import '../services/isar_core_test_helper.dart';

int _currentRss() {
  try {
    return ProcessInfo.currentRss;
  } catch (_) {
    return 0;
  }
}

int _maxRss() {
  try {
    return ProcessInfo.maxRss;
  } catch (_) {
    return 0;
  }
}

double _ms(Duration elapsed) => elapsed.inMicroseconds / 1000.0;

double _medianMs(List<Duration> durations) {
  final sorted = durations.map(_ms).toList()..sort();
  return sorted[sorted.length ~/ 2];
}

double _minMs(List<Duration> durations) =>
    durations.map(_ms).reduce((a, b) => a < b ? a : b);

double _maxMs(List<Duration> durations) =>
    durations.map(_ms).reduce((a, b) => a > b ? a : b);

String? _skipReason(String? library) {
  if (library == null) return 'Isar native test library unavailable';
  if (Platform.environment['FLICK_SCAN_BENCH_SCALES'] == null) {
    return 'Set FLICK_SCAN_BENCH_SCALES (for example 1000,10000,25000,53000,100000)';
  }
  return null;
}

void main() {
  final library = findIsarCoreLibrary();
  final skipReason = _skipReason(library);

  test(
    'synthetic Isar scan baseline',
    () async {
      Isar.initializeIsarCore(libraries: {Abi.current(): library!});
      final scales = Platform.environment['FLICK_SCAN_BENCH_SCALES']!
          .split(',')
          .map((value) => int.tryParse(value.trim()))
          .whereType<int>()
          .where((value) => value > 0)
          .toList();
      expect(scales, isNotEmpty, reason: 'No valid benchmark scales');

      final results = <Map<String, Object?>>[];
      for (final scale in scales) {
        final result = await _runScale(scale);
        results.add(result);
        // Emitted as one parseable line per scale so CI logs stay simple.
        stdout.writeln('SCAN_BENCH_JSON ${jsonEncode(result)}');
      }

      final outPath = Platform.environment['FLICK_SCAN_BENCH_OUT'];
      if (outPath != null && outPath.isNotEmpty) {
        File(outPath).writeAsStringSync(jsonEncode(results), flush: true);
      }
    },
    timeout: const Timeout(Duration(hours: 2)),
    skip: skipReason,
  );
}

Future<Map<String, Object?>> _runScale(int scale) async {
  final seedDir = await Directory.systemTemp.createTemp(
    'flick_scan_bench_seed',
  );
  final freshDir = await Directory.systemTemp.createTemp(
    'flick_scan_bench_fresh',
  );
  Isar? seedIsar;
  Isar? freshIsar;
  try {
    final library = buildSyntheticScanLibrary(trackCount: scale);
    final folderUri = library.folderUri;
    final rssAtStart = _currentRss();
    seedIsar = await Isar.open(
      [SongEntitySchema],
      directory: seedDir.path,
      name: 'scan_bench_seed_$scale',
    );

    final seedStopwatch = Stopwatch()..start();
    const seedChunkSize = 2000;
    for (
      var offset = 0;
      offset < library.tracks.length;
      offset += seedChunkSize
    ) {
      final end = (offset + seedChunkSize).clamp(0, library.tracks.length);
      final chunk = library.tracks.sublist(offset, end);
      await seedIsar.writeTxn(() => seedIsar!.songEntitys.putAll(chunk));
    }
    seedStopwatch.stop();
    final rssAfterSeed = _currentRss();

    final repository = SongRepository(isar: seedIsar);
    final loadStopwatch = Stopwatch()..start();
    final loaded = await repository.getSongEntitiesByFolder(folderUri);
    loadStopwatch.stop();
    final rssAfterLoad = _currentRss();
    expect(loaded.length, scale);

    // Full library-list snapshot cost, measured separately so watcher/UI
    // scaling can be compared across 1k/10k/25k/53k/100k libraries.
    final fullRefreshStopwatch = Stopwatch()..start();
    final allSongs = await repository.getAllSongs();
    fullRefreshStopwatch.stop();
    final sortedStateStopwatch = Stopwatch()..start();
    final sortedState = SongsState(
      songs: allSongs,
      sortOption: SongSortOption.album,
    );
    sortedStateStopwatch.stop();
    expect(allSongs.length, scale);
    expect(sortedState.sortedSongs.length, scale);

    final warmLoadDurations = <Duration>[];
    for (var i = 0; i < 3; i++) {
      final warmLoadStopwatch = Stopwatch()..start();
      final warmLoaded = await repository.getSongEntitiesByFolder(folderUri);
      warmLoadStopwatch.stop();
      expect(warmLoaded.length, scale);
      warmLoadDurations.add(warmLoadStopwatch.elapsed);
    }

    // Small delta: modify up to 100 existing rows and insert up to 100 new rows
    // through the scanner's existing batch upsert path. Repeat to reduce JIT
    // noise and report the median.
    const deltaRuns = 5;
    const deltaNewTracks = 100;
    final deltaExistingCount = loaded.length < 100 ? loaded.length : 100;
    final deltaExisting = loaded.take(deltaExistingCount).toList();
    final deltaDurations = <Duration>[];
    var deltaCount = scale;
    for (var run = 0; run < deltaRuns; run++) {
      for (final entity in deltaExisting) {
        entity.title = 'Synthetic Track ${entity.id} delta $run';
        entity.lastModified = DateTime.utc(
          2026,
          1,
          1,
        ).add(Duration(minutes: run));
      }
      final deltaNew = buildSyntheticScanLibrary(
        trackCount: deltaNewTracks,
        folderUri: folderUri,
        rootPath: '/storage/emulated/0/Music/_delta_${scale}_$run',
      ).tracks;
      final deltaStopwatch = Stopwatch()..start();
      await repository.upsertSongs([...deltaExisting, ...deltaNew]);
      deltaStopwatch.stop();
      deltaDurations.add(deltaStopwatch.elapsed);
      deltaCount = (await repository.getSongEntitiesByFolder(folderUri)).length;
      expect(deltaCount, scale + deltaNewTracks * (run + 1));
    }
    final rssAfterDelta = _currentRss();

    // Fresh ingestion with the scanner's current 100-track metadata batch size.
    freshIsar = await Isar.open(
      [SongEntitySchema],
      directory: freshDir.path,
      name: 'scan_bench_fresh_$scale',
    );
    final freshRepository = SongRepository(isar: freshIsar);
    final freshLibrary = buildSyntheticScanLibrary(trackCount: scale);
    final freshStopwatch = Stopwatch()..start();
    var maxBatchMs = 0.0;
    const metadataBatchSize = 100;
    for (
      var offset = 0;
      offset < freshLibrary.tracks.length;
      offset += metadataBatchSize
    ) {
      final end = (offset + metadataBatchSize).clamp(
        0,
        freshLibrary.tracks.length,
      );
      final chunk = freshLibrary.tracks.sublist(offset, end);
      final batchStopwatch = Stopwatch()..start();
      await freshRepository.upsertSongs(chunk);
      batchStopwatch.stop();
      final batchMs = _ms(batchStopwatch.elapsed);
      if (batchMs > maxBatchMs) maxBatchMs = batchMs;
    }
    freshStopwatch.stop();
    final freshLoadStopwatch = Stopwatch()..start();
    final freshLoad = await freshRepository.getSongEntitiesByFolder(folderUri);
    freshLoadStopwatch.stop();
    expect(freshLoad.length, scale);
    final rssAfterFresh = _currentRss();

    return {
      'scale': scale,
      'mix': library.mix,
      'seedDirectMs': _ms(seedStopwatch.elapsed),
      'folderLoadMs': _ms(loadStopwatch.elapsed),
      'folderLoadWarmMedianMs': _medianMs(warmLoadDurations),
      'folderLoadedCount': loaded.length,
      'uiFullRefreshMs': _ms(fullRefreshStopwatch.elapsed),
      'uiSortedAlbumGroupsMs': _ms(sortedStateStopwatch.elapsed),
      'uiAlbumGroups': sortedState.albumGroups.length,
      'smallDeltaRuns': deltaRuns,
      'smallDeltaTracksPerRun': deltaExisting.length + deltaNewTracks,
      'smallDeltaUpsertMedianMs': _medianMs(deltaDurations),
      'smallDeltaUpsertMinMs': _minMs(deltaDurations),
      'smallDeltaUpsertMaxMs': _maxMs(deltaDurations),
      'smallDeltaFolderCount': deltaCount,
      'freshUpsertBatchSize': metadataBatchSize,
      'freshUpsertMs': _ms(freshStopwatch.elapsed),
      'freshUpsertMaxBatchMs': maxBatchMs,
      'freshFolderLoadMs': _ms(freshLoadStopwatch.elapsed),
      'rssAtStartBytes': rssAtStart,
      'rssAfterSeedBytes': rssAfterSeed,
      'rssAfterLoadBytes': rssAfterLoad,
      'rssAfterDeltaBytes': rssAfterDelta,
      'rssAfterFreshBytes': rssAfterFresh,
      'processMaxRssBytes': _maxRss(),
    };
  } finally {
    await seedIsar?.close();
    await freshIsar?.close();
    await seedDir.delete(recursive: true);
    await freshDir.delete(recursive: true);
  }
}
