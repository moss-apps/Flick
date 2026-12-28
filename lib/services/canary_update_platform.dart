import 'package:flutter/services.dart';

/// Outcome of asking the native installer to begin an install session.
enum CanaryInstallResult { started, permissionRequired }

enum CanaryInstallStatus { success, canceled, failed }

class CanaryInstallEvent {
  const CanaryInstallEvent({required this.status, this.message});

  final CanaryInstallStatus status;
  final String? message;
}

/// A downloaded update that is waiting for the install permission to be
/// granted. Persisted natively because Android may kill the app when the
/// permission is toggled.
class CanaryPendingInstall {
  const CanaryPendingInstall({
    required this.path,
    required this.sha256,
    required this.versionCode,
    required this.versionName,
  });

  final String path;
  final String sha256;
  final int versionCode;
  final String versionName;
}

/// Bridge to the Android package installer on canary builds.
class CanaryUpdatePlatform {
  const CanaryUpdatePlatform();

  static const MethodChannel _methodChannel = MethodChannel(
    'com.mossapps.flick/canary_update',
  );
  static const EventChannel _statusChannel = EventChannel(
    'com.mossapps.flick/canary_update_status',
  );

  Future<bool> canRequestPackageInstalls() async {
    final result = await _methodChannel.invokeMethod<bool>(
      'canRequestPackageInstalls',
    );
    return result ?? false;
  }

  Future<bool> openInstallPermissionSettings() async {
    final result = await _methodChannel.invokeMethod<bool>(
      'openInstallPermissionSettings',
    );
    return result ?? false;
  }

  Future<CanaryInstallResult> installApk({
    required String path,
    required String sha256,
    required int versionCode,
    required String versionName,
  }) async {
    final result = await _methodChannel.invokeMethod<String>('installApk', {
      'path': path,
      'sha256': sha256,
      'versionCode': versionCode,
      'versionName': versionName,
    });
    return switch (result) {
      'started' => CanaryInstallResult.started,
      'permissionRequired' => CanaryInstallResult.permissionRequired,
      _ => throw PlatformException(
        code: 'INSTALL_FAILED',
        message: 'Unexpected installer response: $result',
      ),
    };
  }

  Future<CanaryPendingInstall?> getPendingInstall() async {
    final result = await _methodChannel.invokeMethod<dynamic>(
      'getPendingInstall',
    );
    if (result is! Map) return null;
    final map = Map<String, dynamic>.from(result);
    final path = map['path'];
    final sha256 = map['sha256'];
    final versionCode = map['versionCode'];
    final versionName = map['versionName'];
    if (path is! String ||
        path.isEmpty ||
        sha256 is! String ||
        versionCode is! num ||
        versionCode <= 0 ||
        versionName is! String ||
        versionName.isEmpty) {
      return null;
    }
    return CanaryPendingInstall(
      path: path,
      sha256: sha256,
      versionCode: versionCode.toInt(),
      versionName: versionName,
    );
  }

  Future<void> clearPendingInstall() async {
    await _methodChannel.invokeMethod<void>('clearPendingInstall');
  }

  Stream<CanaryInstallEvent> get statusStream {
    return _statusChannel.receiveBroadcastStream().map((event) {
      final map = Map<String, dynamic>.from(event as Map);
      final status = switch (map['status']) {
        'success' => CanaryInstallStatus.success,
        'canceled' => CanaryInstallStatus.canceled,
        _ => CanaryInstallStatus.failed,
      };
      final message = map['message'];
      return CanaryInstallEvent(
        status: status,
        message: message is String ? message : null,
      );
    });
  }
}
