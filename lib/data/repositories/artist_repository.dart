import 'package:isar_community/isar.dart';

import '../database.dart';

/// Repository for cached per-artist metadata.
class ArtistRepository {
  final Isar _isar;

  ArtistRepository({Isar? isar}) : _isar = isar ?? Database.instance;

  Isar get isar => _isar;

  /// Look up an artist record by name (case-insensitive).
  Future<ArtistEntity?> getByName(String name) async {
    if (name.isEmpty) return null;
    return _isar.artistEntitys
        .filter()
        .nameEqualTo(name, caseSensitive: false)
        .findFirst();
  }

  /// Set or clear the cached art path for an artist.
  ///
  /// [source] and [checkedAt] are only written when provided, so callers that
  /// only refresh the path do not erase provenance.
  Future<void> setArt(
    String name,
    String? artPath, {
    String? source,
    DateTime? checkedAt,
  }) async {
    await _setArt(name, artPath, source: source, checkedAt: checkedAt);
  }

  Future<bool> setArtIfUnchanged(
    String name,
    String? artPath, {
    required ArtistEntity? expected,
    required bool Function() isCurrent,
    required DateTime checkedAt,
    String? source,
    String? audioSourcePath,
  }) => _setArt(
    name,
    artPath,
    source: source,
    checkedAt: checkedAt,
    audioSourcePath: audioSourcePath,
    canSave: (current) =>
        isCurrent() &&
        current?.id == expected?.id &&
        current?.artPath == expected?.artPath &&
        current?.artSource == expected?.artSource &&
        current?.artCheckedAt == expected?.artCheckedAt &&
        current?.artworkAudioSourcePath == expected?.artworkAudioSourcePath,
  );

  Future<bool> _setArt(
    String name,
    String? artPath, {
    String? source,
    DateTime? checkedAt,
    String? audioSourcePath,
    bool Function(ArtistEntity?)? canSave,
  }) {
    if (name.isEmpty) return Future.value(false);
    return _isar.writeTxn(() async {
      final existing = await getByName(name);
      if (canSave != null && !canSave(existing)) return false;
      final entity = existing ?? (ArtistEntity()..name = name);
      final pathChanged = entity.artPath != artPath;
      final nextSource = source ?? (artPath == null ? null : entity.artSource);
      final nextAudioPath = nextSource != ArtistArtSource.embeddedArtist
          ? null
          : audioSourcePath ??
                (pathChanged ? null : entity.artworkAudioSourcePath);
      final nextCheckedAt = checkedAt ?? entity.artCheckedAt;
      if (existing != null &&
          !pathChanged &&
          entity.artSource == nextSource &&
          entity.artworkAudioSourcePath == nextAudioPath &&
          entity.artCheckedAt == nextCheckedAt) {
        return true;
      }
      entity
        ..artPath = artPath
        ..artSource = nextSource
        ..artCheckedAt = nextCheckedAt
        ..artworkAudioSourcePath = nextAudioPath;
      await _isar.artistEntitys.put(entity);
      return true;
    });
  }

  Future<List<ArtistEntity>> findEmbeddedArtistsByArtPath(String artPath) =>
      _isar.artistEntitys
          .filter()
          .artPathEqualTo(artPath)
          .artSourceEqualTo(ArtistArtSource.embeddedArtist)
          .findAll();

  /// Artwork paths still referenced by artist records. The artwork cache uses
  /// this so embedded portraits are not pruned as unreferenced files.
  Future<Set<String>> getReferencedArtPaths() async {
    final paths = await _isar.artistEntitys.where().artPathProperty().findAll();
    return paths.whereType<String>().where((path) => path.isNotEmpty).toSet();
  }

  Future<void> clearArt(String name) async {
    if (name.isEmpty) return;
    await _isar.writeTxn(() async {
      final existing = await _isar.artistEntitys
          .filter()
          .nameEqualTo(name, caseSensitive: false)
          .findFirst();
      if (existing == null) return;
      existing.artPath = null;
      existing.artSource = null;
      existing.artCheckedAt = null;
      existing.artworkAudioSourcePath = null;
      await _isar.artistEntitys.put(existing);
    });
  }
}
