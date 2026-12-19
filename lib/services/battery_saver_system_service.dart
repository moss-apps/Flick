import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/services.dart';

/// Android system Battery Saver bridge.
///
/// Uses [PowerManager.isPowerSaveMode] through a small native MethodChannel and
/// listens for [PowerManager.ACTION_POWER_SAVE_MODE_CHANGED] through an
/// EventChannel. There is no polling and no special permission.
class BatterySaverSystemService {
  static const MethodChannel _methodChannel = MethodChannel(
    'com.mossapps.flick/battery_saver',
  );
  static const EventChannel _eventChannel = EventChannel(
    'com.mossapps.flick/battery_saver_events',
  );

  Future<bool> isPowerSaveMode() async {
    if (!Platform.isAndroid) return false;
    try {
      final value = await _methodChannel.invokeMethod<bool>('isPowerSaveMode');
      return value ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Stream<bool> watchPowerSaveMode() async* {
    if (!Platform.isAndroid) {
      yield false;
      return;
    }
    yield await isPowerSaveMode();
    try {
      await for (final event in _eventChannel.receiveBroadcastStream()) {
        yield event == true;
      }
    } on MissingPluginException {
      // No native event stream available (e.g. unsupported platform).
    } on PlatformException {
      // Keep the last known value if the event stream cannot be opened.
    }
  }
}
