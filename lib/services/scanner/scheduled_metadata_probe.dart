import 'dart:async';

import '../music_folder_service.dart';
import 'extraction_scheduler.dart';

/// Runs Android MediaMetadataRetriever probes in scheduler-admitted slices.
///
/// Each slice is a single bounded native call with `maxWorkers = permit.workers`
/// (normally 1 in production) and a stable request id so cancellation can stop
/// the retriever loop between files. The Dart producer keeps only a small wave
/// of slices in flight, keeping the shared scheduler queue bounded even for
/// large folders.
class ScheduledMetadataProbe {
  ScheduledMetadataProbe({
    required MusicFolderService folderService,
    ExtractionScheduler? scheduler,
  }) : _folderService = folderService,
       _scheduler = scheduler ?? ExtractionScheduler.instance;

  final MusicFolderService _folderService;
  final ExtractionScheduler _scheduler;

  int sliceSize() {
    if (_scheduler.profile.lowRam) return 8;
    return _scheduler.baseBudget <= 2 ? 12 : 16;
  }

  Future<List<AudioFileInfo>> fetch(
    List<String> uris, {
    bool technicalOnly = false,
    ExtractionPriority priority = ExtractionPriority.enrichment,
    ExtractionCancellationToken? token,
    int? maxSlicesInFlight,
  }) async {
    if (uris.isEmpty) return const <AudioFileInfo>[];
    token?.throwIfCancelled();
    final size = sliceSize();
    final sliceCount = (uris.length + size - 1) ~/ size;
    final inFlight = (maxSlicesInFlight ??
            _scheduler.recommendedInFlight(ExtractionWorkType.metadata))
        .clamp(1, 16)
        .toInt();
    final results = <AudioFileInfo>[];

    for (var waveStart = 0; waveStart < sliceCount; waveStart += inFlight) {
      token?.throwIfCancelled();
      final waveEnd = (waveStart + inFlight).clamp(0, sliceCount).toInt();
      final wave = <Future<List<AudioFileInfo>>>[];
      for (var slice = waveStart; slice < waveEnd; slice++) {
        final start = slice * size;
        final end = (start + size).clamp(0, uris.length).toInt();
        final sliceUris = uris.sublist(start, end);
        wave.add(
          _runSlice(
            sliceUris,
            technicalOnly: technicalOnly,
            priority: priority,
            token: token,
          ),
        );
      }
      final waveResults = await Future.wait(wave);
      for (final list in waveResults) {
        results.addAll(list);
      }
    }
    return results;
  }

  Future<List<AudioFileInfo>> _runSlice(
    List<String> sliceUris, {
    required bool technicalOnly,
    required ExtractionPriority priority,
    ExtractionCancellationToken? token,
  }) async {
    var attempts = 0;
    while (true) {
      token?.throwIfCancelled();
      try {
        return await _scheduler.run<List<AudioFileInfo>>(
          type: ExtractionWorkType.metadata,
          priority: priority,
          token: token,
          cost: 1,
          onCancel: (permit) {
            _scheduler.recordNativeCancelRequest();
            unawaited(_folderService.cancelAudioMetadata(permit.requestId));
          },
          task: (permit) async {
            permit.throwIfCancelled();
            final result = await _folderService.fetchMetadataBounded(
              sliceUris,
              technicalOnly: technicalOnly,
              maxWorkers: permit.workers,
              requestId: permit.requestId,
            );
            permit.throwIfCancelled();
            return result;
          },
        );
      } on ExtractionQueueFullException {
        attempts++;
        if (attempts >= 20) rethrow;
        // Back off briefly when other services filled the bounded queue.
        await Future<void>.delayed(Duration(milliseconds: 10 * attempts));
      }
    }
  }
}
