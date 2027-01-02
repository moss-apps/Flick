import 'dart:async';
import 'dart:ffi';
import 'dart:io';

import 'package:flick/data/database.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/services/album_art_service.dart';
import 'package:flick/services/artwork/artwork_cache_preferences.dart';
import 'package:flick/services/artwork/artwork_disk_store.dart';
import 'package:flick/services/sources/jellyfin_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../isar_core_test_helper.dart';

class _ArtworkServer extends Fake implements JellyfinService {
  final requests = <String>[];
  final covers = <String, List<int>>{};
  Future<void>? waitForCover;
  Completer<void>? coverRequested;

  @override
  String get protocol => 'jellyfin';

  @override
  String get coverScheme => 'jellyfin-cover://';

  @override
  Future<List<int>> getCoverArt(
    NetworkServerEntity server,
    String marker,
  ) async {
    requests.add(marker);
    final bytes = covers[marker]!;
    coverRequested?.complete();
    await waitForCover;
    return bytes;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final core = findIsarCoreLibrary();
  final art = AlbumArtService.instance;
  final remote = _ArtworkServer();
  const audioPath = 'jellyfin://1/track';

  SongEntity listing(String coverId) => SongEntity()
    ..filePath = audioPath
    ..title = 'Track'
    ..artist = 'Artist'
    ..dateAdded = DateTime(2026)
    ..sourceType = remote.protocol
    ..remoteServerId = 1
    ..remoteId = 'track'
    ..albumArtPath = '${remote.coverScheme}$coverId';

  group('artwork cache recovery', skip: core == null, () {
    late Directory directory;
    late Directory artworkDir;
    late SongRepository songs;
    final firstCover = img.encodePng(img.Image(width: 2, height: 2));
    final secondCover = img.encodePng(img.Image(width: 3, height: 3));

    setUpAll(() async {
      Isar.initializeIsarCore(libraries: {Abi.current(): core!});
      SharedPreferences.setMockInitialValues({});
      directory = await Directory.systemTemp.createTemp(
        'flick-artwork-recovery-',
      );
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
      songs = SongRepository();
      await Database.instance.writeTxn(() async {
        await Database.networkServers.put(
          NetworkServerEntity()
            ..id = 1
            ..protocol = remote.protocol
            ..label = 'Fixture'
            ..baseUrl = 'https://example.invalid',
        );
      });
    });

    setUp(() async {
      artworkDir = await directory.createTemp('artwork-');
      art.debugArtworkDirectoryOverride = artworkDir;
      addTearDown(() => art.debugArtworkDirectoryOverride = null);
      await Database.instance.writeTxn(() => Database.songs.clear());
      remote.requests.clear();
      remote.covers
        ..clear()
        ..addAll({'first': firstCover, 'second': secondCover});
      remote.coverRequested = null;
      remote.waitForCover = null;
    });

    test(
      'network art survives orphan cleanup and recovers after eviction',
      () async {
        final first = listing('first');
        await songs.upsertSongs([first]);
        final cachedPath = (await art.resolveArtworkPath(
          audioSourcePath: audioPath,
          existingPath: first.albumArtPath,
        ))!;

        final row = await songs.getSongForNetworkArtwork(audioPath);
        expect(row?.albumArtPath, first.albumArtPath);
        expect(row?.cachedNetworkArtworkPath, cachedPath);
        expect(await File(cachedPath).readAsBytes(), firstCover);
        expect(
          (await art.runCacheMaintenance(
            limitBytes: kArtworkCacheUnlimited,
          )).deletedFiles,
          0,
        );
        expect(
          await art.resolveArtworkPath(
            audioSourcePath: audioPath,
            existingPath: first.albumArtPath,
          ),
          cachedPath,
        );
        expect(remote.requests, ['first']);

        expect((await art.runCacheMaintenance(limitBytes: 1)).deletedFiles, 1);
        expect(await File(cachedPath).exists(), isFalse);
        expect(await art.resolveManagedArtworkPath(cachedPath), cachedPath);
        expect(remote.requests, ['first', 'first']);
        expect(await File(cachedPath).readAsBytes(), firstCover);

        final second = listing('second');
        await songs.upsertSongs([second]);
        expect(
          (await songs.getSongForNetworkArtwork(
            audioPath,
          ))?.cachedNetworkArtworkPath,
          isNull,
        );
        final replacement = (await art.resolveArtworkPath(
          audioSourcePath: audioPath,
          existingPath: cachedPath,
        ))!;
        expect(replacement, isNot(cachedPath));
        expect(await File(replacement).readAsBytes(), secondCover);
        expect(remote.requests, ['first', 'first', 'second']);
      },
    );

    test('an older fetch cannot populate a replacement marker', () async {
      final first = listing('first');
      await songs.upsertSongs([first]);
      final entered = Completer<void>();
      final release = Completer<void>();
      remote.coverRequested = entered;
      remote.waitForCover = release.future;
      final older = art.resolveArtworkPath(
        audioSourcePath: audioPath,
        existingPath: first.albumArtPath,
      );
      await entered.future;

      final second = listing('second');
      await songs.upsertSongs([second]);
      release.complete();

      expect(await older, isNull);
      final row = await songs.getSongForNetworkArtwork(audioPath);
      expect(row?.albumArtPath, second.albumArtPath);
      expect(row?.cachedNetworkArtworkPath, isNull);
      expect(
        await art.resolveManagedArtworkPath(
          '${artworkDir.path}/${ArtworkDiskStore.v4Name(ArtworkDiskStore.md5Hex(firstCover))}',
          repair: true,
        ),
        isNull,
      );
    });

    test('an old v3 preview can recover an evicted migrated cover', () async {
      final musicDir = await directory.createTemp('music-');
      final track = File('${musicDir.path}/track.flac');
      await track.writeAsBytes([0, 1, 2, 3]);
      await File('${musicDir.path}/cover.png').writeAsBytes(firstCover);
      final digest = ArtworkDiskStore.md5Hex(firstCover);
      final oldPath =
          '${artworkDir.path}/${ArtworkDiskStore.v3Prefix}f:'
          '${'1' * 32}:$digest';
      final canonical = '${artworkDir.path}/${ArtworkDiskStore.v4Name(digest)}';
      await songs.upsertSongs([
        SongEntity()
          ..filePath = track.path
          ..title = 'Track'
          ..artist = 'Artist'
          ..dateAdded = DateTime(2026)
          ..albumArtPath = canonical,
      ]);

      expect(await art.resolveManagedArtworkPath(oldPath), canonical);
      expect(await File(canonical).readAsBytes(), firstCover);
    });
  });
}
