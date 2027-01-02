import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flick/services/artwork/artwork_cache_maintenance.dart';
import 'package:flick/services/artwork/artwork_cache_preferences.dart';
import 'package:flick/services/artwork/artwork_disk_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late ArtworkDiskStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    ArtworkCachePreferencesService.invalidateCache();
    tempDir = await Directory.systemTemp.createTemp('flick-artwork-maint-');
    store = ArtworkDiskStore(directoryProvider: () async => tempDir);
  });

  tearDown(() async {
    try {
      await tempDir.delete(recursive: true);
    } catch (_) {}
  });

  Future<String> seed(int fill, int minute) async {
    final bytes = Uint8List.fromList(List.filled(100, fill));
    final path = await store.store(bytes);
    await File(path).setLastModified(DateTime(2026, 1, 1, 0, minute));
    return path;
  }

  test(
    'enforces byte limit, removes unreferenced first, protects pinned',
    () async {
      final oldRef = await seed(1, 1);
      final newRef = await seed(2, 5);
      final orphan = await seed(3, 2);
      final pinned = await seed(4, 0);
      final usageEvents = <ArtworkDiskUsage>[];

      final maintenance = ArtworkCacheMaintenance(
        store: store,
        referencedProvider: () async => {oldRef, newRef, pinned},
        protectedProvider: () => {pinned},
        onUsage: usageEvents.add,
        throttle: Duration.zero,
      );

      final result = await maintenance.runNow(limitBytes: 250);

      expect(await File(orphan).exists(), isFalse);
      expect(await File(oldRef).exists(), isFalse);
      expect(await File(newRef).exists(), isTrue);
      expect(await File(pinned).exists(), isTrue);
      expect(result.deletedFiles, 2);
      expect(result.deletedBytes, 200);
      expect(result.usage.bytes, 200);
      expect(result.usage.files, 2);
      expect(result.protectedBytes, 100);
      expect(result.overLimit, isFalse);
      expect(usageEvents, isNotEmpty);
      expect(usageEvents.last.bytes, 200);
    },
  );

  test('low limit keeps protected file and reports soft ceiling', () async {
    final pinned = await seed(1, 0);
    final other = await seed(2, 1);
    final maintenance = ArtworkCacheMaintenance(
      store: store,
      referencedProvider: () async => {pinned, other},
      protectedProvider: () => {pinned},
      throttle: Duration.zero,
    );

    final result = await maintenance.runNow(limitBytes: 50);

    expect(await File(other).exists(), isFalse);
    expect(await File(pinned).exists(), isTrue);
    expect(result.usage.bytes, 100);
    expect(result.overLimit, isTrue);
    expect(result.protectedBytes, 100);
  });

  test('unlimited setting still reclaims unreferenced rows', () async {
    final referenced = await seed(1, 0);
    final orphan = await seed(2, 1);
    final prefs = ArtworkCachePreferencesService();
    await prefs.setMaxCacheBytes(kArtworkCacheUnlimited);
    final maintenance = ArtworkCacheMaintenance(
      store: store,
      referencedProvider: () async => {referenced},
      protectedProvider: () => const {},
      throttle: Duration.zero,
    );

    final result = await maintenance.runNow();

    expect(await File(orphan).exists(), isFalse);
    expect(await File(referenced).exists(), isTrue);
    expect(result.deletedFiles, 1);
  });

  test('keeps artwork referenced after the eviction snapshot starts', () async {
    final published = await seed(1, 0);
    final orphan = await seed(2, 1);
    final snapshotStarted = Completer<void>();
    final finishSnapshot = Completer<void>();
    final referenced = <String>{};
    final maintenance = ArtworkCacheMaintenance(
      store: store,
      referencedProvider: () async {
        final snapshot = {...referenced};
        if (!snapshotStarted.isCompleted) snapshotStarted.complete();
        await finishSnapshot.future;
        return snapshot;
      },
      protectedProvider: () => const {},
    );

    final run = maintenance.runNow(limitBytes: kArtworkCacheUnlimited);
    await snapshotStarted.future;
    maintenance.protectDuringPass(published);
    referenced.add(published);
    finishSnapshot.complete();

    expect((await run).deletedFiles, 1);
    expect(await File(orphan).exists(), isFalse);
    expect(await File(published).exists(), isTrue);
    expect(
      (await maintenance.runNow(
        limitBytes: kArtworkCacheUnlimited,
      )).deletedFiles,
      0,
    );
  });

  test('retries an over-limit trim when the last pin is released', () async {
    final path = await seed(1, 0);
    final pins = {path};
    final trimmed = Completer<ArtworkDiskUsage>();
    await ArtworkCachePreferencesService().setMaxCacheBytes(50);
    final maintenance = ArtworkCacheMaintenance(
      store: store,
      referencedProvider: () async => {path},
      protectedProvider: () => pins,
      onUsage: (usage) {
        if (usage.files == 0 && !trimmed.isCompleted) trimmed.complete(usage);
      },
      throttle: Duration.zero,
    );
    addTearDown(maintenance.cancelScheduled);

    expect((await maintenance.runNow()).overLimit, isTrue);
    pins.clear();
    maintenance.protectionReleased();

    expect((await trimmed.future).bytes, 0);
    expect(await File(path).exists(), isFalse);
  });

  test('a pass scheduled during a run is not dropped', () async {
    final firstGate = Completer<void>();
    var calls = 0;
    final maintenance = ArtworkCacheMaintenance(
      store: store,
      referencedProvider: () async {
        calls++;
        if (calls == 1) await firstGate.future;
        return <String>{};
      },
      protectedProvider: () => const {},
      throttle: Duration.zero,
    );

    final firstRun = maintenance.runNow(limitBytes: kArtworkCacheUnlimited);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    maintenance.schedule(delay: const Duration(milliseconds: 10));
    firstGate.complete();
    await firstRun;
    // Wait for the scheduled queued pass to run.
    for (var i = 0; i < 30 && calls < 2; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(calls, 2);
  });
}
