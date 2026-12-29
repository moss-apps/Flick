import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:flick/core/utils/dev_log.dart';
import 'package:flick/services/listenbrainz/listenbrainz_api_client.dart';
import 'package:flick/services/listenbrainz/listenbrainz_models.dart';
import 'package:flick/services/listenbrainz/listenbrainz_scrobble_service.dart';

/// Offline-safe ListenBrainz listen queue persisted in SharedPreferences.
class ListenBrainzScrobbleQueue {
  ListenBrainzScrobbleQueue({
    ListenBrainzScrobbleService? service,
    Future<bool> Function()? canSubmit,
  }) : _service = service ?? ListenBrainzScrobbleService(),
       _canSubmit = canSubmit;

  final ListenBrainzScrobbleService _service;
  final Future<bool> Function()? _canSubmit;
  static const _kQueueKey = 'listenbrainz_scrobble_queue_v1';
  static const _kMaxQueueSize = 1000;

  Future<bool> _isSubmissionAllowed() async {
    final canSubmit = _canSubmit;
    return canSubmit != null ? canSubmit() : _service.hasActiveSession();
  }

  Future<bool> enqueue(ListenBrainzListenEntry entry) async {
    if (!await _isSubmissionAllowed()) {
      devLog(
        '[ListenBrainz] queue enqueue skipped: scrobbling disabled or not connected',
      );
      return false;
    }
    final queue = await _load();
    queue.add(entry.toJson());
    // Drop oldest entries if queue exceeds max size
    if (queue.length > _kMaxQueueSize) {
      final dropped = queue.length - _kMaxQueueSize;
      queue.removeRange(0, dropped);
      devLog('[ListenBrainz] queue overflow: dropped $dropped oldest entries');
    }
    devLog(
      '[ListenBrainz] queue enqueue artist="${entry.artistName}" track="${entry.trackName}" pending=${queue.length}',
    );
    await _save(queue);
    return true;
  }

  /// Attempts to flush all queued listens.
  /// Keeps queue intact on failure for future retries.
  Future<void> flush() async {
    final raw = await _load();
    if (raw.isEmpty) {
      devLog('[ListenBrainz] queue flush skipped: empty');
      return;
    }

    if (!await _isSubmissionAllowed()) {
      await _clear();
      devLog(
        '[ListenBrainz] queue flush skipped: scrobbling disabled or not connected; queue cleared',
      );
      return;
    }

    devLog('[ListenBrainz] queue flush start pending=${raw.length}');

    final entries = raw
        .map(
          (entry) => ListenBrainzListenEntry.fromJson(
            Map<String, dynamic>.from(entry as Map),
          ),
        )
        .toList();

    try {
      await _service.scrobbleBatch(entries);
      await _clear();
      devLog('[ListenBrainz] queue flush success; queue cleared');
    } on ListenBrainzNoTokenException {
      await _clear();
      devLog('[ListenBrainz] queue flush skipped: no token; queue cleared');
      return;
    } on ListenBrainzApiException catch (e) {
      if (e.statusCode == 401) {
        // Invalid token — keep queue; user must re-auth before retry
        devLog(
          '[ListenBrainz] queue flush failed: token invalid (401); queue retained until re-auth',
        );
        return;
      }
      devLog('[ListenBrainz] queue flush failed; queue retained');
      rethrow;
    } catch (_) {
      devLog('[ListenBrainz] queue flush failed; queue retained');
      rethrow;
    }
  }

  Future<void> clear() async {
    await _clear();
    devLog('[ListenBrainz] queue cleared');
  }

  Future<int> get pendingCount async {
    return (await _load()).length;
  }

  Future<List<dynamic>> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kQueueKey);
    if (raw == null) {
      return [];
    }
    try {
      return jsonDecode(raw) as List<dynamic>;
    } catch (e) {
      // Malformed or incompatible JSON; clear stored queue and start fresh
      devLog('[ListenBrainz] queue load failed; clearing corrupt data: $e');
      await prefs.remove(_kQueueKey);
      return [];
    }
  }

  Future<void> _save(List<dynamic> queue) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kQueueKey, jsonEncode(queue));
  }

  Future<void> _clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kQueueKey);
  }
}
