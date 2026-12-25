import 'package:flutter/services.dart';

/// Read-only build identity of the running APK.
class BuildInfoService {
  static const _channel = MethodChannel('com.mossapps.flick/diagnostics');

  /// Gradle product flavor this build was compiled from: `full` (GitHub
  /// Releases / sideload), `play` (Google Play), or `canary` (nightly GitHub
  /// test build). Null when unavailable.
  Future<String?> getBuildFlavor() async {
    try {
      final flavor = await _channel.invokeMethod<String>('getBuildFlavor');
      if (flavor == null || flavor.isEmpty) return null;
      return flavor;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Installed APK versionName (for example `0.25.0-beta.1+37` or a canary
  /// `0.25.0-canary.42`). Null when unavailable.
  Future<String?> getVersionName() async {
    try {
      final version = await _channel.invokeMethod<String>('getVersionName');
      if (version == null || version.isEmpty) return null;
      return version;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Installed APK versionCode. Null when unavailable.
  Future<int?> getVersionCode() async {
    try {
      return await _channel.invokeMethod<int>('getVersionCode');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// ABIs supported by the device, in Android's preference order. Returns null
  /// when the platform channel is unavailable so callers can choose a safe
  /// universal fallback.
  Future<Set<String>?> getSupportedAbis() async {
    try {
      final abis = await _channel.invokeListMethod<String>('getSupportedAbis');
      if (abis == null || abis.isEmpty) return null;
      return abis.toSet();
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
