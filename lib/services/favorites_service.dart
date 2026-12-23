import 'dart:async';
import 'dart:convert';

import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flick/data/database.dart';
import 'package:flick/models/song.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/services/sources/network_account_features.dart';
import 'package:flick/services/sources/network_source_service.dart';

class _AsyncMutex {
  Future<void> _tail = Future<void>.value();

  Future<T> run<T>(Future<T> Function() action) {
    final previous = _tail;
    final gate = Completer<void>();
    _tail = gate.future;
    return previous.then((_) => action()).whenComplete(() {
      gate.complete();
    });
  }
}

/// Service for managing favorite songs.
///
/// Local favorites remain the source of truth by default. Per-server opt-in
/// synchronization adds remote favorites, queues offline toggles and pushes the
/// latest desired state (coalescing repeated toggles). Disabling the switch
/// preserves every local favorite and drops pending remote writes.
class FavoritesService {
  static const String _favoritesKey = 'favorite_song_ids';
  static const String _pendingKey = 'network_favorite_pending_v1';
  static const String _syncPrefix = 'network_favorite_sync_';
  static const String _initializedPrefix = 'network_favorite_initialized_';

  static final _AsyncMutex _stateMutex = _AsyncMutex();
  static final _AsyncMutex _flushMutex = _AsyncMutex();
  static final _AsyncMutex _syncMutex = _AsyncMutex();
  static final _serverRevisions = <int, int>{};

  final SongRepository _songRepository;

  FavoritesService({SongRepository? songRepository})
    : _songRepository = songRepository ?? SongRepository();

  Set<String> _favoriteIds(SharedPreferences prefs) =>
      (prefs.getStringList(_favoritesKey) ?? []).toSet();

  /// Get all favorite songs.
  Future<List<Song>> getFavorites() async {
    final ids = _favoriteIds(await SharedPreferences.getInstance());
    if (ids.isEmpty) return [];

    final allSongs = await _songRepository.getAllSongs();
    return allSongs.where((song) => ids.contains(song.id)).toList();
  }

  /// Check if a song is a favorite.
  Future<bool> isFavorite(String songId) async =>
      _favoriteIds(await SharedPreferences.getInstance()).contains(songId);

  /// Add a song to favorites.
  Future<void> addFavorite(String songId) async {
    await _changeFavorite(songId, true);
  }

  /// Remove a song from favorites.
  Future<void> removeFavorite(String songId) async {
    await _changeFavorite(songId, false);
  }

  /// Toggle favorite status for a song.
  /// Returns true if the song is now a favorite, false otherwise.
  Future<bool> toggleFavorite(String songId) => _changeFavorite(songId, null);

  Future<bool> _changeFavorite(String songId, bool? desired) async {
    final (favorite, serverId) = await _stateMutex.run(() async {
      final prefs = await SharedPreferences.getInstance();
      final ids = _favoriteIds(prefs);
      final favorite = desired ?? !ids.contains(songId);
      if (favorite) {
        ids.add(songId);
      } else {
        ids.remove(songId);
      }
      await prefs.setStringList(_favoritesKey, ids.toList());
      final pending = _loadPending(prefs);
      final serverId = await _queueSong(prefs, pending, songId, favorite);
      if (serverId != null) await _savePending(prefs, pending);
      return (favorite, serverId);
    });
    if (serverId != null) await flushPendingFavorites(serverId: serverId);
    return favorite;
  }

  /// Get the count of favorite songs.
  Future<int> getFavoritesCount() async =>
      _favoriteIds(await SharedPreferences.getInstance()).length;

  /// Clear all favorites.
  ///
  /// Also queues remote unfavorites for songs belonging to servers with
  /// favorite sync enabled, so clearing locally is not undone by the next
  /// mirror and synced servers do not keep stale favorites.
  Future<void> clearFavorites() async {
    final queued = await _stateMutex.run(() async {
      final prefs = await SharedPreferences.getInstance();
      final ids = _favoriteIds(prefs);
      await prefs.setStringList(_favoritesKey, []);
      final pending = _loadPending(prefs);
      var changed = false;
      for (final songId in ids) {
        if (await _queueSong(prefs, pending, songId, false) != null) {
          changed = true;
        }
      }
      if (changed) await _savePending(prefs, pending);
      return changed;
    });
    if (queued) await flushPendingFavorites();
  }

  // --- Per-server opt-in synchronization ----------------------------------

  Future<bool> isServerFavoriteSyncEnabled(int serverId) async {
    final prefs = await SharedPreferences.getInstance();
    return _isEnabled(prefs, serverId);
  }

  bool _isEnabled(SharedPreferences prefs, int serverId) =>
      prefs.getBool('$_syncPrefix$serverId') ?? false;

  Future<bool> isServerFavoriteSyncInitialized(int serverId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('$_initializedPrefix$serverId') ?? false;
  }

  /// Enable/disable remote favorite synchronization. Enabling with [server]
  /// performs a non-destructive first merge (union of local and remote);
  /// disabling preserves local favorites and removes queued remote writes.
  Future<void> setServerFavoriteSyncEnabled(
    int serverId,
    bool enabled, {
    NetworkServerEntity? server,
  }) async {
    await _stateMutex.run(() async {
      final prefs = await SharedPreferences.getInstance();
      _advanceRevision(serverId);
      await prefs.setBool('$_syncPrefix$serverId', enabled);
      if (!enabled) {
        await prefs.remove('$_initializedPrefix$serverId');
        final pending = _loadPending(prefs)
          ..removeWhere((e) => e['serverId'] == serverId);
        await _savePending(prefs, pending);
      }
    });
    if (enabled && server != null && server.id == serverId) {
      await synchronizeFavorites(server);
    }
  }

  Future<int?> _queueSong(
    SharedPreferences prefs,
    List<Map<String, dynamic>> pending,
    String songId,
    bool favorite,
  ) async {
    if (!Database.isOpen) return null;
    final song = await _songRepository.getSongById(songId);
    final serverId = song?.remoteServerId;
    final remoteId = song?.remoteId;
    if (serverId == null ||
        remoteId == null ||
        remoteId.isEmpty ||
        !_isEnabled(prefs, serverId)) {
      return null;
    }
    _queue(pending, serverId, remoteId, favorite);
    return serverId;
  }

  void _advanceRevision(int serverId) {
    _serverRevisions.update(serverId, (value) => value + 1, ifAbsent: () => 1);
  }

  void _queue(
    List<Map<String, dynamic>> pending,
    int serverId,
    String remoteId,
    bool favorite,
  ) {
    _advanceRevision(serverId);
    pending.removeWhere(
      (e) => e['serverId'] == serverId && e['remoteId'] == remoteId,
    );
    pending.add({
      'serverId': serverId,
      'remoteId': remoteId,
      'favorite': favorite,
    });
  }

  List<Map<String, dynamic>> _loadPending(SharedPreferences prefs) {
    final raw = prefs.getString(_pendingKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return [
        for (final item in decoded)
          if (item is Map) Map<String, dynamic>.from(item),
      ];
    } catch (_) {
      return [];
    }
  }

  Future<void> _savePending(
    SharedPreferences prefs,
    List<Map<String, dynamic>> pending,
  ) async {
    if (pending.isEmpty) {
      await prefs.remove(_pendingKey);
    } else {
      await prefs.setString(_pendingKey, jsonEncode(pending));
    }
  }

  /// Attempt queued remote favorite writes. Entries stay queued on failure,
  /// preserving the latest desired boolean for each server track.
  ///
  /// Flushes are serialized so an older snapshot cannot overwrite a newer
  /// favorite toggle; successful writes remove only the exact queued value
  /// they sent, and failed writes never resurrect a value disabled or replaced
  /// while the request was in flight.
  Future<bool> flushPendingFavorites({int? serverId}) {
    return _flushMutex.run(() => _flushPendingFavoritesUnlocked(serverId));
  }

  Future<bool> _flushPendingFavoritesUnlocked(int? serverId) async {
    final prefs = await SharedPreferences.getInstance();
    final pending = await _stateMutex.run(() async => _loadPending(prefs));
    if (pending.isEmpty) return true;
    var allSucceeded = true;
    for (final entry in pending) {
      final sid = entry['serverId'];
      final remoteId = entry['remoteId'];
      final favorite = entry['favorite'];
      final valid =
          sid is int &&
          remoteId is String &&
          remoteId.isNotEmpty &&
          favorite is bool;
      if (!valid) {
        if (serverId != null && sid == serverId) {
          await _removePendingIfMatches(entry);
        }
        continue;
      }
      if (serverId != null && sid != serverId) continue;
      if (!await isServerFavoriteSyncEnabled(sid)) {
        await _removePendingIfMatches(entry);
        continue;
      }
      try {
        final server = await _serverFor(sid);
        if (server == null) {
          allSucceeded = false;
          continue;
        }
        final service = networkSourceServiceFor(server.protocol);
        if (service is! NetworkFavoriteProvider) {
          allSucceeded = false;
          continue;
        }
        final stillPending = await _stateMutex.run(() async {
          return _isEnabled(prefs, sid) &&
              _loadPending(prefs).any((current) => _matches(current, entry));
        });
        if (!stillPending) continue;
        await (service as NetworkFavoriteProvider).setRemoteFavorite(
          server,
          remoteId,
          favorite: favorite,
        );
        await _removePendingIfMatches(entry);
      } catch (_) {
        allSucceeded = false;
      }
    }
    return allSucceeded;
  }

  Future<void> _removePendingIfMatches(Map<String, dynamic> sent) async {
    await _stateMutex.run(() async {
      final prefs = await SharedPreferences.getInstance();
      final pending = _loadPending(prefs);
      final before = pending.length;
      pending.removeWhere((e) => _matches(e, sent));
      if (pending.length != before) await _savePending(prefs, pending);
    });
  }

  bool _matches(Map<String, dynamic> current, Map<String, dynamic> sent) =>
      current['serverId'] == sent['serverId'] &&
      current['remoteId'] == sent['remoteId'] &&
      current['favorite'] == sent['favorite'];

  Future<NetworkServerEntity?> _serverFor(int serverId) async {
    if (!Database.isOpen) return null;
    return Database.networkServers.get(serverId);
  }

  /// Synchronize favorites for one enabled server.
  ///
  /// First successful enable merges non-destructively: remote favorites are
  /// imported and local favorites are pushed, without unsetting either side.
  /// Later runs push pending changes first, then mirror the server's set for
  /// that server. Network failures leave local favorites and pending writes
  /// untouched.
  Future<bool> synchronizeFavorites(NetworkServerEntity server) {
    return _syncMutex.run(() => _synchronizeFavoritesUnlocked(server));
  }

  Future<bool> _synchronizeFavoritesUnlocked(NetworkServerEntity server) async {
    final serverId = server.id;
    if (!await isServerFavoriteSyncEnabled(serverId)) return false;
    final service = networkSourceServiceFor(server.protocol);
    if (service is! NetworkFavoriteProvider) return false;
    if (!Database.isOpen) return false;
    if (!await flushPendingFavorites(serverId: serverId)) return false;

    final prefs = await SharedPreferences.getInstance();
    final snapshotRevision = await _stateMutex.run<int?>(() async {
      if (!_isEnabled(prefs, serverId) ||
          _loadPending(prefs).any((e) => e['serverId'] == serverId)) {
        return null;
      }
      return _serverRevisions[serverId] ?? 0;
    });
    if (snapshotRevision == null) return false;

    final remoteIds = await (service as NetworkFavoriteProvider)
        .getFavoriteRemoteIds(server);
    final songs = await _songRepository.getSongsByRemoteServer(serverId);
    final byRemote = {
      for (final song in songs) ?song.remoteId: song.id.toString(),
    };
    final result = await _stateMutex.run(() async {
      // Even a toggle that's already reached the server invalidates this
      // snapshot. It may no longer have a pending queue entry to compare.
      if (!_isEnabled(prefs, serverId) ||
          (_serverRevisions[serverId] ?? 0) != snapshotRevision) {
        return (applied: false, queued: false);
      }
      final updated = _favoriteIds(prefs);
      final imported = {for (final remoteId in remoteIds) ?byRemote[remoteId]};
      final initializedKey = '$_initializedPrefix$serverId';
      final initialized = prefs.getBool(initializedKey) ?? false;
      var queued = false;
      if (initialized) {
        updated.removeAll(byRemote.values);
      } else {
        final pending = _loadPending(prefs);
        for (final track in byRemote.entries) {
          if (updated.contains(track.value) && !remoteIds.contains(track.key)) {
            _queue(pending, serverId, track.key, true);
            queued = true;
          }
        }
        if (queued) await _savePending(prefs, pending);
      }
      await prefs.setStringList(
        _favoritesKey,
        (updated..addAll(imported)).toList(),
      );
      if (!initialized) await prefs.setBool(initializedKey, true);
      return (applied: true, queued: queued);
    });
    if (result.queued) return flushPendingFavorites(serverId: serverId);
    return result.applied;
  }

  /// Flush queued writes and reconcile every server whose favorite sync is
  /// enabled. Called after network sync commits and when connectivity returns.
  Future<bool> synchronizeEnabledServers() async {
    if (!Database.isOpen) return false;
    List<NetworkServerEntity> servers;
    try {
      servers = await Database.networkServers.where().findAll();
    } catch (_) {
      return false;
    }
    var allSucceeded = true;
    for (final server in servers) {
      if (!await isServerFavoriteSyncEnabled(server.id)) continue;
      try {
        final ok = await synchronizeFavorites(server);
        if (!ok) allSucceeded = false;
      } catch (_) {
        allSucceeded = false;
      }
    }
    return allSucceeded;
  }
}
