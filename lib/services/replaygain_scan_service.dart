import 'dart:io';
import 'dart:math' as math;

import 'package:flick/data/entities/song_entity.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/src/rust/api/audio_analysis.dart' as rust_analysis;
import 'package:flick/src/rust/api/replaygain.dart' as rust_replaygain;
import 'package:flick/l10n/l10n.dart';
import 'scanner/extraction_scheduler.dart';

class ReplayGainScanProgress {
  final int completed;
  final int total;
  final int skipped;
  final int failed;
  final String? currentFile;
  final bool isComplete;

  const ReplayGainScanProgress({
    this.completed = 0,
    this.total = 0,
    this.skipped = 0,
    this.failed = 0,
    this.currentFile,
    this.isComplete = false,
  });

  double get fraction => total > 0 ? (completed / total).clamp(0.0, 1.0) : 0.0;
}

class _TrackMeasure {
  _TrackMeasure({
    required this.path,
    required this.album,
    required this.albumArtist,
    required this.lufs,
    required this.peak,
  });

  final String path;
  final String album;
  final String albumArtist;
  final double lufs;
  final double peak;
}

const double _replayGainTargetLufs = -18.0;
const int _analysisPeakBuckets = 8;
const double _maxGainDb = 30.0;
const double _minGainDb = -60.0;

/// BS.1770 loudness + true peak for one file, as returned by the analysis
/// bridge.
typedef ReplayGainAnalysis = ({double? lufs, double? truePeakDb});

/// Injectable replacement for the Rust analysis bridge (tests).
typedef ReplayGainAnalyzer = Future<ReplayGainAnalysis?> Function(String path);

/// Injectable replacement for the tag write + library DB sync (tests).
typedef ReplayGainTagPersister = Future<void> Function(
  String path, {
  required double trackGainDb,
  required double? trackPeak,
  required double albumGainDb,
  required double? albumPeak,
});

/// Full-library ReplayGain scanner.
///
/// Decodes every local file once through the Rust BS.1770 analysis bridge
/// (the same loudness math the waveform/preload pass uses), derives
/// ReplayGain-2.0-style gains (`gain = -18 LUFS - loudness`), computes album
/// gains as the power average of the album's track loudness, writes
/// REPLAYGAIN_* tags back into the files with lofty, and syncs the library DB
/// so playback applies the new values immediately (no rescan needed).
class ReplayGainScanService {
  final SongRepository? _songRepository;
  final ReplayGainAnalyzer? _analyzerOverride;
  final ReplayGainTagPersister? _persisterOverride;
  final ExtractionScheduler _scheduler;

  bool _isCancelled = false;
  ExtractionCancellationToken _cancellationToken = ExtractionCancellationToken();

  ReplayGainScanService({
    SongRepository? songRepository,
    ReplayGainAnalyzer? analyzer,
    ReplayGainTagPersister? persistTags,
    ExtractionScheduler? scheduler,
  }) : _songRepository = songRepository,
       _analyzerOverride = analyzer,
       _persisterOverride = persistTags,
       _scheduler = scheduler ?? ExtractionScheduler.instance;

  late final SongRepository _songs = _songRepository ?? SongRepository();
  late final ReplayGainAnalyzer _analyzer = _analyzerOverride ?? _analyzeFile;
  late final ReplayGainTagPersister _persistTags =
      _persisterOverride ?? _persistTagsToLibrary;

  Future<ReplayGainAnalysis?> _analyzeFile(String path) async {
    final result = await rust_analysis.analyzeAudioFile(
      path: path,
      peakBuckets: _analysisPeakBuckets,
    );
    if (result == null) return null;
    return (lufs: result.lufs, truePeakDb: result.truePeakDb);
  }

  Future<void> _persistTagsToLibrary(
    String path, {
    required double trackGainDb,
    required double? trackPeak,
    required double albumGainDb,
    required double? albumPeak,
  }) async {
    await rust_replaygain.writeReplaygainTags(
      path: path,
      fields: rust_replaygain.ReplayGainTagFields(
        trackGainDb: trackGainDb,
        trackPeak: trackPeak,
        albumGainDb: albumGainDb,
        albumPeak: albumPeak,
      ),
    );
    await _songs.updateReplayGainForPath(
      path,
      trackGainDb: trackGainDb,
      trackPeak: trackPeak,
      albumGainDb: albumGainDb,
      albumPeak: albumPeak,
    );
  }

  void cancel() {
    _isCancelled = true;
    final token = _cancellationToken;
    _cancellationToken = ExtractionCancellationToken();
    token.cancel();
  }

  /// Scan [songs]; yields progress as it goes. Only local files (no network
  /// source, PCM formats supported by the analysis bridge) are processed.
  Stream<ReplayGainScanProgress> scanLibrary(List<SongEntity> songs) async* {
    if (_isCancelled || _cancellationToken.isCancelled) {
      _cancellationToken = ExtractionCancellationToken();
    }
    _isCancelled = false;
    final token = _cancellationToken;

    final candidates = <SongEntity>[];
    for (final song in songs) {
      final path = song.filePath;
      if (path.isEmpty) continue;
      if (song.sourceType != null) continue;
      final ext = path.toLowerCase();
      if (ext.endsWith('.dsf') ||
          ext.endsWith('.dff') ||
          ext.endsWith('.wv')) {
        continue;
      }
      try {
        if (!File(path).existsSync()) continue;
      } catch (_) {
        continue;
      }
      candidates.add(song);
    }

    final total = candidates.length;
    if (total == 0) {
      yield const ReplayGainScanProgress(isComplete: true);
      return;
    }

    var analyzed = 0;
    var failed = 0;

    final measures = <_TrackMeasure>[];

    // Pass 1: per-track BS.1770 loudness + true peak.
    for (final song in candidates) {
      if (_isCancelled || token.isCancelled) break;
      analyzed++;

      try {
        final result = await _scheduler.run<ReplayGainAnalysis?>(
          type: ExtractionWorkType.replayGain,
          priority: ExtractionPriority.maintenance,
          token: token,
          task: (permit) async {
            permit.throwIfCancelled();
            final value = await _analyzer(song.filePath);
            permit.throwIfCancelled();
            return value;
          },
        );
        final lufs = result?.lufs;
        if (result == null || lufs == null || !lufs.isFinite) {
          failed++;
        } else {
          final tpDb = result.truePeakDb;
          final peak = tpDb == null
              ? 0.0
              : math.pow(10.0, tpDb / 20.0).toDouble();
          final album =
              (song.album?.trim().isNotEmpty ?? false)
              ? song.album!.trim()
              : l10n.unknownAlbum;
          final albumArtist = (song.albumArtist?.trim().isNotEmpty ?? false)
              ? song.albumArtist!.trim()
              : (song.artist.trim().isNotEmpty ? song.artist.trim() : l10n.unknownArtist);
          measures.add(
            _TrackMeasure(
              path: song.filePath,
              album: album,
              albumArtist: albumArtist,
              lufs: lufs,
              peak: peak,
            ),
          );
        }
      } on ExtractionCancelledException {
        break;
      } catch (e) {
        failed++;
      }

      if (_isCancelled || token.isCancelled) break;
      yield ReplayGainScanProgress(
        completed: analyzed,
        total: total,
        skipped: 0,
        failed: failed,
        currentFile: song.filePath,
      );
    }

    // Pass 2: album gains (power-average of member loudness) + tag writes.
    final albumMap = <String, List<_TrackMeasure>>{};
    for (final m in measures) {
      albumMap.putIfAbsent('${m.album}\u0000${m.albumArtist}', () => [])
          .add(m);
    }

    for (final group in albumMap.values) {
      if (_isCancelled || token.isCancelled) break;

      final albumLufs = _powerAverageLufs(group);
      final albumPeak = group.fold<double>(0.0, (p, m) => math.max(p, m.peak));
      final albumGainDb = _clampGain(_replayGainTargetLufs - albumLufs);

      for (final m in group) {
        if (_isCancelled || token.isCancelled) break;
        final trackGainDb = _clampGain(_replayGainTargetLufs - m.lufs);
        try {
          await _scheduler.run<void>(
            type: ExtractionWorkType.replayGain,
            priority: ExtractionPriority.maintenance,
            token: token,
            task: (permit) async {
              permit.throwIfCancelled();
              await _persistTags(
                m.path,
                trackGainDb: trackGainDb,
                trackPeak: m.peak > 0 ? m.peak : null,
                albumGainDb: albumGainDb,
                albumPeak: albumPeak > 0 ? albumPeak : null,
              );
              permit.throwIfCancelled();
            },
          );
        } on ExtractionCancelledException {
          break;
        } catch (e) {
          failed++;
        }
        if (_isCancelled || token.isCancelled) break;

        yield ReplayGainScanProgress(
          completed: analyzed,
          total: total,
          skipped: 0,
          failed: failed,
          currentFile: m.path,
        );
      }
    }

    yield ReplayGainScanProgress(
      completed: analyzed,
      total: total,
      skipped: 0,
      failed: failed,
      isComplete: true,
    );
  }

  /// Loudness of the album as a whole: power-average of member loudnesses,
  /// which is what ReplayGain album gain expects (not the arithmetic mean).
  double _powerAverageLufs(List<_TrackMeasure> group) {
    var sum = 0.0;
    for (final m in group) {
      sum += math.pow(10.0, m.lufs / 10.0).toDouble();
    }
    return 10.0 * math.log(sum / group.length) / math.ln10;
  }

  double _clampGain(double gainDb) =>
      gainDb.clamp(_minGainDb, _maxGainDb).toDouble();
}
