import 'package:flick/services/scan_baseline_trace.dart';
import 'package:test/test.dart';

void main() {
  test('summarizes stages, milestones, and memory after enrichment', () {
    var elapsed = Duration.zero;
    var currentRss = 1000;
    var maxRss = 1200;
    ScanBaselineTrace? completed;

    final trace = ScanBaselineTrace(
      folderUri: 'content://music',
      displayName: 'Music',
      mode: 'quick',
      elapsedReader: () => elapsed,
      currentRssReader: () => currentRss,
      maxRssReader: () => maxRss,
      onComplete: (value) => completed = value,
    );

    trace.markEngine('MediaStore');
    trace.setCounter('discovered', 500);
    elapsed = const Duration(milliseconds: 100);
    trace.recordStage(
      'platformTransfer',
      const Duration(milliseconds: 80),
      items: 500,
    );
    elapsed = const Duration(milliseconds: 200);
    trace.markBatchCommitted(100);
    elapsed = const Duration(milliseconds: 250);
    trace.backgroundStarted('artwork resolve');
    currentRss = 4000;
    trace.setOutcome('completed');
    trace.completeForeground();
    expect(completed, isNull);
    expect(trace.isFinalized, isFalse);

    elapsed = const Duration(milliseconds: 500);
    maxRss = 6000;
    currentRss = 3000;
    trace.backgroundFinished(
      'artwork resolve',
      const Duration(milliseconds: 240),
    );

    expect(completed, same(trace));
    expect(trace.isFinalized, isTrue);
    final json = trace.toJson();
    expect(json['schema'], 1);
    expect(json['folder'], 'Music');
    expect(json['engines'], ['MediaStore']);
    expect(json['outcome'], 'completed');
    expect(json['foregroundMs'], 250);
    expect(json['durationMs'], 500);
    expect(json['stageMs'], {'platformTransfer': 80.0});
    expect(json['stageItems'], {'platformTransfer': 500});
    expect(json['backgroundMs'], {'artwork resolve': 240.0});
    expect(json['firstTrackCommittedMs'], 200);
    expect(json['firstBrowsableBatchMs'], 200);
    expect(json['firstBatchSongs'], 100);
    expect(json['enrichmentCompletedMs'], 500);
    expect(json['counters'], {'discovered': 500});
    expect(json['memory'], {
      'startRssBytes': 1000,
      'endRssBytes': 3000,
      'peakObservedRssBytes': 4000,
      'processMaxRssBytes': 6000,
    });
  });

  test('records repeated stages, background failure, and cancel timing', () {
    var elapsed = Duration.zero;
    ScanBaselineTrace? completed;
    final trace = ScanBaselineTrace(
      folderUri: '/music',
      displayName: 'Music',
      mode: 'full',
      elapsedReader: () => elapsed,
      currentRssReader: () => 10,
      maxRssReader: () => 20,
      onComplete: (value) => completed = value,
    );

    elapsed = const Duration(milliseconds: 10);
    trace.recordStage('metadataExtraction', const Duration(milliseconds: 10));
    elapsed = const Duration(milliseconds: 25);
    trace.recordStage('metadataExtraction', const Duration(milliseconds: 15));
    trace.addCounter('inserted', 2);
    trace.addCounter('inserted', 3);
    elapsed = const Duration(milliseconds: 100);
    trace.markCancelRequested();
    trace.backgroundStarted('sparse metadata');
    elapsed = const Duration(milliseconds: 140);
    trace.markCancelledObserved();
    trace.completeForeground();
    elapsed = const Duration(milliseconds: 175);
    trace.backgroundFinished(
      'sparse metadata',
      const Duration(milliseconds: 70),
      failed: true,
    );

    final json = completed!.toJson();
    expect(json['outcome'], 'cancelled');
    expect(json['stageMs'], {'metadataExtraction': 25.0});
    expect(json['backgroundMs'], {'sparse metadata': 70.0});
    expect(json['backgroundFailures'], {'sparse metadata': 1});
    expect(json['counters'], {'inserted': 5});
    expect(json['cancelRequestedMs'], 100);
    expect(json['cancelledMs'], 140);
    expect(json['firstTrackCommittedMs'], isNull);
    expect(json['firstBrowsableBatchMs'], isNull);
    expect(json['firstBatchSongs'], isNull);
  });

  test('recordSchedulerMetrics emits optional scheduler map', () {
    ScanBaselineTrace? completed;
    final trace = ScanBaselineTrace(
      folderUri: '/music',
      displayName: 'Music',
      mode: 'quick',
      elapsedReader: () => Duration.zero,
      currentRssReader: () => 1,
      maxRssReader: () => 2,
      onComplete: (value) => completed = value,
    );
    trace.recordSchedulerMetrics({
      'budget': 4,
      'peakQueued': 12,
      'cancelledQueued': 3,
    });
    trace.completeForeground();
    final json = completed!.toJson();
    expect(json['schema'], 1);
    expect(json['scheduler'], {
      'budget': 4,
      'peakQueued': 12,
      'cancelledQueued': 3,
    });
  });

  test('records tracks available before the first browsable batch', () {
    var elapsed = Duration.zero;
    ScanBaselineTrace? completed;
    final trace = ScanBaselineTrace(
      folderUri: '/music',
      displayName: 'Music',
      mode: 'quick',
      elapsedReader: () => elapsed,
      currentRssReader: () => 1,
      maxRssReader: () => 2,
      onComplete: (value) => completed = value,
    );

    elapsed = const Duration(milliseconds: 50);
    trace.markTracksAvailable(25);
    elapsed = const Duration(milliseconds: 120);
    trace.markBatchCommitted(25);
    trace.completeForeground();

    final json = completed!.toJson();
    expect(json['firstTrackAvailableMs'], 50);
    expect(json['firstTrackCommittedMs'], 120);
    expect(json['firstBrowsableBatchMs'], 120);
    expect(json['availableTracks'], 25);
  });

  test('every background task must settle before completion fires', () {
    var elapsed = Duration.zero;
    var completions = 0;
    final trace = ScanBaselineTrace(
      folderUri: '/music',
      displayName: 'Music',
      mode: 'quick',
      elapsedReader: () => elapsed,
      currentRssReader: () => 1,
      maxRssReader: () => 2,
      onComplete: (_) => completions++,
    );

    trace.backgroundStarted('a');
    trace.backgroundStarted('b');
    trace.completeForeground();
    trace.backgroundFinished('a', const Duration(milliseconds: 1));
    expect(completions, 0);
    trace.backgroundFinished('b', const Duration(milliseconds: 2));
    expect(completions, 1);
    trace.backgroundFinished('b', const Duration(milliseconds: 3));
    expect(completions, 1);
  });
}
