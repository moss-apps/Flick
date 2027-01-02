import 'dart:async';
import 'dart:io';

import 'package:flick/core/constants/metadata_constants.dart';
import 'package:flick/data/entities/folder_entity.dart';
import 'package:flick/data/entities/song_entity.dart';
import 'package:flick/data/repositories/folder_repository.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/services/library_scanner_service.dart';
import 'package:flick/services/music_folder_service.dart';
import 'package:flick/services/playlist_service.dart';
import 'package:flick/src/rust/api/scanner.dart';
import 'package:flick/src/rust/frb_generated.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _storage = MethodChannel('com.mossapps.flick/storage');
const _staging = MethodChannel('com.mossapps.flick/playback_staging');
const _permissions = MethodChannel('flutter.baseflow.com/permissions/methods');
const _provider = 'content://com.android.externalstorage.documents';
const _root = '$_provider/tree/primary%3AMusic';
const _albumUri = '$_root/document/primary%3AMusic%2Falbum.flac';
const _cueUri = '$_root/document/primary%3AMusic%2Falbum.cue';
const _rawRoot = '/storage/emulated/0/Music';
const _rawAlbum = '$_rawRoot/album.flac';
const _rawSong = '$_rawRoot/track.flac';
const _songUri = '$_root/document/primary%3AMusic%2Ftrack.flac';
const _size = 1000000;
const _timestamp = 1700000000000;

Map<String, Object> _listing({
  bool accessible = true,
  bool complete = true,
  List<Map<String, Object>> files = const [],
}) => {'rootAccessible': accessible, 'complete': complete, 'files': files};

Map<String, Object> _file(String uri, String name) => {
  'uri': uri,
  'name': name,
  'extension': name.split('.').last,
  'size': _size,
  'lastModified': _timestamp,
  'relativeFolderPath': '',
};

Map<String, Object> _indexedTrack(String path, {int mediaId = 1}) => {
  ..._file(
    'content://media/external/audio/media/$mediaId',
    path.split('/').last,
  ),
  'filePath': path,
  'duration': 60000,
  'sampleRate': 96000,
  'bitDepth': 24,
  'bitrate': '900000',
  'metadataRead': true,
};

FolderEntity _folder(String uri, String name) => FolderEntity()
  ..uri = uri
  ..displayName = name
  ..dateAdded = DateTime(2025)
  ..mediaStoreVolume = 'external'
  ..volumeState = 'mounted';

SongEntity _song(int id, String path, {int? offset}) => SongEntity()
  ..id = id
  ..filePath = path
  ..mediaStoreUri = path.startsWith('content://') ? path : null
  ..folderUri = _root
  ..startOffsetMs = offset
  ..title = 'Edited $id'
  ..artist = 'Artist'
  ..hasLocalEdits = true
  ..dateAdded = DateTime(2025)
  ..lastModified = DateTime.fromMillisecondsSinceEpoch(_timestamp)
  ..fileSize = _size
  ..fileType = 'FLAC'
  ..durationMs = 60000
  ..sampleRate = 96000
  ..bitrate = 900
  ..metadataComplete = true
  ..metadataVersion = kCurrentTrackMetadataVersion;

class _Songs implements SongRepository {
  _Songs(List<SongEntity> songs, {this.onUpsert})
    : rows = {for (final song in songs) song.id: song};

  final Map<int, SongEntity> rows;
  final void Function(List<SongEntity>)? onUpsert;
  final deleted = <int>[];
  var _nextId = 100;

  @override
  Future<List<SongEntity>> getSongEntitiesByFolder(String folderUri) async =>
      rows.values.where((song) => song.folderUri == folderUri).toList();

  @override
  Future<List<SongEntity>> getRawSongEntitiesByFilePaths(
    Iterable<String> filePaths,
  ) async {
    final paths = filePaths.toSet();
    return rows.values
        .where(
          (song) => song.startOffsetMs == null && paths.contains(song.filePath),
        )
        .toList();
  }

  @override
  Future<List<SongEntity>> getSongEntitiesByFilePaths(
    Iterable<String> filePaths,
  ) async {
    final paths = filePaths.toSet();
    return rows.values.where((song) => paths.contains(song.filePath)).toList();
  }

  @override
  Future<int> countSongsInFolder(String folderUri) async =>
      (await getSongEntitiesByFolder(folderUri)).length;

  @override
  Future<int> getSongCount() async => rows.length;

  @override
  Future<void> upsertScannedSongs(List<SongEntity> entities) async {
    for (final entity in entities) {
      for (final song in rows.values) {
        if (song.filePath == entity.filePath &&
            song.startOffsetMs == entity.startOffsetMs) {
          entity.id = song.id;
          break;
        }
      }
      if (entity.id == SongEntity().id) entity.id = _nextId++;
      rows[entity.id] = entity;
    }
    onUpsert?.call(entities);
  }

  @override
  Future<void> deleteSongsByIds(List<int> ids) async {
    deleted.addAll(ids);
    rows.removeWhere((id, _) => ids.contains(id));
  }

  @override
  Future<void> replaceRawSongWithCueTracks(
    int rawId,
    List<SongEntity> entities,
  ) async {
    rows.remove(rawId);
    await upsertScannedSongs(entities);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Folders implements FolderRepository {
  _Folders(this.rows);

  final List<FolderEntity> rows;

  @override
  Future<List<FolderEntity>> getAllFolders() async => rows;

  @override
  Future<FolderEntity?> getFolderByUri(String uri) async =>
      rows.where((folder) => folder.uri == uri).firstOrNull;

  @override
  Future<void> updateFolderScanInfo(String uri, int songCount) async {
    (await getFolderByUri(uri))?.songCount = songCount;
  }

  @override
  Future<void> updateFolderVolumeState(String uri, String state) async {
    (await getFolderByUri(uri))?.volumeState = state;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Playlists implements PlaylistService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ScannerApi implements RustLibApi {
  _ScannerApi({this.scan, this.extract});

  final Stream<ScanChunk> Function(String, Map<String, int>)? scan;
  final Future<AudioFileMetadata?> Function(String)? extract;

  @override
  Stream<ScanChunk> crateApiScannerScanMusicLibrary({
    required String rootPath,
    required Map<String, int> knownFiles,
    required ScanOptions scanOptions,
  }) => scan!(rootPath, knownFiles);

  @override
  Future<AudioFileMetadata?> crateApiScannerExtractFileMetadata({
    required String path,
  }) => extract!(path);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() {
    messenger.setMockMethodCallHandler(_storage, null);
    messenger.setMockMethodCallHandler(_staging, null);
    messenger.setMockMethodCallHandler(_permissions, null);
  });

  LibraryScannerService scanner(
    _Songs songs, {
    List<FolderEntity>? folders,
    int discoveryPageSize = 500,
  }) => LibraryScannerService(
    songRepository: songs,
    folderRepository: _Folders(folders ?? [_folder(_root, 'Music')]),
    playlistService: _Playlists(),
    isAndroid: true,
    discoveryPageSize: discoveryPageSize,
  );

  void useStorage({
    required Object Function(String) list,
    bool allFilesAccess = false,
    String? fsPath,
    String? Function()? resolvePath,
    int sdkInt = 34,
    Object? Function(MethodCall)? mediaStore,
    bool mediaStoreComplete = true,
    List<Map<String, Object?>> nonAudio = const [],
    Object? Function(MethodCall)? extra,
    void Function(String method)? onMethod,
  }) {
    final mediaStoreSessions = <String, List<Map<String, Object?>>>{};
    final mediaStoreOffsets = <String, int>{};
    final safSessions = <String, Map<String, dynamic>>{};
    final safOffsets = <String, int>{};
    var nextSessionId = 0;

    messenger.setMockMethodCallHandler(_storage, (call) async {
      onMethod?.call(call.method);
      final uri = call.arguments is Map
          ? call.arguments['uri'] as String?
          : null;
      if (call.method == 'resolveStorageInfo') {
        final removable = uri!.contains('1234-5678');
        return {
          'sdkInt': sdkInt,
          'fsPath': removable
              ? '/storage/1234-5678/Music'
              : (resolvePath != null ? resolvePath() : fsPath ?? _rawRoot),
          'state': removable ? 'mounted_ro' : 'mounted',
          'isRemovable': removable,
          'allFilesAccess': allFilesAccess,
        };
      }
      if (call.method == 'listAudioFiles') return list(uri!);
      // Scoped tests default to an unindexed folder: MediaStore returns
      // nothing and the scanner degrades to the SAF tree.
      if (call.method == 'queryMediaStoreAudio') {
        return mediaStore?.call(call) ?? const <Map<String, Object?>>[];
      }
      if (call.method == 'queryMediaStoreNonAudio') {
        return nonAudio;
      }
      if (call.method == 'startMediaStoreAudioScan') {
        final raw = mediaStore?.call(call);
        final rows = raw is List
            ? raw.cast<Map<String, Object?>>()
            : const <Map<String, Object?>>[];
        final sessionId = 'media-${nextSessionId++}';
        mediaStoreSessions[sessionId] = rows;
        mediaStoreOffsets[sessionId] = 0;
        return sessionId;
      }
      if (call.method == 'nextMediaStoreAudioPage') {
        final arguments = call.arguments as Map;
        final sessionId = arguments['sessionId'] as String? ?? '';
        final limit = arguments['limit'] as int? ?? 500;
        final rows = mediaStoreSessions[sessionId] ?? const [];
        final offset = mediaStoreOffsets[sessionId] ?? 0;
        final end = (offset + limit).clamp(0, rows.length);
        mediaStoreOffsets[sessionId] = end;
        return {
          'files': rows.sublist(offset, end),
          'done': end >= rows.length,
          'complete': mediaStoreComplete,
          'rootAccessible': true,
        };
      }
      if (call.method == 'closeMediaStoreAudioScan') {
        final arguments = call.arguments as Map;
        final sessionId = arguments['sessionId'] as String? ?? '';
        mediaStoreSessions.remove(sessionId);
        mediaStoreOffsets.remove(sessionId);
        return true;
      }
      if (call.method == 'startSafAudioScan') {
        final arguments = call.arguments as Map;
        final scanUri = arguments['uri'] as String? ?? uri!;
        final listing = Map<String, dynamic>.from(list(scanUri) as Map);
        final sessionId = 'saf-${nextSessionId++}';
        safSessions[sessionId] = listing;
        safOffsets[sessionId] = 0;
        return sessionId;
      }
      if (call.method == 'nextSafAudioPage') {
        final arguments = call.arguments as Map;
        final sessionId = arguments['sessionId'] as String? ?? '';
        final limit = arguments['limit'] as int? ?? 500;
        final listing = safSessions[sessionId] ?? const {};
        final rawFiles = listing['files'] as List? ?? const [];
        final offset = safOffsets[sessionId] ?? 0;
        final end = (offset + limit).clamp(0, rawFiles.length);
        safOffsets[sessionId] = end;
        return {
          'files': rawFiles.sublist(offset, end),
          'done': end >= rawFiles.length,
          'rootAccessible': listing['rootAccessible'] == true,
          'complete': listing['complete'] == true,
        };
      }
      if (call.method == 'closeSafAudioScan') {
        final arguments = call.arguments as Map;
        final sessionId = arguments['sessionId'] as String? ?? '';
        safSessions.remove(sessionId);
        safOffsets.remove(sessionId);
        return true;
      }
      if (extra != null) return extra(call);
      throw UnimplementedError(call.method);
    });
  }

  for (final (action, refresh, allFiles) in [
    ('rescan', false, false),
    ('startup refresh', true, false),
    ('startup refresh with All Files Access', true, true),
  ]) {
    for (final (accessible, complete) in [
      (false, false),
      (true, false),
      (true, true),
    ]) {
      final listing = !accessible
          ? 'inaccessible'
          : complete
          ? 'empty'
          : 'partial';
      test('$action: $listing tree and two CUE offsets', () async {
        useStorage(
          list: (_) => _listing(accessible: accessible, complete: complete),
          allFilesAccess: allFiles,
        );
        final songs = _Songs([
          _song(10, _albumUri, offset: 0),
          _song(11, _albumUri, offset: 60000),
          _song(12, _rawSong),
        ]);
        final service = scanner(songs);

        if (refresh) {
          await service.refreshDeletions();
        } else {
          final progress = await service.scanFolder(_root, 'Music').last;
          expect(progress.unavailable, !complete);
          expect(progress.deletedSongs, complete ? 2 : 0);
        }
        expect(
          songs.rows.keys,
          unorderedEquals(complete ? [12] : [10, 11, 12]),
        );
        expect(songs.deleted, unorderedEquals(complete ? [10, 11] : []));
      });
    }
  }

  test(
    'scoped scan migrates CUE offsets and preserves edits during parsing',
    () async {
      useStorage(
        list: (_) => _listing(
          files: [_file(_albumUri, 'album.flac'), _file(_cueUri, 'album.cue')],
        ),
        extra: (call) => switch (call.method) {
          'readTextDocument' =>
            '''
FILE "album.flac" WAVE
  TRACK 01 AUDIO
    TITLE "Original first"
    INDEX 01 00:00:00
  TRACK 02 AUDIO
    TITLE "Original second"
    INDEX 01 01:00:00
''',
          'fetchAudioMetadata' => [
            {
              ..._file(_albumUri, 'album.flac'),
              'duration': 120000,
              'sampleRate': 96000,
              'bitDepth': 24,
              'bitrate': '900000',
              'trackTotal': 2,
              'discTotal': 1,
              'metadataRead': true,
            },
          ],
          _ => throw UnimplementedError(call.method),
        },
      );
      final songs = _Songs([
        _song(10, _rawAlbum, offset: 0),
        _song(11, _rawAlbum, offset: 60000),
      ]);
      final service = scanner(songs);
      final result = await service.scanFolder(_root, 'Music').last;
      await service.awaitArtworkBackfill(_root);

      expect(result.unavailable, isFalse);
      expect(songs.rows.keys, unorderedEquals([10, 11]));
      expect(songs.deleted, isEmpty);
      for (final row in songs.rows.values) {
        expect(row.filePath, _albumUri);
        expect(row.title, 'Edited ${row.id}');
        expect(row.hasLocalEdits, isTrue);
        expect(row.mediaStoreUri, _albumUri);
      }
      expect(songs.rows[10]!.endOffsetMs, 60000);
    },
  );

  test(
    'MediaStore CUE tracks inherit file artists only without a performer',
    () async {
      final folder = await Directory.systemTemp.createTemp('flick-cue-test-');
      addTearDown(() => folder.delete(recursive: true));
      final cuePath = '${folder.path}/album.cue';
      await File(cuePath).writeAsString('''
FILE "album.flac" WAVE
  TRACK 01 AUDIO
    PERFORMER "CUE Artist"
    INDEX 01 00:00:00
  TRACK 02 AUDIO
    INDEX 01 01:00:00
''');

      final cueTracksSaved = Completer<void>();
      final indexed = {
        ..._indexedTrack('${folder.path}/album.flac'),
        'duration': 120000,
      };
      useStorage(
        list: (_) => throw StateError('Unexpected SAF listing'),
        fsPath: folder.path,
        mediaStore: (_) => [indexed],
        nonAudio: [
          {'filePath': cuePath, 'name': 'album.cue', 'extension': 'cue'},
        ],
        extra: (call) {
          if (call.method == 'fetchAudioMetadata') return [indexed];
          throw UnimplementedError(call.method);
        },
      );
      RustLib.initMock(
        api: _ScannerApi(
          extract: (path) async {
            return AudioFileMetadata(
              path: path,
              artist: 'First Artist, Second Artist',
              artists: const ['First Artist', 'Second Artist'],
              format: 'flac',
              lastModified: _timestamp,
              fileSize: BigInt.from(_size),
            );
          },
        ),
      );
      addTearDown(RustLib.dispose);
      final songs = _Songs(
        [],
        onUpsert: (entities) {
          if (entities.any((song) => song.startOffsetMs != null)) {
            cueTracksSaved.complete();
          }
        },
      );
      final service = scanner(songs);

      final progress = await service.scanFolder(_root, 'Music').last;
      expect(progress.scanEngine, 'MediaStore');
      await cueTracksSaved.future.timeout(const Duration(seconds: 3));

      expect(songs.rows.values.map((song) => song.startOffsetMs), [0, 60000]);
      expect(songs.rows.values.first.artist, 'CUE Artist');
      expect(songs.rows.values.first.nativeArtists, isEmpty);
      expect(songs.rows.values.last.nativeArtists, [
        'First Artist',
        'Second Artist',
      ]);
    },
  );

  test(
    'a CUE album does not hold ordinary songs behind foreground metadata',
    () async {
      const ordinaryA = '$_root/document/primary%3AMusic%2Ftrack-a.flac';
      const ordinaryB = '$_root/document/primary%3AMusic%2Ftrack-b.flac';
      const ordinaryC = '$_root/document/primary%3AMusic%2Ftrack-c.flac';
      final cueFetchStarted = Completer<void>();
      final releaseCueFetch = Completer<void>();

      useStorage(
        list: (_) => _listing(
          files: [
            _file(ordinaryA, 'track-a.flac'),
            _file(ordinaryB, 'track-b.flac'),
            _file(ordinaryC, 'track-c.flac'),
            _file(_albumUri, 'album.flac'),
            _file(_cueUri, 'album.cue'),
          ],
        ),
        extra: (call) async {
          if (call.method == 'readTextDocument') {
            return '''
FILE "album.flac" WAVE
  TRACK 01 AUDIO
    TITLE "First"
    INDEX 01 00:00:00
  TRACK 02 AUDIO
    TITLE "Second"
    INDEX 01 01:00:00
''';
          }
          if (call.method == 'fetchAudioMetadata') {
            final uris = ((call.arguments as Map)['uris'] as List)
                .cast<String>();
            if (uris.contains(_albumUri)) {
              if (!cueFetchStarted.isCompleted) cueFetchStarted.complete();
              await releaseCueFetch.future;
            }
            return [
              for (final uri in uris)
                {
                  ..._file(uri, uri.split('%2F').last),
                  'duration': 120000,
                  'sampleRate': 44100,
                  'bitDepth': 16,
                  'bitrate': '900000',
                  'metadataRead': true,
                },
            ];
          }
          throw UnimplementedError(call.method);
        },
      );

      final songs = _Songs([]);
      final service = scanner(songs);
      final events = <ScanProgress>[];
      final done = Completer<void>();
      service
          .scanFolder(_root, 'Music')
          .listen(
            events.add,
            onDone: done.complete,
            onError: done.completeError,
          );

      await cueFetchStarted.future.timeout(const Duration(seconds: 3));
      final ordinaryPaths = {ordinaryA, ordinaryB, ordinaryC};
      final availableBeforeCue = songs.rows.values
          .map((song) => song.filePath)
          .where(ordinaryPaths.contains)
          .toSet();
      expect(availableBeforeCue, ordinaryPaths);
      expect(
        songs.rows.values.any((song) => song.filePath == _albumUri),
        isFalse,
      );
      expect(
        events.any(
          (progress) => !progress.isComplete && progress.availableTracks == 3,
        ),
        isTrue,
      );

      releaseCueFetch.complete();
      await done.future.timeout(const Duration(seconds: 3));

      final albumRows = songs.rows.values
          .where((song) => song.filePath == _albumUri)
          .toList();
      expect(albumRows, hasLength(2));
      expect(albumRows.map((song) => song.startOffsetMs), [0, 60000]);
      expect(albumRows.map((song) => song.title), ['First', 'Second']);
      expect(songs.rows.values, hasLength(5));
      expect(events.last.isComplete, isTrue);
      expect(events.last.cueTrackCount, 2);
      expect(events.last.metadataProcessed, 1);
      expect(events.last.metadataTotal, 1);
      expect(events.last.availableTracks, 5);
    },
  );

  test('an unreadable CUE sheet does not replace either track', () async {
    var triedToReadCue = false;
    useStorage(
      list: (_) => _listing(
        files: [_file(_albumUri, 'album.flac'), _file(_cueUri, 'album.cue')],
      ),
      extra: (call) {
        expect(call.method, 'readTextDocument');
        expect(call.arguments, containsPair('uri', _cueUri));
        triedToReadCue = true;
        return null;
      },
    );
    final songs = _Songs([
      _song(10, _albumUri, offset: 0),
      _song(11, _albumUri, offset: 60000),
    ]);
    final result = await scanner(songs).scanFolder(_root, 'Music').last;

    expect(triedToReadCue, isTrue);
    expect(result.unavailable, isTrue);
    expect(songs.rows.keys, unorderedEquals([10, 11]));
    expect(songs.deleted, isEmpty);
  });

  test(
    'All Files Access migrates confirmed SAF paths without replacing IDs',
    () async {
      final cache = await Directory.systemTemp.createTemp('flick-scan-test-');
      addTearDown(() => cache.delete(recursive: true));
      const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
      messenger.setMockMethodCallHandler(pathProvider, (_) async => cache.path);
      addTearDown(() => messenger.setMockMethodCallHandler(pathProvider, null));
      useStorage(
        allFilesAccess: true,
        list: (_) => throw StateError('Expected Rust, not SAF'),
      );
      var nativeScanRan = false;
      RustLib.initMock(
        api: _ScannerApi(
          scan: (root, known) async* {
            nativeScanRan = true;
            expect(root, _rawRoot);
            expect(known, isEmpty);
            yield ScanChunk(
              newOrModified: [
                for (final path in [_rawAlbum, _rawSong])
                  AudioFileMetadata(
                    path: path,
                    title: 'Original tag',
                    artists: const [],
                    format: 'flac',
                    lastModified: _timestamp,
                    fileSize: BigInt.from(_size),
                  ),
              ],
              deletedPaths: const [],
              totalFiles: 2,
              filesWalked: 2,
              filesProcessed: 2,
              isComplete: true,
            );
          },
        ),
      );
      addTearDown(RustLib.dispose);
      final songs = _Songs([
        _song(10, _albumUri, offset: 0),
        _song(11, _albumUri, offset: 60000),
        _song(12, _songUri),
      ]);
      final service = scanner(
        songs,
        folders: [_folder(_root, 'Music')..useDeepScan = true],
      );
      final result = await service.scanFolder(_root, 'Music').last;
      await service.awaitArtworkBackfill(_root);

      expect(nativeScanRan, isTrue);
      expect(result.scanEngine, 'Rust deep scan');
      expect(result.unavailable, isFalse);
      expect(songs.rows.keys, unorderedEquals([10, 11, 12]));
      expect(songs.deleted, isEmpty);
      for (final row in songs.rows.values) {
        expect(row.filePath, row.id == 12 ? _rawSong : _rawAlbum);
        expect(row.title, 'Edited ${row.id}');
        expect(row.hasLocalEdits, isTrue);
      }
    },
  );

  test('an incomplete Rust walk skips deletion candidates', () async {
    final cache = await Directory.systemTemp.createTemp('flick-scan-test-');
    addTearDown(() => cache.delete(recursive: true));
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    messenger.setMockMethodCallHandler(pathProvider, (_) async => cache.path);
    addTearDown(() => messenger.setMockMethodCallHandler(pathProvider, null));
    useStorage(
      allFilesAccess: true,
      list: (_) => throw StateError('Expected Rust, not SAF'),
    );
    RustLib.initMock(
      api: _ScannerApi(
        scan: (root, known) async* {
          yield ScanChunk(
            newOrModified: const [],
            // Even if a backend reports candidates, a non-authoritative walk
            // must not authorize Dart-side deletions.
            deletedPaths: const [_rawSong],
            totalFiles: 0,
            filesWalked: 0,
            filesProcessed: 0,
            isComplete: false,
          );
        },
      ),
    );
    addTearDown(RustLib.dispose);
    final songs = _Songs([_song(12, _rawSong)]);
    final service = scanner(
      songs,
      folders: [_folder(_root, 'Music')..useDeepScan = true],
    );
    await service.scanFolder(_root, 'Music').last;
    await service.awaitArtworkBackfill(_root);

    expect(songs.deleted, isEmpty);
    expect(songs.rows.containsKey(12), isTrue);
  });

  test(
    'Android 11+ scoped folder follows Deep Scan: off MediaStore, on SAF',
    () async {
      var mediaStoreQueries = 0;
      var safWalks = 0;
      useStorage(
        list: (_) {
          safWalks++;
          return _listing(files: [_file(_songUri, 'track.flac')]);
        },
        mediaStore: (call) {
          mediaStoreQueries++;
          return [_indexedTrack(_rawSong)];
        },
      );

      final folder = _folder(_root, 'Music');
      final songs = _Songs([_song(20, _rawSong)]);
      final service = scanner(songs, folders: [folder]);

      final normal = await service.scanFolder(_root, 'Music').last;
      await service.awaitArtworkBackfill(_root);
      expect(normal.scanEngine, 'MediaStore');
      expect(mediaStoreQueries, 1);
      expect(safWalks, 0);
      expect(songs.rows[20]!.filePath, _rawSong);

      folder.useDeepScan = true;
      final deep = await service.scanFolder(_root, 'Music').last;
      await service.awaitArtworkBackfill(_root);
      expect(deep.scanEngine, 'SAF');
      expect(safWalks, greaterThan(0));
      expect(mediaStoreQueries, 1);
      expect(songs.rows[20]!.filePath, _songUri);
    },
  );

  for (final (sdkInt, permission, grant) in [
    (32, Permission.storage, true),
    (34, Permission.audio, true),
    (34, Permission.audio, false),
  ]) {
    test('manual scan on API $sdkInt with permission grant=$grant', () async {
      var granted = false;
      var requests = 0;
      var queries = 0;
      messenger.setMockMethodCallHandler(_permissions, (call) async {
        if (call.method == 'checkPermissionStatus') {
          expect(call.arguments, permission.value);
          return PermissionStatus.denied.index;
        }
        expect(call.method, 'requestPermissions');
        expect(call.arguments, [permission.value]);
        requests++;
        granted = grant;
        final status = grant
            ? PermissionStatus.granted
            : PermissionStatus.denied;
        return {permission.value: status.index};
      });
      useStorage(
        sdkInt: sdkInt,
        resolvePath: () => granted ? _rawRoot : null,
        list: (_) => _listing(),
        mediaStore: (_) {
          queries++;
          expect(granted, isTrue);
          return [_indexedTrack(_rawSong)];
        },
      );
      final service = scanner(_Songs([_song(20, _rawSong)]));

      final result = await service
          .scanFolder(_root, 'Music', promptForMediaAccess: true)
          .last;
      await service.awaitArtworkBackfill(_root);

      expect(requests, 1);
      expect(queries, grant ? 1 : 0);
      expect(result.scanEngine, grant ? 'MediaStore' : 'SAF (instant)');
    });
  }

  test('background scans never prompt for media access', () async {
    var permissionCalls = 0;
    messenger.setMockMethodCallHandler(_permissions, (_) async {
      permissionCalls++;
      return PermissionStatus.denied.index;
    });
    useStorage(list: (_) => _listing());
    final service = scanner(_Songs([]));

    await service.scanAllFolders().last;
    await service.awaitAllArtworkBackfill();

    expect(permissionCalls, 0);
  });

  test('manual Rescan All requests media access once', () async {
    const sd = '$_provider/tree/1234-5678%3AMusic';
    var requests = 0;
    var queries = 0;
    messenger.setMockMethodCallHandler(_permissions, (call) async {
      if (call.method == 'checkPermissionStatus') {
        return PermissionStatus.denied.index;
      }
      requests++;
      return {Permission.audio.value: PermissionStatus.denied.index};
    });
    useStorage(
      list: (_) => _listing(),
      mediaStore: (_) {
        queries++;
        return [];
      },
    );
    final service = scanner(
      _Songs([]),
      folders: [_folder(_root, 'Music'), _folder(sd, 'SD card')],
    );
    await service.scanAllFolders(promptForMediaAccess: true).last;
    await service.awaitAllArtworkBackfill();
    expect(requests, 1);
    expect(queries, 0);
  });

  test('MediaStore retains rows if the SAF root differs', () async {
    const otherRoot = '/storage/emulated/0/OtherMusic';
    const indexed = '$otherRoot/indexed.flac';
    const unindexed = '$otherRoot/unindexed.flac';
    var safWalks = 0;

    useStorage(
      fsPath: otherRoot,
      list: (_) {
        safWalks++;
        return _listing();
      },
      mediaStore: (_) => [_indexedTrack(indexed)],
    );
    final songs = _Songs([_song(30, indexed), _song(31, unindexed)]);
    final service = scanner(songs);

    final result = await service.scanFolder(_root, 'Music').last;
    await service.awaitArtworkBackfill(_root);

    expect(result.scanEngine, 'MediaStore');
    expect(safWalks, 0);
    expect(songs.rows.keys, unorderedEquals([30, 31]));
    expect(songs.deleted, isEmpty);
  });

  for (final (label, accessible, complete) in [
    ('inaccessible', false, false),
    ('partial', true, false),
    ('complete', true, true),
  ]) {
    test('MediaStore deletion with a $label SAF tree', () async {
      const missing = '$_rawRoot/missing.flac';
      var safWalks = 0;
      useStorage(
        mediaStore: (_) => [_indexedTrack(_rawAlbum)],
        list: (_) {
          safWalks++;
          return _listing(
            accessible: accessible,
            complete: complete,
            files: accessible ? [_file(_songUri, 'track.flac')] : [],
          );
        },
        extra: (call) => throw StateError('Unexpected ${call.method}'),
      );
      final songs = _Songs([
        _song(30, _rawAlbum),
        _song(31, Uri.file(_rawSong).toString()),
        _song(32, missing),
      ]);
      final service = scanner(songs);

      final result = await service.scanFolder(_root, 'Music').last;
      await service.awaitArtworkBackfill(_root);

      expect(result.scanEngine, 'MediaStore');
      expect(safWalks, 1);
      expect(songs.rows.containsKey(31), isTrue);
      expect(songs.deleted, complete ? [32] : isEmpty);
    });
  }

  test('incomplete MediaStore reconciliation skips pruning rows', () async {
    const missing = '$_rawRoot/missing.flac';
    useStorage(
      mediaStore: (_) => [_indexedTrack(_rawAlbum)],
      mediaStoreComplete: false,
      list: (_) => _listing(),
    );
    final songs = _Songs([_song(30, _rawAlbum), _song(32, missing)]);
    final service = scanner(songs);

    final result = await service.scanFolder(_root, 'Music').last;
    await service.awaitArtworkBackfill(_root);

    expect(result.scanEngine, 'MediaStore');
    expect(songs.rows.containsKey(32), isTrue);
    expect(songs.deleted, isEmpty);
  });

  test('MediaStore query errors fall back without pruning rows', () async {
    useStorage(
      mediaStore: (_) => throw PlatformException(code: 'MEDIASTORE_ERROR'),
      list: (_) => _listing(accessible: false, complete: false),
    );
    final songs = _Songs([_song(40, _rawSong)]);
    final service = scanner(songs);

    final result = await service.scanFolder(_root, 'Music').last;
    await service.awaitArtworkBackfill(_root);

    expect(result.unavailable, isTrue);
    expect(songs.rows.keys, [40]);
    expect(songs.deleted, isEmpty);
  });

  test(
    'Rescan All reports lost access and still scans a read-only SD card',
    () async {
      const sd = '$_provider/tree/1234-5678%3AMusic';
      final sdFolder = _folder(sd, 'SD card');
      final listed = <String>[];
      useStorage(
        list: (uri) {
          listed.add(uri);
          return _listing(accessible: uri == sd, complete: uri == sd);
        },
      );
      final songs = _Songs([_song(10, _songUri)]);
      final service = scanner(
        songs,
        folders: [_folder(_root, 'Music'), sdFolder],
      );
      final result = await service.scanAllFolders().last;

      expect(listed, unorderedEquals([_root, sd]));
      expect(sdFolder.volumeState, 'mounted_ro');
      expect(result.isComplete, isTrue);
      expect(result.unavailable, isTrue);
      final snapshots = {
        for (final folder in result.folders!) folder.displayName: folder,
      };
      expect(snapshots['Music']!.unavailable, isTrue);
      expect(
        snapshots['Music']!.unavailableMessage,
        l10n.folderAccessLostReselect,
      );
      expect(snapshots['SD card']!.unavailable, isFalse);
      expect(songs.rows.keys, [10]);
    },
  );

  test(
    'SAF reads native artists even when Android has complete metadata',
    () async {
      useStorage(
        list: (_) => _listing(files: [_file(_songUri, 'track.flac')]),
        extra: (call) => switch (call.method) {
          'fetchAudioMetadata' => [
            {
              ..._file(_songUri, 'track.flac'),
              'artist': 'First Artist',
              'duration': 60000,
              'sampleRate': 96000,
              'bitDepth': 24,
              'bitrate': '900000',
              'trackTotal': 1,
              'discTotal': 1,
              'metadataRead': true,
            },
          ],
          _ => throw UnimplementedError(call.method),
        },
      );
      var nativeArtists = ['First Artist', 'Second Artist'];
      final reads = <String>[];
      RustLib.initMock(
        api: _ScannerApi(
          extract: (path) async {
            reads.add(path);
            return AudioFileMetadata(
              path: path,
              artist: nativeArtists.isEmpty ? null : nativeArtists.join(', '),
              artists: nativeArtists,
              format: 'flac',
              lastModified: _timestamp,
              fileSize: BigInt.from(_size),
            );
          },
        ),
      );
      addTearDown(RustLib.dispose);
      final songs = _Songs([]);
      final service = scanner(songs);

      await service.scanFolder(_root, 'Music', mode: ScanMode.full).last;
      await service.awaitArtworkBackfill(_root);
      final original = songs.rows.values.single;
      expect(reads, [_rawSong]);
      expect(original.artist, 'First Artist, Second Artist');
      expect(original.nativeArtists, nativeArtists);

      nativeArtists = [];
      await service.scanFolder(_root, 'Music', mode: ScanMode.full).last;
      await service.awaitArtworkBackfill(_root);
      final refreshed = songs.rows.values.single;
      expect(reads, [_rawSong, _rawSong]);
      expect(refreshed.id, original.id);
      expect(refreshed.artist, 'First Artist');
      expect(refreshed.nativeArtists, isEmpty);
    },
  );

  for (final throws in [false, true]) {
    test(
      'DSD metadata stages the document after a raw ${throws ? 'error' : 'miss'}',
      () async {
        const uri = '$_root/document/primary%3AMusic%2Ftrack.dsf';
        const raw = '$_rawRoot/track.dsf';
        const staged = '/cache/track.dsf';
        final attempts = <String>[];
        Object? stagingArgs;
        useStorage(list: (_) => throw StateError('Unexpected SAF listing'));
        messenger.setMockMethodCallHandler(_staging, (call) async {
          expect(call.method, 'cacheUriForPlayback');
          stagingArgs = call.arguments;
          return staged;
        });
        RustLib.initMock(
          api: _ScannerApi(
            extract: (path) async {
              attempts.add(path);
              if (path == raw) {
                if (throws) {
                  throw FileSystemException('Permission denied', path);
                }
                return null;
              }
              return AudioFileMetadata(
                path: path,
                format: 'dsf',
                artists: const [],
                lastModified: _timestamp,
                fileSize: BigInt.from(_size),
              );
            },
          ),
        );
        addTearDown(RustLib.dispose);

        final result = await LibraryScannerService.extractRustMetadataForUri(
          uri,
          folderService: MusicFolderService(),
        );
        expect(attempts, [raw, staged]);
        expect(stagingArgs, containsPair('uri', uri));
        expect(stagingArgs, containsPair('extensionHint', 'dsf'));
        expect(stagingArgs, containsPair('maxSizeBytes', 256 * 1024 * 1024));
        expect(result?.path, staged);
      },
    );
  }

  test('MediaStore pages commit batches while discovery continues', () async {
    final events = <String>[];
    var nextPageCalls = 0;
    final songs = _Songs(
      [],
      onUpsert: (batch) => events.add('upsert:${batch.length}'),
    );
    final files = [
      _indexedTrack('$_rawRoot/track0.mp3', mediaId: 1),
      _indexedTrack('$_rawRoot/track1.mp3', mediaId: 2),
      _indexedTrack('$_rawRoot/track2.mp3', mediaId: 3),
    ];
    useStorage(
      list: (_) => _listing(),
      mediaStore: (_) => files,
      onMethod: (method) {
        if (method == 'nextMediaStoreAudioPage') {
          nextPageCalls++;
          events.add('page:$nextPageCalls');
        }
      },
      extra: (call) {
        if (call.method == 'fetchAudioMetadata') {
          return <Map<String, Object?>>[];
        }
        throw UnimplementedError(call.method);
      },
    );

    final progress = await scanner(
      songs,
      discoveryPageSize: 2,
    ).scanFolder(_root, 'Music').toList();

    final firstUpsertIndex = events.indexWhere((e) => e.startsWith('upsert:'));
    final secondPageIndex = events.indexOf('page:2');
    expect(firstUpsertIndex, greaterThanOrEqualTo(0));
    expect(secondPageIndex, greaterThan(firstUpsertIndex));
    expect(events[firstUpsertIndex], 'upsert:2');
    expect(progress.last.isComplete, isTrue);
    expect(progress.last.songsFound, 3);
    expect(progress.last.newSongs, 3);
    expect(songs.rows.length, 3);
  });

  test('unchanged MediaStore rescan requests no detailed metadata', () async {
    final existing = _song(1, _rawSong)
      ..mediaStoreUri = 'content://media/external/audio/media/7'
      ..bitDepth = 24
      ..discNumber = 1;
    final songs = _Songs([existing]);
    var metadataCalls = 0;
    useStorage(
      list: (_) => _listing(),
      mediaStore: (_) => [_indexedTrack(_rawSong, mediaId: 7)],
      extra: (call) {
        if (call.method == 'fetchAudioMetadata') {
          metadataCalls++;
          return <Map<String, Object?>>[];
        }
        throw UnimplementedError(call.method);
      },
    );

    final progress = await scanner(songs).scanFolder(_root, 'Music').toList();

    expect(progress.last.isComplete, isTrue);
    expect(progress.last.newSongs, 0);
    expect(progress.last.modifiedSongs, 0);
    expect(metadataCalls, 0);
    expect(songs.rows[1]?.title, 'Edited 1');
  });

  test(
    'cancelling paged MediaStore scan does not prune existing rows',
    () async {
      final keep = _song(1, _rawSong);
      final missing = _song(2, '$_rawRoot/missing.flac');
      final songs = _Songs([keep, missing]);
      final files = [
        _indexedTrack(_rawSong, mediaId: 1),
        _indexedTrack('$_rawRoot/other.flac', mediaId: 2),
      ];
      useStorage(
        list: (_) => _listing(),
        mediaStore: (_) => files,
        extra: (call) {
          if (call.method == 'fetchAudioMetadata') {
            return <Map<String, Object?>>[];
          }
          throw UnimplementedError(call.method);
        },
      );
      final service = scanner(songs, discoveryPageSize: 1);

      await for (final progress in service.scanFolder(_root, 'Music')) {
        if (progress.phase == 'Discovering and committing') {
          service.cancelScan();
        }
      }

      expect(songs.deleted, isEmpty);
      expect(songs.rows.containsKey(2), isTrue);
    },
  );
}
