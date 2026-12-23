import 'dart:async';
import 'dart:ffi';
import 'dart:io';

import 'package:flick/data/database.dart';
import 'package:flick/features/settings/widgets/network_connection_widgets.dart';
import 'package:flick/models/song.dart';
import 'package:flick/services/network_policy.dart';
import 'package:flick/services/network_storage_preferences.dart';
import 'package:flick/services/network_storage_service.dart';
import 'package:flick/services/network_transfer_service.dart';
import 'package:flick/services/offline_download_manager.dart';
import 'package:flick/services/offline_download_repository.dart';
import 'package:flick/services/sources/network_source_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import 'isar_core_test_helper.dart';

class _AlwaysUnmeteredPolicy extends NetworkPolicy {
  @override
  Future<bool> isUnmetered() async => true;

  @override
  Stream<bool> get changes => const Stream.empty();
}

class _FakeBackground extends Fake implements OfflineDownloadBackgroundBridge {
  final schedules = <bool>[];
  int cancels = 0;
  final progress = <({String title, String text, int received, int total})>[];
  final completions = <({String title, String body})>[];

  @override
  Future<void> schedule({required bool wifiOnly}) async {
    schedules.add(wifiOnly);
  }

  @override
  Future<void> cancel() async {
    cancels++;
  }

  @override
  Future<void> reportProgress({
    required String title,
    required String text,
    required int receivedBytes,
    required int totalBytes,
  }) async {
    progress.add((
      title: title,
      text: text,
      received: receivedBytes,
      total: totalBytes,
    ));
  }

  @override
  Future<void> notifyComplete({
    required String title,
    required String body,
  }) async {
    completions.add((title: title, body: body));
  }
}

class _FakeSourceService extends Fake implements NetworkSourceService {
  _FakeSourceService(
    this.sourceDir, {
    Map<String, Completer<void>>? gates,
    Map<String, Object>? failures,
    this.sizeKnown = true,
  }) : gates = gates ?? {},
       failures = failures ?? {};

  final Directory sourceDir;
  final Map<String, Completer<void>> gates;
  final Map<String, Object> failures;
  final bool sizeKnown;

  @override
  Future<String> stream(
    NetworkServerEntity server,
    String remoteId, {
    String? extension,
    void Function(double progress)? onProgress,
    NetworkTransferCancelToken? cancelToken,
    bool durable = false,
  }) {
    return NetworkTransferCoordinator.instance.download(
      serverId: server.id,
      remoteId: remoteId,
      durable: durable,
      cancelToken: cancelToken,
      onProgress: onProgress == null
          ? null
          : (progress) {
              final fraction = progress.fraction;
              if (fraction != null) onProgress(fraction);
            },
      start: (token, report) async {
        const size = 4096;
        final total = sizeKnown ? size : 0;
        final file = File(
          p.join(sourceDir.path, 'source_${server.id}_$remoteId.flac'),
        );
        await file.parent.create(recursive: true);
        await file.writeAsBytes(List<int>.filled(size, 7));
        report(
          NetworkTransferProgress(receivedBytes: size ~/ 4, totalBytes: total),
        );
        final gate = gates[remoteId];
        if (gate != null) await gate.future;
        token.throwIfCancelled();
        final failure = failures[remoteId];
        if (failure != null) throw failure;
        report(NetworkTransferProgress(receivedBytes: size, totalBytes: total));
        return file.path;
      },
    );
  }
}

class _PausingRepository extends OfflineDownloadRepository {
  _PausingRepository({required super.isar});

  final submittingAlbum = Completer<void>();
  final allowAlbum = Completer<void>();

  @override
  Future<void> queueJob({
    required Song song,
    required int serverId,
    required String protocol,
    String? ownerKey,
  }) async {
    if (song.remoteId == 'r2') {
      submittingAlbum.complete();
      await allowAlbum.future;
    }
    await super.queueJob(
      song: song,
      serverId: serverId,
      protocol: protocol,
      ownerKey: ownerKey,
    );
  }
}

Song _song(int serverId, String id, String remoteId, {String? album}) => Song(
  id: id,
  title: 'Track $id',
  artist: 'Artist',
  album: album ?? 'Album',
  duration: const Duration(minutes: 3),
  fileType: 'FLAC',
  filePath: 'subsonic://$serverId/$remoteId',
  sourceType: 'subsonic',
  remoteId: remoteId,
  remoteServerId: serverId,
);

Future<void> _waitFor(FutureOr<bool> Function() condition) async {
  final stopwatch = Stopwatch()..start();
  while (!await condition()) {
    if (stopwatch.elapsed > const Duration(seconds: 5)) {
      fail('Timed out waiting for download state');
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final corePath = findIsarCoreLibrary();
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  late Directory tempDir;
  late OfflineDownloadRepository repository;
  late NetworkStorageService storage;
  late int serverId;

  setUpAll(() async {
    if (corePath == null) return;
    await Isar.initializeIsarCore(libraries: {Abi.current(): corePath});
    tempDir = await Directory.systemTemp.createTemp('offline_manager_test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProvider, (_) async => tempDir.path);
    await Database.init();
  });

  setUp(() async {
    if (corePath == null) return;
    await Database.instance.writeTxn(() => Database.instance.clear());
    SharedPreferences.setMockInitialValues({
      'network_wifi_only_downloads': false,
    });
    await NetworkStoragePreferences.load();
    repository = OfflineDownloadRepository(isar: Database.instance);
    storage = NetworkStorageService(
      volumesLoader: () async => [
        OfflineStorageVolume(
          id: 'internal',
          label: 'Internal',
          rootPath: p.join(tempDir.path, 'downloads'),
          availableBytes: 1 << 40,
          isInternal: true,
        ),
      ],
    );
    final server = NetworkServerEntity()
      ..label = 'Test server'
      ..protocol = 'subsonic'
      ..baseUrl = 'http://example.test';
    await Database.instance.writeTxn(
      () => Database.instance.networkServerEntitys.put(server),
    );
    serverId = server.id;
  });

  tearDownAll(() async {
    if (corePath == null) return;
    await Database.close();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProvider, null);
    await tempDir.delete(recursive: true);
  });

  OfflineDownloadManager managerFor(
    _FakeBackground background,
    _FakeSourceService source, {
    OfflineDownloadRepository? downloadRepository,
  }) {
    final manager = OfflineDownloadManager(
      repository: downloadRepository ?? repository,
      storage: storage,
      policy: _AlwaysUnmeteredPolicy(),
      background: background,
      sourceServiceFor: (_) => source,
    );
    addTearDown(manager.dispose);
    return manager;
  }

  test(
    'reports live progress and one completion notification per track',
    () async {
      if (corePath == null) return;
      final gate = Completer<void>();
      final background = _FakeBackground();
      final source = _FakeSourceService(
        Directory(p.join(tempDir.path, 'sources')),
        gates: {'r1': gate},
      );
      final manager = managerFor(background, source);
      addTearDown(() {
        if (!gate.isCompleted) gate.complete();
      });
      final song = _song(serverId, '1', 'r1');

      await manager.enqueueTrack(song);
      await _waitFor(() => manager.progressForSong('1')?.receivedBytes == 1024);
      final active = manager.progressForSong('1')!;
      expect(active.receivedBytes, 1024);
      expect(active.totalBytes, 4096);
      expect(active.fraction, 0.25);
      expect(active.status, 'running');
      await _waitFor(
        () => background.progress.any((entry) => entry.text.contains('25%')),
      );
      final progress = background.progress.firstWhere(
        (entry) => entry.text.contains('25%'),
      );
      expect(progress.title, 'Track 1');
      expect(progress.received, 1024);
      expect(progress.total, 4096);
      expect(progress.text, contains('KB'));

      gate.complete();
      await _waitFor(() => background.completions.isNotEmpty);
      expect(background.completions, hasLength(1));
      expect(background.completions.single.title, 'Download complete');
      expect(
        background.completions.single.body,
        'Track 1 is available offline',
      );
      expect(manager.progress, isEmpty);
      expect(background.schedules, isNotEmpty);
      expect(background.cancels, greaterThanOrEqualTo(1));
      expect(await repository.getJobs(), isEmpty);
      expect(await repository.getByTrack(serverId, 'r1'), isNotNull);
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );

  test(
    'keeps unknown-size transfers indeterminate through validation',
    () async {
      if (corePath == null) return;
      final background = _FakeBackground();
      final source = _FakeSourceService(
        Directory(p.join(tempDir.path, 'sources')),
        sizeKnown: false,
      );
      final manager = managerFor(background, source);
      final fractions = <double?>[];
      manager.addListener(() {
        final progress = manager.progressForSong('1');
        if (progress != null) fractions.add(progress.fraction);
      });

      await manager.enqueueTrack(_song(serverId, '1', 'r1'));
      await _waitFor(() => background.completions.isNotEmpty);
      expect(fractions, isNotEmpty);
      expect(fractions, everyElement(isNull));
      expect(background.progress, isNotEmpty);
      expect(background.progress.map((entry) => entry.total), everyElement(0));
      expect(await repository.getByTrack(serverId, 'r1'), isNotNull);
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );

  test('batches an album into one completion notification', () async {
    if (corePath == null) return;
    final background = _FakeBackground();
    final source = _FakeSourceService(
      Directory(p.join(tempDir.path, 'sources')),
    );
    final manager = managerFor(background, source);
    final songs = [_song(serverId, '1', 'r1'), _song(serverId, '2', 'r2')];

    await manager.enqueueAlbum(
      serverId: serverId,
      albumName: 'Album',
      songs: songs,
    );
    await _waitFor(() => background.completions.isNotEmpty);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(background.completions, hasLength(1));
    expect(background.completions.single.title, 'Downloads complete');
    expect(
      background.completions.single.body,
      '2 tracks are available offline',
    );
    expect(await repository.getJobs(), isEmpty);
  }, skip: corePath == null ? 'Isar native core unavailable' : false);

  test('waits for a concurrent album submission before notifying', () async {
    if (corePath == null) return;
    final finishTrack = Completer<void>();
    final pausingRepository = _PausingRepository(isar: Database.instance);
    final background = _FakeBackground();
    final source = _FakeSourceService(
      Directory(p.join(tempDir.path, 'sources')),
      gates: {'r1': finishTrack},
    );
    final manager = managerFor(
      background,
      source,
      downloadRepository: pausingRepository,
    );
    addTearDown(() {
      if (!finishTrack.isCompleted) finishTrack.complete();
      if (!pausingRepository.allowAlbum.isCompleted) {
        pausingRepository.allowAlbum.complete();
      }
    });

    await manager.enqueueTrack(_song(serverId, '1', 'r1'));
    await _waitFor(() => manager.progressForSong('1')?.receivedBytes == 1024);
    final enqueue = manager.enqueueAlbum(
      serverId: serverId,
      albumName: 'Album',
      songs: [_song(serverId, '2', 'r2'), _song(serverId, '3', 'r3')],
    );
    await pausingRepository.submittingAlbum.future.timeout(
      const Duration(seconds: 5),
    );
    finishTrack.complete();
    await _waitFor(() => manager.jobs.isEmpty);
    final completionsBeforeAlbum = background.completions.length;
    pausingRepository.allowAlbum.complete();
    await enqueue;

    await _waitFor(
      () => manager.jobs.isEmpty && background.completions.isNotEmpty,
    );
    expect(completionsBeforeAlbum, 0);
    expect(background.completions, hasLength(1));
    expect(
      background.completions.single.body,
      '3 tracks are available offline',
    );
  }, skip: corePath == null ? 'Isar native core unavailable' : false);

  test('reports partial failures when a batch also completes tracks', () async {
    if (corePath == null) return;
    final gate = Completer<void>();
    addTearDown(() {
      if (!gate.isCompleted) gate.complete();
    });
    final background = _FakeBackground();
    final source = _FakeSourceService(
      Directory(p.join(tempDir.path, 'sources')),
      gates: {'r1': gate},
      failures: {'r1': const NetworkTransferException('network')},
    );
    final manager = managerFor(background, source);

    await manager.enqueueAlbum(
      serverId: serverId,
      albumName: 'Album',
      songs: [_song(serverId, '1', 'r1'), _song(serverId, '2', 'r2')],
    );
    await _waitFor(() => manager.progressForSong('1')?.receivedBytes == 1024);
    // Android can attach to a queue that is already draining in the app.
    await manager.runFromBackground();
    gate.complete();

    await _waitFor(() => background.completions.isNotEmpty);
    expect(background.completions, hasLength(1));
    expect(background.completions.single.title, 'Downloads finished');
    expect(background.completions.single.body, '1 downloaded, 1 failed');
    final remaining = await repository.getJobs();
    expect(remaining, hasLength(1));
    expect(remaining.single.status, 'failed');
  }, skip: corePath == null ? 'Isar native core unavailable' : false);

  test(
    'does not post a completion notification for a failed-only queue',
    () async {
      if (corePath == null) return;
      final background = _FakeBackground();
      final source = _FakeSourceService(
        Directory(p.join(tempDir.path, 'sources')),
        failures: {'r1': const NetworkTransferException('network')},
      );
      final manager = managerFor(background, source);

      await manager.enqueueTrack(_song(serverId, '1', 'r1'));
      await _waitFor(() async {
        final jobs = await repository.getJobs();
        return jobs.length == 1 && jobs.single.status == 'failed';
      });
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(background.completions, isEmpty);
      expect(background.cancels, greaterThanOrEqualTo(1));
    },
    skip: corePath == null ? 'Isar native core unavailable' : false,
  );

  test(
    'progress labels include percentage and byte counts only when known',
    () {
      final text = formatDownloadProgressText(
        receivedBytes: 1024,
        totalBytes: 4096,
      );
      expect(text, contains('25%'));
      expect(text, contains('KB'));
      expect(
        formatDownloadProgressText(receivedBytes: 0, totalBytes: 0),
        isNot(contains('%')),
      );
    },
  );

  test('background bridge forwards progress and completion payloads', () async {
    const downloads = MethodChannel('com.mossapps.flick/network_downloads');
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(downloads, (call) async {
          calls.add(call);
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(downloads, null),
    );

    await OfflineDownloadBackgroundBridge.instance.reportProgress(
      title: 'Track 1',
      text: 'Downloading offline copy · 25% · 1.0 KB / 4.0 KB',
      receivedBytes: 1024,
      totalBytes: 4096,
    );
    await OfflineDownloadBackgroundBridge.instance.notifyComplete(
      title: 'Download complete',
      body: 'Track 1 is available offline',
    );

    expect(calls.map((call) => call.method), ['progress', 'complete']);
    expect(calls.first.arguments, {
      'title': 'Track 1',
      'text': 'Downloading offline copy · 25% · 1.0 KB / 4.0 KB',
      'receivedBytes': 1024,
      'totalBytes': 4096,
    });
    expect(calls.last.arguments, {
      'title': 'Download complete',
      'body': 'Track 1 is available offline',
    });
  });
}
