import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flick/core/utils/dev_log.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/models/shuffle_mode.dart';
import 'package:flick/services/car/car_library.dart';
import 'package:flick/services/car/car_models.dart';
import 'package:flick/services/player_service.dart';

/// Most songs one `enqueue` adds.
const int kCarEnqueueMax = 50;

/// Sends one call per [window] per key, however many notifications arrive.
class CarChangeCoalescer {
  CarChangeCoalescer({
    required this.send,
    this.window = const Duration(milliseconds: 150),
  });

  final void Function(String what) send;
  final Duration window;
  final Map<String, Timer> _pending = {};

  /// Schedules `send(what)` at the end of the window; notifications that
  /// arrive before it fires are absorbed into the same call.
  void notify(String what) {
    if (_pending.containsKey(what)) return;
    _pending[what] = Timer(window, () {
      _pending.remove(what);
      send(what);
    });
  }

  void dispose() {
    for (final timer in _pending.values) {
      timer.cancel();
    }
    _pending.clear();
  }
}

/// Channel `com.mossapps.flick/car`: answers the car side's questions about
/// the library and the queue, runs its commands, and tells it when something
/// it may have cached has changed. Dart stays authoritative for all state.
///
/// Contract: docs/ANDROID_AUTO_DESIGN.md, section 4.3.
class CarBridge {
  CarBridge._({CarLibrary? library}) : _library = library ?? CarLibrary();

  static final CarBridge instance = CarBridge._();

  static const MethodChannel _channel = MethodChannel('com.mossapps.flick/car');

  final CarLibrary _library;
  late final CarChangeCoalescer _changes = CarChangeCoalescer(
    send: (what) => unawaited(_sendChanged(what)),
  );

  bool _initialized = false;
  bool _attached = false;
  Future<void>? _prepared;

  /// Registers the channel handler. Cheap and safe to call before anything
  /// else: it touches no database and builds no player.
  void init() {
    if (_initialized) return;
    _initialized = true;
    _channel.setMethodCallHandler(_handleCall);
  }

  /// Starts watching the player and the library on the first request. Until
  /// the car has asked for something it holds nothing that could go stale.
  void _attach() {
    if (_attached) return;
    _attached = true;

    final player = PlayerService();
    void watch(Listenable source, String what) {
      source.addListener(() => _changes.notify(what));
    }

    watch(player.queueNotifier, 'queue');
    watch(player.upNextNotifier, 'queue');
    watch(player.playbackContextNotifier, 'queue');
    watch(player.shuffleModeNotifier, 'modes');
    watch(player.loopModeNotifier, 'modes');
    watch(player.currentSongNotifier, 'track');
    // Favorites change without touching the song table.
    watch(player.favoriteNotificationToggleNotifier, 'library');

    try {
      SongRepository().watchSongs().listen(
        (_) => notifyLibraryChanged(),
        onError: (Object e) => devLog('Car: library watch failed: $e'),
      );
    } catch (e) {
      devLog('Car: library watch unavailable: $e');
    }
  }

  /// Artist grouping can change without a database write.
  void notifyLibraryChanged() {
    if (!_attached) return;
    _library.invalidate();
    _changes.notify('library');
  }

  Future<void> _sendChanged(String what) async {
    try {
      await _channel.invokeMethod<void>('changed', {'what': what});
    } on MissingPluginException {
      // No car side registered (yet).
    } catch (e) {
      devLog('Car: changed($what) failed: $e');
    }
  }

  /// A car can connect with the app closed, where no first frame ever runs the
  /// launch preparation. Await it once before anything that starts playback.
  Future<void> _ready() async {
    try {
      await (_prepared ??= PlayerService().prepareForAppLaunch());
    } catch (_) {
      _prepared = null;
      rethrow;
    }
  }

  Future<Object?> _handleCall(MethodCall call) async {
    _attach();
    try {
      return await _dispatch(call.method, _arguments(call));
    } on MissingPluginException {
      rethrow;
    } on PlatformException {
      rethrow;
    } on CarException catch (e) {
      throw PlatformException(code: e.code, message: e.message);
    } catch (e, stack) {
      devLog('Car: ${call.method} failed: $e\n$stack');
      throw PlatformException(code: 'car_error', message: '$e');
    }
  }

  Future<Object?> _dispatch(String method, Map<String, Object?> args) async {
    final player = PlayerService();
    switch (method) {
      case 'status':
        return _status();
      case 'home':
        return _library.home(
          resume: player.currentSongNotifier.value,
          queueCount: player.upcoming.total,
        );
      case 'list':
        return _library.list(
          _requiredString(args, 'kind'),
          limit: args['limit'],
        );
      case 'collection':
        return _library.collection(
          _requiredString(args, 'kind'),
          _optionalString(args, 'id') ?? '',
          limit: args['limit'],
        );
      case 'search':
        return _library.search(
          _optionalString(args, 'query') ?? '',
          limit: args['limit'],
        );
      case 'play':
        await _play(args);
        return null;
      case 'enqueue':
        return _enqueue(args);
      case 'queue':
        return player.carQueue(carLimit(args['limit'], fallback: 100));
      case 'jump':
        final queueId = args['queueId'];
        if (queueId is! int || queueId <= 0) {
          throw const CarException('bad_args', 'Invalid queue item ID');
        }
        await _ready();
        await player.playCarQueueItem(queueId);
        return null;
      case 'clearQueue':
        await player.clearQueue();
        return null;
      case 'toggleShuffle':
        await _ready();
        await player.toggleShuffle();
        return null;
      case 'cycleLoop':
        await _ready();
        await player.toggleLoopMode();
        return null;
      case 'setShuffle':
        final enabled = args['enabled'];
        if (enabled is! bool) {
          throw const CarException('bad_args', 'Invalid shuffle mode');
        }
        if (player.isShuffleNotifier.value != enabled) {
          await player.setShuffleMode(
            enabled ? ShuffleMode.songs : ShuffleMode.off,
          );
        }
        return null;
      case 'setRepeat':
        final mode = switch (args['mode']) {
          'off' => LoopMode.off,
          'one' => LoopMode.one,
          'all' => LoopMode.all,
          _ => throw const CarException('bad_args', 'Invalid repeat mode'),
        };
        await player.setLoopMode(mode);
        return null;
      case 'toggleFavorite':
        await player.toggleCurrentFavorite();
        return null;
      case 'resume':
        await _ready();
        await player.resumeForCar();
        return null;
      case 'playSearch':
        await _playSearch(args);
        return null;
    }
    throw MissingPluginException('Unhandled car method: $method');
  }

  Future<Map<String, Object?>> _status() async {
    try {
      final count = await SongRepository().getSongCount();
      return {'ready': true, 'songCount': count};
    } catch (e) {
      devLog('Car: status failed: $e');
      return {'ready': false, 'songCount': 0};
    }
  }

  Future<void> _play(Map<String, Object?> args) async {
    final kind = _playableKind(args);
    final playable = await _library.resolve(
      kind,
      _optionalString(args, 'id') ?? '',
    );
    await _playResolved(
      playable,
      trackId: _optionalString(args, 'trackId'),
      shuffle: args['shuffle'] == true,
    );
  }

  Future<void> _playSearch(Map<String, Object?> args) async {
    final query = _optionalString(args, 'query')?.trim() ?? '';
    final focus = _optionalString(args, 'focus');
    if (focus != null && focus != 'vnd.android.cursor.item/*') {
      final playable = await _library.resolveVoice(
        query,
        focus: focus,
        title: _optionalString(args, 'title'),
        artist: _optionalString(args, 'artist'),
        album: _optionalString(args, 'album'),
        playlist: _optionalString(args, 'playlist'),
        genre: _optionalString(args, 'genre'),
      );
      if (playable != null) {
        await _playResolved(playable);
        return;
      }
      throw CarException('not_found', 'Nothing matches "$query"');
    }
    if (query.isEmpty) {
      final player = PlayerService();
      if (player.currentSongNotifier.value != null) {
        await _ready();
        await player.resumeForCar();
        return;
      }
      final recent = await _library.resolve(CarKind.recentlyPlayed, '');
      await _playResolved(
        recent.songs.isNotEmpty
            ? recent
            : await _library.resolve(CarKind.songs, ''),
      );
      return;
    }
    final playable = await _library.resolveVoice(query);
    if (playable == null) {
      throw CarException('not_found', 'Nothing matches "$query"');
    }
    await _playResolved(playable);
  }

  /// Plays the complete list. [shuffle] turns shuffle on when it is off (it
  /// never turns it off), and starts anywhere in the list like a tap on the
  /// phone's shuffle button.
  Future<void> _playResolved(
    CarPlayable playable, {
    String? trackId,
    bool shuffle = false,
  }) async {
    if (playable.songs.isEmpty) {
      throw const CarException('not_found', 'Nothing to play');
    }
    if (trackId != null && !playable.songs.any((song) => song.id == trackId)) {
      throw const CarException('not_found', 'Track is no longer in this list');
    }
    await _ready();
    final player = PlayerService();
    final start = carStartSong(
      playable.songs,
      trackId: trackId,
      shuffle: shuffle,
    );
    if (shuffle && !player.isShuffleNotifier.value) {
      await player.setShuffleMode(ShuffleMode.songs);
    }
    await player.playForCar(
      start,
      playlist: playable.songs,
      context: playable.context,
    );
  }

  Future<Map<String, Object?>> _enqueue(Map<String, Object?> args) async {
    final kind = _playableKind(args);
    final playable = await _library.resolve(
      kind,
      _optionalString(args, 'id') ?? '',
    );
    final player = PlayerService();
    final songs = playable.songs.take(kCarEnqueueMax).toList();
    for (final song in songs) {
      await player.addToQueue(song);
    }
    return {'added': songs.length};
  }

  // --------------------------------------------------------------- arguments

  Map<String, Object?> _arguments(MethodCall call) {
    final raw = call.arguments;
    return raw is Map ? Map<String, Object?>.from(raw) : const {};
  }

  String _requiredString(Map<String, Object?> args, String key) {
    final value = _optionalString(args, key);
    if (value == null) throw CarException('bad_args', 'Missing "$key"');
    return value;
  }

  String? _optionalString(Map<String, Object?> args, String key) {
    final value = args[key];
    return value is String && value.isNotEmpty ? value : null;
  }

  String _playableKind(Map<String, Object?> args) {
    final kind = _requiredString(args, 'kind');
    if (!CarKind.playable.contains(kind)) {
      throw CarException('bad_args', 'Unknown collection kind "$kind"');
    }
    return kind;
  }
}
