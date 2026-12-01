import 'package:flutter/services.dart';

import 'playback_cache_preferences_service.dart';

const _channel = MethodChannel('com.mossapps.flick/playback_staging');

Future<String?> stagePlaybackUri(
  String uri, {
  String? extensionHint,
  int? maxSizeBytes,
  int? maxStagingBytes,
}) async {
  final stagingCap =
      maxStagingBytes ??
      await PlaybackCachePreferencesService().getMaxCacheBytes();
  return _channel.invokeMethod<String>('cacheUriForPlayback', {
    'uri': uri,
    'extensionHint': ?extensionHint,
    'maxSizeBytes': ?maxSizeBytes,
    'maxStagingBytes': stagingCap,
  });
}

Future<void> prunePlaybackStaging(int maxBytes) =>
    _channel.invokeMethod<void>('prunePlaybackStaging', {'maxBytes': maxBytes});
