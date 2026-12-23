import 'dart:ffi';
import 'dart:io';

import 'package:flick/data/entities/folder_entity.dart';
import 'package:flick/data/repositories/folder_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

import '../../services/isar_core_test_helper.dart';

void main() {
  late Directory dir;
  late Isar isar;
  late FolderRepository repository;

  setUpAll(() {
    final library = findIsarCoreLibrary();
    if (library != null) {
      Isar.initializeIsarCore(libraries: {Abi.current(): library});
    }
  });

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('flick-folder-repo-test-');
    isar = await Isar.open([FolderEntitySchema], directory: dir.path);
    repository = FolderRepository(isar: isar);
  });

  tearDown(() async {
    await isar.close(deleteFromDisk: true);
    if (dir.existsSync()) await dir.delete(recursive: true);
  });

  test('restoreFolderRecord recreates a row missing after backup restore', () async {
    const uri = 'content://com.android.externalstorage.documents/tree/primary%3AMusic';
    final added = DateTime(2025, 1, 2);

    await repository.restoreFolderRecord(
      uri: uri,
      displayName: 'Music',
      dateAdded: added,
      isRemovable: false,
      mediaStoreVolume: 'external',
      state: 'mounted',
    );

    final restored = await repository.getFolderByUri(uri);
    expect(restored, isNotNull);
    expect(restored!.displayName, 'Music');
    expect(restored.dateAdded, added);
    expect(restored.songCount, 0);
    expect(restored.mediaStoreVolume, 'external');
    expect(restored.volumeState, 'mounted');
  });

  test('restoreFolderRecord keeps song count and Deep Scan override', () async {
    const uri = 'content://com.android.externalstorage.documents/tree/primary%3AMusic';
    final lastScanned = DateTime(2026, 2, 3);
    await repository.upsertFolder(
      FolderEntity()
        ..uri = uri
        ..displayName = 'Music'
        ..dateAdded = DateTime(2025, 1, 2)
        ..songCount = 42
        ..lastScanned = lastScanned
        ..useDeepScan = true,
    );

    await repository.restoreFolderRecord(
      uri: uri,
      displayName: 'Ignored name',
      dateAdded: DateTime(2020, 1, 1),
      isRemovable: true,
      mediaStoreVolume: '1234-5678',
      state: 'mounted_ro',
    );

    final restored = await repository.getFolderByUri(uri);
    expect(restored!.displayName, 'Music');
    expect(restored.songCount, 42);
    expect(restored.lastScanned, lastScanned);
    expect(restored.useDeepScan, isTrue);
    expect(restored.isRemovable, isTrue);
    expect(restored.mediaStoreVolume, '1234-5678');
    expect(restored.volumeState, 'mounted_ro');
  });
}
