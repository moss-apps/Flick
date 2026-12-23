import 'package:shared_preferences/shared_preferences.dart';

import '../data/database.dart';
import '../models/song.dart';
import 'sources/network_account_features.dart';
import 'sources/network_source_service.dart';

/// Per-server, opt-in playback reporting. Only the server that supplied the
/// track is contacted. Failures are isolated from playback and from the
/// Last.fm/ListenBrainz scrobblers.
class NetworkPlaybackReportingService {
  static const _enabledPrefix = 'network_playback_reporting_';

  String? _activeTrack;
  bool _isPaused = false;
  String? _lastProgress;
  Future<void> _tail = Future<void>.value();

  Future<void> _enqueue(Future<void> Function() action) {
    _tail = _tail.then((_) async {
      try {
        await action();
      } catch (_) {
        // Reporting is best effort and must never interrupt playback.
      }
    });
    return _tail;
  }

  String? _keyFor(Song song) {
    final serverId = song.remoteServerId;
    final remoteId = song.remoteId;
    if (serverId == null || remoteId == null || remoteId.isEmpty) return null;
    return '$serverId|$remoteId';
  }

  Future<bool> isServerReportingEnabled(int serverId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('$_enabledPrefix$serverId') ?? false;
  }

  Future<void> setServerReportingEnabled(int serverId, bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('$_enabledPrefix$serverId', enabled);
  }

  bool _hasSession(Song song) =>
      _activeTrack != null && _activeTrack == _keyFor(song);

  static bool isEligibleListen({
    required int listenedSeconds,
    required int trackDurationSeconds,
  }) {
    if (listenedSeconds <= 0 || trackDurationSeconds <= 0) return false;
    return listenedSeconds * 2 >= trackDurationSeconds ||
        listenedSeconds >= 240;
  }

  Future<void> onTrackStarted(Song song) {
    return _enqueue(() async {
      _activeTrack = _keyFor(song);
      _isPaused = false;
      _lastProgress = null;
      if (_activeTrack != null) {
        await _report(song, NetworkPlaybackEvent.started, 0);
      }
    });
  }

  Future<void> onPlayingChanged(Song song, bool isPlaying, int positionMs) {
    return _enqueue(() async {
      final paused = !isPlaying;
      if (!_hasSession(song) || _isPaused == paused) return;
      _isPaused = paused;
      _lastProgress = null;
      await _report(
        song,
        paused ? NetworkPlaybackEvent.paused : NetworkPlaybackEvent.resumed,
        positionMs,
      );
    });
  }

  Future<void> onSeek(Song song, int positionMs) {
    return _enqueue(() async {
      if (!_hasSession(song)) return;
      _lastProgress = null;
      await _reportProgress(song, positionMs);
    });
  }

  Future<void> onProgress(Song song, int positionMs) {
    return _enqueue(() async {
      if (_hasSession(song) && !_isPaused) {
        await _reportProgress(song, positionMs);
      }
    });
  }

  Future<void> onTrackEnded(
    Song song, {
    required int listenedSeconds,
    required int trackDurationSeconds,
    required int positionMs,
  }) {
    return _enqueue(() async {
      if (!_hasSession(song)) return;
      _activeTrack = null;
      final eligible = isEligibleListen(
        listenedSeconds: listenedSeconds,
        trackDurationSeconds: trackDurationSeconds,
      );
      final event = eligible
          ? NetworkPlaybackEvent.completed
          : NetworkPlaybackEvent.stopped;
      await _report(song, event, positionMs);
    });
  }

  Future<void> _reportProgress(Song song, int positionMs) async {
    final event = _isPaused
        ? NetworkPlaybackEvent.paused
        : NetworkPlaybackEvent.progress;
    final marker = '${event.name}:${positionMs ~/ 5000}';
    if (_lastProgress == marker) return;
    _lastProgress = marker;
    await _report(song, event, positionMs);
  }

  Future<void> _report(
    Song song,
    NetworkPlaybackEvent event,
    int positionMs,
  ) async {
    final serverId = song.remoteServerId;
    final remoteId = song.remoteId;
    if (serverId == null || remoteId == null || remoteId.isEmpty) return;
    if (!Database.isOpen) return;
    final server = await Database.networkServers.get(serverId);
    if (server == null) return;
    if (!await isServerReportingEnabled(serverId)) return;
    try {
      final service = networkSourceServiceFor(server.protocol);
      if (service is! NetworkPlaybackReportingProvider) return;
      await (service as NetworkPlaybackReportingProvider).reportPlayback(
        server,
        remoteId: remoteId,
        event: event,
        positionMs: positionMs,
      );
    } catch (_) {
      // Reporting is best effort and must never interrupt audio or show a
      // playback error. The next playback session can report normally.
    }
  }
}
