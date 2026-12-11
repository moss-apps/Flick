import 'dart:ffi';
import 'dart:io';

import 'package:flick/data/entities/network_server_entity.dart';
import 'package:flick/data/entities/song_entity.dart';
import 'package:flick/services/network_cache_service.dart';
import 'package:flick/services/sources/network_credential_store.dart';
import 'package:flick/services/sources/tidal_removal_migration.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

import '../isar_core_test_helper.dart';

void main() {
  final library = findIsarCoreLibrary();

  test(
    'removes legacy TIDAL servers, songs, and credentials',
    () async {
      Isar.initializeIsarCore(libraries: {Abi.current(): library!});
      FlutterSecureStorage.setMockInitialValues({});
      const storage = FlutterSecureStorage();
      final directory = await Directory.systemTemp.createTemp('flick_tidal');
      addTearDown(() => directory.delete(recursive: true));
      final isar = await Isar.open([
        NetworkServerEntitySchema,
        SongEntitySchema,
      ], directory: directory.path);
      addTearDown(() => isar.close());
      final store = NetworkCredentialStore(storage: storage);
      final cacheDir = await Directory.systemTemp.createTemp(
        'flick_tidal_cache',
      );
      addTearDown(() => cacheDir.delete(recursive: true));
      final cache = NetworkCacheService(rootDirectory: cacheDir);
      await cache.stash(1, '42', [1, 2, 3], extension: 'flac');
      await cache.stash(99, '1', [1, 2, 3], extension: 'flac');
      await cache.stash(2, '7', [4, 5, 6], extension: 'flac');
      expect(await cache.getPath(1, '42', extension: 'flac'), isNotNull);
      expect(await cache.getPath(99, '1', extension: 'flac'), isNotNull);
      expect(await cache.getPath(2, '7', extension: 'flac'), isNotNull);
      final tidal = NetworkServerEntity()
        ..id = 1
        ..label = 'Tidal'
        ..protocol = 'tidal'
        ..baseUrl = 'https://api.tidal.com/v1'
        ..username = 'demo';
      tidal.credentialRef = await store.stage(
        NetworkCredential.forServer(tidal, 'oauth-token'),
      );
      final server = NetworkServerEntity()
        ..id = 2
        ..label = 'Navidrome'
        ..protocol = 'subsonic'
        ..baseUrl = 'https://music.example.com';
      final tidalSong = SongEntity()
        ..filePath = 'tidal://1/42'
        ..title = 'Tidal Song'
        ..artist = 'Demo'
        ..dateAdded = DateTime.utc(2026, 1, 1)
        ..sourceType = 'tidal'
        ..remoteServerId = 1;
      final keptSong = SongEntity()
        ..filePath = 'subsonic://2/7'
        ..title = 'Kept Song'
        ..artist = 'Demo'
        ..dateAdded = DateTime.utc(2026, 1, 1)
        ..sourceType = 'subsonic'
        ..remoteServerId = 2;
      final orphanSong = SongEntity()
        ..filePath = 'tidal://99/1'
        ..title = 'Orphan Tidal Song'
        ..artist = 'Demo'
        ..dateAdded = DateTime.utc(2026, 1, 1)
        ..sourceType = 'tidal'
        ..remoteServerId = 99;
      await isar.writeTxn(() async {
        await isar.networkServerEntitys.putAll([tidal, server]);
        await isar.songEntitys.putAll([tidalSong, keptSong, orphanSong]);
      });

      await TidalRemovalMigration.run(isar: isar, store: store, cache: cache);

      expect(await isar.networkServerEntitys.get(1), isNull);
      expect(await isar.networkServerEntitys.get(2), isNotNull);
      expect(await isar.songEntitys.get(tidalSong.id), isNull);
      expect(await isar.songEntitys.get(orphanSong.id), isNull);
      expect(await isar.songEntitys.get(keptSong.id), isNotNull);
      expect(await cache.getPath(1, '42', extension: 'flac'), isNull);
      expect(await cache.getPath(99, '1', extension: 'flac'), isNull);
      expect(await cache.getPath(2, '7', extension: 'flac'), isNotNull);
      expect(await storage.readAll(), isEmpty);
    },
    skip: library == null
        ? 'Set ISAR_CORE_LIB to run the migration test'
        : false,
  );
}
