import 'dart:async';
import 'dart:convert';

import 'package:flick/providers/library_scanner_provider.dart';
import 'package:flick/providers/music_folder_import_provider.dart';
import 'package:flick/providers/songs_provider.dart';
import 'package:flick/services/artwork_backfill_tracker.dart';
import 'package:flick/services/library_scan_preferences_service.dart';
import 'package:flick/services/library_scanner_service.dart';
import 'package:flick/services/music_folder_service.dart';
import 'package:flick/services/scan_session_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _uri = 'content://music/tree/primary%3AMusic';
final _folder = MusicFolder(
  uri: _uri,
  displayName: 'Music',
  dateAdded: DateTime(2026),
);

class _Folders implements MusicFolderService {
  int picks = 0;
  MusicFolder? folder = _folder;
  Object? error;
  Completer<MusicFolder?>? pending;
  bool accessible = true;

  @override
  Future<MusicFolder?> addFolder() async {
    picks++;
    if (error != null) throw error!;
    return pending == null ? folder : pending!.future;
  }

  @override
  Future<bool> isFolderAccessible(String uri) async => accessible;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Scanner implements LibraryScannerService {
  final started = Completer<void>();
  final artworkWaitStarted = Completer<void>();
  final streams = <StreamController<ScanProgress>>[];
  final art = ValueNotifier<ArtworkBackfillProgress?>(null);
  Completer<void>? artwork;
  String? selectedUri;
  bool? prompted;
  int cancellations = 0;
  int automaticCalls = 0;
  bool? automaticPrompted;

  Stream<ScanProgress> _start({
    required String uri,
    required bool promptForMediaAccess,
  }) {
    selectedUri = uri;
    prompted = promptForMediaAccess;
    final stream = StreamController<ScanProgress>();
    streams.add(stream);
    if (!started.isCompleted) started.complete();
    return stream.stream;
  }

  @override
  Stream<ScanProgress> scanFolder(
    String uri,
    String displayName, {
    ScanMode mode = ScanMode.quick,
    bool promptForMediaAccess = false,
  }) => _start(uri: uri, promptForMediaAccess: promptForMediaAccess);

  @override
  Stream<ScanProgress> scanAutomaticLibrary({
    ScanMode mode = ScanMode.quick,
    bool promptForMediaAccess = false,
  }) {
    automaticCalls++;
    automaticPrompted = promptForMediaAccess;
    return _start(
      uri: kAutomaticLibraryFolderUri,
      promptForMediaAccess: promptForMediaAccess,
    );
  }

  void emit({
    int count = 2,
    bool complete = false,
    bool unavailable = false,
    List<ScanIssue> issues = const [],
  }) {
    streams.last.add(
      ScanProgress(
        songsFound: count,
        filesProcessed: count,
        totalFiles: 3,
        isComplete: complete,
        unavailable: unavailable,
        issues: issues,
      ),
    );
  }

  @override
  void cancelScan() => cancellations++;

  @override
  ValueListenable<ArtworkBackfillProgress?> get artworkBackfillProgress => art;

  @override
  Future<void> awaitArtworkBackfill(String uri) {
    if (!artworkWaitStarted.isCompleted) artworkWaitStarted.complete();
    return artwork?.future ?? Future.value();
  }

  void dispose() {
    for (final stream in streams) {
      unawaited(stream.close());
    }
    if (artwork case final pending? when !pending.isCompleted) {
      pending.complete();
    }
    art.dispose();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

Future<void> _useNonProgressiveCompletion() async {
  await LibraryScanPreferencesService().setProgressiveScanCompletion(false);
}

Future<void> _waitForStreams(_Scanner scanner, int count) async {
  for (var i = 0; i < 100 && scanner.streams.length < count; i++) {
    await _flush();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final session = ScanSessionController.instance;
  late ProviderContainer container;
  late _Folders folders;
  late _Scanner scanner;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    session.end();
    session.completed.value = false;
    folders = _Folders();
    scanner = _Scanner();
    container = ProviderContainer(
      overrides: [
        musicFolderServiceProvider.overrideWithValue(folders),
        libraryScannerServiceProvider.overrideWithValue(scanner),
        librarySongCountProvider.overrideWith((ref) async => 0),
      ],
    );
  });

  tearDown(() {
    container.dispose();
    scanner.dispose();
    session.end();
  });

  test(
    'opening an import surface never opens a picker or starts scanning',
    () async {
      container.read(musicFolderImportProvider);
      await _flush();
      expect(
        container.read(musicFolderImportProvider).status,
        MusicFolderImportStatus.idle,
      );
      expect(folders.picks, 0);
      expect(scanner.streams, isEmpty);
    },
  );

  test('picker cancellation and overlapping folders are recoverable', () async {
    folders.folder = null;
    final notifier = container.read(musicFolderImportProvider.notifier);
    await notifier.chooseFolder();
    expect(
      container.read(musicFolderImportProvider).status,
      MusicFolderImportStatus.cancelled,
    );
    expect(scanner.streams, isEmpty);

    folders.error = FolderAlreadyExistsException('overlap');
    await notifier.chooseFolder();
    expect(
      container.read(musicFolderImportProvider).status,
      MusicFolderImportStatus.overlapping,
    );
    expect(scanner.streams, isEmpty);
    expect(session.completed.value, isFalse);
  });

  test('picker failures do not report success or start a scan', () async {
    folders.error = StateError('picker unavailable');
    await container.read(musicFolderImportProvider.notifier).chooseFolder();
    expect(
      container.read(musicFolderImportProvider).status,
      MusicFolderImportStatus.failed,
    );
    expect(scanner.streams, isEmpty);
  });

  test(
    'selected-folder scan survives listeners leaving and rejects duplicates',
    () async {
      final listener = container.listen(musicFolderImportProvider, (_, _) {});
      final notifier = container.read(musicFolderImportProvider.notifier);
      final task = notifier.chooseFolder();
      await scanner.started.future;
      expect(scanner.selectedUri, _uri);
      expect(scanner.prompted, isTrue);
      expect(session.isVisible, isTrue);
      expect(
        (await SharedPreferences.getInstance()).containsKey(
          MusicFolderImportNotifier.checkpointKey,
        ),
        isTrue,
      );
      listener.close();
      await notifier.chooseFolder();
      expect(folders.picks, 1);
      scanner.emit();
      await _flush();
      expect(container.read(musicFolderImportProvider).progress?.songsFound, 2);
      scanner.emit(complete: true);
      await task;
      expect(
        container.read(musicFolderImportProvider).status,
        MusicFolderImportStatus.imported,
      );
      expect(session.isActive, isFalse);
      expect(session.completed.value, isTrue);
      expect(
        (await SharedPreferences.getInstance()).containsKey(
          MusicFolderImportNotifier.checkpointKey,
        ),
        isFalse,
      );
    },
  );

  test('zero supported songs is distinct from an unavailable folder', () async {
    final task = container
        .read(musicFolderImportProvider.notifier)
        .chooseFolder();
    await scanner.started.future;
    scanner.emit(count: 0, complete: true);
    await task;
    expect(
      container.read(musicFolderImportProvider).status,
      MusicFolderImportStatus.empty,
    );
  });

  test('unavailable storage never gets a completion latch', () async {
    final task = container
        .read(musicFolderImportProvider.notifier)
        .chooseFolder();
    await scanner.started.future;
    scanner.emit(complete: true, unavailable: true);
    await task;
    expect(
      container.read(musicFolderImportProvider).status,
      MusicFolderImportStatus.unavailable,
    );
    expect(session.completed.value, isFalse);
  });

  test('Stop cannot turn a late terminal event into success', () async {
    final notifier = container.read(musicFolderImportProvider.notifier);
    final task = notifier.chooseFolder();
    await scanner.started.future;
    notifier.stop();
    scanner.emit(complete: true);
    await task;
    expect(scanner.cancellations, 1);
    expect(
      container.read(musicFolderImportProvider).status,
      MusicFolderImportStatus.cancelled,
    );
    expect(session.completed.value, isFalse);
    expect(session.isActive, isFalse);
  });

  test('floating Stop cancels the same app-scoped import', () async {
    final task = container
        .read(musicFolderImportProvider.notifier)
        .chooseFolder();
    await scanner.started.future;
    session.stop();
    scanner.emit(complete: true);
    await task;
    expect(
      container.read(musicFolderImportProvider).status,
      MusicFolderImportStatus.cancelled,
    );
    expect(session.completed.value, isFalse);
  });

  test(
    'scan errors allow retry without picking or registering again',
    () async {
      final notifier = container.read(musicFolderImportProvider.notifier);
      final task = notifier.chooseFolder();
      await scanner.started.future;
      scanner.streams.last.addError(StateError('storage disconnected'));
      await task;
      expect(
        container.read(musicFolderImportProvider).status,
        MusicFolderImportStatus.failed,
      );
      expect(session.completed.value, isFalse);
      final retry = notifier.retry();
      await _flush();
      expect(scanner.streams, hasLength(2));
      scanner.emit(complete: true);
      await retry;
      expect(folders.picks, 1);
      expect(
        container.read(musicFolderImportProvider).status,
        MusicFolderImportStatus.imported,
      );
    },
  );

  test(
    'existing Settings jobs are not replaced, including during the picker',
    () async {
      folders.pending = Completer<MusicFolder?>();
      final task = container
          .read(musicFolderImportProvider.notifier)
          .chooseFolder();
      final generation = session.begin(
        title: 'ReplayGain',
        kind: ScanSessionKind.replayGain,
        onCancel: () {},
      );
      folders.pending!.complete(_folder);
      await task;
      expect(session.isCurrent(generation), isTrue);
      expect(
        container.read(musicFolderImportProvider).status,
        MusicFolderImportStatus.busy,
      );
      expect(scanner.streams, isEmpty);
      await container.read(musicFolderImportProvider.notifier).chooseFolder();
      expect(folders.picks, 1);
    },
  );

  test(
    'progressive completion imports immediately while artwork runs in background',
    () async {
      scanner.artwork = Completer<void>();
      final task = container
          .read(musicFolderImportProvider.notifier)
          .chooseFolder();
      await scanner.started.future;
      scanner.emit(complete: true);
      await task;
      expect(
        container.read(musicFolderImportProvider).status,
        MusicFolderImportStatus.imported,
      );
      expect(scanner.artworkWaitStarted.isCompleted, isFalse);
      expect(session.postProcessing.value, isFalse);
      expect(session.completed.value, isTrue);
      expect(session.isActive, isFalse);
    },
  );

  test(
    'a scan stream ending without completion retries once and recovers',
    () async {
      final task = container
          .read(musicFolderImportProvider.notifier)
          .chooseFolder();
      await scanner.started.future;
      scanner.emit(count: 1);
      await scanner.streams.first.close();
      await _waitForStreams(scanner, 2);
      expect(scanner.streams, hasLength(2));
      scanner.emit(complete: true);
      await task;
      expect(
        container.read(musicFolderImportProvider).status,
        MusicFolderImportStatus.imported,
      );
      expect(session.completed.value, isTrue);
    },
  );

  test('repeated incomplete scans surface an actionable issue', () async {
    final task = container
        .read(musicFolderImportProvider.notifier)
        .chooseFolder();
    await scanner.started.future;
    await scanner.streams.first.close();
    await _waitForStreams(scanner, 2);
    await scanner.streams.last.close();
    await task;
    final state = container.read(musicFolderImportProvider);
    expect(state.status, MusicFolderImportStatus.failed);
    expect(state.issue?.kind, ScanIssueKind.incomplete);
  });

  test(
    'transient unavailable access retries once when folder is still granted',
    () async {
      final task = container
          .read(musicFolderImportProvider.notifier)
          .chooseFolder();
      await scanner.started.future;
      scanner.emit(
        complete: true,
        unavailable: true,
        issues: const [
          ScanIssue(kind: ScanIssueKind.permission, message: 'lost access'),
        ],
      );
      await _waitForStreams(scanner, 2);
      expect(scanner.streams, hasLength(2));
      scanner.emit(complete: true);
      await task;
      expect(
        container.read(musicFolderImportProvider).status,
        MusicFolderImportStatus.imported,
      );
    },
  );

  test('genuinely lost folder access is not retried forever', () async {
    folders.accessible = false;
    final task = container
        .read(musicFolderImportProvider.notifier)
        .chooseFolder();
    await scanner.started.future;
    scanner.emit(
      complete: true,
      unavailable: true,
      issues: const [
        ScanIssue(kind: ScanIssueKind.permission, message: 'lost access'),
      ],
    );
    await task;
    expect(scanner.streams, hasLength(1));
    final state = container.read(musicFolderImportProvider);
    expect(state.status, MusicFolderImportStatus.unavailable);
    expect(state.issue?.message, 'lost access');
    expect(session.completed.value, isFalse);
  });

  test(
    'Skip artwork finishes without cancelling background enrichment',
    () async {
      await _useNonProgressiveCompletion();
      scanner.artwork = Completer<void>();
      final task = container
          .read(musicFolderImportProvider.notifier)
          .chooseFolder();
      await scanner.started.future;
      scanner.emit(complete: true);
      await scanner.artworkWaitStarted.future;
      expect(session.postProcessing.value, isTrue);
      session.requestSkip();
      await task;
      expect(
        container.read(musicFolderImportProvider).status,
        MusicFolderImportStatus.imported,
      );
      expect(scanner.cancellations, 0);
      expect(scanner.artwork!.isCompleted, isFalse);
    },
  );

  test(
    'artwork work retains the original scan counters through Stop',
    () async {
      await _useNonProgressiveCompletion();
      scanner.artwork = Completer<void>();
      final notifier = container.read(musicFolderImportProvider.notifier);
      final task = notifier.chooseFolder();
      await scanner.started.future;
      scanner.emit(count: 3, complete: true);
      await scanner.artworkWaitStarted.future;
      scanner.art.value = const ArtworkBackfillProgress(
        completed: 1,
        total: 20,
      );
      final enriching = container.read(musicFolderImportProvider);
      expect(enriching.progress?.filesProcessed, 1);
      expect(enriching.progress?.totalFiles, 20);
      expect(enriching.scanProgress?.filesProcessed, 3);
      expect(enriching.scanProgress?.totalFiles, 3);
      notifier.stop();
      expect(
        container.read(musicFolderImportProvider).scanProgress?.totalFiles,
        3,
      );
      await task;
      expect(
        container.read(musicFolderImportProvider).status,
        MusicFolderImportStatus.cancelled,
      );
    },
  );

  test(
    'Stop also releases an artwork wait without reporting success',
    () async {
      await _useNonProgressiveCompletion();
      scanner.artwork = Completer<void>();
      final notifier = container.read(musicFolderImportProvider.notifier);
      final task = notifier.chooseFolder();
      await scanner.started.future;
      scanner.emit(complete: true);
      await scanner.artworkWaitStarted.future;
      notifier.stop();
      await task;
      expect(
        container.read(musicFolderImportProvider).status,
        MusicFolderImportStatus.cancelled,
      );
      expect(session.completed.value, isFalse);
    },
  );

  test('restart offers explicit recovery and never silently resumes', () async {
    SharedPreferences.setMockInitialValues({
      MusicFolderImportNotifier.checkpointKey: jsonEncode({
        'uri': _uri,
        'name': 'Music',
      }),
      'onboarding_completed': true,
      'tutorial_completed': true,
    });
    container.read(musicFolderImportProvider);
    await _flush();
    expect(
      container.read(musicFolderImportProvider).status,
      MusicFolderImportStatus.interrupted,
    );
    expect(folders.picks, 0);
    expect(scanner.streams, isEmpty);
    final task = container.read(musicFolderImportProvider.notifier).retry();
    await scanner.started.future;
    scanner.emit(complete: true);
    await task;
    expect(scanner.selectedUri, _uri);
    expect(folders.picks, 0);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('onboarding_completed'), isTrue);
    expect(prefs.getBool('tutorial_completed'), isTrue);
  });

  test('cancelling a replacement picker preserves interrupted retry', () async {
    SharedPreferences.setMockInitialValues({
      MusicFolderImportNotifier.checkpointKey: jsonEncode({
        'uri': _uri,
        'name': 'Music',
      }),
    });
    final notifier = container.read(musicFolderImportProvider.notifier);
    await _flush();
    folders.folder = null;
    await notifier.chooseFolder();
    expect(container.read(musicFolderImportProvider).folderUri, _uri);
    final task = notifier.retry();
    await scanner.started.future;
    scanner.emit(complete: true);
    await task;
    expect(folders.picks, 1);
    expect(scanner.selectedUri, _uri);
  });

  for (final saved in ['not JSON', '{"uri":"","name":"Music"}', '[]']) {
    test('malformed recovery data never starts a scan: $saved', () async {
      SharedPreferences.setMockInitialValues({
        MusicFolderImportNotifier.checkpointKey: saved,
      });
      container.read(musicFolderImportProvider);
      await _flush();
      expect(
        container.read(musicFolderImportProvider).status,
        MusicFolderImportStatus.idle,
      );
      expect(folders.picks, 0);
      expect(scanner.streams, isEmpty);
    });
  }

  test(
    'container disposal releases its session and retains recovery',
    () async {
      final task = container
          .read(musicFolderImportProvider.notifier)
          .chooseFolder();
      await scanner.started.future;
      container.dispose();
      expect(session.isActive, isFalse);
      expect(scanner.cancellations, 1);
      scanner.emit(complete: true);
      await task;
      expect(
        (await SharedPreferences.getInstance()).containsKey(
          MusicFolderImportNotifier.checkpointKey,
        ),
        isTrue,
      );
      // Give tearDown a live container; the disposed owner must not be reused.
      container = ProviderContainer();
    },
  );
  test('automatic discovery scans globally and opts in on success', () async {
    final listener = container.listen(musicFolderImportProvider, (_, _) {});
    final notifier = container.read(musicFolderImportProvider.notifier);
    final task = notifier.discoverAutomatically();
    await scanner.started.future;

    expect(scanner.automaticCalls, 1);
    expect(scanner.prompted, isTrue);
    expect(scanner.automaticPrompted, isTrue);
    expect(
      container.read(musicFolderImportProvider).folderUri,
      kAutomaticLibraryFolderUri,
    );

    scanner.emit(complete: true);
    await task;
    expect(
      container.read(musicFolderImportProvider).status,
      MusicFolderImportStatus.imported,
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(kAutomaticDiscoveryEnabledKey), isTrue);
    expect(session.isActive, isFalse);
    listener.close();
  });

  test(
    'automatic discovery does not opt in when permission is unavailable',
    () async {
      final listener = container.listen(musicFolderImportProvider, (_, _) {});
      final notifier = container.read(musicFolderImportProvider.notifier);
      final task = notifier.discoverAutomatically();
      await scanner.started.future;
      scanner.emit(complete: true, unavailable: true);
      await task;
      expect(
        container.read(musicFolderImportProvider).status,
        MusicFolderImportStatus.unavailable,
      );
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(kAutomaticDiscoveryEnabledKey), isNull);
      listener.close();
    },
  );
}
