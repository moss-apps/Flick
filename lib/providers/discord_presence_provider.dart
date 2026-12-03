import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flick/models/song.dart';
import 'package:flick/providers/player_provider.dart';
import 'package:flick/services/discord_presence_preference_service.dart';
import 'package:flick/services/discord_presence_service.dart';

final discordPresenceServiceProvider = Provider<DiscordPresenceService>((ref) {
  return const DiscordPresenceService();
});

final discordPresencePreferenceServiceProvider =
    Provider<DiscordPresencePreferenceService>((ref) {
      return DiscordPresencePreferenceService();
    });

final discordPresenceArtworkResolverProvider = Provider<DiscordArtworkResolver>(
  (ref) {
    return DiscordArtworkResolver();
  },
);

/// Opt-in Discord Rich Presence preference. Defaults to off.
class DiscordPresenceEnabledNotifier extends Notifier<bool> {
  bool _initialized = false;

  @override
  bool build() {
    if (!_initialized) {
      _initialized = true;
      Future<void>.microtask(_loadFromPreferences);
    }
    return false;
  }

  Future<void> _loadFromPreferences() async {
    final enabled = await ref
        .read(discordPresencePreferenceServiceProvider)
        .getEnabled();
    if (ref.mounted && state != enabled) {
      state = enabled;
    }
  }

  Future<void> setEnabled(bool enabled) async {
    if (state == enabled) return;
    state = enabled;
    await ref
        .read(discordPresencePreferenceServiceProvider)
        .setEnabled(enabled);
  }
}

final discordPresenceEnabledProvider =
    NotifierProvider<DiscordPresenceEnabledNotifier, bool>(
      DiscordPresenceEnabledNotifier.new,
    );

/// Keeps Discord in sync with playback without sending an update on every
/// 250 ms position tick. Presence is re-published only when the track, play
/// state, artwork, or playback position (a seek) changes.
class DiscordPresenceController {
  DiscordPresenceController(this._ref, this._service) {
    _lifecycle = AppLifecycleListener(onResume: _handleResume);
    _ref.listen<PlayerState>(
      playerProvider,
      (previous, next) => _handlePlayerState(next),
      fireImmediately: true,
    );
    _ref.listen<bool>(
      discordPresenceEnabledProvider,
      (previous, next) => _handleEnabledChanged(next),
      fireImmediately: true,
    );
  }

  final Ref _ref;
  final DiscordPresenceService _service;
  late final AppLifecycleListener _lifecycle;

  bool _enabled = false;
  bool _presenceActive = false;

  bool _initialized = false;
  bool _available = false;
  Future<bool>? _initialization;

  String? _lastTrackId;
  bool _lastPlaying = false;
  int _lastPositionMs = 0;
  DateTime _lastPositionAt = DateTime.now();

  void _handleEnabledChanged(bool enabled) {
    _enabled = enabled;
    if (enabled) {
      _initialized = false;
      _available = false;
      _initialization = null;
      _lastTrackId = null;
      _lastPlaying = false;
      _lastPositionMs = 0;
      _lastPositionAt = DateTime.now();
      _handlePlayerState(_ref.read(playerProvider));
      return;
    }

    _initialization = null;
    if (_initialized) {
      _initialized = false;
      unawaited(_service.shutdown());
    }
    unawaited(_clearPresence());
  }

  /// Reconnects after the Activity was recreated while the app was away.
  /// The cached Flutter engine (and this controller) survive that, but the
  /// native SDK may have been torn down.
  void _handleResume() {
    _initialized = false;
    _available = false;
    _initialization = null;
    if (!_enabled) return;

    final state = _ref.read(playerProvider);
    if (state.currentSong == null || !state.isPlaying) {
      unawaited(_clearPresence());
      return;
    }
    _lastTrackId = null;
    _handlePlayerState(state);
  }

  void _handlePlayerState(PlayerState next) {
    if (!_enabled) return;

    final song = next.currentSong;
    final now = DateTime.now();
    final positionMs = next.position.inMilliseconds;
    final elapsedSinceLast = now
        .difference(_lastPositionAt)
        .inMilliseconds
        .clamp(0, 60000);
    final expectedMs = _lastPositionMs + elapsedSinceLast;
    final sameTrack = song != null && song.id == _lastTrackId;
    final seeked =
        sameTrack &&
        _lastPlaying &&
        next.isPlaying &&
        (positionMs - expectedMs).abs() > 2500;
    final resumed = !_lastPlaying && next.isPlaying;
    final trackChanged = song?.id != _lastTrackId;

    _lastTrackId = song?.id;
    _lastPlaying = next.isPlaying;
    _lastPositionMs = positionMs;
    _lastPositionAt = now;

    if (song == null || !next.isPlaying) {
      unawaited(_clearPresence());
      return;
    }

    if (!trackChanged && !resumed && !seeked) return;

    unawaited(_publish(song, next.position, now));
  }

  Future<void> _publish(Song song, Duration position, DateTime now) async {
    final available = await _ensureInitialized();
    if (!available || !_isStillCurrent(song)) return;

    final directArtwork = _remoteArtwork(song.albumArt);
    final published = await _service.setActivity(
      DiscordPresencePayload.fromSong(
        song: song,
        position: position,
        now: now,
        artworkUrl: directArtwork,
        smallImageUrl: kFlickPresenceLogoUrl,
      ),
    );
    if (published) {
      _presenceActive = true;
      // Playback may have stopped or moved on while the platform call was in
      // flight; the pause tick already ran, so clear here instead of leaving
      // stale presence behind.
      if (!_isStillCurrent(song)) {
        unawaited(_clearPresence());
        return;
      }
    }

    // Local library art needs the remote lookup. Publish the logo immediately
    // above, then refresh once an album cover URL is known.
    if (directArtwork != null) return;

    final resolved = await _ref
        .read(discordPresenceArtworkResolverProvider)
        .resolve(song);
    if (resolved == null) return;

    final latest = _ref.read(playerProvider);
    if (!_isStillCurrent(song)) return;

    final updated = await _service.setActivity(
      DiscordPresencePayload.fromSong(
        song: song,
        position: latest.position,
        now: DateTime.now(),
        artworkUrl: resolved,
        smallImageUrl: kFlickPresenceLogoUrl,
      ),
    );
    if (updated) {
      _presenceActive = true;
      if (!_isStillCurrent(song)) {
        unawaited(_clearPresence());
      }
    }
  }

  /// True while [song] is still the current track, playing, and the user has
  /// kept presence enabled. Long-running platform/network calls re-check this
  /// before and after they touch the SDK.
  bool _isStillCurrent(Song song) {
    if (!_enabled) return false;
    final latest = _ref.read(playerProvider);
    return latest.currentSong?.id == song.id && latest.isPlaying;
  }

  Future<bool> _ensureInitialized() {
    if (_initialized) return Future<bool>.value(_available);

    final pending = _initialization;
    if (pending != null) return pending;

    final initialization = _service.initialize().then((available) {
      _available = available;
      _initialized = true;
      _initialization = null;
      return available;
    });
    _initialization = initialization;
    return initialization;
  }

  Future<void> _clearPresence() async {
    if (!_presenceActive) return;
    _presenceActive = false;
    await _service.clear();
  }

  String? _remoteArtwork(String? value) {
    if (value == null) return null;
    final uri = Uri.tryParse(value.trim());
    if (uri == null || uri.host.isEmpty) return null;
    if (uri.scheme == 'https') return uri.toString();
    if (uri.scheme == 'http') return uri.replace(scheme: 'https').toString();
    return null;
  }

  void dispose() {
    _lifecycle.dispose();
    unawaited(_service.clear());
    unawaited(_service.shutdown());
  }
}

final discordPresenceControllerProvider = Provider<DiscordPresenceController>((
  ref,
) {
  final controller = DiscordPresenceController(
    ref,
    ref.read(discordPresenceServiceProvider),
  );
  ref.onDispose(controller.dispose);
  return controller;
});
