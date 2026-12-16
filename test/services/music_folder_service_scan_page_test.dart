import 'package:flick/services/music_folder_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SafAudioScanPage directory events', () {
    test('parses bounded directories including empty directories and null mtimes', () {
      final page = SafAudioScanPage.fromMap({
        'files': <Map<String, dynamic>>[],
        'done': false,
        'rootAccessible': true,
        'complete': true,
        'directories': [
          {
            'relativePath': '',
            'documentId': 'primary:Music',
            'location': 'content://tree/primary:Music/document/primary:Music',
            'lastModifiedMs': null,
            'entryCount': 0,
            'complete': true,
            'isRoot': true,
          },
          {
            'relativePath': 'Empty Album',
            'documentId': 'doc-2',
            'lastModifiedMs': 1700000000000,
            'entryCount': 0,
            'complete': true,
            'isRoot': false,
            'providerReportsStableTimestamp': false,
          },
        ],
      });
      expect(page.directories, hasLength(2));
      expect(page.directories.first.isRoot, isTrue);
      expect(page.directories.first.lastModifiedMs, isNull);
      expect(page.directories[1].relativePath, 'Empty Album');
      expect(page.directories[1].providerReportsStableTimestamp, isFalse);
    });

    test('legacy SAF pages without directories are tolerated', () {
      final page = SafAudioScanPage.fromMap({
        'files': <Map<String, dynamic>>[],
        'done': true,
        'rootAccessible': true,
        'complete': true,
      });
      expect(page.directories, isEmpty);
      expect(page.complete, isTrue);
    });

    test('fail-closed completeness requires root access and raw files', () {
      final page = SafAudioScanPage.fromMap({
        'done': true,
        'rootAccessible': true,
        'complete': true,
      });
      expect(page.rootAccessible, isTrue);
      expect(page.complete, isFalse);
    });
  });

  group('MediaStoreAudioScanPage completeness', () {
    test('defaults to complete for legacy platform responses', () {
      final page = MediaStoreAudioScanPage.fromMap({
        'files': <Map<String, dynamic>>[],
        'done': true,
      });
      expect(page.complete, isTrue);
      expect(page.rootAccessible, isTrue);
    });

    test('surfaces incomplete reconciliation and inaccessible roots', () {
      final incomplete = MediaStoreAudioScanPage.fromMap({
        'files': <Map<String, dynamic>>[],
        'done': true,
        'complete': false,
      });
      expect(incomplete.complete, isFalse);
      final inaccessible = MediaStoreAudioScanPage.fromMap({
        'files': <Map<String, dynamic>>[],
        'done': true,
        'rootAccessible': false,
        'complete': true,
      });
      expect(inaccessible.rootAccessible, isFalse);
      expect(inaccessible.complete, isFalse);
    });
  });
}
