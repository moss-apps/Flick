import 'dart:ffi';
import 'dart:io';

import 'package:flick/data/entities/scan_index_entity.dart';
import 'package:flick/data/repositories/scan_index_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

import '../../services/isar_core_test_helper.dart';

void main() {
  final library = findIsarCoreLibrary();
  test(
    'saves bounded directory snapshots and invalidates without clearing',
    () async {
      Isar.initializeIsarCore(libraries: {Abi.current(): library!});
      final dir = await Directory.systemTemp.createTemp('flick_scan_index');
      addTearDown(() => dir.delete(recursive: true));
      final isar = await Isar.open(
        [ScanRootEntitySchema, ScanDirectoryEntitySchema],
        directory: dir.path,
      );
      addTearDown(isar.close);
      final repository = ScanIndexRepository(isar: isar, chunkSize: 2);

      ScanRootEntity root({bool complete = true}) => ScanRootEntity()
        ..rootKey = 'primary:music'
        ..sourceType = 'saf'
        ..location = 'content://tree/primary%3AMusic'
        ..treeUri = 'content://tree/primary%3AMusic'
        ..volumeId = 'primary'
        ..permissionGrant = 'read=true'
        ..filterSignature = 'nomedia=true'
        ..providerVersion = 1
        ..complete = complete
        ..lastCompletedGeneration = 4
        ..lastCompletedAt = DateTime(2026);

      final directories = [
        for (var i = 0; i < 5; i++)
          ScanDirectoryEntity()
            ..rootKey = 'primary:music'
            ..relativePath = i == 0 ? '' : 'Album $i'
            ..documentId = 'doc-$i'
            ..lastModifiedMs = 1000 + i
            ..entryCount = i
            ..scanGeneration = 4
            ..complete = true
            ..observedAt = DateTime(2026),
      ];
      await repository.saveSnapshot(
        root: root(),
        directories: directories,
      );

      final savedRoot = await repository.getRoot('primary:music');
      expect(savedRoot?.complete, isTrue);
      expect(savedRoot?.lastCompletedGeneration, 4);
      expect(savedRoot?.volumeId, 'primary');
      expect(await repository.getDirectories('primary:music'), hasLength(5));
      final page = await repository.getDirectories(
        'primary:music',
        offset: 1,
        limit: 2,
      );
      expect(page, hasLength(2));
      expect(page.map((d) => d.entryCount), [1, 2]);

      await repository.invalidateRoot(
        'primary:music',
        reason: 'volume_changed',
        generation: 5,
      );
      final invalidated = await repository.getRoot('primary:music');
      expect(invalidated?.complete, isFalse);
      expect(invalidated?.invalidationReason, 'volume_changed');
      expect(invalidated?.lastCompletedGeneration, 5);

      // Replacing a snapshot removes stale directory rows.
      await repository.saveSnapshot(
        root: root(),
        directories: [directories.first],
      );
      expect(await repository.getDirectories('primary:music'), hasLength(1));

      await repository.clearRoot('primary:music');
      expect(await repository.getRoot('primary:music'), isNull);
      expect(await repository.getDirectories('primary:music'), isEmpty);
    },
    skip: library == null ? 'Isar native test library unavailable' : false,
  );
}
