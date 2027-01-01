import 'dart:async';

import 'package:flutter/widgets.dart';

// ponytail: refcounted pause so independent drivers (fling gate, audio
// preload service) can hold the pause without one's release clobbering
// the other. Flush deferred resolvers only when the count actually hits 0.
int _artworkExtractionPauses = 0;
final List<ArtworkResolverHandle> _pendingArtworkResolvers = [];
bool _drainScheduled = false;

/// Release deferred extraction in small groups so a long fling does not
/// produce a single burst of filesystem/tag work when scrolling stops.
const int _maxResolversPerDrainTick = 2;
const Duration _drainInterval = Duration(milliseconds: 16);

bool get artworkExtractionPaused => _artworkExtractionPauses > 0;

/// Cancels a resolver that is still waiting for the artwork gate to reopen.
class ArtworkResolverHandle {
  ArtworkResolverHandle._(this._callback);

  final VoidCallback _callback;
  bool _cancelled = false;

  bool get isCancelled => _cancelled;

  void cancel() {
    _cancelled = true;
  }
}

void pauseArtworkExtraction(bool paused) {
  if (paused) {
    _artworkExtractionPauses++;
    return;
  }
  if (_artworkExtractionPauses > 0) _artworkExtractionPauses--;
  if (_artworkExtractionPauses == 0 && _pendingArtworkResolvers.isNotEmpty) {
    _scheduleDrain();
  }
}

ArtworkResolverHandle enqueueArtworkResolver(VoidCallback cb) {
  final handle = ArtworkResolverHandle._(cb);
  _pendingArtworkResolvers.add(handle);
  if (!artworkExtractionPaused) _scheduleDrain();
  return handle;
}

void _scheduleDrain() {
  if (_drainScheduled || _pendingArtworkResolvers.isEmpty) return;
  if (artworkExtractionPaused) return;
  _drainScheduled = true;
  Timer(_drainInterval, _drainPending);
}

void _drainPending() {
  _drainScheduled = false;
  if (artworkExtractionPaused) return;

  var processed = 0;
  while (_pendingArtworkResolvers.isNotEmpty &&
      processed < _maxResolversPerDrainTick) {
    final resolver = _pendingArtworkResolvers.removeAt(0);
    if (resolver._cancelled) continue;
    processed++;
    try {
      resolver._callback();
    } catch (_) {
      // One unavailable cover must not stall the rest of the queue.
    }
    if (artworkExtractionPaused) return;
  }

  if (_pendingArtworkResolvers.isNotEmpty) _scheduleDrain();
}

/// Mix this onto a screen's [State] and route its [ScrollNotification]s to
/// [onScrollNotification] to keep embedded-artwork extraction paused during
/// flings. Call [disposeArtworkGate] from [State.dispose].
// ponytail: shared helper beats triplicating the timer logic across
// album/artist/playlist screens.
mixin ArtworkExtractionScrollGate {
  static const Duration _settleDelay = Duration(milliseconds: 150);

  Timer? _artworkGate;
  // ponytail: hold at most ONE pause per owner. Incrementing on every scroll
  // update while canceling the pending release timer leaked refcounts and
  // froze extraction forever.
  bool _artworkGateHeld = false;

  bool onScrollNotification(ScrollNotification notification) {
    if (notification is ScrollEndNotification) {
      _releaseArtworkGate();
    } else if (notification is ScrollUpdateNotification ||
        notification is UserScrollNotification ||
        notification is OverscrollNotification) {
      if (!_artworkGateHeld) {
        _artworkGateHeld = true;
        pauseArtworkExtraction(true);
      }
      _artworkGate?.cancel();
      _artworkGate = Timer(_settleDelay, _releaseArtworkGate);
    }
    return true;
  }

  void _releaseArtworkGate() {
    _artworkGate?.cancel();
    _artworkGate = null;
    if (_artworkGateHeld) {
      _artworkGateHeld = false;
      pauseArtworkExtraction(false);
    }
  }

  void disposeArtworkGate() {
    // Release the global pause so extraction isn't left frozen when the
    // route is popped mid-scroll.
    _releaseArtworkGate();
  }
}
