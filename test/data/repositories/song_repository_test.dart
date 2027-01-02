import 'dart:ffi';
import 'dart:io';

import 'package:flick/data/entities/song_entity.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/models/song.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

import '../../services/isar_core_test_helper.dart';

Song _song({required String artist, String? albumArtist, int? year}) => Song(
  id: artist,
  title: 'T',
  artist: artist,
  albumArtist: albumArtist,
  year: year,
  duration: Duration(seconds: 1),
  fileType: 'FLAC',
);

void main() {
  test('artist groups share collaborations and merge case variants', () {
    final solo = _song(artist: 'Artist A');
    final collab = _song(artist: 'artist a; Artist B; ARTIST B');
    final groups = SongRepository.groupSongsByArtist([solo, collab]);

    expect(groups, {
      'Artist A': [solo, collab],
      'Artist B': [collab],
    });
  });

  final library = findIsarCoreLibrary();
  test('native artist refresh preserves legacy credits and newer edits', () async {
    Isar.initializeIsarCore(libraries: {Abi.current(): library!});
    final dir = await Directory.systemTemp.createTemp('flick_artist_tags');
    addTearDown(() => dir.delete(recursive: true));
    final isar = await Isar.open([SongEntitySchema], directory: dir.path);
    addTearDown(isar.close);
    final repository = SongRepository(isar: isar);

    SongEntity track(int id) => SongEntity()
      ..id = id
      ..filePath = '/music/$id.flac'
      ..title = 'Track $id'
      ..artist = 'Artist A'
      ..albumArtist = 'Album Artist'
      ..dateAdded = DateTime(2025)
      ..metadataComplete = true;

    await repository.upsertSongs([
      track(1),
      track(2),
      track(3)..nativeArtists = [],
      track(4)..hasLocalEdits = true,
      track(5)..startOffsetMs = 0,
      track(6)..sourceType = 'smb',
    ]);
    final candidates = await repository.getSongsMissingNativeArtistTags(
      afterId: 0,
      limit: 24,
    );
    expect(candidates.map((track) => track.id), [1, 2]);
    await repository.updateSongMetadata('/music/2.flac', artist: 'Local Artist');

    await repository.saveRefreshedNativeArtistTags([
      for (final candidate in candidates)
        (song: candidate, artists: ['Artist A', 'Artist B']),
    ]);
    final recovered = (await repository.getSongById('1'))!;
    expect(recovered.artist, 'Artist A');
    expect(recovered.albumArtist, 'Album Artist');
    expect(recovered.resolvedArtists, ['Artist A', 'Artist B']);
    expect(await repository.searchSongs('Artist B'), [recovered]);
    expect((await repository.getSongById('2'))!.resolvedArtists, ['Local Artist']);
    expect(await repository.getSongCount(), 6);
    expect(
      await repository.getSongsMissingNativeArtistTags(afterId: 0, limit: 24),
      isEmpty,
    );

    await repository.updateSongMetadata(
      '/music/1.flac',
      title: 'Edited title',
      artist: 'Artist A',
    );
    expect((await repository.getSongById('1'))!.resolvedArtists, [
      'Artist A', 'Artist B',
    ]);
  }, skip: library == null ? 'Isar native test library unavailable' : false);

  SongEntity entity(
    String filePath, {
    int? startOffsetMs,
    String title = 'Track',
  }) => SongEntity()
    ..filePath = filePath
    ..startOffsetMs = startOffsetMs
    ..title = title
    ..artist = 'Artist'
    ..dateAdded = DateTime(2025);

  Future<(Directory, Isar, SongRepository)> openRepository() async {
    Isar.initializeIsarCore(libraries: {Abi.current(): library!});
    final dir = await Directory.systemTemp.createTemp('flick_song_repo');
    addTearDown(() => dir.delete(recursive: true));
    final isar = await Isar.open([SongEntitySchema], directory: dir.path);
    addTearDown(isar.close);
    return (dir, isar, SongRepository(isar: isar));
  }

  test('repository maps mediaStoreUri into the playback model', () async {
    final (_, _, repository) = await openRepository();
    const mediaStoreUri = 'content://media/external/audio/media/42';
    await repository.upsertSongs([
      entity('/music/fallback.flac')
        ..id = 4242
        ..mediaStoreUri = mediaStoreUri,
    ]);

    final song = await repository.getSongById('4242');

    expect(song, isNotNull);
    expect(song!.mediaStoreUri, mediaStoreUri);
  }, skip: library == null ? 'Isar native test library unavailable' : false);

  test(
    'bulk upsert preserves IDs, CUE offsets, edits and collapses duplicates',
    () async {
      final (_, _, repository) = await openRepository();
      await repository.upsertSongs([
        entity('/music/a.flac', title: 'raw'),
        entity('/music/a.flac', startOffsetMs: 0, title: 'cue0'),
        entity('/music/a.flac', startOffsetMs: 240000, title: 'cue1'),
        entity('/music/b.flac', title: 'b'),
      ]);
      final initial = await repository.getSongEntitiesByFilePaths([
        '/music/a.flac',
        '/music/b.flac',
      ]);
      expect(initial, hasLength(4));
      final initialIds = {
        for (final song in initial)
          '${song.filePath}#${song.startOffsetMs}': song.id,
      };

      final rawUpdateFirst = entity('/music/a.flac', title: 'raw-first');
      final rawUpdateLast = entity('/music/a.flac', title: 'raw-last')
        ..hasLocalEdits = true;
      final cue0Update = entity(
        '/music/a.flac',
        startOffsetMs: 0,
        title: 'cue0-updated',
      );
      final newFirst = entity('/music/c.flac', title: 'new-first');
      final newLast = entity('/music/c.flac', title: 'new-last');
      await repository.upsertSongs([
        rawUpdateFirst,
        cue0Update,
        newFirst,
        rawUpdateLast,
        newLast,
      ]);

      final stored = await repository.getSongEntitiesByFilePaths([
        '/music/a.flac',
        '/music/b.flac',
        '/music/c.flac',
      ]);
      expect(stored, hasLength(5));
      final byKey = {
        for (final song in stored)
          '${song.filePath}#${song.startOffsetMs}': song,
      };
      expect(byKey['/music/a.flac#null']!.id, initialIds['/music/a.flac#null']);
      expect(byKey['/music/a.flac#0']!.id, initialIds['/music/a.flac#0']);
      expect(
        byKey['/music/a.flac#240000']!.id,
        initialIds['/music/a.flac#240000'],
      );
      expect(byKey['/music/b.flac#null']!.id, initialIds['/music/b.flac#null']);
      expect(byKey['/music/a.flac#null']!.title, 'raw-last');
      expect(byKey['/music/a.flac#null']!.hasLocalEdits, isTrue);
      expect(byKey['/music/a.flac#0']!.title, 'cue0-updated');
      expect(byKey['/music/c.flac#null']!.title, 'new-last');
      expect(
        stored.where((song) => song.filePath == '/music/a.flac'),
        hasLength(3),
      );

      final rawOnly = await repository.getRawSongEntitiesByFilePaths([
        '/music/a.flac',
        '/music/b.flac',
        '/music/missing.flac',
      ]);
      expect(
        rawOnly.map((song) => '${song.filePath}#${song.startOffsetMs}'),
        unorderedEquals(['/music/a.flac#null', '/music/b.flac#null']),
      );
    },
    skip: library == null ? 'Isar native test library unavailable' : false,
  );

  test(
    'bulk upsert and raw lookup span multiple lookup chunks',
    () async {
      final (_, _, repository) = await openRepository();
      const count = 1003;
      final paths = [for (var i = 0; i < count; i++) '/music/chunk_$i.flac'];
      await repository.upsertSongs([
        for (var i = 0; i < count; i++) entity(paths[i], title: 'v1 $i'),
      ]);
      expect(await repository.getSongCount(), count);

      final firstLoad = await repository.getRawSongEntitiesByFilePaths(paths);
      expect(firstLoad, hasLength(count));
      final idsByPath = {for (final song in firstLoad) song.filePath: song.id};

      await repository.upsertSongs([
        for (var i = 0; i < count; i++) entity(paths[i], title: 'v2 $i'),
      ]);
      expect(await repository.getSongCount(), count);
      final secondLoad = await repository.getRawSongEntitiesByFilePaths(paths);
      expect(secondLoad, hasLength(count));
      for (final song in secondLoad) {
        expect(song.id, idsByPath[song.filePath]);
        expect(song.title, startsWith('v2 '));
      }
    },
    skip: library == null ? 'Isar native test library unavailable' : false,
  );

  test(
    'SMB batch refresh preserves IDs and local edits',
    () async {
      final (_, _, repository) = await openRepository();
      final listing = entity('/smb/a.flac', title: 'Old')
        ..sourceType = 'smb'
        ..remoteServerId = 1
        ..remoteId = 'r1'
        ..fileSize = 100
        ..durationMs = 1000
        ..sampleRate = 44100
        ..bitDepth = 16
        ..hasLocalEdits = true;
      await repository.upsertSmbSongs([listing]);
      final originalId = listing.id;

      final refresh = entity('/smb/a.flac', title: 'New')
        ..sourceType = 'smb'
        ..remoteServerId = 1
        ..remoteId = 'r1'
        ..fileSize = 200;
      await repository.upsertSmbSongs([refresh]);

      final stored = (await repository.getSongEntitiesByFilePaths([
        '/smb/a.flac',
      ])).single;
      expect(stored.id, originalId);
      expect(stored.title, 'Old');
      expect(stored.fileSize, 200);
      expect(stored.durationMs, isNull);
      expect(stored.sampleRate, isNull);
      expect(stored.bitDepth, isNull);
    },
    skip: library == null ? 'Isar native test library unavailable' : false,
  );

  test(
    'failed batch upsert leaves existing rows unchanged',
    () async {
      final (_, _, repository) = await openRepository();
      final original = entity('/music/keep.flac', title: 'Original');
      await repository.upsertSongs([original]);
      final originalId = original.id;

      final updated = entity('/music/keep.flac', title: 'Should rollback');
      final invalid = SongEntity()
        ..filePath = '/music/broken.flac'
        ..startOffsetMs = 0;
      await expectLater(
        repository.upsertSongs([updated, invalid]),
        throwsA(anything),
      );

      final stored = await repository.getSongEntitiesByFilePaths([
        '/music/keep.flac',
        '/music/broken.flac',
      ]);
      expect(stored, hasLength(1));
      expect(stored.single.id, originalId);
      expect(stored.single.title, 'Original');
      expect(await repository.getSongCount(), 1);
    },
    skip: library == null ? 'Isar native test library unavailable' : false,
  );

  group('SongRepository.albumArtistForSong', () {
    test('literal Various Artists tag falls back to per-track artist', () {
      expect(
        SongRepository.albumArtistForSong(
          _song(artist: 'Kendrick Lamar', albumArtist: 'Various Artists'),
        ),
        'Kendrick Lamar',
      );
    });

    test('Various Artists track artist keeps the tag', () {
      expect(
        SongRepository.albumArtistForSong(
          _song(artist: 'Various Artists', albumArtist: 'various artists'),
        ),
        'various artists',
      );
    });

    test('real albumArtist tag is untouched', () {
      expect(
        SongRepository.albumArtistForSong(
          _song(artist: 'Kendrick Lamar', albumArtist: 'ScHoolboy Q'),
        ),
        'ScHoolboy Q',
      );
    });
  });

  group('SongRepository.releaseYearForSongs', () {
    test('uses the first positive year in album order', () {
      expect(
        SongRepository.releaseYearForSongs([
          _song(artist: 'A', year: null),
          _song(artist: 'B', year: 0),
          _song(artist: 'C', year: 1999),
          _song(artist: 'D', year: 2004),
        ]),
        1999,
      );
    });

    test('returns null when no track has a usable year', () {
      expect(
        SongRepository.releaseYearForSongs([
          _song(artist: 'A'),
          _song(artist: 'B', year: 0),
        ]),
        isNull,
      );
      expect(SongRepository.releaseYearForSongs(const []), isNull);
    });
  });

  group('AlbumGroup.compareByReleaseYear', () {
    AlbumGroup album(String name, String artist, int? year) => AlbumGroup(
      key: name,
      albumName: name,
      albumArtist: artist,
      songs: const [],
      releaseYear: year,
    );

    test('sorts newest first with unknown years last', () {
      final albums = [
        album('No Year', 'A', null),
        album('Old', 'A', 1970),
        album('Zero', 'A', 0),
        album('New', 'A', 2024),
      ]..sort(AlbumGroup.compareByReleaseYear);

      expect(
        albums.map((album) => album.albumName),
        ['New', 'Old', 'No Year', 'Zero'],
      );
    });

    test('ties break by album name and then artist', () {
      final albums = [
        album('Zulu', 'Z', 2000),
        album('Alpha', 'B', 2000),
        album('Alpha', 'A', 2000),
        album('Alpha', 'A', 1999),
      ]..sort(AlbumGroup.compareByReleaseYear);

      expect(
        albums.map((album) => '${album.albumName}/${album.albumArtist}'),
        ['Alpha/A', 'Alpha/B', 'Zulu/Z', 'Alpha/A'],
      );
    });
  });

  group('SongRepository.resolveGroupArtist', () {
    test('single artist stays as-is', () {
      expect(SongRepository.resolveGroupArtist({'Pink Floyd'}), 'Pink Floyd');
    });

    test('distinct albumArtists resolve to comma-joined names (untagged comp)',
        () {
      expect(
        SongRepository.resolveGroupArtist({'A Tribe Called Quest', 'De La Soul'}),
        'A Tribe Called Quest, De La Soul',
      );
    });

    test('Various Artists tag stays stable when mixed with poisoned values',
        () {
      expect(
        SongRepository.resolveGroupArtist(
          {'Various Artists', 'Kanye West', 'Jay‑Z'},
        ),
        'Various Artists',
      );
    });

    test('empty/blank values fall back to Unknown Artist', () {
      expect(SongRepository.resolveGroupArtist({''}), 'Unknown Artist');
      expect(SongRepository.resolveGroupArtist(<String>{}), 'Unknown Artist');
    });
  });

  test(
    'a rescan keeps current artwork for unchanged files and keeps overrides',
    () async {
      final (_, _, repository) = await openRepository();
      final modified = DateTime(2026);
      const automatic = '/artwork/embedded-artwork:v4:latest';
      const custom = '/docs/album_art_overrides/custom.cover';
      const older = '/artwork/embedded-artwork:v3:old';

      SongEntity track(String name, String? artwork) =>
          entity('/music/$name.flac')
            ..lastModified = modified
            ..fileSize = 100
            ..albumArtPath = artwork;

      await repository.upsertSongs([
        track('unchanged', automatic)
          ..artworkSourceKind = 'f'
          ..artworkSourceFingerprint = 'latest-fingerprint',
        track('retagged', automatic),
        track('custom', custom),
        track('reset', null),
      ]);
      final nextDay = modified.add(const Duration(days: 1));
      final scanned = [
        track('unchanged', older),
        track('retagged', older)..lastModified = nextDay,
        track('custom', older)..lastModified = nextDay,
        track('reset', older),
      ];
      await repository.upsertScannedSongs(scanned);

      final rows = {
        for (final row in await repository.getSongEntitiesByFilePaths(
          scanned.map((row) => row.filePath),
        ))
          row.filePath: row,
      };
      expect(rows['/music/unchanged.flac']?.albumArtPath, automatic);
      expect(rows['/music/unchanged.flac']?.artworkSourceKind, 'f');
      expect(
        rows['/music/unchanged.flac']?.artworkSourceFingerprint,
        'latest-fingerprint',
      );
      expect(rows['/music/custom.flac']?.albumArtPath, custom);
      expect(rows['/music/retagged.flac']?.albumArtPath, isNull);
      expect(rows['/music/reset.flac']?.albumArtPath, isNull);
    },
    skip: library == null ? 'Isar native test library unavailable' : false,
  );

  test(
    'CUE replacement carries current artwork and retains track overrides',
    () async {
      final (_, _, repository) = await openRepository();
      const cover = '/artwork/embedded-artwork:v4:album';
      const custom = '/docs/album_art_overrides/track.cover';
      await repository.upsertSongs([
        entity('/music/album.flac', title: 'raw')..albumArtPath = cover,
        entity('/music/album.flac', startOffsetMs: 0)..albumArtPath = custom,
      ]);
      final raw = (await repository.getSongEntitiesByFilePaths([
        '/music/album.flac',
      ])).singleWhere((row) => row.startOffsetMs == null);

      await repository.replaceRawSongWithCueTracks(raw.id, [
        entity('/music/album.flac', startOffsetMs: 0, title: 'Track 1'),
        entity('/music/album.flac', startOffsetMs: 240000, title: 'Track 2'),
      ]);

      final stored = await repository.getSongEntitiesByFilePaths([
        '/music/album.flac',
      ]);
      expect(stored, hasLength(2));
      expect(stored.every((row) => row.startOffsetMs != null), isTrue);
      expect(stored.map((row) => row.title).toSet(), {'Track 1', 'Track 2'});
      expect(
        {for (final row in stored) row.startOffsetMs: row.albumArtPath},
        {0: custom, 240000: cover},
      );
    },
    skip: library == null ? 'Isar native test library unavailable' : false,
  );
}
