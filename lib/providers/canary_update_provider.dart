import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flick/l10n/l10n.dart';
import 'package:flick/services/canary_update_download_service.dart';
import 'package:flick/services/canary_update_platform.dart';
import 'package:flick/services/github_release_service.dart';

enum CanaryUpdatePhase {
  idle,
  downloading,
  verifying,
  permissionRequired,
  installing,
  failed,
  installed,
}

class CanaryUpdateState {
  const CanaryUpdateState({
    this.phase = CanaryUpdatePhase.idle,
    this.version,
    this.receivedBytes = 0,
    this.totalBytes,
    this.errorMessage,
    this.verificationFailed = false,
  });

  final CanaryUpdatePhase phase;
  final String? version;
  final int receivedBytes;
  final int? totalBytes;
  final String? errorMessage;
  final bool verificationFailed;

  double? get progress {
    final total = totalBytes;
    if (total == null || total <= 0) return null;
    return (receivedBytes / total).clamp(0.0, 1.0);
  }

  bool get isBusy =>
      phase == CanaryUpdatePhase.downloading ||
      phase == CanaryUpdatePhase.verifying ||
      phase == CanaryUpdatePhase.installing;

  CanaryUpdateState copyWith({
    CanaryUpdatePhase? phase,
    String? version,
    int? receivedBytes,
    int? totalBytes,
    bool clearTotalBytes = false,
    String? errorMessage,
    bool clearError = false,
    bool? verificationFailed,
  }) {
    return CanaryUpdateState(
      phase: phase ?? this.phase,
      version: version ?? this.version,
      receivedBytes: receivedBytes ?? this.receivedBytes,
      totalBytes: clearTotalBytes ? null : (totalBytes ?? this.totalBytes),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      verificationFailed: verificationFailed ?? this.verificationFailed,
    );
  }
}

typedef CanaryUpdateDownloadServiceFactory =
    CanaryUpdateDownloadService Function();

class CanaryUpdateNotifier extends Notifier<CanaryUpdateState> {
  CanaryUpdateNotifier({
    CanaryUpdateDownloadServiceFactory? downloadServiceFactory,
    CanaryUpdatePlatform? platform,
  }) : _downloadServiceFactory =
           downloadServiceFactory ?? CanaryUpdateDownloadService.new,
       _platform = platform ?? const CanaryUpdatePlatform();

  final CanaryUpdateDownloadServiceFactory _downloadServiceFactory;
  final CanaryUpdatePlatform _platform;

  StreamSubscription<CanaryInstallEvent>? _statusSubscription;
  AppLifecycleListener? _lifecycleListener;
  CanaryUpdateDownloadService? _activeDownload;
  CanaryPendingInstall? _pendingInstall;
  int _operationId = 0;
  bool _resumingInstall = false;
  bool _disposed = false;

  @override
  CanaryUpdateState build() {
    _disposed = false;
    _statusSubscription = _platform.statusStream.listen(
      _handlePlatformEvent,
      onError: (_) {},
    );
    _lifecycleListener = AppLifecycleListener(
      onResume: () {
        unawaited(_onAppResumed());
      },
    );
    ref.onDispose(() {
      _disposed = true;
      _activeDownload?.cancel();
      _activeDownload = null;
      unawaited(_statusSubscription?.cancel());
      _statusSubscription = null;
      _lifecycleListener?.dispose();
      _lifecycleListener = null;
    });
    unawaited(_restorePendingInstall());
    return const CanaryUpdateState();
  }

  void _setState(CanaryUpdateState next) {
    if (_disposed) return;
    state = next;
  }

  Future<void> startUpdate(AppRelease release) async {
    if (!release.isDirectInstallable) return;
    if (state.phase != CanaryUpdatePhase.idle &&
        state.phase != CanaryUpdatePhase.failed) {
      return;
    }

    final opId = ++_operationId;
    bool isCurrent() => opId == _operationId && !_disposed;

    final service = _downloadServiceFactory();
    _activeDownload = service;
    _pendingInstall = null;
    unawaited(_clearNativePendingInstall());
    _setState(
      CanaryUpdateState(
        phase: CanaryUpdatePhase.downloading,
        version: release.version,
      ),
    );

    try {
      final path = await service.download(
        uri: Uri.parse(release.downloadUrl),
        expectedSha256: release.sha256!,
        onProgress: (received, total) {
          if (!isCurrent()) return;
          _setState(
            state.copyWith(
              phase: CanaryUpdatePhase.downloading,
              receivedBytes: received,
              totalBytes: total,
              clearTotalBytes: total == null,
            ),
          );
        },
      );
      if (!isCurrent()) {
        await _deleteFile(path);
        return;
      }
      _activeDownload = null;
      final pending = CanaryPendingInstall(
        path: path,
        sha256: release.sha256!,
        versionCode: release.versionCode!,
        versionName: release.version,
      );
      _pendingInstall = pending;
      _setState(
        CanaryUpdateState(
          phase: CanaryUpdatePhase.verifying,
          version: release.version,
        ),
      );
      await _startNativeInstall(opId, pending);
    } on CanaryUpdateCancelled {
      if (!isCurrent()) return;
      _pendingInstall = null;
      _setState(const CanaryUpdateState());
    } on CanaryDownloadException catch (error) {
      if (!isCurrent()) return;
      _pendingInstall = null;
      _setState(
        CanaryUpdateState(
          phase: CanaryUpdatePhase.failed,
          version: release.version,
          errorMessage: error.verificationFailed
              ? l10n.canaryUpdateVerificationFailed
              : l10n.canaryUpdateFailed,
          verificationFailed: error.verificationFailed,
        ),
      );
    } catch (_) {
      if (!isCurrent()) return;
      _pendingInstall = null;
      _setState(
        CanaryUpdateState(
          phase: CanaryUpdatePhase.failed,
          version: release.version,
          errorMessage: l10n.canaryUpdateFailed,
        ),
      );
    } finally {
      if (identical(_activeDownload, service)) {
        _activeDownload = null;
      }
    }
  }

  Future<void> _startNativeInstall(
    int opId,
    CanaryPendingInstall pending,
  ) async {
    bool isCurrent() => opId == _operationId && !_disposed;

    try {
      final result = await _platform.installApk(
        path: pending.path,
        sha256: pending.sha256,
        versionCode: pending.versionCode,
        versionName: pending.versionName,
      );
      if (!isCurrent()) return;
      switch (result) {
        case CanaryInstallResult.permissionRequired:
          _pendingInstall = pending;
          _setState(
            state.copyWith(
              phase: CanaryUpdatePhase.permissionRequired,
              version: pending.versionName,
              clearError: true,
              verificationFailed: false,
            ),
          );
        case CanaryInstallResult.started:
          _pendingInstall = null;
          unawaited(_deleteFile(pending.path));
          unawaited(_clearNativePendingInstall());
          _setState(
            CanaryUpdateState(
              phase: CanaryUpdatePhase.installing,
              version: pending.versionName,
            ),
          );
      }
    } on PlatformException catch (error) {
      if (!isCurrent()) return;
      final verificationFailed = _verificationErrorCodes.contains(error.code);
      _pendingInstall = null;
      unawaited(_clearNativePendingInstall());
      unawaited(_deleteFile(pending.path));
      _setState(
        CanaryUpdateState(
          phase: CanaryUpdatePhase.failed,
          version: pending.versionName,
          errorMessage: verificationFailed
              ? l10n.canaryUpdateVerificationFailed
              : l10n.canaryUpdateFailed,
          verificationFailed: verificationFailed,
        ),
      );
    } on MissingPluginException {
      if (!isCurrent()) return;
      _pendingInstall = null;
      unawaited(_clearNativePendingInstall());
      unawaited(_deleteFile(pending.path));
      _setState(
        CanaryUpdateState(
          phase: CanaryUpdatePhase.failed,
          version: pending.versionName,
          errorMessage: l10n.canaryUpdateFailed,
        ),
      );
    } catch (_) {
      if (!isCurrent()) return;
      _pendingInstall = null;
      unawaited(_clearNativePendingInstall());
      unawaited(_deleteFile(pending.path));
      _setState(
        CanaryUpdateState(
          phase: CanaryUpdatePhase.failed,
          version: pending.versionName,
          errorMessage: l10n.canaryUpdateFailed,
        ),
      );
    }
  }

  static const Set<String> _verificationErrorCodes = {
    'APK_DIGEST_MISMATCH',
    'APK_SIGNATURE_MISMATCH',
    'APK_PACKAGE_MISMATCH',
    'APK_VERSION_MISMATCH',
    'APK_INVALID',
  };

  void cancelDownload() {
    if (state.phase != CanaryUpdatePhase.downloading) return;
    _operationId++;
    final service = _activeDownload;
    _activeDownload = null;
    _pendingInstall = null;
    unawaited(_clearNativePendingInstall());
    service?.cancel();
    _setState(const CanaryUpdateState());
  }

  Future<void> openInstallPermissionSettings() async {
    try {
      await _platform.openInstallPermissionSettings();
    } catch (_) {}
  }

  Future<void> _restorePendingInstall() async {
    CanaryPendingInstall? pending;
    try {
      pending = await _platform.getPendingInstall();
    } catch (_) {
      return;
    }
    if (_disposed || pending == null || state.phase != CanaryUpdatePhase.idle) {
      return;
    }

    final opId = ++_operationId;
    bool canInstall;
    try {
      canInstall = await _platform.canRequestPackageInstalls();
    } catch (_) {
      return;
    }
    if (_disposed ||
        opId != _operationId ||
        state.phase != CanaryUpdatePhase.idle) {
      return;
    }
    if (!canInstall) {
      _pendingInstall = pending;
      _setState(
        CanaryUpdateState(
          phase: CanaryUpdatePhase.permissionRequired,
          version: pending.versionName,
        ),
      );
      return;
    }
    _setState(
      CanaryUpdateState(
        phase: CanaryUpdatePhase.verifying,
        version: pending.versionName,
      ),
    );
    await _startNativeInstall(opId, pending);
  }

  Future<void> _onAppResumed() async {
    if (_disposed ||
        state.phase != CanaryUpdatePhase.permissionRequired ||
        _resumingInstall) {
      return;
    }
    final pending = _pendingInstall;
    if (pending == null) return;

    _resumingInstall = true;
    try {
      bool canInstall;
      try {
        canInstall = await _platform.canRequestPackageInstalls();
      } catch (_) {
        return;
      }
      if (!canInstall ||
          _disposed ||
          state.phase != CanaryUpdatePhase.permissionRequired) {
        return;
      }
      await _startNativeInstall(_operationId, pending);
    } finally {
      _resumingInstall = false;
    }
  }

  Future<void> _clearNativePendingInstall() async {
    try {
      await _platform.clearPendingInstall();
    } catch (_) {}
  }

  void _handlePlatformEvent(CanaryInstallEvent event) {
    if (_disposed) return;
    switch (event.status) {
      case CanaryInstallStatus.success:
        if (state.phase != CanaryUpdatePhase.installing) return;
        _pendingInstall = null;
        _setState(
          CanaryUpdateState(
            phase: CanaryUpdatePhase.installed,
            version: state.version,
          ),
        );
      case CanaryInstallStatus.canceled:
        if (state.phase != CanaryUpdatePhase.installing &&
            state.phase != CanaryUpdatePhase.idle) {
          return;
        }
        _pendingInstall = null;
        _setState(
          CanaryUpdateState(
            phase: CanaryUpdatePhase.failed,
            version: state.version,
            errorMessage: l10n.canaryUpdateCanceled,
          ),
        );
      case CanaryInstallStatus.failed:
        if (state.phase != CanaryUpdatePhase.installing &&
            state.phase != CanaryUpdatePhase.idle) {
          return;
        }
        _pendingInstall = null;
        _setState(
          CanaryUpdateState(
            phase: CanaryUpdatePhase.failed,
            version: state.version,
            errorMessage: l10n.canaryUpdateFailed,
          ),
        );
    }
  }

  Future<void> _deleteFile(String? path) async {
    if (path == null) return;
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }
}

final canaryUpdateProvider =
    NotifierProvider<CanaryUpdateNotifier, CanaryUpdateState>(
      CanaryUpdateNotifier.new,
    );
