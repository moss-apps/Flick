import 'dart:async';

import 'package:flick/services/mediastore_observer_service.dart';
import 'package:flick/services/music_folder_service.dart';
import 'package:flick/services/scan_session_controller.dart';
import 'package:flick/services/scanner/scan_authority.dart';
import 'package:test/test.dart';

class _FakeFolderService extends MusicFolderService {
  final controller = StreamController<Map<String, dynamic>>.broadcast();

  @override
  Stream<Map<String, dynamic>> get mediaStoreChanges => controller.stream;
}

void main() {
  late DateTime now;
  late int scanCalls;

  setUp(() {
    now = DateTime(2026);
    scanCalls = 0;
  });

  MediaStoreObserverService makeService() => MediaStoreObserverService(
        scanAllFolders: () async* {
          scanCalls++;
        },
        clock: () => now,
      );

  group('MediaStoreObserverService authority invalidation', () {
    test('change events invalidate active scan authority before debounce', () async {
      final folders = _FakeFolderService();
      final service = MediaStoreObserverService(musicFolderService: folders);
      final token = ScanAuthority.instance.tryBegin('/music')!;
      service.start();
      folders.controller.add({'type': 'changed'});
      await Future<void>.delayed(Duration.zero);
      expect(token.isCurrent, isFalse);
      expect(ScanAuthority.instance.lastInvalidationReason('/music'),
          'mediastore_changed');
      service.stop();
      await folders.controller.close();
      ScanAuthority.instance.finish(token, authoritative: false);
    });

    test('storage events use conservative volume change reason', () async {
      final folders = _FakeFolderService();
      final service = MediaStoreObserverService(musicFolderService: folders);
      final token = ScanAuthority.instance.tryBegin('/anything')!;
      service.start();
      folders.controller.add({'type': 'storage'});
      await Future<void>.delayed(Duration.zero);
      expect(token.isCurrent, isFalse);
      expect(ScanAuthority.instance.lastInvalidationReason('/anything'),
          'volume_changed');
      service.stop();
      await folders.controller.close();
      ScanAuthority.instance.finish(token, authoritative: false);
    });

    test('resume invalidates stale authority immediately', () {
      final service = makeService();
      final token = ScanAuthority.instance.tryBegin('/resume')!;
      service.notifyResumed();
      expect(token.isCurrent, isFalse);
      service.stop();
      ScanAuthority.instance.finish(token, authoritative: false);
    });

    test('brief app switch keeps a fresh scan authority current', () {
      final service = makeService();
      service.notifyPaused();
      final token = ScanAuthority.instance.tryBegin('/picker-return')!;
      now = now.add(const Duration(seconds: 5));
      service.notifyResumed();
      expect(token.isCurrent, isTrue);
      service.stop();
      ScanAuthority.instance.finish(token, authoritative: false);
    });

    test('active user session defers change invalidation until it ends', () async {
      final folders = _FakeFolderService();
      final service = MediaStoreObserverService(musicFolderService: folders);
      final session = ScanSessionController.instance;
      session.end();
      final generation = session.begin(
        title: 'Music',
        kind: ScanSessionKind.scan,
        onCancel: () {},
      );
      final token = ScanAuthority.instance.tryBegin('/manual-import')!;
      service.start();
      folders.controller.add({'type': 'changed'});
      await Future<void>.delayed(Duration.zero);
      expect(token.isCurrent, isTrue);
      service.stop();
      ScanAuthority.instance.finish(token, authoritative: false);
      session.end(generation);
      await folders.controller.close();
    });
  });

  group('MediaStoreObserverService resume rescan', () {
    test('cold start: rescan runs after resume', () async {
      makeService().notifyResumed();
      await Future.delayed(const Duration(milliseconds: 1500));
      expect(scanCalls, 1);
    });

    test('brief app switch: no catch-up rescan', () async {
      final service = makeService();
      service.notifyPaused();
      now = now.add(const Duration(seconds: 30));
      service.notifyResumed();
      await Future.delayed(const Duration(milliseconds: 1500));
      expect(scanCalls, 0);
    });

    test('long background: catch-up rescan still runs', () async {
      final service = makeService();
      service.notifyPaused();
      now = now.add(const Duration(minutes: 2));
      service.notifyResumed();
      await Future.delayed(const Duration(milliseconds: 1500));
      expect(scanCalls, 1);
    });
  });
}
