import 'dart:async';

import 'package:flutter/foundation.dart';

/// Runs [run] at most once at a time and at most once per [delay] window.
///
/// Notifications that arrive while a run is in flight, or inside the debounce
/// window, collapse into one trailing run. This keeps noisy Isar watchers from
/// piling up overlapping full-library reads while ingestion is still writing.
class CoalescedRefresh {
  CoalescedRefresh({
    required Future<void> Function() run,
    this.delay = Duration.zero,
  }) : _run = run;

  final Future<void> Function() _run;
  final Duration delay;

  Timer? _timer;
  bool _running = false;
  bool _pending = false;
  bool _disposed = false;

  bool get isRunning => _running;
  bool get hasPending => _pending || _timer != null;

  void trigger() {
    if (_disposed) return;
    if (delay > Duration.zero) {
      _timer?.cancel();
      _timer = Timer(delay, () {
        _timer = null;
        _start();
      });
      return;
    }
    _start();
  }

  void _start() {
    if (_disposed) return;
    if (_running) {
      _pending = true;
      return;
    }
    _running = true;
    unawaited(
      _run().whenComplete(() {
        _running = false;
        if (_pending && !_disposed) {
          _pending = false;
          _start();
        }
      }).catchError((Object error, StackTrace stack) {
        debugPrint('Coalesced refresh failed: $error\n$stack');
      }),
    );
  }

  void dispose() {
    _disposed = true;
    _pending = false;
    _timer?.cancel();
    _timer = null;
  }
}
