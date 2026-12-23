import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar_community/isar.dart';
import 'package:flick/data/database.dart';
import 'package:flick/models/playlist.dart';
import 'package:flick/models/song.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/services/playlist_service.dart';
import 'network_sync_provider.dart';

final playlistServiceProvider = Provider<PlaylistService>((ref) {
  return PlaylistService.instance;
});

final networkServersProvider = FutureProvider<List<NetworkServerEntity>>((
  ref,
) async {
  return await Database.networkServers.where().findAll();
});

class PlaylistsState {
  final List<Playlist> playlists;
  final bool isLoading;
  final String? error;

  const PlaylistsState({
    this.playlists = const [],
    this.isLoading = true,
    this.error,
  });

  PlaylistsState copyWith({
    List<Playlist>? playlists,
    bool? isLoading,
    String? error,
  }) {
    return PlaylistsState(
      playlists: playlists ?? this.playlists,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  Playlist? getPlaylist(String id) {
    try {
      return playlists.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  int get count => playlists.length;
}

class PlaylistsNotifier extends AsyncNotifier<PlaylistsState> {
  @override
  Future<PlaylistsState> build() async {
    final service = ref.watch(playlistServiceProvider);
    final playlists = await service.getPlaylists();

    return PlaylistsState(playlists: playlists, isLoading: false);
  }

  Future<Playlist?> createPlaylist(String name, {int? serverId}) async {
    if (name.trim().isEmpty) return null;

    final service = ref.read(playlistServiceProvider);
    final playlist = await service.createPlaylist(
      name.trim(),
      serverId: serverId,
    );
    if (ref.mounted) {
      ref.invalidateSelf();
    }

    return playlist;
  }

  /// Queue playlist-only sync jobs for every Subsonic server through the app
  /// coordinator. Returns the number of servers queued.
  Future<int> syncServerPlaylists() async {
    final queued = await ref
        .read(networkSyncProvider.notifier)
        .syncAllPlaylists();
    return queued;
  }

  Future<bool> deletePlaylist(String id, {Playlist? expected}) async {
    final service = ref.read(playlistServiceProvider);
    final success = await service.deletePlaylist(id, expected: expected);

    if (success && ref.mounted) {
      ref.invalidateSelf();
    }

    return success;
  }

  Future<bool> renamePlaylist(
    String id,
    String newName, {
    Playlist? expected,
  }) async {
    if (newName.trim().isEmpty) return false;

    final service = ref.read(playlistServiceProvider);
    final playlist = await service.getPlaylist(id);

    if (playlist == null) return false;

    final updated = await service.updatePlaylist(
      playlist.copyWith(name: newName.trim()),
      expected: expected,
    );

    if (updated != null) {
      if (ref.mounted) {
        ref.invalidateSelf();
      }
      return true;
    }

    return false;
  }

  Future<bool> setPlaylistCover(
    String playlistId,
    String sourceImagePath,
  ) async {
    final service = ref.read(playlistServiceProvider);
    final success = await service.setPlaylistCover(playlistId, sourceImagePath);

    if (success && ref.mounted) {
      ref.invalidateSelf();
    }

    return success;
  }

  Future<bool> removePlaylistCover(String playlistId) async {
    final service = ref.read(playlistServiceProvider);
    final success = await service.removePlaylistCover(playlistId);

    if (success && ref.mounted) {
      ref.invalidateSelf();
    }

    return success;
  }

  Future<bool> addSongToPlaylist(
    String playlistId,
    String songId, {
    Song? song,
  }) async {
    final service = ref.read(playlistServiceProvider);
    final success = await service.addSongToPlaylist(playlistId, songId);

    if (success && song != null) {
      unawaited(PlayerService().addToQueue(song));
    }

    if (success && ref.mounted) {
      ref.invalidateSelf();
    }

    return success;
  }

  Future<bool> reorderSongs(
    String playlistId,
    int oldIndex,
    int newIndex, {
    Playlist? expected,
  }) async {
    final service = ref.read(playlistServiceProvider);
    final success = await service.reorderSongs(
      playlistId,
      oldIndex,
      newIndex,
      expected: expected,
    );

    if (success && ref.mounted) {
      ref.invalidateSelf();
    }
    return success;
  }

  Future<bool> removeSongFromPlaylist(
    String playlistId,
    String songId, {
    int? occurrenceIndex,
    Playlist? expected,
  }) async {
    final service = ref.read(playlistServiceProvider);
    final success = await service.removeSongFromPlaylist(
      playlistId,
      songId,
      occurrenceIndex: occurrenceIndex,
      expected: expected,
    );

    if (success && ref.mounted) {
      ref.invalidateSelf();
    }

    return success;
  }

  Future<PlaylistImportResult?> importM3uPlaylist() async {
    final service = ref.read(playlistServiceProvider);
    final result = await service.importM3uPlaylist();

    if (result != null && ref.mounted) {
      ref.invalidateSelf();
    }

    return result;
  }

  Future<PlaylistExportResult?> exportPlaylistAsM3u(
    String playlistId, {
    required bool utf8,
  }) async {
    final service = ref.read(playlistServiceProvider);
    return service.exportPlaylistAsM3u(playlistId, utf8: utf8);
  }
}

final playlistsProvider =
    AsyncNotifierProvider.autoDispose<PlaylistsNotifier, PlaylistsState>(
      PlaylistsNotifier.new,
    );

final playlistProvider = Provider.autoDispose.family<Playlist?, String>((
  ref,
  id,
) {
  return ref.watch(playlistsProvider).value?.getPlaylist(id);
});

final playlistsCountProvider = Provider.autoDispose<int>((ref) {
  return ref.watch(playlistsProvider).value?.count ?? 0;
});
