import 'dart:async';
import 'dart:ffi';
import 'dart:io';

import 'package:flick/data/database.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/models/song.dart';
import 'package:flick/services/favorites_service.dart';
import 'package:flick/services/network_playback_reporting_service.dart';
import 'package:flick/services/playlist_service.dart';
import 'package:flick/services/sources/jellyfin_service.dart';
import 'package:flick/services/sources/network_account_features.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'isar_core_test_helper.dart';

class _AccountServer extends Fake implements JellyfinService {
  final favoriteSnapshotRead = Completer<void>();
  final finishFavoriteRead = Completer<void>();
  final favorites = {'one'};
  final reports = <(NetworkPlaybackEvent, int)>[];
  String playlistName = 'Renamed on the server';
  final members = <(String, String)>[('one', 'first')];
  final moves = <(String, int)>[];
  bool deleted = false;

  @override
  String get protocol => 'jellyfin';

  @override
  Future<Set<String>> getFavoriteRemoteIds(NetworkServerEntity server) async {
    final snapshot = favorites.toSet();
    favoriteSnapshotRead.complete();
    await finishFavoriteRead.future;
    return snapshot;
  }

  @override
  Future<void> setRemoteFavorite(
    NetworkServerEntity server,
    String remoteId, {
    required bool favorite,
  }) async {
    if (favorite) {
      favorites.add(remoteId);
    } else {
      favorites.remove(remoteId);
    }
  }

  @override
  Future<void> reportPlayback(
    NetworkServerEntity server, {
    required String remoteId,
    required NetworkPlaybackEvent event,
    int positionMs = 0,
  }) async {
    reports.add((event, positionMs));
  }

  @override
  Future<
    ({
      String name,
      List<Map<String, dynamic>> entries,
      List<String> entryIds,
      bool hasNonAudio,
    })
  >
  getPlaylist(
    NetworkServerEntity server,
    String playlistId, {
    String? fallbackName,
  }) async => (
    name: fallbackName ?? playlistName,
    entries: [
      for (final (id, occurrence) in members)
        {'Id': id, 'PlaylistItemId': occurrence, 'Type': 'Audio', 'Name': id},
    ],
    entryIds: [for (final (_, occurrence) in members) occurrence],
    hasNonAudio: false,
  );

  @override
  Future<void> movePlaylistEntry(
    NetworkServerEntity server,
    String playlistId,
    String entryId,
    int newIndex,
  ) async {
    moves.add((entryId, newIndex));
    final index = members.indexWhere((entry) => entry.$2 == entryId);
    final entry = members.removeAt(index);
    members.insert(newIndex, entry);
  }

  @override
  Future<void> deletePlaylist(
    NetworkServerEntity server,
    String playlistId,
  ) async {
    deleted = true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final core = findIsarCoreLibrary();

  group('network account features', skip: core == null, () {
    final remote = _AccountServer();
    final server = NetworkServerEntity()
      ..id = 1
      ..protocol = 'jellyfin'
      ..label = 'Fixture'
      ..baseUrl = 'https://example.invalid';
    late Directory directory;
    late String songId;

    setUpAll(() async {
      Isar.initializeIsarCore(libraries: {Abi.current(): core!});
      directory = await Directory.systemTemp.createTemp('flick_account_');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
      messenger.setMockMethodCallHandler(
        pathProvider,
        (_) async => directory.path,
      );
      final previous = JellyfinService.instance;
      JellyfinService.instance = remote;
      addTearDown(() async {
        JellyfinService.instance = previous;
        await Database.close();
        messenger.setMockMethodCallHandler(pathProvider, null);
        await directory.delete(recursive: true);
      });
      await Database.init();
      final id = await Database.instance.writeTxn(() async {
        await Database.networkServers.put(server);
        return Database.songs.put(
          SongEntity()
            ..filePath = 'jellyfin://1/one'
            ..title = 'Track'
            ..artist = 'Fixture'
            ..dateAdded = DateTime(2026)
            ..sourceType = 'jellyfin'
            ..remoteServerId = server.id
            ..remoteId = 'one',
        );
      });
      songId = id.toString();
    });

    test('a successful unfavorite survives an older server snapshot', () async {
      SharedPreferences.setMockInitialValues({
        'favorite_song_ids': [songId],
        'network_favorite_sync_1': true,
        'network_favorite_initialized_1': true,
      });
      final favorites = FavoritesService();
      final sync = favorites.synchronizeFavorites(server);
      await remote.favoriteSnapshotRead.future;
      try {
        await favorites.removeFavorite(songId);
        expect(remote.favorites, isEmpty);
      } finally {
        remote.finishFavoriteRead.complete();
      }
      expect(await sync, isFalse);
      expect(await favorites.isFavorite(songId), isFalse);
    });

    test(
      'same-track replay opens a new session after terminal events',
      () async {
        SharedPreferences.setMockInitialValues({});
        final reporting = NetworkPlaybackReportingService();
        final song = Song(
          id: songId,
          title: 'Track',
          artist: 'Fixture',
          duration: const Duration(seconds: 60),
          fileType: 'flac',
          remoteId: 'one',
          remoteServerId: server.id,
        );
        await reporting.onTrackStarted(song);
        expect(remote.reports, isEmpty);
        await reporting.setServerReportingEnabled(server.id, true);
        expect(
          await FavoritesService().isServerFavoriteSyncEnabled(server.id),
          isFalse,
        );

        await Future.wait([
          reporting.onTrackStarted(song),
          reporting.onTrackEnded(
            song,
            listenedSeconds: 60,
            trackDurationSeconds: 60,
            positionMs: 60000,
          ),
          reporting.onPlayingChanged(song, false, 60000),
          reporting.onSeek(song, 0),
          reporting.onTrackStarted(song),
          reporting.onProgress(song, 10000),
          reporting.onTrackEnded(
            song,
            listenedSeconds: 10,
            trackDurationSeconds: 60,
            positionMs: 10000,
          ),
        ]);
        expect(remote.reports, [
          (NetworkPlaybackEvent.started, 0),
          (NetworkPlaybackEvent.completed, 60000),
          (NetworkPlaybackEvent.started, 0),
          (NetworkPlaybackEvent.progress, 10000),
          (NetworkPlaybackEvent.stopped, 10000),
        ]);
      },
    );

    test(
      'playlist edits preserve the intended occurrence and local copy',
      () async {
        SharedPreferences.setMockInitialValues({});
        final service = PlaylistService();
        final original = await service.upsertNetworkPlaylist(
          serverId: server.id,
          remoteId: 'mix',
          name: 'Original name',
          protocol: server.protocol,
          songIds: [songId],
          remoteEntryIds: ['first'],
        );
        expect(
          await service.deletePlaylist(original.id, expected: original),
          isFalse,
        );
        expect(remote.deleted, isFalse);

        final image = await File(
          '${directory.path}/cover.jpg',
        ).writeAsBytes([1, 2, 3]);
        expect(await service.setPlaylistCover(original.id, image.path), isTrue);
        remote.members.addAll([('one', 'second'), ('two', 'third')]);
        final reloaded = (await service.reloadNetworkPlaylist(original.id))!;
        expect(reloaded.name, remote.playlistName);
        expect(reloaded.songIds.take(2), [songId, songId]);
        expect(reloaded.remoteEntryIds, ['first', 'second', 'third']);
        final imported = await SongRepository().getNetworkSongByRemoteId(
          server.id,
          'two',
        );
        expect(imported?.hiddenBySourceScope, isTrue);
        final newId = imported!.id.toString();
        expect(reloaded.songIds.last, newId);

        // A different mirror published since this service last loaded its list.
        await PlaylistService().upsertNetworkPlaylist(
          serverId: server.id,
          remoteId: 'other',
          name: 'Other playlist',
          protocol: server.protocol,
        );
        expect(
          await service.reorderSongs(reloaded.id, 2, 1, expected: reloaded),
          isTrue,
        );
        expect(remote.moves, [('third', 1)]);
        final reordered = (await service.getPlaylist(original.id))!;
        expect(reordered.songIds, [songId, newId, songId]);
        expect(reordered.remoteEntryIds, ['first', 'third', 'second']);
        expect(
          await Database.networkPlaylists.getByServerIdRemoteId(
            server.id,
            'other',
          ),
          isNotNull,
        );

        final copy = (await service.saveNetworkPlaylistCopy(
          original.id,
          intendedName: 'My edits',
          intendedSongIds: [newId, songId],
        ))!;
        expect(copy.isNetworkSource, isFalse);
        expect(copy.name, 'My edits (copy)');
        expect(copy.songIds, [newId, songId]);
        expect(copy.coverPath, isNot(reordered.coverPath));
        expect(await service.removePlaylistCover(original.id), isTrue);
        expect(await File(copy.coverPath!).readAsBytes(), [1, 2, 3]);
        expect(
          await Database.networkPlaylists.getByServerIdRemoteId(
            server.id,
            'other',
          ),
          isNotNull,
        );
      },
    );
  });
}
