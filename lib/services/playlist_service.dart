import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/services.dart';
import 'package:isar_community/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flick/data/database.dart';
import 'package:flick/data/repositories/network_sync_repository.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/models/playlist.dart';
import 'package:flick/models/song.dart';
import 'package:flick/core/utils/dev_log.dart';
import 'package:flick/services/sources/jellyfin_service.dart';
import 'package:flick/services/sources/subsonic_service.dart';
import 'package:flick/l10n/l10n.dart';

class PlaylistImportResult {
  final Playlist playlist;
  final int totalEntries;
  final int importedSongs;
  final int unmatchedEntries;
  final List<String> unmatchedSamples;

  const PlaylistImportResult({
    required this.playlist,
    required this.totalEntries,
    required this.importedSongs,
    required this.unmatchedEntries,
    required this.unmatchedSamples,
  });
}

class PlaylistExportResult {
  final String fileName;
  final int exportedSongs;
  final bool isUtf8;

  const PlaylistExportResult({
    required this.fileName,
    required this.exportedSongs,
    required this.isUtf8,
  });
}

class PlaylistSourceFile {
  final String sourcePath;
  final String? displayName;

  const PlaylistSourceFile({required this.sourcePath, this.displayName});
}

typedef _RemotePlaylist = ({
  String? name,
  List<Map<String, dynamic>> entries,
  List<String> songIds,
  List<String> entryIds,
  bool hasNonAudio,
});

class PlaylistService {
  static const String _playlistsKey = 'playlists';
  static const String _playlistCoversDirectoryName = 'playlist_covers';
  static const MethodChannel _storageChannel = MethodChannel(
    'com.mossapps.flick/storage',
  );
  static const List<String> _playlistMimeTypes = [
    'audio/x-mpegurl',
    'application/vnd.apple.mpegurl',
    'application/x-mpegurl',
    'audio/mpegurl',
    'text/plain',
  ];

  List<Playlist> _playlists = [];
  bool _isLoaded = false;
  bool _importInProgress = false;
  SongRepository? _songRepository;
  final SubsonicService? _subsonicService;

  /// Shared instance: playlists live in one place (prefs + memory), and
  /// [SubsonicService] syncs into the same instance the UI reads.
  static PlaylistService instance = PlaylistService();

  PlaylistService({
    SongRepository? songRepository,
    SubsonicService? subsonicService,
  }) : _songRepository = songRepository,
       _subsonicService = subsonicService;

  // ponytail: lazy init so prefs-only paths (mirror sync, tests) never touch Isar.
  SongRepository get _repo => _songRepository ??= SongRepository();

  SubsonicService get _subsonic => _subsonicService ?? SubsonicService.instance;
  JellyfinService get _jellyfin => JellyfinService.instance;

  bool _isJellyfin(Playlist playlist) =>
      playlist.networkScheme == 'jellyfin' || playlist.networkScheme == 'emby';

  bool _sameMembership(Playlist a, Playlist b) =>
      listEquals(a.songIds, b.songIds) &&
      listEquals(a.remoteEntryIds, b.remoteEntryIds);

  bool _matchesMirror(NetworkPlaylistEntity row, Playlist playlist) =>
      row.playlistId == playlist.id &&
      row.name == playlist.name &&
      listEquals(row.songIds, playlist.songIds) &&
      listEquals(row.remoteEntryIds, playlist.remoteEntryIds);

  Future<Playlist?> _writeNetworkMirror(
    Playlist playlist, {
    Playlist? expected,
  }) async {
    final isar = Database.instance;
    final serverId = playlist.networkServerId!;
    final remoteId = playlist.networkRemoteId!;
    final saved = await isar.writeTxn(() async {
      final previous = await isar.networkPlaylistEntitys.getByServerIdRemoteId(
        serverId,
        remoteId,
      );
      if (expected != null &&
          (previous == null ||
              (!_matchesMirror(previous, expected) &&
                  !_matchesMirror(previous, playlist)))) {
        return null;
      }
      final updated = previous == null
          ? playlist
          : playlist.copyWith(
              id: previous.playlistId,
              createdAt: previous.createdAt,
              coverPath: previous.coverPath,
              clearCoverPath: previous.coverPath == null,
            );
      await isar.networkPlaylistEntitys.put(
        NetworkSyncRepository.networkPlaylistEntityFromPlaylist(
          serverId,
          updated,
          existing: previous,
        ),
      );
      return updated;
    });
    if (saved == null) {
      await reloadFromDatabase();
      return null;
    }
    final index = _playlists.indexWhere(
      (item) => item.sourcePath == saved.sourcePath,
    );
    if (index == -1) {
      _playlists.add(saved);
    } else {
      _playlists[index] = saved;
    }
    return saved;
  }

  Future<Playlist?> _savePlaylistEdit(Playlist before, Playlist updated) async {
    if (before.isNetworkSource) {
      // A sync may have published while the server request was in flight.
      // Reflect the edit on its own mirror without overwriting newer snapshots.
      return _writeNetworkMirror(updated, expected: before);
    }
    final index = _playlists.indexWhere((item) => item.id == before.id);
    if (index == -1) return null;
    _playlists[index] = updated;
    await _savePlaylists(persistNetwork: false);
    return updated;
  }

  Future<List<String>?> _localRemoteIds(Playlist playlist) async {
    final serverId = playlist.networkServerId;
    if (serverId == null) return null;
    final songs = await _repo.getSongsByIds(playlist.songIds);
    final result = <String>[];
    for (final id in playlist.songIds) {
      final song = songs[id];
      final remoteId = song?.remoteId;
      if (remoteId == null || song!.remoteServerId != serverId) return null;
      result.add(remoteId);
    }
    return result;
  }

  Future<_RemotePlaylist?> _readRemotePlaylist(
    Playlist playlist,
    NetworkServerEntity server, {
    bool fetchName = false,
  }) async {
    final id = playlist.networkRemoteId;
    if (id == null) return null;
    if (_isJellyfin(playlist)) {
      final detail = await _jellyfin.getPlaylist(
        server,
        id,
        fallbackName: fetchName ? null : playlist.name,
      );
      return (
        name: detail.name,
        entries: detail.entries,
        songIds: [for (final item in detail.entries) item['Id'] as String],
        entryIds: detail.entryIds,
        hasNonAudio: detail.hasNonAudio,
      );
    }
    final detail = await _subsonic.getPlaylistDetails(server, id);
    if (detail == null) return null;
    return (
      name: detail.name,
      entries: detail.entries,
      songIds: [for (final item in detail.entries) item['id'] as String],
      entryIds: const <String>[],
      hasNonAudio: false,
    );
  }

  Future<_RemotePlaylist?> _checkedRemotePlaylist(
    Playlist playlist,
    NetworkServerEntity server, {
    bool checkName = false,
  }) async {
    final local = await _localRemoteIds(playlist);
    if (local == null) return null;
    final remote = await _readRemotePlaylist(
      playlist,
      server,
      fetchName: checkName,
    );
    if (remote == null ||
        !listEquals(remote.songIds, local) ||
        (checkName && remote.name != playlist.name.trim())) {
      return null;
    }
    final previousEntries = playlist.remoteEntryIds;
    if (previousEntries.length == local.length &&
        remote.entryIds.length == local.length) {
      for (var i = 0; i < previousEntries.length; i++) {
        final previous = previousEntries[i];
        // Older mirrors may contain the media id where the server omitted
        // the occurrence id. It cannot validate an actual occurrence.
        if (previous.isEmpty || previous == local[i]) continue;
        if (previous != remote.entryIds[i]) return null;
      }
    }
    return remote;
  }

  /// Create a local, detached copy of a server playlist (including its local
  /// cover, when present). Used to keep a user's changes on conflict or before
  /// removing a server playlist.
  Future<Playlist?> saveNetworkPlaylistCopy(
    String playlistId, {
    String? intendedName,
    List<String>? intendedSongIds,
  }) async {
    await _ensureLoaded();
    final original = _findPlaylistById(playlistId);
    if (original == null) return null;
    final baseName = intendedName ?? original.name;
    var name = '$baseName (copy)';
    var suffix = 2;
    while (_playlistNameExists(name)) {
      name = '$baseName (copy $suffix)';
      suffix++;
    }
    final now = DateTime.now();
    final id = 'local-copy-${now.microsecondsSinceEpoch}';
    final oldCover = original.coverPath;
    String? coverPath;
    if (oldCover != null && await File(oldCover).exists()) {
      try {
        coverPath = (await _copyCoverFile(id, oldCover)).path;
      } catch (e) {
        devLog('[PlaylistService] Could not copy playlist cover: $e');
      }
    }
    final copy = Playlist(
      id: id,
      name: name,
      songIds: List<String>.of(intendedSongIds ?? original.songIds),
      createdAt: now,
      updatedAt: now,
      coverPath: coverPath,
      songAddedAt: Map<String, DateTime>.of(original.songAddedAt),
    );
    _playlists.add(copy);
    try {
      await _savePlaylists(persistNetwork: false);
    } catch (_) {
      _playlists.remove(copy);
      await _deleteCoverFile(coverPath);
      rethrow;
    }
    return copy;
  }

  Future<Playlist?> reloadNetworkPlaylist(String playlistId) async {
    await _ensureLoaded();
    final playlist = _findPlaylistById(playlistId);
    if (playlist == null || !playlist.isNetworkSource) return null;
    final server = await _networkServerFor(playlist);
    if (server == null) return null;
    final remote = await _readRemotePlaylist(playlist, server, fetchName: true);
    final name = remote?.name;
    if (remote == null || name == null) return null;
    final buildSong = _isJellyfin(playlist)
        ? JellyfinService.buildSongEntity
        : SubsonicService.buildSongEntity;
    final byRemote = await _repo.ensureNetworkPlaylistSongs([
      for (final entry in remote.entries) buildSong(server, entry),
    ]);
    return upsertNetworkPlaylist(
      serverId: server.id,
      remoteId: playlist.networkRemoteId!,
      name: name,
      protocol: playlist.networkScheme!,
      songIds: [for (final id in remote.songIds) byRemote[id]!],
      remoteEntryIds: remote.entryIds,
    );
  }

  Future<void> _ensureLoaded() async {
    if (_isLoaded) return;

    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_playlistsKey);
    var loaded = <Playlist>[];
    if (jsonString != null) {
      final List<dynamic> jsonList = json.decode(jsonString);
      loaded = jsonList
          .map((item) => Playlist.fromJson(item as Map<String, dynamic>))
          .toList();
    }

    if (!Database.isOpen) {
      _playlists = loaded;
      _isLoaded = true;
      return;
    }

    final isar = Database.instance;
    final repo = NetworkSyncRepository(isar: isar);
    final legacyNetwork = loaded.where((p) => p.isNetworkSource).toList();
    final local = loaded.where((p) => !p.isNetworkSource).toList();

    // Idempotently migrate legacy prefs network mirrors into Isar.
    if (legacyNetwork.isNotEmpty) {
      await isar.writeTxn(() async {
        for (final playlist in legacyNetwork) {
          final serverId = playlist.networkServerId;
          final remoteId = playlist.networkRemoteId;
          if (serverId == null || remoteId == null) continue;
          final existing = await isar.networkPlaylistEntitys
              .getByServerIdRemoteId(serverId, remoteId);
          if (existing != null) continue;
          final entity = NetworkPlaylistEntity()
            ..serverId = serverId
            ..remoteId = remoteId
            ..playlistId = playlist.id
            ..name = playlist.name
            ..songIds = List<String>.of(playlist.songIds)
            ..remoteEntryIds = List<String>.of(playlist.remoteEntryIds)
            ..coverPath = playlist.coverPath
            ..sourcePath = playlist.sourcePath
            ..songAddedAtJson = _encodeSongAddedAt(playlist.songAddedAt)
            ..createdAt = playlist.createdAt
            ..updatedAt = playlist.updatedAt;
          await isar.networkPlaylistEntitys.put(entity);
        }
      });
      await prefs.setString(
        _playlistsKey,
        json.encode(local.map((p) => p.toJson()).toList()),
      );
    }

    final network = await repo.getNetworkPlaylists();
    _playlists = [...local, ...network];
    _isLoaded = true;
  }

  /// Reloads network mirrors after an atomic coordinator finalization commit.
  Future<void> reloadFromDatabase() async {
    if (!Database.isOpen) return;
    _isLoaded = false;
    await _ensureLoaded();
  }

  Future<List<Playlist>> getPlaylists() async {
    await _ensureLoaded();
    return List.from(_playlists);
  }

  Future<Playlist?> getPlaylist(String id) async {
    await _ensureLoaded();
    try {
      return _playlists.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  String _normalizeName(String name) => name.trim().toLowerCase();

  bool _playlistNameExists(String name, {String? excludeId}) {
    final normalizedName = _normalizeName(name);
    return _playlists.any(
      (playlist) =>
          playlist.id != excludeId &&
          _normalizeName(playlist.name) == normalizedName,
    );
  }

  /// Create a local playlist or, with [serverId], create it on the server
  /// first and store a local mirror.
  Future<Playlist?> createPlaylist(String name, {int? serverId}) async {
    await _ensureLoaded();
    final trimmedName = name.trim();

    if (trimmedName.isEmpty) return null;

    if (serverId != null) {
      final server = await Database.networkServers.get(serverId);
      if (server == null) return null;
      try {
        final isJellyfin =
            server.protocol == 'jellyfin' || server.protocol == 'emby';
        final remoteId = isJellyfin
            ? await _jellyfin.createPlaylist(server, trimmedName)
            : (await _subsonic.createPlaylist(
                server,
                name: trimmedName,
              ))?['id']?.toString();
        if (remoteId == null) return null;
        return await upsertNetworkPlaylist(
          serverId: serverId,
          remoteId: remoteId,
          name: trimmedName,
          protocol: server.protocol,
        );
      } catch (e) {
        devLog('[PlaylistService] Remote create failed: $e');
        return null;
      }
    }

    if (_playlistNameExists(trimmedName)) return null;

    final playlist = Playlist(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: trimmedName,
      createdAt: DateTime.now(),
    );

    _playlists.add(playlist);
    await _savePlaylists(persistNetwork: false);

    return playlist;
  }

  Future<Playlist?> updatePlaylist(
    Playlist playlist, {
    Playlist? expected,
  }) async {
    await _ensureLoaded();

    final index = _playlists.indexWhere((p) => p.id == playlist.id);
    if (index == -1) return null;

    final trimmedName = playlist.name.trim();
    if (trimmedName.isEmpty ||
        (!playlist.isNetworkSource &&
            _playlistNameExists(trimmedName, excludeId: playlist.id))) {
      return null;
    }

    final stored = _playlists[index];
    var remoteEntryIds = playlist.remoteEntryIds;
    if (playlist.isNetworkSource) {
      final server = await _networkServerFor(playlist);
      if (server == null) return null;
      if (!_sameMembership(playlist, stored) ||
          (expected != null &&
              (expected.name != stored.name ||
                  !_sameMembership(expected, stored)))) {
        return null;
      }
      try {
        final remote = await _checkedRemotePlaylist(
          stored,
          server,
          checkName: true,
        );
        if (remote == null) return null;
        remoteEntryIds = remote.entryIds;
        if (_isJellyfin(playlist)) {
          await _jellyfin.updatePlaylistName(
            server,
            playlist.networkRemoteId!,
            trimmedName,
            expectedName: remote.name,
          );
        } else {
          await _subsonic.updatePlaylist(
            server,
            playlist.networkRemoteId!,
            name: trimmedName,
          );
        }
      } catch (e) {
        devLog('[PlaylistService] Remote rename failed: $e');
        return null;
      }
    }

    final updated = playlist.copyWith(
      name: trimmedName,
      remoteEntryIds: remoteEntryIds,
      updatedAt: DateTime.now(),
    );
    return _savePlaylistEdit(stored, updated);
  }

  /// Copy [sourceImagePath] into durable app storage and use it as [playlistId]'s
  /// cover. Covers are local-only; they are never sent to a Subsonic server.
  Future<bool> setPlaylistCover(
    String playlistId,
    String sourceImagePath,
  ) async {
    if (await getPlaylist(playlistId) == null ||
        !await File(sourceImagePath).exists()) {
      return false;
    }

    File? copiedFile;
    try {
      copiedFile = await _copyCoverFile(playlistId, sourceImagePath);
      if (await _changePlaylistCover(playlistId, copiedFile.path)) return true;
    } catch (e) {
      devLog('[PlaylistService] Could not set playlist cover: $e');
    }
    await _deleteCoverFile(copiedFile?.path);
    return false;
  }

  /// Clear [playlistId]'s custom cover and delete its stored image.
  Future<bool> removePlaylistCover(String playlistId) async {
    try {
      return await _changePlaylistCover(playlistId, null);
    } catch (e) {
      devLog('[PlaylistService] Could not remove playlist cover: $e');
      return false;
    }
  }

  Future<bool> _changePlaylistCover(String playlistId, String? path) async {
    final playlist = await getPlaylist(playlistId);
    if (playlist == null) return false;

    final now = DateTime.now();
    var previousPath = playlist.coverPath;
    final persistInDatabase = playlist.isNetworkSource && Database.isOpen;
    if (persistInDatabase) {
      final isar = Database.instance;
      final saved = await isar.writeTxn(() async {
        final row = await isar.networkPlaylistEntitys.getByServerIdRemoteId(
          playlist.networkServerId!,
          playlist.networkRemoteId!,
        );
        if (row == null) return false;
        previousPath = row.coverPath;
        row
          ..coverPath = path
          ..updatedAt = now;
        await isar.networkPlaylistEntitys.put(row);
        return true;
      });
      if (!saved) return false;
    }

    final index = _playlists.indexWhere((p) => p.id == playlistId);
    if (index != -1) {
      final original = _playlists[index];
      _playlists[index] = original.copyWith(
        coverPath: path,
        clearCoverPath: path == null,
        updatedAt: now,
      );
      if (!persistInDatabase) {
        try {
          await _savePlaylists(persistNetwork: false);
        } catch (_) {
          _playlists[index] = original;
          rethrow;
        }
      }
    }
    if (previousPath != path) await _deleteCoverFile(previousPath);
    return true;
  }

  Future<Directory> _playlistCoversDirectory() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final directory = Directory(
      '${documentsDirectory.path}${Platform.pathSeparator}'
      '$_playlistCoversDirectoryName',
    );
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  Future<File> _copyCoverFile(String playlistId, String path) async {
    final directory = await _playlistCoversDirectory();
    final safeId = playlistId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final extension = _coverFileExtension(path);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    return File(path).copy(
      '${directory.path}${Platform.pathSeparator}${safeId}_$stamp$extension',
    );
  }

  String _coverFileExtension(String sourcePath) {
    final normalized = sourcePath.replaceAll('\\', '/');
    final fileName = normalized.substring(normalized.lastIndexOf('/') + 1);
    final dot = fileName.lastIndexOf('.');
    if (dot <= 0) return '.jpg';
    final extension = fileName.substring(dot).toLowerCase();
    return RegExp(r'^\.[a-z0-9]{1,5}$').hasMatch(extension)
        ? extension
        : '.jpg';
  }

  Future<void> _deleteCoverFile(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      devLog('[PlaylistService] Could not delete playlist cover: $e');
    }
  }

  Future<bool> deletePlaylist(String id, {Playlist? expected}) async {
    await _ensureLoaded();

    final playlist = _findPlaylistById(id);
    if (playlist == null) return false;

    var coverPath = playlist.coverPath;
    if (playlist.isNetworkSource) {
      final server = await _networkServerFor(playlist);
      if (server == null) return false;
      if (expected != null &&
          (expected.name != playlist.name ||
              !_sameMembership(expected, playlist))) {
        return false;
      }
      try {
        final remote = await _checkedRemotePlaylist(
          playlist,
          server,
          checkName: true,
        );
        if (remote == null || remote.hasNonAudio) return false;
        if (_isJellyfin(playlist)) {
          await _jellyfin.deletePlaylist(server, playlist.networkRemoteId!);
        } else {
          await _subsonic.deletePlaylist(server, playlist.networkRemoteId!);
        }
        final isar = Database.instance;
        coverPath = await isar.writeTxn(() async {
          final row = await isar.networkPlaylistEntitys.getByServerIdRemoteId(
            server.id,
            playlist.networkRemoteId!,
          );
          if (row == null) return coverPath;
          await isar.networkPlaylistEntitys.delete(row.id);
          return row.coverPath;
        });
      } catch (e) {
        devLog('[PlaylistService] Remote delete failed: $e');
        return false;
      }
    }

    _playlists.removeWhere((p) => p.id == id);
    if (!playlist.isNetworkSource) {
      await _savePlaylists(persistNetwork: false);
    }
    await _deleteCoverFile(coverPath);
    return true;
  }

  Future<bool> addSongToPlaylist(String playlistId, String songId) async {
    await _ensureLoaded();

    final index = _playlists.indexWhere((p) => p.id == playlistId);
    if (index == -1) return false;

    final playlist = _playlists[index];
    if (playlist.songIds.contains(songId)) return true;

    var entryIds = playlist.remoteEntryIds;
    if (playlist.isNetworkSource) {
      final remoteId = await _remoteIdForSong(playlist, songId);
      if (remoteId == null) return false;
      final server = await _networkServerFor(playlist);
      if (server == null) return false;
      try {
        final remote = await _checkedRemotePlaylist(playlist, server);
        if (remote == null) return false;
        if (_isJellyfin(playlist)) {
          await _jellyfin.addPlaylistItems(server, playlist.networkRemoteId!, [
            remoteId,
          ]);
          entryIds = [...remote.entryIds, ''];
        } else {
          await _subsonic.updatePlaylist(
            server,
            playlist.networkRemoteId!,
            songIdsToAdd: [remoteId],
          );
        }
      } catch (e) {
        devLog('[PlaylistService] Remote add failed: $e');
        return false;
      }
    }

    final updated = playlist.copyWith(
      songIds: [...playlist.songIds, songId],
      remoteEntryIds: entryIds,
      songAddedAt: {...playlist.songAddedAt, songId: DateTime.now()},
      updatedAt: DateTime.now(),
    );

    return await _savePlaylistEdit(playlist, updated) != null;
  }

  Future<bool> reorderSongs(
    String playlistId,
    int oldIndex,
    int newIndex, {
    Playlist? expected,
  }) async {
    await _ensureLoaded();

    final index = _playlists.indexWhere((p) => p.id == playlistId);
    if (index == -1) return false;

    final playlist = _playlists[index];
    final length = playlist.songIds.length;
    if ((expected != null && !_sameMembership(expected, playlist)) ||
        oldIndex < 0 ||
        oldIndex >= length ||
        newIndex < 0 ||
        newIndex > length) {
      return false;
    }
    final adjustedNew = oldIndex < newIndex ? newIndex - 1 : newIndex;
    if (oldIndex == adjustedNew) return true;

    var entryIds = playlist.remoteEntryIds;
    if (playlist.isNetworkSource) {
      final server = await _networkServerFor(playlist);
      if (server == null) return false;
      try {
        final jellyfin = _isJellyfin(playlist);
        final remote = await _checkedRemotePlaylist(
          playlist,
          server,
          checkName: !jellyfin,
        );
        if (remote == null || remote.hasNonAudio) return false;
        if (jellyfin) {
          final entryId = remote.entryIds[oldIndex];
          if (entryId.isEmpty) return false;
          await _jellyfin.movePlaylistEntry(
            server,
            playlist.networkRemoteId!,
            entryId,
            adjustedNew,
          );
          entryIds = _moved(remote.entryIds, oldIndex, adjustedNew);
        } else {
          // Subsonic has no reorder call; full-replace the server playlist.
          await _subsonic.createPlaylist(
            server,
            playlistId: playlist.networkRemoteId,
            name: playlist.name,
            songIds: _moved(remote.songIds, oldIndex, adjustedNew),
          );
        }
      } catch (e) {
        devLog('[PlaylistService] Remote reorder failed: $e');
        return false;
      }
    }

    final updated = playlist.copyWith(
      songIds: _moved(playlist.songIds, oldIndex, adjustedNew),
      remoteEntryIds: entryIds,
      updatedAt: DateTime.now(),
    );

    return await _savePlaylistEdit(playlist, updated) != null;
  }

  static List<String> _moved(List<String> ids, int from, int to) {
    final reordered = List<String>.of(ids);
    final item = reordered.removeAt(from);
    reordered.insert(to, item);
    return reordered;
  }

  Future<bool> removeSongFromPlaylist(
    String playlistId,
    String songId, {
    int? occurrenceIndex,
    Playlist? expected,
  }) async {
    await _ensureLoaded();

    final index = _playlists.indexWhere((p) => p.id == playlistId);
    if (index == -1) return false;

    final playlist = _playlists[index];
    if (expected != null && !_sameMembership(expected, playlist)) {
      return false;
    }
    final localIndex = occurrenceIndex ?? playlist.songIds.indexOf(songId);
    if (localIndex < 0 ||
        localIndex >= playlist.songIds.length ||
        playlist.songIds[localIndex] != songId) {
      return false;
    }

    var entryIds = playlist.remoteEntryIds;
    if (playlist.isNetworkSource) {
      final server = await _networkServerFor(playlist);
      if (server == null) return false;
      try {
        final remote = await _checkedRemotePlaylist(playlist, server);
        if (remote == null) return false;
        if (_isJellyfin(playlist)) {
          final entryId = remote.entryIds[localIndex];
          if (entryId.isEmpty) return false;
          await _jellyfin.removePlaylistEntries(
            server,
            playlist.networkRemoteId!,
            [entryId],
          );
          entryIds = List<String>.of(remote.entryIds)..removeAt(localIndex);
        } else {
          await _subsonic.updatePlaylist(
            server,
            playlist.networkRemoteId!,
            songIndexesToRemove: [localIndex],
          );
        }
      } catch (e) {
        devLog('[PlaylistService] Remote remove failed: $e');
        return false;
      }
    }

    final updatedIds = List<String>.of(playlist.songIds)..removeAt(localIndex);
    final addedAt = Map<String, DateTime>.from(playlist.songAddedAt);
    if (!updatedIds.contains(songId)) addedAt.remove(songId);
    final updated = playlist.copyWith(
      songIds: updatedIds,
      remoteEntryIds: entryIds,
      songAddedAt: addedAt,
      updatedAt: DateTime.now(),
    );

    return await _savePlaylistEdit(playlist, updated) != null;
  }

  // --- Network (Subsonic) playlist mirrors ---------------------------------

  /// Idempotently upsert a server playlist mirror keyed by sourcePath
  /// `subsonic://<serverId>/<remoteId>`. [saveAfter] skips the prefs write
  /// so bulk syncs can persist once at the end.
  Future<Playlist> upsertNetworkPlaylist({
    required int serverId,
    required String remoteId,
    required String name,
    String protocol = Playlist.networkSourceScheme,
    List<String> songIds = const [],
    List<String> remoteEntryIds = const [],
    bool saveAfter = true,
  }) async {
    await _ensureLoaded();
    final sourcePath = Playlist.networkSourcePath(protocol, serverId, remoteId);
    final now = DateTime.now();
    final existing = _findPlaylistBySourcePath(sourcePath);

    late final Playlist playlist;
    if (existing != null) {
      playlist = existing.copyWith(
        name: name,
        songIds: songIds,
        remoteEntryIds: remoteEntryIds,
        updatedAt: now,
        sourcePath: sourcePath,
      );
    } else {
      playlist = Playlist(
        id: Playlist.networkPlaylistId(protocol, serverId, remoteId),
        name: name,
        songIds: songIds,
        remoteEntryIds: remoteEntryIds,
        createdAt: now,
        updatedAt: now,
        sourcePath: sourcePath,
      );
    }

    if (saveAfter && Database.isOpen) {
      return (await _writeNetworkMirror(playlist))!;
    }
    final index = _playlists.indexWhere((item) => item.id == playlist.id);
    if (index == -1) {
      _playlists.add(playlist);
    } else {
      _playlists[index] = playlist;
    }
    if (saveAfter) {
      await _savePlaylists();
    }
    return playlist;
  }

  /// Remove mirrors for [serverId] whose sourcePath is not in [keepPaths].
  Future<void> removeStaleNetworkPlaylists(
    String serverId,
    Set<String> keepPaths,
  ) async {
    await _ensureLoaded();
    bool belongsToServer(Playlist p) =>
        p.networkServerId?.toString() == serverId &&
        p.networkScheme != null &&
        !keepPaths.contains(p.sourcePath);
    final removedCovers = _playlists
        .where(belongsToServer)
        .map((p) => p.coverPath)
        .whereType<String>()
        .toList();
    final before = _playlists.length;
    _playlists.removeWhere(belongsToServer);
    if (_playlists.length != before) {
      await _savePlaylists();
      for (final path in removedCovers) {
        await _deleteCoverFile(path);
      }
    }
  }

  /// Purge every mirror owned by [serverId] (used when a server is removed).
  Future<void> removeNetworkPlaylistsForServer(String serverId) async {
    await removeStaleNetworkPlaylists(serverId, const {});
  }

  /// Write the in-memory playlists to prefs (used after bulk syncs).
  Future<void> persist() => _savePlaylists();

  Future<NetworkServerEntity?> _networkServerFor(Playlist playlist) async {
    final serverId = playlist.networkServerId;
    if (serverId == null) return null;
    return Database.networkServers.get(serverId);
  }

  /// The remote song id for [songId], only when the song belongs to the same
  /// server as [playlist]. Null when untranslatable (local song, other server,
  /// or unknown id).
  Future<String?> _remoteIdForSong(Playlist playlist, String songId) async {
    final song = await _repo.getSongById(songId);
    return song?.remoteServerId == playlist.networkServerId
        ? song?.remoteId
        : null;
  }

  Future<PlaylistImportResult?> importM3uPlaylist() async {
    if (!Platform.isAndroid) {
      throw UnsupportedError(l10n.playlistImportAndroidOnly);
    }

    if (_importInProgress) return null;
    _importInProgress = true;

    try {
      final uri = await _storageChannel.invokeMethod<String>('openDocument', {
        'mimeTypes': _playlistMimeTypes,
      });
      devLog('[PlaylistService] Selected URI: $uri');
      if (uri == null || uri.trim().isEmpty) return null;

      final parsedUri = Uri.tryParse(uri);
      if (parsedUri == null || parsedUri.scheme != 'content') {
        throw FormatException('Invalid document URI returned: $uri');
      }

      final content = await _storageChannel.invokeMethod<String>(
        'readTextDocument',
        {'uri': uri},
      );
      devLog('[PlaylistService] Content length: ${content?.length ?? 0}');
      if (content == null || content.trim().isEmpty) {
        throw FormatException(l10n.selectedPlaylistFileIsEmpty);
      }

      final displayName = await _storageChannel.invokeMethod<String>(
        'getDocumentDisplayName',
        {'uri': uri},
      );
      devLog('[PlaylistService] Display name: $displayName');

      return await _upsertPlaylistFromSource(
        PlaylistSourceFile(sourcePath: uri, displayName: displayName),
        content: content,
      );
    } catch (e, st) {
      devLog('[PlaylistService] Import error: $e');
      devLog('[PlaylistService] Import stack: $st');
      rethrow;
    } finally {
      _importInProgress = false;
    }
  }

  Future<List<PlaylistImportResult>> syncPlaylistsFromSources(
    List<PlaylistSourceFile> sources,
  ) async {
    await _ensureLoaded();
    if (sources.isEmpty) return const [];

    final lookup = await _buildSongLookup();
    final results = <PlaylistImportResult>[];

    for (final source in sources) {
      try {
        final content = await _readPlaylistSource(source.sourcePath);
        if (content.trim().isEmpty) {
          continue;
        }

        final imported = await _upsertPlaylistFromSource(
          source,
          content: content,
          songLookup: lookup,
          saveAfter: false,
        );
        if (imported != null) {
          results.add(imported);
        }
      } catch (e, st) {
        devLog(
          '[PlaylistService] Failed to sync playlist source "${source.sourcePath}": $e',
        );
        devLog('[PlaylistService] Playlist sync stack: $st');
      }
    }

    if (results.isNotEmpty) {
      await _savePlaylists();
    }

    return results;
  }

  Future<PlaylistImportResult?> _upsertPlaylistFromSource(
    PlaylistSourceFile source, {
    required String content,
    _SongLookup? songLookup,
    bool saveAfter = true,
  }) async {
    await _ensureLoaded();

    final baseName = _extractPlaylistNameFromFilename(
      source.displayName ?? _extractPlaylistNameLabel(source.sourcePath),
    );
    final existing = _findPlaylistBySourcePath(source.sourcePath);
    final playlistName = await _nextAvailablePlaylistName(
      baseName,
      excludeId: existing?.id,
    );
    devLog('[PlaylistService] Playlist name: $playlistName');

    final entries = _parseM3uEntries(content);
    devLog('[PlaylistService] Parsed ${entries.length} entries');
    final lookup = songLookup ?? await _buildSongLookup();
    final resolved = _resolveSongIdsWithLookup(entries, lookup);
    devLog(
      '[PlaylistService] Resolved ${resolved.ids.length} songs, ${resolved.unmatchedEntries.length} unmatched',
    );

    final now = DateTime.now();
    late final Playlist playlist;
    if (existing != null) {
      final updated = existing.copyWith(
        name: playlistName,
        songIds: resolved.ids,
        updatedAt: now,
        sourcePath: source.sourcePath,
      );
      final index = _playlists.indexWhere((item) => item.id == existing.id);
      if (index >= 0) {
        _playlists[index] = updated;
      }
      playlist = updated;
    } else {
      playlist = Playlist(
        id: now.millisecondsSinceEpoch.toString(),
        name: playlistName,
        songIds: resolved.ids,
        createdAt: now,
        updatedAt: now,
        sourcePath: source.sourcePath,
      );
      _playlists.add(playlist);
    }

    if (saveAfter) {
      await _savePlaylists();
    }

    return PlaylistImportResult(
      playlist: playlist,
      totalEntries: entries.length,
      importedSongs: resolved.ids.length,
      unmatchedEntries: resolved.unmatchedEntries.length,
      unmatchedSamples: resolved.unmatchedEntries.take(5).toList(),
    );
  }

  Future<PlaylistExportResult?> exportPlaylistAsM3u(
    String playlistId, {
    required bool utf8,
  }) async {
    if (!Platform.isAndroid) {
      throw UnsupportedError(l10n.playlistExportAndroidOnly);
    }

    await _ensureLoaded();
    final playlist = await getPlaylist(playlistId);
    if (playlist == null) {
      throw StateError(l10n.playlistNotFound);
    }

    final extension = utf8 ? 'm3u8' : 'm3u';
    final fileName = '${_sanitizeFileName(playlist.name)}.$extension';
    final documentUri = await _storageChannel.invokeMethod<String>(
      'createDocument',
      {
        'fileName': fileName,
        'mimeType': utf8 ? 'application/vnd.apple.mpegurl' : 'audio/x-mpegurl',
      },
    );
    if (documentUri == null || documentUri.trim().isEmpty) return null;

    final orderedSongs = await _getOrderedSongs(playlist.songIds);
    final content = _buildM3uContent(orderedSongs);
    final success = await _storageChannel.invokeMethod<bool>(
      'writeTextDocument',
      {'uri': documentUri, 'content': content},
    );
    if (success != true) {
      throw FileSystemException(l10n.failedToWritePlaylistFile);
    }

    return PlaylistExportResult(
      fileName: fileName,
      exportedSongs: orderedSongs.length,
      isUtf8: utf8,
    );
  }

  Future<List<Song>> _getOrderedSongs(List<String> songIds) async {
    if (songIds.isEmpty) return [];

    final songs = await _repo.getAllSongs();
    final byId = {for (final song in songs) song.id: song};

    final ordered = <Song>[];
    for (final id in songIds) {
      final song = byId[id];
      if (song != null && song.filePath != null && song.filePath!.isNotEmpty) {
        ordered.add(song);
      }
    }
    return ordered;
  }

  String _buildM3uContent(List<Song> songs) {
    final buffer = StringBuffer()..writeln('#EXTM3U');

    for (final song in songs) {
      final seconds = song.duration.inSeconds;
      final artist = song.artist.trim().isEmpty
          ? l10n.unknownArtist
          : song.artist;
      final title = song.title.trim().isEmpty ? l10n.unknownTitle : song.title;

      buffer.writeln('#EXTINF:$seconds,$artist - $title');
      buffer.writeln(song.filePath);
    }

    return buffer.toString();
  }

  Future<String> _nextAvailablePlaylistName(
    String baseName, {
    String? excludeId,
  }) async {
    await _ensureLoaded();
    final trimmed = baseName.trim().isEmpty
        ? 'Imported Playlist'
        : baseName.trim();

    if (!_playlistNameExists(trimmed, excludeId: excludeId)) return trimmed;

    var index = 2;
    while (_playlistNameExists('$trimmed ($index)', excludeId: excludeId)) {
      index += 1;
    }
    return '$trimmed ($index)';
  }

  String _extractPlaylistNameFromFilename(String? name) {
    if (name == null || name.trim().isEmpty) return 'Imported Playlist';
    final trimmed = name.trim();
    final withoutExt = trimmed.replaceFirst(
      RegExp(r'\.(m3u8|m3u)$', caseSensitive: false),
      '',
    );
    return withoutExt.isEmpty ? 'Imported Playlist' : withoutExt;
  }

  String _sanitizeFileName(String name) {
    final sanitized = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
    if (sanitized.isEmpty) return 'playlist';
    return sanitized;
  }

  List<_M3uEntry> _parseM3uEntries(String content) {
    final sanitizedContent = content.replaceAll('\u0000', '');
    final lines = sanitizedContent.split(RegExp(r'\r\n?|\n'));
    final entries = <_M3uEntry>[];
    String? pendingExtInf;

    for (var line in lines) {
      line = line.trim();
      if (line.isEmpty) continue;

      if (line.startsWith('\uFEFF')) {
        line = line.substring(1).trim();
      }

      if (line.startsWith('#EXTINF:')) {
        pendingExtInf = _extractExtInfTitle(line);
        continue;
      }

      if (line.startsWith('#')) continue;

      entries.add(
        _M3uEntry(
          pathOrUri: _stripWrappingQuotes(line),
          extInfTitle: pendingExtInf,
        ),
      );
      pendingExtInf = null;
    }

    return entries;
  }

  String? _extractExtInfTitle(String line) {
    final commaIndex = line.indexOf(',');
    if (commaIndex == -1 || commaIndex >= line.length - 1) return null;
    final value = line.substring(commaIndex + 1).trim();
    return value.isEmpty ? null : value;
  }

  Future<_SongLookup> _buildSongLookup() async {
    final songs = await _repo.getAllSongs();
    final byPath = <String, List<Song>>{};
    final byFileName = <String, List<Song>>{};

    for (final song in songs) {
      final filePath = song.filePath;
      if (filePath == null || filePath.trim().isEmpty) continue;

      try {
        for (final key in _pathLookupKeys(filePath)) {
          byPath.putIfAbsent(key, () => []).add(song);
        }
        final fileName = _extractFileName(filePath);
        if (fileName.isNotEmpty) {
          byFileName.putIfAbsent(fileName, () => []).add(song);
        }
      } catch (e, st) {
        devLog(
          '[PlaylistService] Skipping song during import matching: path="$filePath", error=$e',
        );
        devLog('[PlaylistService] Song matching stack: $st');
      }
    }

    return _SongLookup(byPath: byPath, byFileName: byFileName);
  }

  _ResolvedM3uImport _resolveSongIdsWithLookup(
    List<_M3uEntry> entries,
    _SongLookup lookup,
  ) {
    if (entries.isEmpty) {
      return const _ResolvedM3uImport(ids: [], unmatchedEntries: []);
    }

    final ids = <String>[];
    final seen = <String>{};
    final unmatched = <String>[];

    for (final entry in entries) {
      try {
        final pathCandidates = <Song>{};
        for (final key in _pathLookupKeys(entry.pathOrUri)) {
          final matches = lookup.byPath[key];
          if (matches != null) {
            pathCandidates.addAll(matches);
          }
        }

        Song? match = _pickBestCandidate(
          pathCandidates.toList(),
          entry.extInfTitle,
        );
        if (match == null) {
          final candidates =
              lookup.byFileName[_extractFileName(entry.pathOrUri)] ?? [];
          match = _pickBestCandidate(candidates, entry.extInfTitle);
        }

        if (match == null) {
          unmatched.add(entry.pathOrUri);
          continue;
        }

        if (seen.add(match.id)) {
          ids.add(match.id);
        }
      } catch (e, st) {
        devLog(
          '[PlaylistService] Failed to resolve playlist entry: "${entry.pathOrUri}", error=$e',
        );
        devLog('[PlaylistService] Entry matching stack: $st');
        unmatched.add(entry.pathOrUri);
      }
    }

    return _ResolvedM3uImport(ids: ids, unmatchedEntries: unmatched);
  }

  Playlist? _findPlaylistById(String id) {
    for (final playlist in _playlists) {
      if (playlist.id == id) return playlist;
    }
    return null;
  }

  Playlist? _findPlaylistBySourcePath(String sourcePath) {
    try {
      return _playlists.firstWhere(
        (playlist) => playlist.sourcePath == sourcePath,
      );
    } catch (_) {
      return null;
    }
  }

  Song? _pickBestCandidate(List<Song> candidates, String? extInfTitle) {
    if (candidates.isEmpty) return null;
    if (candidates.length == 1) return candidates.first;
    if (extInfTitle == null || extInfTitle.trim().isEmpty) return null;

    final normalizedExt = _normalizeSearchText(extInfTitle);
    for (final candidate in candidates) {
      final combined = _normalizeSearchText(
        '${candidate.artist} - ${candidate.title}',
      );
      if (combined == normalizedExt || combined.contains(normalizedExt)) {
        return candidate;
      }
    }

    // EXTINF often has "Artist - Title", but some lists contain only title.
    final titleOnly = normalizedExt.contains('-')
        ? normalizedExt.split('-').last.trim()
        : normalizedExt;
    for (final candidate in candidates) {
      final songTitle = _normalizeSearchText(candidate.title);
      if (songTitle == titleOnly || songTitle.contains(titleOnly)) {
        return candidate;
      }
    }

    return null;
  }

  String _normalizePath(String value) {
    var normalized = _stripWrappingQuotes(value.trim());
    if (normalized.startsWith('\uFEFF')) {
      normalized = normalized.substring(1);
    }

    normalized = normalized.replaceAll('\\', '/');
    normalized = normalized.split('#').first;
    normalized = normalized.split('?').first;

    final uri = _tryParseUri(normalized);
    if (uri != null && uri.scheme == 'file') {
      try {
        normalized = uri.toFilePath();
      } catch (_) {
        normalized = uri.path;
      }
      normalized = normalized.replaceAll('\\', '/');
    } else {
      normalized = _decodeUriSafely(normalized);
    }

    while (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }

    return normalized.toLowerCase();
  }

  String _extractFileName(String value) {
    var normalized = _stripWrappingQuotes(value.trim());
    if (normalized.startsWith('\uFEFF')) {
      normalized = normalized.substring(1);
    }

    final uri = _tryParseUri(normalized);
    if (uri != null && uri.pathSegments.isNotEmpty) {
      normalized = uri.pathSegments.last;
    } else {
      normalized = normalized.replaceAll('\\', '/');
      final index = normalized.lastIndexOf('/');
      if (index >= 0 && index < normalized.length - 1) {
        normalized = normalized.substring(index + 1);
      }
    }

    normalized = _decodeUriSafely(normalized);
    normalized = normalized.replaceAll('\\', '/');

    final slashIndex = normalized.lastIndexOf('/');
    if (slashIndex >= 0 && slashIndex < normalized.length - 1) {
      normalized = normalized.substring(slashIndex + 1);
    }

    final colonIndex = normalized.lastIndexOf(':');
    if (colonIndex >= 0 && colonIndex < normalized.length - 1) {
      normalized = normalized.substring(colonIndex + 1);
    }

    return normalized.toLowerCase().trim();
  }

  List<String> _pathLookupKeys(String value) {
    final keys = <String>{};

    void addKey(String candidate) {
      final normalized = _normalizePath(candidate);
      if (normalized.isEmpty) return;

      keys.add(normalized);
      final segments = normalized
          .split('/')
          .where((part) => part.isNotEmpty)
          .toList();
      for (var count = 2; count <= 4; count += 1) {
        if (segments.length < count) continue;
        keys.add(segments.sublist(segments.length - count).join('/'));
      }
    }

    addKey(value);

    final decodedDocumentPath = _extractDocumentPath(value);
    if (decodedDocumentPath != null && decodedDocumentPath.isNotEmpty) {
      addKey(decodedDocumentPath);
    }

    return keys.toList()..sort((a, b) => b.length.compareTo(a.length));
  }

  String? _extractDocumentPath(String value) {
    final uri = _tryParseUri(value.trim());
    if (uri == null) return null;

    if (uri.scheme == 'file') {
      try {
        return uri.toFilePath();
      } catch (_) {
        return uri.path;
      }
    }

    if (uri.pathSegments.isEmpty) return null;

    final decoded = _decodeUriSafely(uri.pathSegments.last);
    final colonIndex = decoded.indexOf(':');
    if (colonIndex >= 0 && colonIndex < decoded.length - 1) {
      return decoded.substring(colonIndex + 1);
    }

    return decoded;
  }

  String _stripWrappingQuotes(String value) {
    final trimmed = value.trim();
    if (trimmed.length < 2) return trimmed;

    final startsWithDouble = trimmed.startsWith('"') && trimmed.endsWith('"');
    final startsWithSingle = trimmed.startsWith("'") && trimmed.endsWith("'");
    if (!startsWithDouble && !startsWithSingle) {
      return trimmed;
    }

    return trimmed.substring(1, trimmed.length - 1).trim();
  }

  Uri? _tryParseUri(String value) {
    try {
      final uri = Uri.parse(value);
      const allowedSchemes = {'file', 'content', 'http', 'https'};
      if (!allowedSchemes.contains(uri.scheme.toLowerCase())) {
        return null;
      }
      return uri;
    } on FormatException catch (e) {
      devLog('[PlaylistService] URI parse error for "$value": $e');
      return null;
    }
  }

  String _decodeUriSafely(String value) {
    if (!value.contains('%')) return value;
    try {
      return Uri.decodeFull(value);
    } on FormatException catch (e) {
      devLog('[PlaylistService] URI decode error for "$value": $e');
      return value;
    } on ArgumentError {
      // Raw UTF-8 (non-percent-encoded) input — Uri.decodeFull rejects it.
      return value;
    }
  }

  String _normalizeSearchText(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'[^\w\s-]'), '')
        .trim();
  }

  String _extractPlaylistNameLabel(String value) {
    final trimmed = _stripWrappingQuotes(value.trim());
    if (trimmed.isEmpty) return 'Imported Playlist';

    final uri = _tryParseUri(trimmed);
    if (uri != null && uri.pathSegments.isNotEmpty) {
      return _decodeUriSafely(uri.pathSegments.last);
    }

    final normalized = trimmed.replaceAll('\\', '/');
    final index = normalized.lastIndexOf('/');
    if (index >= 0 && index < normalized.length - 1) {
      return normalized.substring(index + 1);
    }
    return normalized;
  }

  Future<String> _readPlaylistSource(String sourcePath) async {
    final uri = Uri.tryParse(sourcePath);
    if (uri != null && uri.scheme == 'content') {
      final content = await _storageChannel.invokeMethod<String>(
        'readTextDocument',
        {'uri': sourcePath},
      );
      if (content == null) {
        throw FormatException(l10n.selectedPlaylistFileIsEmpty);
      }
      return content;
    }

    return File(sourcePath).readAsString();
  }

  Future<void> _savePlaylists({bool persistNetwork = true}) async {
    final prefs = await SharedPreferences.getInstance();
    if (!Database.isOpen) {
      final jsonString = json.encode(
        _playlists.map((p) => p.toJson()).toList(),
      );
      await prefs.setString(_playlistsKey, jsonString);
      return;
    }

    final local = _playlists.where((p) => !p.isNetworkSource).toList();
    await prefs.setString(
      _playlistsKey,
      json.encode(local.map((p) => p.toJson()).toList()),
    );
    if (persistNetwork) await _persistNetworkPlaylistsToIsar();
  }

  Future<void> _persistNetworkPlaylistsToIsar() async {
    final isar = Database.instance;
    final network = _playlists.where((p) => p.isNetworkSource).toList();
    await isar.writeTxn(() async {
      final existing = await isar.networkPlaylistEntitys.where().findAll();
      final byKey = {
        for (final entity in existing)
          '${entity.serverId}/${entity.remoteId}': entity,
      };
      final keep = <String>{};
      final toPut = <NetworkPlaylistEntity>[];
      for (final playlist in network) {
        final serverId = playlist.networkServerId;
        final remoteId = playlist.networkRemoteId;
        if (serverId == null || remoteId == null) continue;
        final key = '$serverId/$remoteId';
        keep.add(key);
        toPut.add(
          NetworkSyncRepository.networkPlaylistEntityFromPlaylist(
            serverId,
            playlist,
            existing: byKey[key],
          ),
        );
      }
      final deleteIds = existing
          .where(
            (entity) => !keep.contains('${entity.serverId}/${entity.remoteId}'),
          )
          .map((entity) => entity.id)
          .toList();
      if (deleteIds.isNotEmpty) {
        await isar.networkPlaylistEntitys.deleteAll(deleteIds);
      }
      if (toPut.isNotEmpty) {
        await isar.networkPlaylistEntitys.putAll(toPut);
      }
    });
  }

  static String? _encodeSongAddedAt(Map<String, DateTime> map) {
    if (map.isEmpty) return null;
    return json.encode({
      for (final entry in map.entries) entry.key: entry.value.toIso8601String(),
    });
  }

  Future<void> clearAll() async {
    final coverPaths = _playlists
        .map((playlist) => playlist.coverPath)
        .whereType<String>()
        .toList();
    _playlists.clear();
    await _savePlaylists();
    for (final path in coverPaths) {
      await _deleteCoverFile(path);
    }
  }
}

class _M3uEntry {
  final String pathOrUri;
  final String? extInfTitle;

  const _M3uEntry({required this.pathOrUri, this.extInfTitle});
}

class _ResolvedM3uImport {
  final List<String> ids;
  final List<String> unmatchedEntries;

  const _ResolvedM3uImport({required this.ids, required this.unmatchedEntries});
}

class _SongLookup {
  final Map<String, List<Song>> byPath;
  final Map<String, List<Song>> byFileName;

  const _SongLookup({required this.byPath, required this.byFileName});
}
