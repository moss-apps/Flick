import 'dart:ffi';
import 'dart:io';

import 'package:flick/data/entities/song_entity.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/models/library_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

import '../../services/isar_core_test_helper.dart';

SongEntity _entity(
  int id, {
  required String filePath,
  required String title,
  String? album,
  String? artist,
  String? genre,
  String? sourceType,
  int? remoteServerId,
  String? remoteId,
  bool hidden = false,
}) => SongEntity()
  ..id = id
  ..filePath = filePath
  ..title = title
  ..album = album
  ..artist = artist ?? ''
  ..albumArtist = artist
  ..genre = genre
  ..dateAdded = DateTime(2025)
  ..sourceType = sourceType
  ..remoteServerId = remoteServerId
  ..remoteId = remoteId
  ..hiddenBySourceScope = hidden
  ..metadataComplete = true;

void main() {
  final library = findIsarCoreLibrary();

  test(
    'source filters, collisions and search are source-aware',
    () async {
      if (library == null) return;
      Isar.initializeIsarCore(libraries: {Abi.current(): library});
      final dir = await Directory.systemTemp.createTemp('flick_library_source');
      addTearDown(() => dir.delete(recursive: true));
      final isar = await Isar.open([SongEntitySchema], directory: dir.path);
      addTearDown(isar.close);
      final repo = SongRepository(isar: isar);

      await repo.upsertSongs([
        _entity(
          1,
          filePath: '/local/a.flac',
          title: 'Local Track',
          album: 'Shared Album',
          artist: 'Shared Artist',
          genre: 'Jazz',
        ),
        _entity(
          2,
          filePath: 'smb://10/a.flac',
          title: 'NAS Track',
          album: 'Shared Album',
          artist: 'Shared Artist',
          genre: 'Rock',
          sourceType: 'smb',
          remoteServerId: 10,
          remoteId: 'a.flac',
        ),
        _entity(
          3,
          filePath: 'subsonic://20/b.flac',
          title: 'Subsonic Track',
          album: 'Shared Album',
          artist: 'Shared Artist',
          genre: 'Jazz',
          sourceType: 'subsonic',
          remoteServerId: 20,
          remoteId: 'b.flac',
        ),
        _entity(
          4,
          filePath: 'smb://10/hidden.flac',
          title: 'Hidden Track',
          album: 'Hidden Album',
          artist: 'Shared Artist',
          sourceType: 'smb',
          remoteServerId: 10,
          remoteId: 'hidden.flac',
          hidden: true,
        ),
      ]);

      // All music hides scoped-out rows.
      final all = await repo.getSongsForSource(const AllMusic());
      expect(all.map((s) => s.title).toSet(), {
        'Local Track',
        'NAS Track',
        'Subsonic Track',
      });
      final device = await repo.getSongsForSource(const OnDevice());
      expect(device.map((s) => s.title), ['Local Track']);
      final nas = await repo.getSongsForSource(const ServerSource(10));
      expect(nas.map((s) => s.title), ['NAS Track']);
      final sub = await repo.getSongsForSource(
        const ServerSource(20),
      );
      expect(sub.map((s) => s.title), ['Subsonic Track']);
      expect(await repo.countSongsForSource(const ServerSource(10)), 1);
      expect((await repo.getAllSongs(includeHidden: true)).length, 4);

      // Identical album names from different sources do not merge.
      final albums = await repo.getAlbumGroups();
      final shared = albums.where((a) => a.albumName == 'Shared Album').toList();
      expect(shared.length, 3);
      expect(shared.map((a) => a.sourceIdentity).toSet(), {
        'local',
        'server:10',
        'server:20',
      });
      final bySource = await repo.getAlbumGroups(
        source: const ServerSource(10),
      );
      expect(bySource.length, 1);
      expect(bySource.single.songs.single.title, 'NAS Track');

      // Identical artist names from different sources do not merge.
      final artists = await repo.getArtistGroups();
      final sharedArtists = artists
          .where((a) => a.name == 'Shared Artist')
          .toList();
      expect(sharedArtists.length, 3);
      expect(sharedArtists.map((a) => a.sourceIdentity).toSet(), {
        'local',
        'server:10',
        'server:20',
      });

      // Genre groups aggregate within the active source.
      final genres = await repo.getGenreGroups();
      expect(genres.map((g) => g.name).toSet(), {'Jazz', 'Rock'});

      // Search respects the selected source.
      final localSearch = await repo.searchSongs('Track');
      expect(localSearch.length, 3);
      final nasSearch = await repo.searchSongs(
        'Shared',
        source: const ServerSource(10),
      );
      expect(nasSearch.map((s) => s.title), ['NAS Track']);
    },
    skip: library == null ? 'Isar native core unavailable' : false,
  );
}
