import 'dart:ffi';
import 'dart:io';

import 'package:flick/data/entities/song_entity.dart' as current;
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/models/library_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

import '../services/isar_core_test_helper.dart';
import 'legacy_song_entity.dart' as legacy;

void main() {
  final library = findIsarCoreLibrary();

  test(
    'pre-upgrade local songs remain visible after opening the current schema',
    () async {
      if (library == null) return;
      Isar.initializeIsarCore(libraries: {Abi.current(): library});
      final dir = await Directory.systemTemp.createTemp('flick_upgrade_test');
      addTearDown(() => dir.delete(recursive: true));

      final old = await Isar.open(
        [legacy.SongEntitySchema],
        directory: dir.path,
        name: 'flick_player',
      );
      await old.writeTxn(() async {
        await old.collection<legacy.SongEntity>().putAll([
          legacy.SongEntity()
            ..id = 41
            ..filePath = '/music/a.flac'
            ..dateAdded = DateTime(2024)
            ..title = 'Local A'
            ..artist = 'Artist'
            ..fileType = 'flac'
            ..metadataComplete = true,
          legacy.SongEntity()
            ..id = 73
            ..filePath = '/music/b.flac'
            ..dateAdded = DateTime(2024)
            ..title = 'Local B'
            ..artist = 'Artist'
            ..fileType = 'flac'
            ..hasLocalEdits = true
            ..metadataComplete = true,
        ]);
      });
      await old.close();

      final db = await Isar.open(
        [current.SongEntitySchema],
        directory: dir.path,
        name: 'flick_player',
      );
      addTearDown(db.close);
      final repository = SongRepository(isar: db);

      final visible = await repository.getAllSongs();
      expect(visible.map((song) => song.title).toSet(), {'Local A', 'Local B'});
      expect(visible.map((song) => int.parse(song.id)).toSet(), {41, 73});
      expect(visible.every((song) => !song.hiddenBySourceScope), isTrue);

      final entities = await repository.getAllSongEntities();
      final edited = entities.singleWhere((row) => row.id == 73);
      expect(edited.hasLocalEdits, isTrue);
      expect(edited.metadataComplete, isTrue);
      expect(edited.sourceType, isNull);

      expect((await repository.getSongsForSource(const OnDevice())).length, 2);
      expect(await repository.countSongsForSource(const AllMusic()), 2);
      expect((await repository.searchSongs('Local')).length, 2);
    },
    skip: library == null ? 'Isar native core unavailable' : false,
  );
}
