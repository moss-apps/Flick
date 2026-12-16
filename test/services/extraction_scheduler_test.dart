import 'dart:async';

import 'package:flick/services/scanner/extraction_scheduler.dart';
import 'package:flick/services/scanner/scheduled_metadata_probe.dart';
import 'package:flick/services/music_folder_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeFolderService extends MusicFolderService {
  _FakeFolderService(this.onFetch);

  final Future<List<AudioFileInfo>> Function(
    List<String> uris,
    bool technicalOnly,
  )
  onFetch;
  final cancelledRequests = <String>[];
  final slices = <List<String>>[];

  @override
  Future<List<AudioFileInfo>> fetchMetadata(
    List<String> uris, {
    bool technicalOnly = false,
  }) {
    slices.add(List<String>.from(uris));
    return onFetch(uris, technicalOnly);
  }

  @override
  Future<void> cancelAudioMetadata(String requestId) async {
    cancelledRequests.add(requestId);
  }
}

AudioFileInfo _info(String uri) => AudioFileInfo(
  uri: uri,
  name: uri.split('/').last,
  size: 1,
  lastModified: 1,
  extension: 'flac',
  metadataRead: true,
);

void main() {
  test('deterministic tiers follow profile and storage class', () {
    final normal = ExtractionScheduler();
    addTearDown(normal.dispose);
    expect(normal.baseBudgetFor(ScanStorageClass.internal), 4);
    expect(normal.baseBudgetFor(ScanStorageClass.removable), 2);
    expect(normal.baseBudgetFor(ScanStorageClass.saf), 2);
    expect(normal.baseBudgetFor(ScanStorageClass.unknown), 2);

    final lowRam = ExtractionScheduler(
      profile: const ScanDeviceProfile(lowRam: true, memoryClassMb: 128),
    );
    addTearDown(lowRam.dispose);
    expect(lowRam.baseBudgetFor(ScanStorageClass.internal), 2);
    expect(lowRam.baseBudgetFor(ScanStorageClass.removable), 1);
    expect(lowRam.baseBudgetFor(ScanStorageClass.saf), 1);
    expect(lowRam.queueCapacity, 8);

    final releaseInternal = normal.beginStorageContext(
      ScanStorageClass.internal,
    );
    expect(normal.effectiveBudget, 4);
    final releaseSaf = normal.beginStorageContext(ScanStorageClass.saf);
    expect(normal.effectiveBudget, 2);
    final releaseUnknown = normal.beginStorageContext(ScanStorageClass.unknown);
    expect(normal.effectiveBudget, 2);
    expect(normal.metricsSnapshot().storageClass, ScanStorageClass.unknown);
    releaseUnknown();
    expect(normal.effectiveBudget, 2);
    releaseSaf();
    expect(normal.effectiveBudget, 4);
    releaseInternal();
  });

  test('playback throttles immediately and settles before restoring', () async {
    final scheduler = ExtractionScheduler(
      playbackSettleDelay: const Duration(milliseconds: 25),
      memoryPressureSettleDelay: const Duration(milliseconds: 20),
    );
    addTearDown(scheduler.dispose);
    expect(scheduler.effectiveBudget, 4);

    scheduler.setPlaybackActive(true);
    expect(scheduler.effectiveBudget, 2);
    expect(scheduler.playbackThrottled, isTrue);
    expect(scheduler.metricsSnapshot().playbackThrottleEvents, 1);

    scheduler.setPlaybackActive(false);
    expect(scheduler.effectiveBudget, 2);
    expect(scheduler.metricsSnapshot().playbackThrottleEvents, 1);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(scheduler.effectiveBudget, 4);
    expect(scheduler.playbackThrottled, isFalse);

    scheduler.setMemoryPressure(true);
    expect(scheduler.effectiveBudget, 2);
    expect(scheduler.memoryPressureThrottled, isTrue);
    scheduler.setMemoryPressure(false);
    await Future<void>.delayed(const Duration(milliseconds: 45));
    expect(scheduler.effectiveBudget, 4);

    scheduler.reportMemoryPressure();
    expect(scheduler.memoryPressureThrottled, isTrue);
    expect(scheduler.metricsSnapshot().memoryPressureEvents, 2);
    await Future<void>.delayed(const Duration(milliseconds: 45));
    expect(scheduler.memoryPressureThrottled, isFalse);
    expect(scheduler.effectiveBudget, 4);
  });

  test('playback and memory pressure never reduce budget below one', () {
    final scheduler = ExtractionScheduler(
      profile: const ScanDeviceProfile(lowRam: true),
    );
    addTearDown(scheduler.dispose);
    final release = scheduler.beginStorageContext(ScanStorageClass.saf);
    scheduler.setPlaybackActive(true);
    scheduler.setMemoryPressure(true);
    expect(scheduler.effectiveBudget, 1);
    scheduler.dispose();
    release();
  });

  test('priority ordering grants higher classes first', () async {
    final scheduler = ExtractionScheduler(
      profile: const ScanDeviceProfile(lowRam: true),
    );
    addTearDown(scheduler.dispose);
    final release = scheduler.beginStorageContext(ScanStorageClass.removable);
    final order = <ExtractionPriority>[];
    final gate = Completer<void>();

    final blocker = scheduler.run<void>(
      type: ExtractionWorkType.other,
      priority: ExtractionPriority.interactive,
      task: (_) async {
        await gate.future;
      },
    );
    final futures = <Future<void>>[];
    for (final priority in [
      ExtractionPriority.automatic,
      ExtractionPriority.maintenance,
      ExtractionPriority.foreground,
      ExtractionPriority.interactive,
    ]) {
      futures.add(
        scheduler.run<void>(
          type: ExtractionWorkType.other,
          priority: priority,
          task: (_) async => order.add(priority),
        ),
      );
    }
    expect(scheduler.metricsSnapshot().activeJobs, 1);
    expect(scheduler.metricsSnapshot().queued, 4);
    gate.complete();
    await blocker;
    await Future.wait(futures);
    expect(order, [
      ExtractionPriority.interactive,
      ExtractionPriority.foreground,
      ExtractionPriority.maintenance,
      ExtractionPriority.automatic,
    ]);
    expect(scheduler.metricsSnapshot().peakActiveCost, 1);
    release();
  });

  test('aging promotes waiting work but capped at two classes', () async {
    var now = 0;
    final scheduler = ExtractionScheduler(
      profile: const ScanDeviceProfile(lowRam: true),
      agingInterval: const Duration(seconds: 10),
      nowMs: () => now,
    );
    addTearDown(scheduler.dispose);
    final release = scheduler.beginStorageContext(ScanStorageClass.removable);
    final order = <String>[];
    final gate = Completer<void>();
    final blocker = scheduler.run<void>(
      type: ExtractionWorkType.other,
      priority: ExtractionPriority.interactive,
      task: (_) async => gate.future,
    );

    final aged = scheduler.run<void>(
      type: ExtractionWorkType.other,
      priority: ExtractionPriority.maintenance,
      task: (_) async {
        order.add('aged-comp');
      },
    );
    now = 25000; // maintenance rank 3 - 2 = 1
    final fresh = scheduler.run<void>(
      type: ExtractionWorkType.other,
      priority: ExtractionPriority.enrichment,
      task: (_) async {
        order.add('fresh');
      },
    );
    final freshForeground = scheduler.run<void>(
      type: ExtractionWorkType.other,
      priority: ExtractionPriority.foreground,
      task: (_) async {
        order.add('fresh-foreground');
      },
    );
    // Aged maintenance (score 1) beats fresh enrichment (score 2), but even a
    // fresh foreground job wins the same-score tie by original priority.
    gate.complete();
    await blocker;
    await Future.wait([aged, fresh, freshForeground]);
    expect(order, ['fresh-foreground', 'aged-comp', 'fresh']);
    release();
  });

  test(
    'queue is bounded, rejects overflow, and evicts lower priority',
    () async {
      final scheduler = ExtractionScheduler(
        profile: const ScanDeviceProfile(lowRam: true),
      );
      addTearDown(scheduler.dispose);
      final release = scheduler.beginStorageContext(ScanStorageClass.removable);
      final gate = Completer<void>();
      final blocker = scheduler.run<void>(
        type: ExtractionWorkType.other,
        priority: ExtractionPriority.interactive,
        task: (_) => gate.future,
      );

      final queued = <Future<void>>[];
      for (var i = 0; i < 8; i++) {
        queued.add(
          scheduler.run<void>(
            type: ExtractionWorkType.other,
            priority: ExtractionPriority.automatic,
            task: (_) async {},
          ),
        );
      }
      await expectLater(
        scheduler.run<void>(
          type: ExtractionWorkType.other,
          priority: ExtractionPriority.automatic,
          task: (_) async {},
        ),
        throwsA(isA<ExtractionQueueFullException>()),
      );
      final evicted = queued.removeLast();
      final evictedResult = expectLater(
        evicted,
        throwsA(isA<ExtractionQueueFullException>()),
      );
      final urgent = scheduler.run<void>(
        type: ExtractionWorkType.other,
        priority: ExtractionPriority.interactive,
        task: (_) async {},
      );
      final metrics = scheduler.metricsSnapshot();
      expect(metrics.queued, 8);
      expect(metrics.peakQueued, 8);
      expect(metrics.totalRejected, 2);
      expect(metrics.totalAdmitted, 10);
      gate.complete();
      await blocker;
      await Future.wait(queued);
      await urgent;
      await evictedResult;
      release();
    },
  );

  test('work caps bound staging, artwork, and analysis concurrency', () async {
    final scheduler = ExtractionScheduler();
    addTearDown(scheduler.dispose);

    Future<void> runCapped(
      ExtractionScheduler target,
      ExtractionWorkType type,
      int count,
      int expectedActive,
    ) async {
      final gates = <Completer<void>>[];
      final jobs = <Future<void>>[];
      for (var i = 0; i < count; i++) {
        jobs.add(
          target.run<void>(
            type: type,
            priority: ExtractionPriority.maintenance,
            task: (_) async {
              final gate = Completer<void>();
              gates.add(gate);
              await gate.future;
            },
          ),
        );
      }
      await Future<void>.delayed(Duration.zero);
      expect(gates, hasLength(expectedActive));
      expect(target.metricsSnapshot().activeByWork[type.name], expectedActive);
      for (var i = 0; i < count; i++) {
        expect(gates.length, greaterThan(i));
        gates[i].complete();
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
      }
      await Future.wait(jobs);
      expect(target.metricsSnapshot().activeCost, 0);
    }

    await runCapped(scheduler, ExtractionWorkType.staging, 3, 1);
    await runCapped(scheduler, ExtractionWorkType.artwork, 3, 2);
    await runCapped(scheduler, ExtractionWorkType.preloadAnalysis, 3, 2);

    final lowRam = ExtractionScheduler(
      profile: const ScanDeviceProfile(lowRam: true),
    );
    addTearDown(lowRam.dispose);
    await runCapped(lowRam, ExtractionWorkType.preloadAnalysis, 2, 1);
  });

  test('cancellation removes queued jobs immediately', () async {
    final scheduler = ExtractionScheduler(
      profile: const ScanDeviceProfile(lowRam: true),
    );
    addTearDown(scheduler.dispose);
    final release = scheduler.beginStorageContext(ScanStorageClass.removable);
    final gate = Completer<void>();
    final blocker = scheduler.run<void>(
      type: ExtractionWorkType.other,
      priority: ExtractionPriority.interactive,
      task: (_) => gate.future,
    );
    final token = ExtractionCancellationToken();
    final queued = scheduler.run<void>(
      type: ExtractionWorkType.other,
      priority: ExtractionPriority.enrichment,
      token: token,
      task: (_) async {},
    );
    final cancelled = expectLater(
      queued,
      throwsA(isA<ExtractionCancelledException>()),
    );
    token.cancel();
    await cancelled;
    expect(scheduler.metricsSnapshot().queued, 0);
    expect(scheduler.metricsSnapshot().cancelledQueued, 1);
    gate.complete();
    await blocker;
    release();
  });

  test(
    'running cancellation invokes native hook and retains capacity',
    () async {
      final scheduler = ExtractionScheduler(
        profile: const ScanDeviceProfile(lowRam: true),
      );
      addTearDown(scheduler.dispose);
      final release = scheduler.beginStorageContext(ScanStorageClass.removable);
      final token = ExtractionCancellationToken();
      final nativeGate = Completer<String>();
      String? hookRequestId;
      final running = scheduler.run<String>(
        type: ExtractionWorkType.metadata,
        priority: ExtractionPriority.enrichment,
        token: token,
        onCancel: (permit) {
          hookRequestId = permit.requestId;
          scheduler.recordNativeCancelRequest();
        },
        task: (_) => nativeGate.future,
      );
      final runningResult = expectLater(
        running,
        throwsA(isA<ExtractionCancelledException>()),
      );
      token.cancel();
      expect(hookRequestId, 'ext-1');
      expect(scheduler.metricsSnapshot().activeCost, 1);
      expect(scheduler.metricsSnapshot().cancelledRunning, 1);
      expect(scheduler.metricsSnapshot().nativeCancelRequests, 1);

      final nextStarted = Completer<void>();
      final next = scheduler.run<void>(
        type: ExtractionWorkType.artwork,
        priority: ExtractionPriority.interactive,
        task: (_) async => nextStarted.complete(),
      );
      await Future<void>.delayed(Duration.zero);
      expect(nextStarted.isCompleted, isFalse);
      nativeGate.complete('late');
      await runningResult;
      await next;
      expect(nextStarted.isCompleted, isTrue);
      expect(scheduler.metricsSnapshot().lateResults, 1);
      expect(scheduler.metricsSnapshot().activeCost, 0);
      release();
    },
  );

  test('detached cancellation returns immediately but keeps permit', () async {
    final scheduler = ExtractionScheduler();
    addTearDown(scheduler.dispose);
    final token = ExtractionCancellationToken();
    final nativeGate = Completer<void>();
    final running = scheduler.run<void>(
      type: ExtractionWorkType.preloadAnalysis,
      priority: ExtractionPriority.automatic,
      token: token,
      detachOnCancel: true,
      task: (_) => nativeGate.future,
    );
    final result = expectLater(
      running,
      throwsA(isA<ExtractionCancelledException>()),
    );
    token.cancel();
    await result;
    expect(scheduler.metricsSnapshot().activeCost, 1);
    expect(scheduler.metricsSnapshot().activeJobs, 1);
    nativeGate.complete();
    await Future<void>.delayed(Duration.zero);
    expect(scheduler.metricsSnapshot().activeCost, 0);
    expect(scheduler.metricsSnapshot().activeJobs, 0);
  });

  test('folder producers are limited to two concurrent streams', () async {
    final scheduler = ExtractionScheduler();
    addTearDown(scheduler.dispose);
    final gates = <Completer<void>>[];
    final jobs = <Future<void>>[];
    for (var i = 0; i < 4; i++) {
      jobs.add(
        scheduler.runFolderProducer<void>(
          priority: ExtractionPriority.foreground,
          task: () async {
            final gate = Completer<void>();
            gates.add(gate);
            await gate.future;
          },
        ),
      );
    }
    await Future<void>.delayed(Duration.zero);
    expect(gates, hasLength(2));
    expect(scheduler.metricsSnapshot().peakFolderProducers, 2);
    gates[0].complete();
    gates[1].complete();
    await Future<void>.delayed(Duration.zero);
    expect(gates, hasLength(4));
    gates[2].complete();
    gates[3].complete();
    await Future.wait(jobs);
  });

  test('syntax stress: 53k and 100k bursts keep peak queue bounded', () async {
    Future<void> burst(int count, {required bool lowRam}) async {
      final scheduler = ExtractionScheduler(
        profile: ScanDeviceProfile(lowRam: lowRam),
      );
      addTearDown(scheduler.dispose);
      final capacity = scheduler.queueCapacity;
      final budget = scheduler.effectiveBudget;
      final blockers = <Future<void>>[];
      final gates = <Completer<void>>[];
      for (var i = 0; i < budget; i++) {
        final gate = Completer<void>();
        gates.add(gate);
        blockers.add(
          scheduler.run<void>(
            type: ExtractionWorkType.other,
            priority: ExtractionPriority.interactive,
            task: (_) => gate.future,
          ),
        );
      }
      await Future<void>.delayed(Duration.zero);
      final accepted = <Future<void>>[];
      var rejected = 0;
      for (var i = 0; i < count; i++) {
        final future = scheduler.run<void>(
          type: ExtractionWorkType.other,
          priority: ExtractionPriority.maintenance,
          task: (_) async {},
        );
        accepted.add(
          future.then<void>(
            (_) {},
            onError: (Object error) {
              if (error is ExtractionQueueFullException) rejected++;
            },
          ),
        );
      }
      await Future<void>.delayed(Duration.zero);
      expect(rejected, count - capacity);
      expect(scheduler.metricsSnapshot().peakQueued, capacity);
      for (final gate in gates) {
        gate.complete();
      }
      await Future.wait(blockers);
      await Future.wait(accepted);
      expect(scheduler.metricsSnapshot().queued, 0);
    }

    await burst(53000, lowRam: false);
    await burst(100000, lowRam: true);
  });

  test(
    'metadata probe slices, shares scheduler, and cancels natively',
    () async {
      final scheduler = ExtractionScheduler();
      addTearDown(scheduler.dispose);
      final completers = <Completer<List<AudioFileInfo>>>[];
      final folder = _FakeFolderService((uris, technicalOnly) {
        final completer = Completer<List<AudioFileInfo>>();
        completers.add(completer);
        return completer.future;
      });
      final probe = ScheduledMetadataProbe(
        folderService: folder,
        scheduler: scheduler,
      );
      expect(probe.sliceSize(), 16);

      final token = ExtractionCancellationToken();
      final future = probe.fetch(
        [for (var i = 0; i < 40; i++) 'content://media/$i'],
        token: token,
        maxSlicesInFlight: 1,
      );
      await Future<void>.delayed(Duration.zero);
      expect(folder.slices, hasLength(1));
      expect(folder.slices.single, hasLength(16));
      expect(scheduler.metricsSnapshot().activeByWork['metadata'], 1);

      token.cancel();
      final cancelled = expectLater(
        future,
        throwsA(isA<ExtractionCancelledException>()),
      );
      await Future<void>.delayed(Duration.zero);
      expect(folder.cancelledRequests, isNotEmpty);
      expect(scheduler.metricsSnapshot().nativeCancelRequests, 1);
      completers.single.complete(folder.slices.single.map(_info).toList());
      await cancelled;

      final lowRam = ExtractionScheduler(
        profile: const ScanDeviceProfile(lowRam: true),
      );
      addTearDown(lowRam.dispose);
      expect(
        ScheduledMetadataProbe(
          folderService: folder,
          scheduler: lowRam,
        ).sliceSize(),
        8,
      );
      final release = scheduler.beginStorageContext(ScanStorageClass.saf);
      expect(probe.sliceSize(), 12);
      release();
    },
  );

  test('metadata probe backs off and retries when the queue is full', () async {
    final scheduler = ExtractionScheduler(
      profile: const ScanDeviceProfile(lowRam: true),
      queueCapacity: 1,
    );
    addTearDown(scheduler.dispose);
    final release = scheduler.beginStorageContext(ScanStorageClass.removable);
    final blockerGate = Completer<void>();
    final blocker = scheduler.run<void>(
      type: ExtractionWorkType.other,
      priority: ExtractionPriority.interactive,
      task: (_) => blockerGate.future,
    );
    final queuedGate = Completer<void>();
    final queued = scheduler.run<void>(
      type: ExtractionWorkType.other,
      priority: ExtractionPriority.maintenance,
      task: (_) => queuedGate.future,
    );
    await Future<void>.delayed(Duration.zero);

    final folder = _FakeFolderService(
      (uris, technicalOnly) async => uris.map(_info).toList(),
    );
    final probe = ScheduledMetadataProbe(
      folderService: folder,
      scheduler: scheduler,
    );
    final fetch = probe.fetch([
      'content://media/1',
    ], priority: ExtractionPriority.automatic);
    blockerGate.complete();
    await blocker;
    await Future<void>.delayed(const Duration(milliseconds: 25));
    queuedGate.complete();
    await queued;
    final rows = await fetch.timeout(const Duration(seconds: 2));
    expect(rows.single.uri, 'content://media/1');
    expect(scheduler.metricsSnapshot().totalRejected, greaterThan(0));
    expect(folder.slices, hasLength(1));
    release();
  });
}
