import 'dart:async';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:flick/data/entities/artist_entity.dart';
import 'package:flick/data/entities/song_entity.dart';
import 'package:flick/data/repositories/artist_repository.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/services/artwork/artwork_cache_migration.dart';
import 'package:flick/services/artwork/artwork_disk_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../isar_core_test_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final corePath = findIsarCoreLibrary();
  if (corePath == null) return;

  setUpAll(() {
    Isar.initializeIsarCore(libraries: {Abi.current(): corePath});
  });

  late Directory tempDir;
  late Directory artworkDir;
  late Isar isar;
  late ArtworkDiskStore store;
  late SongRepository songs;
  late ArtistRepository artists;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tempDir = await Directory.systemTemp.createTemp('flick-artwork-migration-');
    artworkDir = await Directory('${tempDir.path}/artwork').create();
    isar = await Isar.open(
      [SongEntitySchema, ArtistEntitySchema],
      directory: tempDir.path,
      name: 'migration_${DateTime.now().microsecondsSinceEpoch}',
    );
    store = ArtworkDiskStore(directoryProvider: () async => artworkDir);
    songs = SongRepository(isar: isar);
    artists = ArtistRepository(isar: isar);
  });

  tearDown(() async {
    await isar.close();
    try {
      await tempDir.delete(recursive: true);
    } catch (_) {}
  });

  Future<String> writeV3({
    required String kind,
    required String fingerprint,
    required List<int> bytes,
  }) async {
    final digest = ArtworkDiskStore.md5Hex(bytes);
    final path =
        '${artworkDir.path}/${ArtworkDiskStore.v3Prefix}$kind:'
        '$fingerprint:$digest';
    await File(path).writeAsBytes(bytes, flush: true);
    return path;
  }

  SongEntity songRow({
    required String filePath,
    String? albumArtPath,
    int? startOffsetMs,
    String? artworkSourceKind,
    String? artworkSourceFingerprint,
  }) {
    return SongEntity()
      ..filePath = filePath
      ..startOffsetMs = startOffsetMs
      ..title = 'Track $filePath'
      ..artist = 'Artist'
      ..dateAdded = DateTime(2026)
      ..albumArtPath = albumArtPath
      ..artworkSourceKind = artworkSourceKind
      ..artworkSourceFingerprint = artworkSourceFingerprint;
  }

  test(
    'migrates shared v3 art to one v4 file and preserves rows/CUE tracks',
    () async {
      final bytes = List<int>.generate(48, (index) => index);
      final digest = ArtworkDiskStore.md5Hex(bytes);
      final v4Path = '${artworkDir.path}/${ArtworkDiskStore.v4Name(digest)}';
      await File(v4Path).writeAsBytes(List<int>.filled(bytes.length, 0));
      final v3 = await writeV3(
        kind: 'e',
        fingerprint: ArtworkDiskStore.md5Hex('123:456'.codeUnits),
        bytes: bytes,
      );
      final otherBytes = Uint8List.fromList([1, 2, 3, 4]);
      final otherV3 = await writeV3(
        kind: 'f',
        fingerprint: ArtworkDiskStore.md5Hex('fp-folder'.codeUnits),
        bytes: otherBytes,
      );
      final custom = File('${artworkDir.path}/custom-cover.jpg');
      await custom.writeAsBytes([9, 9, 9]);
      final v1 = File('${artworkDir.path}/embedded-artwork:v1:legacy');
      await v1.writeAsBytes([7, 7]);
      const networkMarker = 'network-artwork:https://example.com/cover.jpg';

      await isar.writeTxn(() async {
        await isar.songEntitys.putAll([
          songRow(filePath: '/music/a.flac', albumArtPath: v3),
          songRow(filePath: '/music/cue.flac', albumArtPath: v3),
          songRow(
            filePath: '/music/cue.flac',
            startOffsetMs: 1000,
            albumArtPath: v3,
          ),
          songRow(filePath: '/music/b.flac', albumArtPath: otherV3),
          songRow(filePath: '/music/custom.flac', albumArtPath: custom.path),
          songRow(filePath: '/music/v1.flac', albumArtPath: v1.path),
          songRow(
            filePath: 'https://example.com/song',
            albumArtPath: networkMarker,
          ),
        ]);
        await isar.artistEntitys.put(
          ArtistEntity()
            ..name = 'Artist'
            ..artPath = v3
            ..artSource = 'albumCover',
        );
      });

      final result = await ArtworkCacheMigration(
        store: store,
        songRepository: songs,
        artistRepository: artists,
      ).run();

      expect(result.migratedSongRows, 4);
      expect(result.migratedArtistRows, 1);
      expect(result.deletedLegacyFiles, 2);
      expect(result.hadTransientError, isFalse);
      expect(result.alreadyDone, isFalse);

      final rows = await isar.songEntitys.where().findAll();
      final migrated = rows.where((row) => row.albumArtPath != null).toList();
      for (final filePath in [
        '/music/a.flac',
        '/music/cue.flac',
        '/music/b.flac',
      ]) {
        final matching = migrated.where((r) => r.filePath == filePath);
        expect(matching, isNotEmpty);
        for (final row in matching) {
          expect(ArtworkDiskStore.isV4Path(row.albumArtPath!), isTrue);
          expect(row.artworkSourceKind, isNotNull);
          expect(row.artworkSourceFingerprint, isNotNull);
        }
      }
      expect(
        migrated
            .where((r) => r.filePath == '/music/a.flac')
            .single
            .albumArtPath,
        v4Path,
      );
      expect(
        migrated
            .where((r) => r.filePath == '/music/cue.flac')
            .map((r) => r.albumArtPath)
            .toSet(),
        {v4Path},
      );
      expect(await File(v4Path).readAsBytes(), bytes);
      expect(
        await File(
          '${artworkDir.path}/${ArtworkDiskStore.v4Name(ArtworkDiskStore.md5Hex(otherBytes))}',
        ).readAsBytes(),
        otherBytes,
      );
      expect(
        await File(v3).exists(),
        isFalse,
        reason: 'migrated legacy files are deleted after reference check',
      );
      expect(await File(otherV3).exists(), isFalse);

      // Custom, v1, and network markers are untouched.
      expect(
        migrated
            .where((r) => r.filePath == '/music/custom.flac')
            .single
            .albumArtPath,
        custom.path,
      );
      expect(await custom.exists(), isTrue);
      expect(
        migrated
            .where((r) => r.filePath == '/music/v1.flac')
            .single
            .albumArtPath,
        v1.path,
      );
      expect(await v1.exists(), isTrue);
      expect(
        migrated
            .where((r) => r.filePath == 'https://example.com/song')
            .single
            .albumArtPath,
        networkMarker,
      );

      final artist = await isar.artistEntitys.where().findFirst();
      expect(artist?.artPath, v4Path);
      expect(artist?.artSource, 'albumCover');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(ArtworkCacheMigration.completedKey), isTrue);
    },
  );

  test('keeps referenced damaged v3 file and skips migration', () async {
    final path =
        '${artworkDir.path}/${ArtworkDiskStore.v3Prefix}'
        'e:${'1' * 32}:${'a' * 32}';
    await File(path).writeAsBytes([1, 2, 3]);
    await isar.writeTxn(() async {
      await isar.songEntitys.put(
        songRow(filePath: '/music/damaged.flac', albumArtPath: path),
      );
    });

    final result = await ArtworkCacheMigration(
      store: store,
      songRepository: songs,
      artistRepository: artists,
    ).run();

    expect(result.migratedSongRows, 0);
    expect(result.skippedFiles, 1);
    expect(await File(path).exists(), isTrue);
    final row = await isar.songEntitys.where().findFirst();
    expect(row?.albumArtPath, path);
  });

  test('unavailable store is retryable and resumes on next run', () async {
    final bytes = List<int>.filled(16, 5);
    final v3 = await writeV3(
      kind: 'e',
      fingerprint: ArtworkDiskStore.md5Hex('1:2'.codeUnits),
      bytes: bytes,
    );
    await isar.writeTxn(() async {
      await isar.songEntitys.put(
        songRow(filePath: '/music/resume.flac', albumArtPath: v3),
      );
    });

    var fail = true;
    final flakyStore = ArtworkDiskStore(
      directoryProvider: () async {
        if (fail) throw const FileSystemException('busy');
        return artworkDir;
      },
    );
    final migration = ArtworkCacheMigration(
      store: flakyStore,
      songRepository: songs,
      artistRepository: artists,
    );
    final first = await migration.run();
    expect(first.hadTransientError, isTrue);
    expect(first.migratedSongRows, 0);
    var prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(ArtworkCacheMigration.completedKey), isNull);
    var row = await isar.songEntitys.where().findFirst();
    expect(row?.albumArtPath, v3);

    fail = false;
    final second = await migration.run();
    expect(second.hadTransientError, isFalse);
    expect(second.migratedSongRows, 1);
    expect(second.alreadyDone, isFalse);
    row = await isar.songEntitys.where().findFirst();
    expect(ArtworkDiskStore.isV4Path(row!.albumArtPath!), isTrue);
    prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(ArtworkCacheMigration.completedKey), isTrue);

    final third = await migration.run();
    expect(third.alreadyDone, isTrue);
    expect(third.migratedSongRows, 0);
  });

  test(
    'a clear during migration does not copy or publish legacy art',
    () async {
      final bytes = List<int>.filled(16, 5);
      final v3 = await writeV3(kind: 'e', fingerprint: '1' * 32, bytes: bytes);
      await isar.writeTxn(() async {
        await isar.songEntitys.put(
          songRow(filePath: '/music/cancelled.flac', albumArtPath: v3),
        );
      });
      final entered = Completer<void>();
      final directory = Completer<Directory>();
      final blockedStore = ArtworkDiskStore(
        directoryProvider: () {
          if (!entered.isCompleted) entered.complete();
          return directory.future;
        },
      );
      final migration = ArtworkCacheMigration(
        store: blockedStore,
        songRepository: songs,
        artistRepository: artists,
      ).run();
      await entered.future;

      final cleared = blockedStore.clear();
      directory.complete(artworkDir);

      expect((await migration).hadTransientError, isTrue);
      expect((await cleared).hasFailures, isFalse);
      expect((await blockedStore.measure()).files, 0);
      final row = await isar.songEntitys.where().findFirst();
      expect(row?.albumArtPath, v3);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(ArtworkCacheMigration.completedKey), isNull);
    },
  );
}
