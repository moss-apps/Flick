import 'dart:async';
import 'music_folder_service.dart';
import 'library_scanner_service.dart';
import 'scan_session_controller.dart';
import 'scanner/scan_authority.dart';
import 'package:flick/core/utils/dev_log.dart';

class MediaStoreObserverService {
  final MusicFolderService _musicFolderService;
  final Stream<ScanProgress> Function() _scanAllFolders;
  final DateTime Function() _clock;

  StreamSubscription? _subscription;
  Timer? _debounce;
  bool _isProcessing = false;
  bool _pendingRescan = false;
  String? _pendingInvalidationReason;
  DateTime? _pausedAt;

  MediaStoreObserverService({
    MusicFolderService? musicFolderService,
    Stream<ScanProgress> Function()? scanAllFolders,
    DateTime Function()? clock,
  })  : _musicFolderService = musicFolderService ?? MusicFolderService(),
        _scanAllFolders =
            scanAllFolders ?? (() => LibraryScannerService().scanAllFolders()),
        _clock = clock ?? DateTime.now;

  void start() {
    try {
      _subscription = _musicFolderService.mediaStoreChanges.listen(
        _onChange,
        onError: (e) {
          devLog('MediaStoreObserver error: $e');
        },
      );
    } catch (e) {
      devLog('MediaStoreObserver failed to start: $e');
    }
  }

  void stop() {
    _subscription?.cancel();
    _subscription = null;
    _debounce?.cancel();
    _debounce = null;
  }

  void _onChange(Map<String, dynamic> event) {
    final type = event['type'] as String?;
    final reason = type == 'storage' ? 'volume_changed' : 'mediastore_changed';
    if (ScanSessionController.instance.isActive) {
      // The user's scan owns the root. Queue both the invalidation and the
      // catch-up rescan for after it ends instead of interrupting it.
      _pendingInvalidationReason = reason;
      _scheduleAfterActiveSession();
      return;
    }
    // Invalidate before the debounce delay: an in-flight scan must not finish
    // and delete rows or publish a snapshot against pre-change assumptions.
    ScanAuthority.instance.invalidateAll(reason: reason);
    _debounce?.cancel();
    if (_isProcessing) {
      _pendingRescan = true;
      return;
    }
    _debounce = Timer(const Duration(seconds: 3), _processChange);
  }

  void notifyPaused() {
    _pausedAt = _clock();
  }

  void notifyResumed() {
    final pausedAt = _pausedAt;
    _pausedAt = null;
    // ponytail: skip catch-up rescan after brief app switches (jank, #210);
    // the MediaStore change stream still covers real changes while away.
    // Returning from the system folder picker or a permission dialog is one of
    // those brief switches: do not invalidate the scan the user just started.
    if (pausedAt != null &&
        _clock().difference(pausedAt) < const Duration(minutes: 1)) {
      return;
    }
    if (ScanSessionController.instance.isActive) {
      // A user-visible scan owns the library; queue the catch-up invalidation
      // and rescan instead of interrupting it mid-flight.
      _pendingInvalidationReason = 'app_resumed';
      _scheduleAfterActiveSession();
      return;
    }
    // Events may not be delivered while paused/backgrounded; a catch-up scan
    // must not inherit stale cache assumptions.
    ScanAuthority.instance.invalidateAll(reason: 'app_resumed');
    _debounce?.cancel();
    if (_isProcessing) {
      _pendingRescan = true;
      return;
    }
    _debounce = Timer(const Duration(seconds: 1), _processChange);
  }

  void _scheduleAfterActiveSession() {
    _debounce?.cancel();
    _pendingRescan = true;
    _debounce = Timer(const Duration(seconds: 1), _processChange);
  }

  Future<void> _processChange() async {
    if (_isProcessing) {
      _pendingRescan = true;
      return;
    }
    if (ScanSessionController.instance.isActive) {
      // Never race a manual scan with the observer's catch-up scan.
      _scheduleAfterActiveSession();
      return;
    }
    final pendingInvalidation = _pendingInvalidationReason;
    if (pendingInvalidation != null) {
      _pendingInvalidationReason = null;
      ScanAuthority.instance.invalidateAll(reason: pendingInvalidation);
    }
    _isProcessing = true;
    _pendingRescan = false;

    try {
      await for (final _ in _scanAllFolders()) {}
      devLog('MediaStoreObserver: auto-rescan complete');
    } catch (e) {
      devLog('MediaStoreObserver rescan failed: $e');
    } finally {
      _isProcessing = false;
      if (_pendingRescan) {
        _pendingRescan = false;
        _debounce?.cancel();
        _debounce = Timer(const Duration(seconds: 3), _processChange);
      }
    }
  }
}
