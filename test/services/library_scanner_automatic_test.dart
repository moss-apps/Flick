import 'dart:async';

import 'package:flick/core/constants/metadata_constants.dart';
import 'package:flick/data/entities/folder_entity.dart';
import 'package:flick/data/entities/song_entity.dart';
import 'package:flick/data/repositories/folder_repository.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/services/library_scan_preferences_service.dart';
import 'package:flick/services/library_scanner_service.dart';
import 'package:flick/services/permission_service.dart';
import 'package:flick/services/playlist_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _storage = MethodChannel('com.mossapps.flick/storage');
const _permissions = MethodChannel('flutter.baseflow.com/permissions/methods');
const _manualUri =
    'content://com.android.externalstorage.documents/tree/primary%3AManual';
const _size = 1000000;
const _timestamp = 1700000000000;

Map<String, Object?> _indexedTrack(String path, int mediaId) => {
  'uri': 'content://media/external/audio/media/$mediaId',
  'filePath': path,
  'name': path.split('/').last,
  'title': path.split('/').last.split('.').first,
  'artist': 'Artist',
  'album': 'Album',
  'albumArtist': 'Artist',
  'duration': 60000,
  'extension': path.split('.').last,
  'size': _size,
  'lastModified': _timestamp,
  'dateAdded': _timestamp,
  'metadataRead': true,
};

SongEntity _song(int id, String path, {required String? folderUri}) =>
    SongEntity()
      ..id = id
      ..filePath = path
      ..mediaStoreUri = path.startsWith('content://') ? path : null
      ..folderUri = folderUri
      ..title = 'Song $id'
      ..artist = 'Artist'
      ..album = 'Album'
      ..dateAdded = DateTime(2025)
      ..lastModified = DateTime.fromMillisecondsSinceEpoch(_timestamp)
      ..fileSize = _size
      ..fileType = 'FLAC'
      ..durationMs = 60000
      ..sampleRate = 96000
      ..bitDepth = 24
      ..metadataComplete = true
      ..metadataVersion = kCurrentTrackMetadataVersion;

class _Songs implements SongRepository {
  _Songs(List<SongEntity> songs)
    : rows = {for (final song in songs) song.id: song};

  final Map<int, SongEntity> rows;
  final List<int> deleted = [];
  var _nextId = 100;

  @override
  Future<List<SongEntity>> getSongEntitiesByFolder(String folderUri) async =>
      rows.values.where((song) => song.folderUri == folderUri).toList();

  @override
  Future<List<SongEntity>> getSongEntitiesByFilePaths(
    Iterable<String> filePaths,
  ) async {
    final paths = filePaths.toSet();
    return rows.values.where((song) => paths.contains(song.filePath)).toList();
  }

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
  Future<List<SongEntity>> getAllSongEntities() async => rows.values.toList();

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
  }

  @override
  Future<void> deleteSongsByIds(List<int> ids) async {
    deleted.addAll(ids);
    rows.removeWhere((id, _) => ids.contains(id));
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
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Playlists implements PlaylistService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PermissionService implements PermissionService {
  _PermissionService({this.granted = true});

  final bool granted;

  @override
  Future<bool> hasStoragePermission() async => granted;

  @override
  Future<int> getAndroidSdkInt() async => 34;

  @override
  Future<bool> requestStoragePermission({required int sdkInt}) async => granted;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final recordedStarts = <List<String>>[];

  setUp(() {
    recordedStarts.clear();
    SharedPreferences.setMockInitialValues({
      kAutomaticDiscoveryEnabledKey: true,
      kAutomaticExcludeSystemKey: true,
      kAutomaticExcludedPathsKey: ['/storage/emulated/0/Private'],
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(_storage, null);
    messenger.setMockMethodCallHandler(_permissions, null);
  });

  void mockPermissions({bool granted = true}) {
    messenger.setMockMethodCallHandler(_permissions, (call) async {
      if (call.method == 'checkPermissionStatus') {
        return granted
            ? PermissionStatus.granted.index
            : PermissionStatus.denied.index;
      }
      if (call.method == 'requestPermissions') {
        final values = (call.arguments as List).cast<int>();
        return {
          for (final value in values)
            value: granted
                ? PermissionStatus.granted.index
                : PermissionStatus.denied.index,
        };
      }
      return null;
    });
  }

  void useStorage({
    required List<Map<String, Object?>> files,
    bool complete = true,
    bool rootAccessible = true,
    bool throwOnStart = false,
  }) {
    final sessions = <String, int>{};
    final nextPageCalls = <String>[];
    var started = 0;

    messenger.setMockMethodCallHandler(_storage, (call) async {
      switch (call.method) {
        case 'getAndroidSdkInt':
          return 34;
        case 'resolveStorageInfo':
          final arguments = call.arguments as Map;
          final uri = arguments['uri'] as String?;
          if (uri == _manualUri) {
            return {
              'sdkInt': 34,
              'fsPath': '/storage/emulated/0/Manual',
              'state': 'mounted',
              'isRemovable': false,
              'allFilesAccess': false,
            };
          }
          return {
            'sdkInt': 34,
            'fsPath': null,
            'state': 'unknown',
            'isRemovable': false,
            'allFilesAccess': false,
          };
        case 'startMediaStoreAudioScan':
          if (throwOnStart) {
            throw PlatformException(code: 'MEDIASTORE_ERROR');
          }
          final arguments = call.arguments as Map;
          final folderPaths = ((arguments['folderPaths'] as List?) ?? const [])
              .cast<String>();
          recordedStarts.add(folderPaths);
          final id = 'media-${started++}';
          sessions[id] = 0;
          return id;
        case 'nextMediaStoreAudioPage':
          final arguments = call.arguments as Map;
          final id = arguments['sessionId'] as String? ?? '';
          nextPageCalls.add(id);
          final offset = sessions[id] ?? 0;
          final limit = arguments['limit'] as int? ?? 500;
          final end = (offset + limit).clamp(0, files.length);
          sessions[id] = end;
          return {
            'files': files.sublist(offset, end),
            'done': end >= files.length,
            'complete': complete,
            'rootAccessible': rootAccessible,
          };
        case 'closeMediaStoreAudioScan':
          return true;
        case 'fetchAudioMetadata':
          return <Map<String, Object?>>[];
        case 'queryMediaStoreNonAudio':
          fail('Automatic discovery must not query global non-audio files');
        default:
          throw UnimplementedError(call.method);
      }
    });
  }

  LibraryScannerService scanner(
    _Songs songs, {
    List<FolderEntity> folders = const [],
    int discoveryPageSize = 500,
    bool permissionGranted = true,
  }) => LibraryScannerService(
    songRepository: songs,
    folderRepository: _Folders(folders),
    playlistService: _Playlists(),
    permissionService: _PermissionService(granted: permissionGranted),
    isAndroid: true,
    discoveryPageSize: discoveryPageSize,
  );

  test(
    'automatic discovery scans global MediaStore and filters system folders',
    () async {
      mockPermissions();
      final manualPath = '/storage/emulated/0/Manual/manual.flac';
      final ringPath = '/storage/emulated/0/Ringtones/oldring.mp3';
      final songPath = '/storage/emulated/0/Music/Album/song.flac';
      final privatePath = '/storage/emulated/0/Private/secret.flac';
      final missingAutoPath = '/storage/emulated/0/Music/old.flac';
      final missingManualPath = '/storage/emulated/0/Manual/keep.flac';
      final missingRemovablePath = '/storage/1234-5678/Music/sd.flac';
      useStorage(
        files: [
          _indexedTrack(songPath, 1),
          _indexedTrack(ringPath, 2),
          _indexedTrack(privatePath, 3),
          _indexedTrack(manualPath, 4),
        ],
      );
      final manualFolder = FolderEntity()
        ..uri = _manualUri
        ..displayName = 'Manual'
        ..dateAdded = DateTime(2025);
      final songs = _Songs([
        _song(5, ringPath, folderUri: kAutomaticLibraryFolderUri),
        _song(6, manualPath, folderUri: _manualUri),
        _song(7, missingAutoPath, folderUri: kAutomaticLibraryFolderUri),
        _song(8, missingManualPath, folderUri: _manualUri),
        _song(9, missingRemovablePath, folderUri: kAutomaticLibraryFolderUri),
      ]);
      final service = scanner(songs, folders: [manualFolder]);

      final progress = await service.scanAutomaticLibrary().toList();
      await service.awaitArtworkBackfill(kAutomaticLibraryFolderUri);

      expect(progress.last.isComplete, isTrue);
      expect(progress.last.scanEngine, 'MediaStore');
      // The shared global audio session is the only one this direct scan starts.
      // Manual roots are skipped even when they are returned by MediaStore.
      expect(songs.rows.containsKey(5), isFalse, reason: 'excluded system row');
      expect(songs.rows.containsKey(6), isTrue, reason: 'manual row retained');
      expect(songs.rows[6]!.folderUri, _manualUri);
      expect(
        songs.rows.containsKey(7),
        isFalse,
        reason: 'missing auto row pruned',
      );
      expect(
        songs.rows.containsKey(8),
        isTrue,
        reason: 'manual row not pruned',
      );
      expect(
        songs.rows.containsKey(9),
        isTrue,
        reason: 'unmounted removable volume rows are not pruned',
      );
      final autoRows = songs.rows.values
          .where((song) => song.folderUri == kAutomaticLibraryFolderUri)
          .toList();
      expect(
        autoRows.map((song) => song.filePath),
        containsAll([songPath, missingRemovablePath]),
      );
      expect(
        autoRows
            .singleWhere((song) => song.filePath == songPath)
            .relativeFolderPath,
        'Music/Album',
      );
      expect(songs.deleted, containsAll([5, 7]));
      expect(recordedStarts, [isEmpty]);
    },
  );

  test(
    'scanAllFolders includes automatic source with no manual folders',
    () async {
      mockPermissions(granted: false);
      var started = 0;
      messenger.setMockMethodCallHandler(_storage, (call) async {
        if (call.method == 'getAndroidSdkInt') return 34;
        if (call.method == 'startMediaStoreAudioScan') {
          started++;
          return 'should-not-start';
        }
        return null;
      });
      final songs = _Songs([
        _song(
          1,
          '/storage/emulated/0/Music/a.flac',
          folderUri: kAutomaticLibraryFolderUri,
        ),
      ]);
      final service = scanner(songs, permissionGranted: false);
      final progress = await service.scanAllFolders().toList();
      expect(progress.last.isComplete, isTrue);
      expect(progress.last.unavailable, isTrue);
      expect(started, 0);
      expect(songs.rows.containsKey(1), isTrue);
      expect(songs.deleted, isEmpty);
    },
  );

  test('revoked permission retains automatic rows without scanning', () async {
    mockPermissions(granted: false);
    var started = 0;
    messenger.setMockMethodCallHandler(_storage, (call) async {
      if (call.method == 'getAndroidSdkInt') return 34;
      if (call.method == 'startMediaStoreAudioScan') {
        started++;
        return 'should-not-start';
      }
      return null;
    });
    final songs = _Songs([
      _song(
        1,
        '/storage/emulated/0/Music/a.flac',
        folderUri: kAutomaticLibraryFolderUri,
      ),
    ]);
    final service = scanner(songs, permissionGranted: false);
    final result = await service.scanAutomaticLibrary().last;
    expect(started, 0);
    expect(result.unavailable, isTrue);
    expect(result.primaryIssue?.kind, ScanIssueKind.permission);
    expect(songs.rows.containsKey(1), isTrue);
    expect(songs.deleted, isEmpty);
  });

  test('incomplete automatic discovery never prunes existing rows', () async {
    mockPermissions();
    useStorage(
      files: [_indexedTrack('/storage/emulated/0/Music/a.flac', 1)],
      complete: false,
    );
    final songs = _Songs([
      _song(
        2,
        '/storage/emulated/0/Music/missing.flac',
        folderUri: kAutomaticLibraryFolderUri,
      ),
    ]);
    final service = scanner(songs);
    await service.scanAutomaticLibrary().last;
    await service.awaitArtworkBackfill(kAutomaticLibraryFolderUri);
    expect(songs.rows.containsKey(2), isTrue);
    expect(songs.deleted, isEmpty);
  });

  test('excluded folders and system-sound toggle are configurable', () {
    const base = LibraryScanPreferences();
    expect(
      isAutomaticDiscoveryPathExcluded(
        '/storage/emulated/0/Ringtones/a.mp3',
        base,
      ),
      isTrue,
    );
    expect(
      isAutomaticDiscoveryPathExcluded('/storage/emulated/0/Music/a.mp3', base),
      isFalse,
    );
    expect(
      isAutomaticDiscoveryPathExcluded(
        '/storage/emulated/0/Music/a.mp3',
        base.copyWith(
          automaticDiscoveryExcludedPaths: ['/storage/emulated/0/Music'],
        ),
      ),
      isTrue,
    );
    expect(
      isAutomaticDiscoveryPathExcluded(
        '/storage/emulated/0/Ringtones/a.mp3',
        base.copyWith(automaticDiscoveryExcludeSystemAudio: false),
      ),
      isFalse,
    );
    expect(
      LibraryScannerService.relativeFolderPathForAutomaticDiscovery(
        '/storage/emulated/0/Music/Album/a.flac',
      ),
      'Music/Album',
    );
    expect(
      LibraryScannerService.relativeFolderPathForAutomaticDiscovery(
        '/storage/1234-5678/Music/a.flac',
      ),
      'Music',
    );
    expect(
      LibraryScannerService.isAutomaticPrunablePath(
        '/storage/emulated/0/Music/a.flac',
      ),
      isTrue,
    );
    expect(
      LibraryScannerService.isAutomaticPrunablePath(
        '/storage/1234-5678/Music/a.flac',
      ),
      isFalse,
    );
  });
}
