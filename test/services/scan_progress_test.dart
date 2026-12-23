import 'dart:io';

import 'package:flick/services/library_scanner_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('exposes tracks available separately from optional enrichment', () {
    final running = ScanProgress(
      songsFound: 10,
      totalFiles: 0,
      filesProcessed: 12,
      availableTracks: 8,
      stage: ScanStage.discovering,
    );
    expect(running.tracksAvailable, 8);
    expect(running.resolvedStage, ScanStage.discovering);
    expect(running.resolvedOutcome, ScanOutcome.running);
    expect(running.isEnrichmentRunning, isFalse);

    final enriching = running.copyWith(
      stage: ScanStage.enriching,
      outcome: ScanOutcome.completedWithErrors,
      enrichmentRunning: true,
      enrichmentCompleted: 2,
      enrichmentTotal: 5,
      availableTracks: 10,
      issues: [
        ScanIssue(
          kind: ScanIssueKind.storage,
          message: 'storage problem',
          folderName: 'Music',
        ),
      ],
      isComplete: true,
    );
    expect(enriching.tracksAvailable, 10);
    expect(enriching.isEnrichmentRunning, isTrue);
    expect(enriching.enrichmentFraction, closeTo(0.4, 0.0001));
    expect(enriching.resolvedStage, ScanStage.enriching);
    expect(enriching.resolvedOutcome, ScanOutcome.completedWithErrors);
    expect(enriching.primaryIssue?.folderName, 'Music');

    final scanned = running.copyWith(
      filesProcessed: 9,
      availableTracks: 12,
      metadataProcessed: 3,
      metadataTotal: 6,
      cueTrackCount: 4,
    );
    expect(scanned.metadataProcessed, 3);
    expect(scanned.metadataTotal, 6);
    expect(scanned.cueTrackCount, 4);
  });

  test('resolves legacy progress without explicit stage or outcome', () {
    final unavailable = ScanProgress(
      songsFound: 0,
      totalFiles: 0,
      unavailable: true,
      unavailableMessage: 'gone',
      isComplete: true,
    );
    expect(unavailable.resolvedOutcome, ScanOutcome.unavailable);
    expect(unavailable.resolvedStage, ScanStage.completed);

    final artwork = ScanProgress(
      songsFound: 4,
      totalFiles: 10,
      filesProcessed: 3,
      phase: 'Loading artwork',
      isComplete: false,
    );
    expect(artwork.isEnrichmentRunning, isTrue);
    expect(artwork.resolvedStage, ScanStage.enriching);
  });

  test('classifies permission, storage, incomplete and unknown failures', () {
    expect(
      classifyScanIssue('SecurityException: permission denied').kind,
      ScanIssueKind.permission,
    );
    expect(
      classifyScanIssue(const FileSystemException('No space left on device')).kind,
      ScanIssueKind.storage,
    );
    expect(
      classifyScanIssue(StateError('walk incomplete')).kind,
      ScanIssueKind.incomplete,
    );
    expect(classifyScanIssue('boom', folderName: 'Music'), isA<ScanIssue>());
    expect(classifyScanIssue('boom').kind, ScanIssueKind.unknown);
  });
}
