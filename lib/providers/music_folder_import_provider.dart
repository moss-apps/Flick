import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flick/l10n/l10n.dart';
import 'package:flick/providers/library_scan_preferences_provider.dart';
import 'package:flick/services/library_scan_preferences_service.dart';
import 'package:flick/services/library_scanner_service.dart';
import 'package:flick/services/music_folder_service.dart';
import 'package:flick/services/permission_service.dart';
import 'package:flick/services/scan_session_controller.dart';
import 'package:flick/services/scanner/scan_authority.dart';

import 'library_scanner_provider.dart';
import 'songs_provider.dart';

final musicFolderServiceProvider = Provider<MusicFolderService>(
  (ref) => MusicFolderService(),
);

enum MusicFolderImportStatus {
  idle,
  picking,
  scanning,
  stopping,
  imported,
  empty,
  cancelled,
  unavailable,
  failed,
  overlapping,
  busy,
  interrupted,
}

class MusicFolderImportState {
  const MusicFolderImportState({
    this.status = MusicFolderImportStatus.idle,
    this.folderUri,
    this.folderName,
    this.progress,
    this.scanProgress,
    this.issue,
  });

  final MusicFolderImportStatus status;
  final String? folderUri;
  final String? folderName;
  final ScanProgress? progress;

  /// Actionable explanation when the import failed or a folder was unavailable.
  final ScanIssue? issue;

  /// Retains song-scan counters when [progress] switches to artwork work.
  final ScanProgress? scanProgress;

  bool get isBusy =>
      status == MusicFolderImportStatus.picking ||
      status == MusicFolderImportStatus.scanning ||
      status == MusicFolderImportStatus.stopping;
}

/// Owns folder selection and its scan, not the screen that started it.
///
/// SAF grants, scan routing, metadata and artwork still use the existing
/// services. A durable checkpoint offers an explicit retry after process death;
/// reopening Flick never silently starts a scan or a permission prompt.
class MusicFolderImportNotifier extends Notifier<MusicFolderImportState> {
  static const checkpointKey = 'music_folder_import_pending';
  final _session = ScanSessionController.instance;
  LibraryScannerService? _scanner;
  int? _generation;
  bool _stopped = false;
  int _operation = 0;
  Completer<void>? _stopSignal;

  @override
  MusicFolderImportState build() {
    Future.microtask(_restoreCheckpoint);
    ref.onDispose(() {
      if (_generation case final generation?
          when _session.isCurrent(generation)) {
        _scanner?.cancelScan();
        _session.end(generation);
      }
      if (_stopSignal case final signal? when !signal.isCompleted) {
        signal.complete();
      }
    });
    return const MusicFolderImportState();
  }

  Future<void> _restoreCheckpoint() async {
    final operation = _operation;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted || operation != _operation) return;
      final saved = prefs.getString(checkpointKey);
      if (saved == null) return;
      final dynamic decoded = jsonDecode(saved);
      if (decoded is! Map ||
          decoded['uri'] is! String ||
          (decoded['uri'] as String).trim().isEmpty ||
          decoded['name'] is! String ||
          (decoded['name'] as String).trim().isEmpty) {
        await prefs.remove(checkpointKey);
        return;
      }
      state = MusicFolderImportState(
        status: MusicFolderImportStatus.interrupted,
        folderUri: decoded['uri'] as String,
        folderName: decoded['name'] as String,
      );
    } catch (error) {
      // A malformed checkpoint or unavailable preferences must not block import.
      debugPrint('Could not restore music import: $error');
    }
  }

  bool _canStart() {
    if (state.isBusy) return false;
    if (_session.isActive) {
      state = MusicFolderImportState(
        status: MusicFolderImportStatus.busy,
        folderUri: state.folderUri,
        folderName: state.folderName,
      );
      return false;
    }
    return true;
  }

  Future<void> chooseFolder() async {
    if (!_canStart()) return;
    _operation++;
    final previous = state;
    state = MusicFolderImportState(
      status: MusicFolderImportStatus.picking,
      folderUri: previous.folderUri,
      folderName: previous.folderName,
    );
    try {
      // No broad storage permission is required to select a SAF tree.
      final folder = await ref.read(musicFolderServiceProvider).addFolder();
      if (!ref.mounted) return;
      if (folder == null) {
        state = MusicFolderImportState(
          status: MusicFolderImportStatus.cancelled,
          folderUri: previous.folderUri,
          folderName: previous.folderName,
        );
        return;
      }
      await _scan(folder.uri, folder.displayName);
    } on FolderAlreadyExistsException {
      if (ref.mounted) {
        state = MusicFolderImportState(
          status: MusicFolderImportStatus.overlapping,
          folderUri: previous.folderUri,
          folderName: previous.folderName,
        );
      }
    } catch (error, stack) {
      debugPrint('Music folder import failed: $error\n$stack');
      if (ref.mounted) {
        state = MusicFolderImportState(
          status: MusicFolderImportStatus.failed,
          folderUri: previous.folderUri,
          folderName: previous.folderName,
          issue: classifyScanIssue(error),
        );
      }
    }
  }

  Future<void> discoverAutomatically() async {
    if (!_canStart()) return;
    _operation++;
    await _scan(
      kAutomaticLibraryFolderUri,
      l10n.englishForFilipino.automaticDiscovery,
    );
  }

  Future<void> retry() async {
    if (!_canStart()) return;
    final uri = state.folderUri;
    final name = state.folderName;
    if (uri == null || name == null) return chooseFolder();
    _operation++;
    await _scan(uri, name);
  }

  void _requestStop() {
    _stopped = true;
    _scanner?.cancelScan();
    if (_stopSignal case final signal? when !signal.isCompleted) {
      signal.complete();
    }
    if (ref.mounted && state.status == MusicFolderImportStatus.scanning) {
      state = MusicFolderImportState(
        status: MusicFolderImportStatus.stopping,
        folderUri: state.folderUri,
        folderName: state.folderName,
        progress: state.progress,
        scanProgress: state.scanProgress,
        issue: state.issue,
      );
    }
  }

  void stop() {
    _requestStop();
    if (_generation case final generation?
        when _session.isCurrent(generation)) {
      _session.end(generation);
    }
  }

  Future<void> _scan(String uri, String name) async {
    // Another Settings job can start while the Android picker is open.
    if (_session.isActive) {
      state = MusicFolderImportState(
        status: MusicFolderImportStatus.busy,
        folderUri: uri,
        folderName: name,
      );
      return;
    }
    _stopped = false;
    _stopSignal = Completer<void>();
    state = MusicFolderImportState(
      status: MusicFolderImportStatus.scanning,
      folderUri: uri,
      folderName: name,
    );
    ScanProgress? last;
    ScanIssue? issue;
    var result = MusicFolderImportStatus.failed;
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        checkpointKey,
        jsonEncode({'uri': uri, 'name': name}),
      );
      if (!ref.mounted || _stopped) return;
      if (_session.isActive) {
        result = MusicFolderImportStatus.busy;
        return;
      }
      final scanner = ref.read(libraryScannerServiceProvider);
      _scanner = scanner;
      final generation = _generation = _session.begin(
        title: name,
        kind: ScanSessionKind.scan,
        onCancel: _requestStop,
      );
      // Embedded import surfaces have no full-screen scan overlay to minimize.
      // The existing pill takes over as soon as the user reaches the shell.
      _session.overlayDismissed(generation);
      final progressive = await _progressiveScanCompletion();

      // A foreground scan can be interrupted without a terminal event when a
      // background observer scan owns the root or MediaStore events invalidate
      // its authority. Verify access and retry that transient failure once.
      for (var attempt = 1; attempt <= 2; attempt++) {
        final authorityReady = await _waitForExternalScan(uri, generation);
        if (!authorityReady) {
          result = MusicFolderImportStatus.cancelled;
          break;
        }
        if (_stopped || !ref.mounted || !_session.isCurrent(generation)) {
          result = MusicFolderImportStatus.cancelled;
          break;
        }
        ScanProgress? attemptLast;
        ScanIssue? attemptIssue;
        try {
          final automatic = isAutomaticLibraryFolderUri(uri);
          final progressStream = automatic
              ? scanner.scanAutomaticLibrary(promptForMediaAccess: true)
              : scanner.scanFolder(uri, name, promptForMediaAccess: true);
          await for (final progress in progressStream) {
            if (!ref.mounted || !_session.isCurrent(generation) || _stopped) {
              break;
            }
            attemptLast = progress;
            last = progress;
            final transientUnavailable =
                attempt == 1 &&
                progress.isComplete &&
                progress.unavailable &&
                _isTransientScanIssue(progress.primaryIssue);
            if (!transientUnavailable) {
              _publish(uri, name, generation, progress);
            }
            if (progress.isComplete) break;
          }
        } catch (error, stack) {
          attemptIssue = classifyScanIssue(error, folderName: name);
          debugPrint(
            'Music folder scan failed (attempt $attempt): $error\n$stack',
          );
        }

        if (_stopped || !ref.mounted || !_session.isCurrent(generation)) {
          result = MusicFolderImportStatus.cancelled;
          break;
        }

        if (attemptIssue == null &&
            attemptLast?.isComplete == true &&
            attemptLast!.unavailable) {
          final canRetryTransient =
              attempt == 1 && _isTransientScanIssue(attemptLast.primaryIssue);
          if (canRetryTransient && await _isAccessConfirmed(uri)) {
            if (_stopped || !_session.isCurrent(generation)) {
              result = MusicFolderImportStatus.cancelled;
              break;
            }
            continue;
          }
          issue = attemptLast.primaryIssue;
          result = MusicFolderImportStatus.unavailable;
          break;
        }

        if (attemptIssue == null &&
            attemptLast?.isComplete == true &&
            attemptLast!.resolvedOutcome != ScanOutcome.failed) {
          last = attemptLast;
          if (!progressive) {
            await _waitForArtwork(uri, name, generation, attemptLast);
          }
          result = _stopped || !_session.isCurrent(generation)
              ? MusicFolderImportStatus.cancelled
              : attemptLast.songsFound > 0
              ? MusicFolderImportStatus.imported
              : MusicFolderImportStatus.empty;
          if (result == MusicFolderImportStatus.imported ||
              result == MusicFolderImportStatus.empty) {
            _session.markCompleted();
          }
          break;
        }

        if (attemptIssue == null &&
            attemptLast?.isComplete == true &&
            attemptLast!.primaryIssue != null) {
          attemptIssue = attemptLast.primaryIssue;
        }

        if (attemptIssue != null) {
          issue = attemptIssue;
          result = MusicFolderImportStatus.failed;
          break;
        }

        // The stream ended without a terminal progress event. Invalidation,
        // cancellation by another owner, or a transient provider hiccup can
        // all look like this; retry once before surfacing an error.
        if (attempt == 1) {
          final confirmed = await _isAccessConfirmed(uri);
          if (!confirmed) {
            issue = ScanIssue(
              kind: ScanIssueKind.storage,
              message: l10n.scanIssueStorage,
              folderName: name,
            );
            result = MusicFolderImportStatus.failed;
            break;
          }
          if (_stopped || !_session.isCurrent(generation)) {
            result = MusicFolderImportStatus.cancelled;
            break;
          }
          continue;
        }
        issue = ScanIssue(
          kind: ScanIssueKind.incomplete,
          message: l10n.scanIssueIncomplete,
          folderName: name,
        );
        result = MusicFolderImportStatus.failed;
        break;
      }
    } catch (error, stack) {
      issue = classifyScanIssue(error, folderName: name);
      debugPrint('Music folder scan failed: $error\n$stack');
    } finally {
      if (_generation case final generation?) _session.end(generation);
      _generation = null;
      _scanner = null;
      // Leave the checkpoint intact if the owning container is torn down.
      if (ref.mounted) {
        try {
          await prefs?.remove(checkpointKey);
        } catch (error) {
          debugPrint('Could not clear music import checkpoint: $error');
        }
        if (ref.mounted) {
          if (isAutomaticLibraryFolderUri(uri) &&
              !_stopped &&
              (result == MusicFolderImportStatus.imported ||
                  result == MusicFolderImportStatus.empty)) {
            try {
              await AutomaticLibraryPreferencesService().setEnabled(true);
              ref.invalidate(libraryScanPreferencesProvider);
            } catch (error) {
              debugPrint('Could not persist automatic discovery: $error');
            }
          }
          ref.invalidate(librarySongCountProvider);
          ref.invalidate(musicFoldersProvider);
          state = MusicFolderImportState(
            status: _stopped ? MusicFolderImportStatus.cancelled : result,
            folderUri: uri,
            folderName: name,
            progress: last,
            issue: issue ?? last?.primaryIssue,
          );
        }
      }
    }
  }

  Future<bool> _progressiveScanCompletion() async {
    try {
      final preferences = await ref
          .read(libraryScanPreferencesServiceProvider)
          .getPreferences();
      return preferences.progressiveScanCompletion;
    } catch (error) {
      debugPrint('Could not read scan preferences: $error');
      return const LibraryScanPreferences().progressiveScanCompletion;
    }
  }

  bool _isTransientScanIssue(ScanIssue? issue) {
    if (issue == null) return false;
    return issue.kind == ScanIssueKind.permission ||
        issue.kind == ScanIssueKind.storage ||
        issue.kind == ScanIssueKind.incomplete;
  }

  Future<bool> _isAccessConfirmed(String uri) async {
    if (isAutomaticLibraryFolderUri(uri)) {
      try {
        return await PermissionService().hasStoragePermission();
      } catch (_) {
        return false;
      }
    }
    try {
      return await ref.read(musicFolderServiceProvider).isFolderAccessible(uri);
    } catch (error) {
      // Test doubles and platform backends without the check cannot prove the
      // folder is gone; allow one bounded retry rather than failing at once.
      debugPrint('Could not verify folder access: $error');
      return true;
    }
  }

  Future<bool> _waitForExternalScan(String uri, int generation) async {
    final rootKey = normalizeFolderIdentifier(uri);
    var waitedMs = 0;
    while (ScanAuthority.instance.hasActiveScan(rootKey)) {
      if (_stopped || !ref.mounted || !_session.isCurrent(generation)) {
        return false;
      }
      if (waitedMs >= 30000) break;
      await Future<void>.delayed(const Duration(milliseconds: 50));
      waitedMs += 50;
    }
    return true;
  }

  void _publish(
    String uri,
    String name,
    int generation,
    ScanProgress progress, {
    ScanProgress? scanProgress,
  }) {
    _session.update(generation, progress);
    state = MusicFolderImportState(
      status: MusicFolderImportStatus.scanning,
      folderUri: uri,
      folderName: name,
      progress: progress,
      scanProgress: scanProgress,
      issue: progress.primaryIssue,
    );
  }

  Future<void> _waitForArtwork(
    String uri,
    String name,
    int generation,
    ScanProgress last,
  ) async {
    final scanner = _scanner!;
    _session.postProcessing.value = true;
    final skipped = Completer<void>();
    void onSkip() {
      if (!skipped.isCompleted) skipped.complete();
    }

    void onProgress() {
      final art = scanner.artworkBackfillProgress.value;
      if (art == null || !ref.mounted || !_session.isCurrent(generation)) {
        return;
      }
      _publish(
        uri,
        name,
        generation,
        last.copyWith(
          phase: l10n.englishForFilipino.loadingArtwork,
          filesProcessed: art.completed,
          totalFiles: art.total,
          isComplete: false,
        ),
        scanProgress: last,
      );
    }

    scanner.artworkBackfillProgress.addListener(onProgress);
    _session.skipRequests.addListener(onSkip);
    onProgress();
    try {
      await Future.any<void>([
        scanner.awaitArtworkBackfill(uri).catchError((Object error) {
          debugPrint('Artwork backfill wait failed: $error');
        }),
        skipped.future,
        _stopSignal!.future,
      ]);
    } finally {
      scanner.artworkBackfillProgress.removeListener(onProgress);
      _session.skipRequests.removeListener(onSkip);
      if (_session.isCurrent(generation)) {
        _session.postProcessing.value = false;
      }
    }
  }
}

final musicFolderImportProvider =
    NotifierProvider<MusicFolderImportNotifier, MusicFolderImportState>(
      MusicFolderImportNotifier.new,
    );
