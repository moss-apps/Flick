import 'dart:io';

import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flick/l10n/l10n.dart';

/// Service for handling Android storage permissions and folder selection.
///
/// Uses Scoped Storage (ACTION_OPEN_DOCUMENT_TREE) for Android 10+
/// and falls back to READ_EXTERNAL_STORAGE for Android 9-.
class PermissionService {
  static const _channel = MethodChannel('com.mossapps.flick/storage');
  static const _batteryNoticeDismissedKey =
      'battery_optimization_notice_dismissed';
  static const _allFilesNoticeDismissedKey =
      'all_files_access_notice_dismissed';

  /// Request read access to the shared MediaStore index, not the SAF tree.
  Future<bool> requestStoragePermission({required int sdkInt}) async {
    final permission = sdkInt >= 33 ? Permission.audio : Permission.storage;
    final status = await permission.status;
    if (status.isGranted) return true;
    if (status.isPermanentlyDenied || status.isRestricted) return false;
    return (await permission.request()).isGranted;
  }

  /// Android API level, used to choose the right granular media permission.
  Future<int> getAndroidSdkInt() async {
    if (!Platform.isAndroid) return 0;
    try {
      return await _channel.invokeMethod<int>('getAndroidSdkInt') ?? 0;
    } on PlatformException {
      return 0;
    } on MissingPluginException {
      return 0;
    }
  }

  /// Check if storage permission is already granted.
  Future<bool> hasStoragePermission() async {
    if (Platform.isAndroid) {
      final audioGranted = await Permission.audio.isGranted;
      final storageGranted = await Permission.storage.isGranted;
      return audioGranted || storageGranted;
    }
    return true;
  }

  /// Check if notification permission is already granted.
  /// Required for Android 13+ (API 33) to show media playback notifications.
  Future<bool> hasNotificationPermission() async {
    if (Platform.isAndroid) {
      return await Permission.notification.isGranted;
    }
    return true; // iOS handles notifications differently
  }

  /// Request notification permission.
  /// Returns true if permission is granted.
  Future<bool> requestNotificationPermission() async {
    if (Platform.isAndroid) {
      final status = await Permission.notification.request();
      return status.isGranted;
    }
    return true;
  }

  /// Open the system folder picker (ACTION_OPEN_DOCUMENT_TREE).
  /// Returns the selected folder URI as a string, or null if cancelled.
  Future<String?> openFolderPicker() async {
    try {
      final result = await _channel.invokeMethod<String>('openDocumentTree');
      return result;
    } on PlatformException catch (e) {
      throw StorageException(l10n.failedToOpenFolderPicker(e.message));
    }
  }

  /// Take persistable URI permission for a folder.
  /// This allows the app to access the folder after reboot.
  Future<bool> takePersistablePermission(String uri) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'takePersistableUriPermission',
        {'uri': uri},
      );
      return result ?? false;
    } on PlatformException catch (e) {
      throw StorageException(l10n.failedToPersistPermission(e.message));
    }
  }

  /// Release persistable URI permission for a folder.
  Future<void> releasePersistablePermission(String uri) async {
    try {
      await _channel.invokeMethod<void>('releasePersistableUriPermission', {
        'uri': uri,
      });
    } on PlatformException catch (e) {
      throw StorageException(l10n.failedToReleasePermission(e.message));
    }
  }

  /// Get list of all persisted folder URIs.
  Future<List<String>> getPersistedFolderUris() async {
    try {
      final result = await _channel.invokeMethod<List<dynamic>>(
        'getPersistedUriPermissions',
      );
      return result?.cast<String>() ?? [];
    } on PlatformException catch (e) {
      throw StorageException(l10n.failedToGetPersistedUris(e.message));
    }
  }

  Future<bool> requestIgnoreBatteryOptimizations() async {
    if (!Platform.isAndroid) {
      return false;
    }

    try {
      return await _channel.invokeMethod<bool>(
            'requestIgnoreBatteryOptimizations',
          ) ??
          false;
    } on PlatformException catch (e) {
      throw StorageException(
        l10n.failedToRequestBatteryOptimizationBypass(e.message),
      );
    }
  }

  Future<bool> isIgnoringBatteryOptimizations() async {
    if (!Platform.isAndroid) {
      return true;
    }

    try {
      return await _channel.invokeMethod<bool>(
            'isIgnoringBatteryOptimizations',
          ) ??
          false;
    } on PlatformException catch (e) {
      throw StorageException(
        l10n.failedToReadBatteryOptimizationStatus(e.message),
      );
    }
  }

  /// Whether this build declares All Files Access at all (`full` flavor does,
  /// `play` does not). Granting UI must be hidden when unsupported.
  Future<bool> isAllFilesAccessSupported() async {
    if (!Platform.isAndroid) {
      return false;
    }
    try {
      return await _channel.invokeMethod<bool>('isAllFilesAccessSupported') ??
          false;
    } on PlatformException {
      return false;
    }
  }

  /// All Files Access (Android 11+) or legacy storage permission (Android 10-).
  /// Unlocks raw-filesystem scanning of every volume, including DSD formats
  /// the OEM MediaScanner refuses to index.
  Future<bool> hasAllFilesAccess() async {
    if (!Platform.isAndroid) {
      return true;
    }
    try {
      return await _channel.invokeMethod<bool>('hasAllFilesAccess') ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Opens the system "All files access" settings screen. Returns false when
  /// unavailable (Android 10-).
  Future<bool> openAllFilesAccessSettings() async {
    if (!Platform.isAndroid) {
      return false;
    }
    try {
      return await _channel.invokeMethod<bool>('requestAllFilesAccess') ??
          false;
    } on PlatformException {
      return false;
    }
  }

  /// Opens this app's system settings page so the user can restore media or
  /// folder access without reinstalling the app.
  Future<bool> openSystemSettings() async {
    if (!Platform.isAndroid) return false;
    try {
      return await openAppSettings();
    } catch (_) {
      return false;
    }
  }

  Future<bool> isBatteryNoticeDismissed() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_batteryNoticeDismissedKey) ?? false;
  }

  Future<void> dismissBatteryNotice() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_batteryNoticeDismissedKey, true);
  }

  Future<bool> isAllFilesNoticeDismissed() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_allFilesNoticeDismissedKey) ?? false;
  }

  Future<void> dismissAllFilesNotice() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_allFilesNoticeDismissedKey, true);
  }
}

/// Exception for storage-related errors.
class StorageException implements Exception {
  final String message;
  StorageException(this.message);

  @override
  String toString() => 'StorageException: $message';
}
