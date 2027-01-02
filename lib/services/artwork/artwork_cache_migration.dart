import 'dart:io';

import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/entities/artist_entity.dart';
import '../../data/entities/song_entity.dart';
import '../../data/repositories/artist_repository.dart';
import '../../data/repositories/song_repository.dart';
import 'artwork_disk_store.dart';

class ArtworkMigrationResult {
  const ArtworkMigrationResult({
    required this.migratedSongRows,
    required this.migratedArtistRows,
    required this.deletedLegacyFiles,
    required this.deletedLegacyBytes,
    required this.skippedFiles,
    required this.hadTransientError,
    required this.alreadyDone,
    this.replacements = const {},
  });

  final int migratedSongRows;
  final int migratedArtistRows;
  final int deletedLegacyFiles;
  final int deletedLegacyBytes;
  final int skippedFiles;
  final bool hadTransientError;
  final bool alreadyDone;
  final Map<String, String> replacements;

  int get migratedRows => migratedSongRows + migratedArtistRows;
}

/// Rewrites v3 source-keyed cache filenames into v4 content-addressed names.
/// Verification uses the image digest embedded in the v3 filename; audio is
/// never re-extracted. Each row group is updated atomically by id (CUE tracks
/// share a filePath), legacy files are deleted only after references are
/// rechecked, and the pass is safe to interrupt and resume.
class ArtworkCacheMigration {
  ArtworkCacheMigration({
    required ArtworkDiskStore store,
    required SongRepository songRepository,
    required ArtistRepository artistRepository,
    bool Function(String path)? isProtected,
    SharedPreferences? preferences,
  }) : _store = store,
       _songRepository = songRepository,
       _artistRepository = artistRepository,
       _isProtected = isProtected,
       _preferences = preferences;

  static const String completedKey = 'artwork_v4_migration_complete_v1';

  final ArtworkDiskStore _store;
  final SongRepository _songRepository;
  final ArtistRepository _artistRepository;
  final bool Function(String path)? _isProtected;
  SharedPreferences? _preferences;

  Future<ArtworkMigrationResult> run({bool force = false}) async {
    final generation = _store.clearGeneration;
    bool wasCleared() => generation != _store.clearGeneration;
    final prefs = _preferences ?? await SharedPreferences.getInstance();
    _preferences = prefs;
    if (!force && (prefs.getBool(completedKey) ?? false)) {
      return const ArtworkMigrationResult(
        migratedSongRows: 0,
        migratedArtistRows: 0,
        deletedLegacyFiles: 0,
        deletedLegacyBytes: 0,
        skippedFiles: 0,
        hadTransientError: false,
        alreadyDone: true,
      );
    }

    final isar = _songRepository.isar;
    var migratedSongs = 0;
    var migratedArtists = 0;
    var hadTransientError = false;
    final skippedPaths = <String>{};
    final replacements = <String, String>{};

    // Cache verified legacy path -> canonical v4 path. Source images are read
    // once even when thousands of tracks point at the same legacy file.
    final converted = <String, String?>{};

    Future<String?> convert(String legacyPath) async {
      if (wasCleared()) return null;
      if (converted.containsKey(legacyPath)) return converted[legacyPath];
      final key = ArtworkDiskStore.parseV3Key(legacyPath);
      if (key == null) {
        skippedPaths.add(legacyPath);
        return converted[legacyPath] = null;
      }
      final file = File(legacyPath);
      try {
        final dir = await _store.ensureDirectory();
        if (legacyPath !=
                '${dir.path}/${ArtworkDiskStore.nameOf(legacyPath)}' ||
            !await file.exists()) {
          skippedPaths.add(legacyPath);
          return converted[legacyPath] = null;
        }
        final bytes = await file.readAsBytes();
        if (ArtworkDiskStore.md5Hex(bytes) != key.digest) {
          // A damaged file must not poison the canonical digest path.
          skippedPaths.add(legacyPath);
          return converted[legacyPath] = null;
        }
        final v4 = await _store.store(
          bytes,
          digest: key.digest,
          expectedGeneration: generation,
        );
        return converted[legacyPath] = v4;
      } catch (_) {
        hadTransientError = true;
        return null;
      }
    }

    try {
      final songRows = await isar.songEntitys
          .filter()
          .albumArtPathContains(ArtworkDiskStore.v3Prefix)
          .findAll();
      final songsByPath = <String, List<int>>{};
      for (final row in songRows) {
        songsByPath.putIfAbsent(row.albumArtPath!, () => []).add(row.id);
      }
      for (final entry in songsByPath.entries) {
        if (wasCleared()) break;
        final oldPath = entry.key;
        final v4Path = await convert(oldPath);
        if (v4Path == null || wasCleared()) continue;
        final key = ArtworkDiskStore.parseV3Key(oldPath)!;
        final ids = entry.value;
        final previousMigrated = migratedSongs;
        await isar.writeTxn(() async {
          for (final id in ids) {
            final row = await isar.songEntitys.get(id);
            if (wasCleared()) break;
            if (row == null || row.albumArtPath != oldPath) continue;
            row.albumArtPath = v4Path;
            row.artworkSourceKind = key.kind;
            row.artworkSourceFingerprint = key.fingerprint;
            await isar.songEntitys.put(row);
            migratedSongs++;
          }
        });
        if (migratedSongs > previousMigrated) replacements[oldPath] = v4Path;
      }

      final artistRows = await _artistRepository.isar.artistEntitys
          .filter()
          .artPathContains(ArtworkDiskStore.v3Prefix)
          .findAll();
      final artistsByPath = <String, List<int>>{};
      for (final row in artistRows) {
        artistsByPath.putIfAbsent(row.artPath!, () => []).add(row.id);
      }
      for (final entry in artistsByPath.entries) {
        if (wasCleared()) break;
        final oldPath = entry.key;
        final v4Path = await convert(oldPath);
        if (v4Path == null || wasCleared()) continue;
        final ids = entry.value;
        await isar.writeTxn(() async {
          for (final id in ids) {
            final row = await isar.artistEntitys.get(id);
            if (wasCleared()) break;
            if (row == null || row.artPath != oldPath) continue;
            row.artPath = v4Path;
            await isar.artistEntitys.put(row);
            migratedArtists++;
          }
        });
      }
    } catch (_) {
      hadTransientError = true;
    }

    var deletedFiles = 0;
    var deletedBytes = 0;
    try {
      final referenced = await _referencedPaths();
      final dir = await _store.ensureDirectory();
      await for (final entity in dir.list(followLinks: false)) {
        if (wasCleared()) break;
        if (entity is! File) continue;
        final name = ArtworkDiskStore.nameOf(entity.path);
        if (!name.startsWith(ArtworkDiskStore.v3Prefix)) continue;
        if (referenced.contains(entity.path)) continue;
        try {
          final length = await _store.deleteManagedPath(
            entity.path,
            expectedGeneration: generation,
            canDelete: () => !(_isProtected?.call(entity.path) ?? false),
          );
          if (length != null) {
            deletedFiles++;
            deletedBytes += length;
          }
        } catch (_) {
          hadTransientError = true;
        }
      }
    } catch (_) {
      hadTransientError = true;
    }

    hadTransientError = hadTransientError || wasCleared();
    if (!hadTransientError) {
      hadTransientError = !await prefs.setBool(completedKey, true);
    }
    return ArtworkMigrationResult(
      migratedSongRows: migratedSongs,
      migratedArtistRows: migratedArtists,
      deletedLegacyFiles: deletedFiles,
      deletedLegacyBytes: deletedBytes,
      skippedFiles: skippedPaths.length,
      hadTransientError: hadTransientError,
      alreadyDone: false,
      replacements: replacements,
    );
  }

  Future<Set<String>> _referencedPaths() async {
    final referenced = await _songRepository.getReferencedAlbumArtPaths();
    referenced.addAll(await _artistRepository.getReferencedArtPaths());
    return referenced;
  }
}
