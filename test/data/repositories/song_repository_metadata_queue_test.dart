import 'dart:ffi';
import 'dart:io';

import 'package:flick/data/entities/song_entity.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

import '../../services/isar_core_test_helper.dart';

void main() {
  final library = findIsarCoreLibrary();
  test(
    'incomplete metadata chunk query skips exhausted failure rows',
    () async {
      Isar.initializeIsarCore(libraries: {Abi.current(): library!});
      final dir = await Directory.systemTemp.createTemp('flick_meta_queue');
      addTearDown(() => dir.delete(recursive: true));
      final isar = await Isar.open([SongEntitySchema], directory: dir.path);
      addTearDown(isar.close);
      final repository = SongRepository(isar: isar);

      SongEntity row(int id, {bool complete = false, int failures = 0}) =>
          SongEntity()
            ..id = id
            ..filePath = '/music/$id.mp3'
            ..title = 'Track $id'
            ..artist = 'Artist'
            ..album = 'Album'
            ..dateAdded = DateTime(2025)
            ..metadataComplete = complete
            ..metadataFailureCount = failures;

      await repository.upsertSongs([
        row(1),
        row(2, failures: 2),
        row(3, failures: 3),
        row(4, complete: true),
        row(5),
        row(6),
      ]);

      final first = await repository.getIncompleteMetadataSongsChunk(
        afterId: 0,
        limit: 2,
      );
      expect(first.map((s) => s.id), [1, 2]);
      final second = await repository.getIncompleteMetadataSongsChunk(
        afterId: first.last.id,
        limit: 2,
      );
      expect(second.map((s) => s.id), [5, 6]);
      final third = await repository.getIncompleteMetadataSongsChunk(
        afterId: second.last.id,
        limit: 2,
      );
      expect(third, isEmpty);
      expect(await repository.countIncompleteMetadataSongs(), 4);
    },
    skip: library == null ? 'Isar native test library unavailable' : false,
  );
}
