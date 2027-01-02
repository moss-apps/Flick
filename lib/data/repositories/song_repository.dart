import 'package:isar_community/isar.dart';

import '../../core/utils/artwork_path_utils.dart';
import '../../core/utils/audio_metadata_utils.dart';
import '../../core/utils/string_sort_utils.dart';
import '../../services/artist_name_parser.dart';
import '../database.dart';
import '../../services/offline_download_repository.dart';
import '../../models/library_source.dart';
import '../../models/song.dart';
import '../../models/album_completeness.dart';
import 'package:flick/l10n/l10n.dart';

class AlbumGroup {
  final String key;
  final String albumName;
  final String albumArtist;
  final List<Song> songs;

  /// First positive track year in canonical album order, when available.
  final int? releaseYear;

  /// Source identity for source-aware grouping (null for local/legacy tests).
  final String? sourceType;
  final int? remoteServerId;

  const AlbumGroup({
    required this.key,
    required this.albumName,
    required this.albumArtist,
    required this.songs,
    this.releaseYear,
    this.sourceType,
    this.remoteServerId,
  });

  bool get isNetworkSource => sourceType != null || remoteServerId != null;

  String get sourceIdentity =>
      remoteServerId != null ? 'server:$remoteServerId' : 'local';

  /// Newest first; unknown years last; ties stay stable by name and artist.
  static int compareByReleaseYear(AlbumGroup a, AlbumGroup b) {
    final yearA = a.releaseYear;
    final yearB = b.releaseYear;
    final hasYearA = yearA != null && yearA > 0;
    final hasYearB = yearB != null && yearB > 0;
    if (hasYearA != hasYearB) return hasYearA ? -1 : 1;
    if (hasYearA) {
      final yearCompare = yearB!.compareTo(yearA);
      if (yearCompare != 0) return yearCompare;
    }
    final albumCompare = compareCaseInsensitive(a.albumName, b.albumName);
    if (albumCompare != 0) return albumCompare;
    return compareCaseInsensitive(a.albumArtist, b.albumArtist);
  }
}

/// A source-aware artist group. Two servers with the same artist name remain
/// separate identities in All music.
class ArtistGroup {
  const ArtistGroup({
    required this.key,
    required this.name,
    required this.songs,
    this.sourceType,
    this.remoteServerId,
  });

  final String key;
  final String name;
  final List<Song> songs;
  final String? sourceType;
  final int? remoteServerId;

  bool get isNetworkSource => sourceType != null || remoteServerId != null;

  String get sourceIdentity =>
      remoteServerId != null ? 'server:$remoteServerId' : 'local';
}

/// Source-aware genre group.
class GenreGroup {
  const GenreGroup({required this.name, required this.songs});
  final String name;
  final List<Song> songs;
}

/// Repository for song CRUD operations.
class SongRepository {
  final Isar _isar;

  SongRepository({Isar? isar}) : _isar = isar ?? Database.instance;

  Isar get isar => _isar;

  Future<Song?> getSongById(String id) async {
    final entityId = int.tryParse(id);
    if (entityId == null) return null;
    final entity = await _isar.songEntitys.get(entityId);
    return entity == null ? null : _entityToSong(entity);
  }

  /// Resolve explicit playlist/queue membership, including hidden songs.
  Future<Map<String, Song>> getSongsByIds(Iterable<String> ids) async {
    final parsed = {for (final id in ids) ?int.tryParse(id)};
    final entities = await _isar.songEntitys.getAll(parsed.toList());
    return {
      for (final entity in entities)
        if (entity != null) entity.id.toString(): _entityToSong(entity),
    };
  }

  /// Ensure playlist references are playable without adding them to inventory
  /// or overwriting songs and metadata already in the library.
  Future<Map<String, String>> ensureNetworkPlaylistSongs(
    Iterable<SongEntity> songs,
  ) async {
    return _isar.writeTxn(() async {
      final ids = <String, String>{};
      for (final song in songs) {
        final remoteId = song.remoteId!;
        if (ids.containsKey(remoteId)) continue;
        final existing = await _isar.songEntitys.getByFilePathStartOffsetMs(
          song.filePath,
          song.startOffsetMs,
        );
        if (existing != null) {
          ids[remoteId] = existing.id.toString();
        } else {
          song.hiddenBySourceScope = true;
          ids[remoteId] = (await _isar.songEntitys.put(song)).toString();
        }
      }
      return ids;
    });
  }

  /// Get all visible songs ordered by title. Rows hidden by a selective
  /// server scope stay in the database and remain resolvable by id for queues
  /// and playlists, but never leak into normal library queries.
  Future<List<Song>> getAllSongs({bool includeHidden = false}) async {
    // Scope visibility is applied in Dart rather than with an Isar filter on
    // the bool: Isar does not backfill newly added bool properties for legacy
    // rows, so a filter can omit songs that existed before an upgrade.
    final entities = await _isar.songEntitys.where().sortByTitle().findAll();
    final songs = entities
        .where((entity) => includeHidden || !entity.hiddenBySourceScope)
        .map(_entityToSong)
        .toList();
    songs.sort((a, b) => compareCaseInsensitive(a.title, b.title));
    return songs;
  }

  /// Visible songs for a library source selection.
  Future<List<Song>> getSongsForSource(LibrarySource source) async {
    switch (source) {
      case AllMusic():
        return getAllSongs();
      case OnDevice():
        final entities = await _isar.songEntitys
            .filter()
            .sourceTypeIsNull()
            .sortByTitle()
            .findAll();
        final songs = entities
            .where((entity) => !entity.hiddenBySourceScope)
            .map(_entityToSong)
            .toList();
        songs.sort((a, b) => compareCaseInsensitive(a.title, b.title));
        return songs;
      case ServerSource(:final serverId):
        final entities = await _isar.songEntitys
            .where()
            .remoteServerIdEqualTo(serverId)
            .sortByTitle()
            .findAll();
        final songs = entities
            .where((entity) => !entity.hiddenBySourceScope)
            .map(_entityToSong)
            .toList();
        songs.sort((a, b) => compareCaseInsensitive(a.title, b.title));
        return songs;
      case Downloaded():
        return OfflineDownloadRepository(isar: _isar).downloadedSongs();
    }
  }

  /// Get songs by folder URI.
  Future<List<Song>> getSongsByFolder(String folderUri) async {
    final entities = await _isar.songEntitys
        .where()
        .folderUriEqualTo(folderUri)
        .sortByTitle()
        .findAll();
    final songs = entities.map(_entityToSong).toList();
    songs.sort((a, b) => compareCaseInsensitive(a.title, b.title));
    return songs;
  }

  /// Get song entities by folder URI (internal use for scanning).
  Future<List<SongEntity>> getSongEntitiesByFolder(String folderUri) async {
    return await _isar.songEntitys
        .where()
        .folderUriEqualTo(folderUri)
        .findAll();
  }

  static const int _compositeLookupChunkSize = 500;

  /// Look up persisted rows for raw (unsplit) tracks by exact composite key.
  ///
  /// Queries are chunked so a metadata pass over thousands of URIs does not
  /// issue one native lookup per track or hold an unbounded index-value list.
  Future<List<SongEntity>> getRawSongEntitiesByFilePaths(
    Iterable<String> filePaths,
  ) async {
    final uniquePaths = filePaths
        .where((path) => path.isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (uniquePaths.isEmpty) return const [];

    final results = <SongEntity>[];
    for (
      var start = 0;
      start < uniquePaths.length;
      start += _compositeLookupChunkSize
    ) {
      final end = (start + _compositeLookupChunkSize).clamp(
        0,
        uniquePaths.length,
      );
      final chunk = uniquePaths.sublist(start, end);
      final matches = await _isar.songEntitys.getAllByFilePathStartOffsetMs(
        chunk,
        List<int?>.filled(chunk.length, null),
      );
      for (final match in matches) {
        if (match != null) results.add(match);
      }
    }
    return results;
  }

  /// Get every row (including CUE offsets) sharing one of [filePaths].
  Future<List<SongEntity>> getSongEntitiesByFilePaths(
    Iterable<String> filePaths,
  ) async {
    final uniquePaths = filePaths
        .where((path) => path.isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (uniquePaths.isEmpty) return const [];

    final results = <SongEntity>[];
    for (final path in uniquePaths) {
      final matches = await _isar.songEntitys
          .where()
          .filePathEqualToAnyStartOffsetMs(path)
          .findAll();
      results.addAll(matches);
    }
    return results;
  }

  /// Search visible songs by title, artist, album, albumArtist or genre.
  Future<List<Song>> searchSongs(
    String query, {
    LibrarySource source = const AllMusic(),
  }) async {
    final lowerQuery = query.toLowerCase();
    final entities = await _isar.songEntitys
        .filter()
        .titleContains(lowerQuery, caseSensitive: false)
        .or()
        .artistContains(lowerQuery, caseSensitive: false)
        .or()
        .nativeArtistsElementContains(lowerQuery, caseSensitive: false)
        .or()
        .albumContains(lowerQuery, caseSensitive: false)
        .or()
        .albumArtistContains(lowerQuery, caseSensitive: false)
        .or()
        .genreContains(lowerQuery, caseSensitive: false)
        .sortByTitle()
        .findAll();
    var results = entities
        .map(_entityToSong)
        .where(
          (song) =>
              !song.hiddenBySourceScope && _songMatchesSource(song, source),
        )
        .toList();
    // Year is numeric – include songs where the year string contains the query.
    if (lowerQuery.isNotEmpty && RegExp(r'\d').hasMatch(lowerQuery)) {
      final all = await getSongsForSource(source);
      final yearMatches = all.where((s) {
        final y = s.year;
        if (y == null) return false;
        return y.toString().contains(lowerQuery);
      }).toList();
      final seen = results.map((s) => s.id).toSet();
      for (final s in yearMatches) {
        if (!seen.contains(s.id)) results.add(s);
      }
      results.sort((a, b) => compareCaseInsensitive(a.title, b.title));
    }
    // Folder name matches are handled via GlobalSearchResults; kept minimal here.
    return results;
  }

  /// Get song count.
  Future<int> getSongCount() async {
    return await _isar.songEntitys.count();
  }

  /// Get a paginated slice of songs ordered by most recently added.
  /// Backed by the indexed `dateAdded` field (efficient DB-level sort).
  Future<List<Song>> getRecentlyAddedSongs({
    int offset = 0,
    int limit = 50,
  }) async {
    final entities = await _isar.songEntitys
        .where()
        .sortByDateAddedDesc()
        .offset(offset)
        .limit(limit)
        .findAll();
    return entities.map(_entityToSong).toList();
  }

  /// Add or update a song. Matches on composite key (filePath, startOffsetMs).
  Future<void> upsertSong(SongEntity entity) async {
    await _isar.writeTxn(() async {
      final existing = await _isar.songEntitys.getByFilePathStartOffsetMs(
        entity.filePath,
        entity.startOffsetMs,
      );

      if (existing != null) {
        entity.id = existing.id;
      }

      await _isar.songEntitys.put(entity);
    });
  }

  List<SongEntity> _dedupeByCompositeKey(List<SongEntity> entities) {
    final byKey = <(String, int?), SongEntity>{};
    for (final entity in entities) {
      byKey[(entity.filePath, entity.startOffsetMs)] = entity;
    }
    return byKey.values.toList(growable: false);
  }

  Future<Map<(String, int?), SongEntity>> _findExistingByCompositeKey(
    List<SongEntity> entities,
  ) async {
    final existingByKey = <(String, int?), SongEntity>{};
    for (
      var start = 0;
      start < entities.length;
      start += _compositeLookupChunkSize
    ) {
      final end = (start + _compositeLookupChunkSize).clamp(0, entities.length);
      final chunk = entities.sublist(start, end);
      final matches = await _isar.songEntitys.getAllByFilePathStartOffsetMs(
        [for (final entity in chunk) entity.filePath],
        [for (final entity in chunk) entity.startOffsetMs],
      );
      for (var i = 0; i < chunk.length; i++) {
        final existing = matches[i];
        if (existing != null) {
          existingByKey[(chunk[i].filePath, chunk[i].startOffsetMs)] = existing;
        }
      }
    }
    return existingByKey;
  }

  /// Add multiple songs in a batch.
  Future<void> upsertSongs(List<SongEntity> entities) =>
      _upsertSongs(entities, fromLocalScan: false);

  /// Save scan or metadata results without replaying older artwork pointers
  /// over artwork changes made while metadata was being read.
  Future<void> upsertScannedSongs(List<SongEntity> entities) =>
      _upsertSongs(entities, fromLocalScan: true);

  Future<void> _upsertSongs(
    List<SongEntity> entities, {
    required bool fromLocalScan,
  }) async {
    if (entities.isEmpty) return;
    final unique = _dedupeByCompositeKey(entities);

    await _isar.writeTxn(() async {
      final existingByKey = await _findExistingByCompositeKey(unique);
      final toPut = <SongEntity>[];
      for (final entity in unique) {
        final existing = existingByKey[(entity.filePath, entity.startOffsetMs)];
        if (existing != null) {
          final sameNetworkSource =
              existing.sourceType != null &&
              entity.sourceType != null &&
              existing.sourceType == entity.sourceType &&
              existing.remoteServerId == entity.remoteServerId &&
              existing.remoteId == entity.remoteId;
          if (sameNetworkSource) {
            final contentChanged =
                existing.fileSize != null &&
                entity.fileSize != null &&
                existing.fileSize != entity.fileSize;
            final merged = mergeNetworkListing(
              entity,
              existing,
              contentChanged: contentChanged,
            );
            merged.id = existing.id;
            toPut.add(merged);
            continue;
          }
          if (fromLocalScan &&
              existing.sourceType == null &&
              entity.sourceType == null) {
            _carryLatestArtwork(existing, entity);
          }
          entity.id = existing.id;
        }
        toPut.add(entity);
      }
      await _isar.songEntitys.putAll(toPut);
    });
  }

  void _carryLatestArtwork(SongEntity existing, SongEntity scanned) {
    final carry = canCarryArtworkPointer(
      albumArtPath: existing.albumArtPath,
      existingLastModified: existing.lastModified,
      existingFileSize: existing.fileSize,
      lastModified: scanned.lastModified,
      fileSize: scanned.fileSize,
    );
    scanned
      ..albumArtPath = carry ? existing.albumArtPath : null
      ..artworkSourceKind = carry ? existing.artworkSourceKind : null
      ..artworkSourceFingerprint = carry
          ? existing.artworkSourceFingerprint
          : null;
  }

  /// Atomically replaces a raw audio row with its CUE-derived track rows.
  ///
  /// Keeping the delete and inserts in one write transaction prevents process
  /// death between the two operations from losing the album's tracks.
  Future<void> replaceRawSongWithCueTracks(
    Id rawId,
    List<SongEntity> entities,
  ) async {
    final unique = _dedupeByCompositeKey(entities);
    await _isar.writeTxn(() async {
      final raw = unique.isEmpty ? null : await _isar.songEntitys.get(rawId);
      await _isar.songEntitys.delete(rawId);
      if (unique.isEmpty) return;
      final existingByKey = await _findExistingByCompositeKey(unique);
      for (final entity in unique) {
        final existing = existingByKey[(entity.filePath, entity.startOffsetMs)];
        if (existing != null) {
          _carryLatestArtwork(existing, entity);
          entity.id = existing.id;
        } else if (raw != null &&
            raw.filePath == entity.filePath &&
            entity.albumArtPath == null) {
          _carryLatestArtwork(raw, entity);
        }
      }
      await _isar.songEntitys.putAll(unique);
    });
  }

  /// SMB listings have no tags. Keep metadata learned from cached originals,
  /// local edits and stable row identity when refreshing the listing.
  Future<void> upsertSmbSongs(List<SongEntity> entities) async {
    if (entities.isEmpty) return;
    final unique = _dedupeByCompositeKey(entities);
    await _isar.writeTxn(() async {
      final existingByKey = await _findExistingByCompositeKey(unique);
      final merged = <SongEntity>[];
      for (final entity in unique) {
        final existing = existingByKey[(entity.filePath, entity.startOffsetMs)];
        merged.add(mergeSmbListing(entity, existing));
      }
      await _isar.songEntitys.putAll(merged);
    });
  }

  static SongEntity mergeSmbListing(SongEntity listing, SongEntity? existing) =>
      mergeNetworkListing(listing, existing);

  /// Merge a network listing over an existing row while preserving stable
  /// identity, local edits and audio metadata learned from cached bytes.
  ///
  /// [contentChanged] is true when the server confirmed the underlying file
  /// was replaced (size/ETag/revision change). In that case learned audio
  /// fields are invalidated before the new listing is applied.
  static SongEntity mergeNetworkListing(
    SongEntity listing,
    SongEntity? existing, {
    bool contentChanged = false,
    bool preserveRemoteTags = false,
  }) {
    if (existing == null) return listing;
    // Never merge unrelated sources just because a caller supplied a bad key.
    if (existing.sourceType == null ||
        listing.sourceType == null ||
        existing.sourceType != listing.sourceType ||
        existing.remoteServerId != listing.remoteServerId ||
        existing.remoteId != listing.remoteId ||
        existing.filePath != listing.filePath) {
      return listing;
    }

    final changed =
        contentChanged ||
        (existing.fileSize != null &&
            listing.fileSize != null &&
            existing.fileSize != listing.fileSize);

    if (changed ||
        (listing.albumArtPath != null &&
            listing.albumArtPath != existing.albumArtPath)) {
      existing.cachedNetworkArtworkPath = null;
    }

    if (changed) {
      existing
        ..durationMs = null
        ..sampleRate = null
        ..bitDepth = null
        ..bitrate = null
        ..channels = null
        ..replaygainTrackGain = null
        ..replaygainTrackPeak = null
        ..replaygainAlbumGain = null
        ..replaygainAlbumPeak = null
        ..remoteMetadataRevision = null;
    }

    if (!existing.hasLocalEdits && !preserveRemoteTags) {
      existing
        ..title = listing.title
        ..artist = listing.artist
        ..nativeArtists = listing.nativeArtists
        ..album = listing.album
        ..albumArtist = listing.albumArtist
        ..genre = listing.genre
        ..year = listing.year
        ..trackNumber = listing.trackNumber
        ..trackTotal = listing.trackTotal
        ..discNumber = listing.discNumber
        ..discTotal = listing.discTotal;
    }

    // Listing metadata wins when present; learned fields survive when the
    // listing carries no value and the content revision is unchanged.
    existing
      ..durationMs = listing.durationMs ?? existing.durationMs
      ..sampleRate = listing.sampleRate ?? existing.sampleRate
      ..bitDepth = listing.bitDepth ?? existing.bitDepth
      ..bitrate = listing.bitrate ?? existing.bitrate
      ..channels = listing.channels ?? existing.channels
      ..fileSize = listing.fileSize
      ..fileType = listing.fileType
      ..albumArtPath = listing.albumArtPath ?? existing.albumArtPath
      ..lastModified = listing.lastModified
      ..metadataComplete =
          existing.metadataComplete || listing.metadataComplete;

    if (listing.networkResourceUrl != null ||
        listing.networkResourceUrls.isNotEmpty) {
      existing
        ..networkResourceUrl = listing.networkResourceUrl
        ..networkResourceUrls = List<String>.from(listing.networkResourceUrls);
    }

    return existing;
  }

  /// Persist ReplayGain metadata for a path (written by the ReplayGain
  /// scanner, which keeps the DB in sync with the file tags). Applies to
  /// every entity sharing the path (CUE tracks included).
  Future<void> updateReplayGainForPath(
    String filePath, {
    required double? trackGainDb,
    required double? trackPeak,
    required double? albumGainDb,
    required double? albumPeak,
  }) async {
    if (filePath.isEmpty) return;

    await _isar.writeTxn(() async {
      final entities = await _isar.songEntitys
          .where()
          .filePathEqualToAnyStartOffsetMs(filePath)
          .findAll();

      for (final entity in entities) {
        entity
          ..replaygainTrackGain = trackGainDb
          ..replaygainTrackPeak = trackPeak
          ..replaygainAlbumGain = albumGainDb
          ..replaygainAlbumPeak = albumPeak;
      }
      if (entities.isNotEmpty) {
        await _isar.songEntitys.putAll(entities);
      }
    });
  }

  /// Delete a song by ID.
  Future<void> deleteSong(int id) async {
    await _isar.writeTxn(() async {
      await _isar.songEntitys.delete(id);
    });
  }

  /// Delete all songs for a specific folder.
  Future<void> deleteSongsForFolder(String folderUri) async {
    await _isar.writeTxn(() async {
      await _isar.songEntitys.where().folderUriEqualTo(folderUri).deleteAll();
    });
  }

  /// All songs synced from a network server (used by network sync purge).
  Future<List<SongEntity>> getSongsByRemoteServer(int remoteServerId) async {
    return await _isar.songEntitys
        .where()
        .remoteServerIdEqualTo(remoteServerId)
        .findAll();
  }

  Future<SongEntity?> getNetworkSongByRemoteId(
    int remoteServerId,
    String remoteId,
  ) async {
    return _isar.songEntitys
        .filter()
        .remoteServerIdEqualTo(remoteServerId)
        .and()
        .remoteIdEqualTo(remoteId)
        .findFirst();
  }

  /// Apply bounded remote tag enrichment to one NAS row. Text fields never
  /// overwrite local edits; audio properties are filled when the listing had
  /// no values. Returns false if the observation no longer represents the row.
  Future<bool> applyRemoteMetadataEnrichment({
    required int serverId,
    required String remoteId,
    required int? expectedFileSize,
    required int expectedGeneration,
    required String? contentRevision,
    bool Function()? isCancelled,
    String? title,
    String? artist,
    String? album,
    String? albumArtist,
    String? genre,
    int? year,
    int? trackNumber,
    int? discNumber,
    int? sampleRate,
    int? bitDepth,
    int? durationMs,
  }) async {
    return _isar.writeTxn<bool>(() async {
      if (isCancelled?.call() == true) return false;
      final entry = await _isar.networkSyncEntryEntitys.getByServerIdRemoteId(
        serverId,
        remoteId,
      );
      if (entry == null ||
          entry.contentRevision != contentRevision ||
          (contentRevision == null && entry.generation != expectedGeneration)) {
        return false;
      }
      final row = await getNetworkSongByRemoteId(serverId, remoteId);
      if (row == null ||
          row.hiddenBySourceScope ||
          row.fileSize != expectedFileSize) {
        return false;
      }
      var changed = false;
      T? prefer<T>(T? incoming, T? current) {
        if (incoming == null || incoming == current) return current;
        return incoming;
      }

      if (!row.hasLocalEdits) {
        final newTitle = prefer(title, row.title);
        final newArtist = prefer(artist, row.artist);
        final newAlbum = prefer(album, row.album);
        final newAlbumArtist = prefer(albumArtist, row.albumArtist);
        final newGenre = prefer(genre, row.genre);
        final newYear = prefer(year, row.year);
        final newTrack = prefer(trackNumber, row.trackNumber);
        final newDisc = prefer(discNumber, row.discNumber);
        if (newTitle != row.title) changed = true;
        if (newArtist != row.artist) changed = true;
        if (newAlbum != row.album) changed = true;
        if (newAlbumArtist != row.albumArtist) changed = true;
        if (newGenre != row.genre) changed = true;
        if (newYear != row.year) changed = true;
        if (newTrack != row.trackNumber) changed = true;
        if (newDisc != row.discNumber) changed = true;
        row
          ..title = newTitle!
          ..artist = newArtist!
          ..album = newAlbum
          ..albumArtist = newAlbumArtist
          ..genre = newGenre
          ..year = newYear
          ..trackNumber = newTrack
          ..discNumber = newDisc;
      }
      if (sampleRate != null && sampleRate > 0 && row.sampleRate == null) {
        row.sampleRate = sampleRate;
        changed = true;
      }
      if (bitDepth != null && bitDepth > 0 && row.bitDepth == null) {
        row.bitDepth = bitDepth;
        changed = true;
      }
      if (durationMs != null &&
          durationMs > 0 &&
          (row.durationMs == null || row.durationMs! <= 0)) {
        row.durationMs = durationMs;
        changed = true;
      }
      if (row.remoteMetadataRevision != contentRevision) {
        row.remoteMetadataRevision = contentRevision;
        changed = true;
      }
      if (isCancelled?.call() == true) return false;
      if (changed) await _isar.songEntitys.put(row);
      return true;
    });
  }

  /// Re-key one synced row while preserving its membership references.
  /// Returns false when the old row is absent or the new identity exists.
  Future<bool> migrateNetworkRemoteIdentity({
    required int serverId,
    required String oldRemoteId,
    required String newRemoteId,
    required String filePath,
    String? resourceUrl,
    List<String> resourceUrls = const [],
  }) async {
    if (oldRemoteId == newRemoteId) return true;
    return _isar.writeTxn<bool>(() async {
      final old = await _isar.songEntitys
          .filter()
          .remoteServerIdEqualTo(serverId)
          .and()
          .remoteIdEqualTo(oldRemoteId)
          .findFirst();
      if (old == null) return false;
      final existing = await _isar.songEntitys
          .filter()
          .remoteServerIdEqualTo(serverId)
          .and()
          .remoteIdEqualTo(newRemoteId)
          .findFirst();
      if (existing != null && existing.id != old.id) return false;
      old
        ..remoteId = newRemoteId
        ..filePath = filePath;
      if (resourceUrl != null || resourceUrls.isNotEmpty) {
        old
          ..networkResourceUrl = resourceUrl
          ..networkResourceUrls = List<String>.from(resourceUrls);
      }
      await _isar.songEntitys.put(old);
      return true;
    });
  }

  /// Synced songs for a network server as player-ready models, by title.
  Future<List<Song>> getSongsForRemoteServer(
    int remoteServerId, {
    bool includeHidden = false,
  }) async {
    final entities = await getSongsByRemoteServer(remoteServerId);
    final songs = entities
        .where((e) => includeHidden || !e.hiddenBySourceScope)
        .map(_entityToSong)
        .toList();
    songs.sort((a, b) => compareCaseInsensitive(a.title, b.title));
    return songs;
  }

  /// Count songs synced from a network server (cheaper than fetching).
  Future<int> countSongsByRemoteServer(int remoteServerId) async {
    return await _isar.songEntitys
        .where()
        .remoteServerIdEqualTo(remoteServerId)
        .count();
  }

  /// Delete all songs synced from a network server.
  Future<void> deleteSongsForRemoteServer(int remoteServerId) async {
    await _isar.writeTxn(() async {
      await _isar.songEntitys
          .where()
          .remoteServerIdEqualTo(remoteServerId)
          .deleteAll();
    });
  }

  /// Get all song entities (internal use)
  Future<List<SongEntity>> getAllSongEntities() async {
    return await _isar.songEntitys.where().findAll();
  }

  /// Delete songs by their file paths.
  Future<void> deleteSongsByPath(List<String> paths) async {
    final uniquePaths = paths.where((path) => path.isNotEmpty).toSet();
    if (uniquePaths.isEmpty) return;

    await _isar.writeTxn(() async {
      for (final path in uniquePaths) {
        await _isar.songEntitys
            .where()
            .filePathEqualToAnyStartOffsetMs(path)
            .deleteAll();
      }
    });
  }

  /// Delete raw (non-CUE) songs by file path.
  Future<void> deleteRawSongsByPath(List<String> paths) async {
    final uniquePaths = paths.where((path) => path.isNotEmpty).toList();
    if (uniquePaths.isEmpty) return;

    await _isar.writeTxn(() async {
      await _isar.songEntitys.deleteAllByFilePathStartOffsetMs(
        uniquePaths,
        List<int?>.filled(uniquePaths.length, null),
      );
    });
  }

  /// Delete CUE track songs by file path.
  Future<void> deleteCueTracksByPath(List<String> paths) async {
    final uniquePaths = paths.where((path) => path.isNotEmpty).toSet();
    if (uniquePaths.isEmpty) return;

    await _isar.writeTxn(() async {
      for (final path in uniquePaths) {
        await _isar.songEntitys
            .where()
            .filePathEqualToAnyStartOffsetMs(path)
            .filter()
            .startOffsetMsIsNotNull()
            .deleteAll();
      }
    });
  }

  Future<void> deleteSongsByIds(List<Id> ids) async {
    if (ids.isEmpty) return;

    await _isar.writeTxn(() async {
      await _isar.songEntitys.deleteAll(ids);
    });
  }

  Future<void> updateAlbumArtPath(String filePath, String? albumArtPath) async {
    await _isar.writeTxn(() async {
      final existing = await _isar.songEntitys
          .filter()
          .filePathEqualTo(filePath)
          .findFirst();
      if (existing == null) {
        return;
      }

      if (existing.albumArtPath == albumArtPath &&
          existing.artworkSourceKind == null &&
          existing.artworkSourceFingerprint == null &&
          existing.cachedNetworkArtworkPath == null) {
        return;
      }

      existing.albumArtPath = albumArtPath;
      existing.artworkSourceKind = null;
      existing.artworkSourceFingerprint = null;
      existing.cachedNetworkArtworkPath = null;
      await _isar.songEntitys.put(existing);
    });
  }

  /// Compare-and-set artwork pointer update. Automatic background resolution
  /// must not overwrite a manual selection made after it started.
  ///
  /// Writes every matching CUE row, preserving siblings whose pointer differs.
  /// A file played outside the library has no row to update.
  Future<({bool applied, String? path})> updateAlbumArtPathIfUnchanged(
    String filePath, {
    required String? expectedPath,
    required String? albumArtPath,
    String? sourceKind,
    String? sourceFingerprint,
    required bool Function() isCurrent,
  }) async {
    return _isar.writeTxn(() async {
      final rows = await _isar.songEntitys
          .where()
          .filePathEqualToAnyStartOffsetMs(filePath)
          .findAll();
      if (!isCurrent()) return (applied: false, path: null);
      if (rows.isEmpty) return (applied: true, path: albumArtPath);

      final matching = rows.where((row) => row.albumArtPath == expectedPath);
      if (matching.isEmpty) {
        final current = rows.first.albumArtPath;
        return (
          applied: false,
          path: rows.every((row) => row.albumArtPath == current)
              ? current
              : null,
        );
      }
      final updated = <SongEntity>[];
      for (final row in matching) {
        if (row.albumArtPath == albumArtPath &&
            row.artworkSourceKind == sourceKind &&
            row.artworkSourceFingerprint == sourceFingerprint) {
          continue;
        }
        row
          ..albumArtPath = albumArtPath
          ..artworkSourceKind = sourceKind
          ..artworkSourceFingerprint = sourceFingerprint;
        updated.add(row);
      }
      if (updated.isNotEmpty) await _isar.songEntitys.putAll(updated);
      return (applied: true, path: albumArtPath);
    });
  }

  Future<SongEntity?> getSongForNetworkArtwork(String filePath) =>
      _isar.songEntitys.getByFilePathStartOffsetMs(filePath, null);

  /// The marker is still the source of truth. A fetch for an older marker or
  /// content revision cannot populate the replacement listing's cache slot.
  Future<bool> saveNetworkArtwork(
    SongEntity expected,
    String cachedPath, {
    required bool Function() isCurrent,
  }) {
    return _isar.writeTxn(() async {
      final row = await _isar.songEntitys.get(expected.id);
      if (row == null ||
          row.filePath != expected.filePath ||
          row.albumArtPath != expected.albumArtPath ||
          row.lastModified != expected.lastModified ||
          row.fileSize != expected.fileSize ||
          row.remoteMetadataRevision != expected.remoteMetadataRevision ||
          row.cachedNetworkArtworkPath != expected.cachedNetworkArtworkPath ||
          !isCurrent()) {
        return false;
      }
      if (row.cachedNetworkArtworkPath != cachedPath) {
        row.cachedNetworkArtworkPath = cachedPath;
        await _isar.songEntitys.put(row);
      }
      return true;
    });
  }

  /// Stored validation metadata for the artwork pointer on [filePath].
  /// Returns null when no row (or no source metadata) exists.
  Future<({String? kind, String? fingerprint})?> getArtworkSourceMetadata(
    String filePath,
    String artworkPath,
  ) async {
    final existing = await _isar.songEntitys
        .where()
        .filePathEqualToAnyStartOffsetMs(filePath)
        .filter()
        .albumArtPathEqualTo(artworkPath)
        .findFirst();
    if (existing == null) return null;
    return (
      kind: existing.artworkSourceKind,
      fingerprint: existing.artworkSourceFingerprint,
    );
  }

  /// A shared cover may be recoverable from more than one source.
  Future<Set<String>> findAudioSourcePathsForArtworkPath(
    String artworkPath,
  ) async {
    final paths = await _isar.songEntitys
        .filter()
        .albumArtPathEqualTo(artworkPath)
        .or()
        .cachedNetworkArtworkPathEqualTo(artworkPath)
        .filePathProperty()
        .findAll();
    return paths.where((path) => path.isNotEmpty).toSet();
  }

  /// Compatibility fallback for artist portraits cached before the originating
  /// track was recorded.
  Future<Set<String>> findLocalArtworkSourcesForArtist(String artist) async {
    final candidates = await _isar.songEntitys
        .filter()
        .sourceTypeIsNull()
        .group(
          (query) => query
              .artistContains(artist, caseSensitive: false)
              .or()
              .nativeArtistsElementEqualTo(artist, caseSensitive: false),
        )
        .findAll();
    final name = artist.toLowerCase();
    return {
      for (final row in candidates)
        if (ArtistNameParser.resolve(
          artist: row.artist,
          nativeArtists: row.nativeArtists ?? const [],
        ).any((candidate) => candidate.toLowerCase() == name))
          row.filePath,
    };
  }

  Future<void> updateAlbumArtPaths(
    Iterable<String> filePaths,
    String? albumArtPath,
  ) async {
    final uniquePaths = filePaths.where((path) => path.isNotEmpty).toSet();
    if (uniquePaths.isEmpty) {
      return;
    }

    await _isar.writeTxn(() async {
      for (final filePath in uniquePaths) {
        final existing = await _isar.songEntitys
            .filter()
            .filePathEqualTo(filePath)
            .findFirst();
        if (existing == null ||
            (existing.albumArtPath == albumArtPath &&
                existing.artworkSourceKind == null &&
                existing.artworkSourceFingerprint == null &&
                existing.cachedNetworkArtworkPath == null)) {
          continue;
        }

        existing.albumArtPath = albumArtPath;
        existing.artworkSourceKind = null;
        existing.artworkSourceFingerprint = null;
        existing.cachedNetworkArtworkPath = null;
        await _isar.songEntitys.put(existing);
      }
    });
  }

  /// A user-initiated replacement must commit for every target or none.
  Future<Set<String>> replaceArtwork(List<String> paths, String artwork) {
    return _isar.writeTxn(() async {
      final previous = <String>{};
      for (final path in paths) {
        final entry = await _isar.songEntitys
            .filter()
            .filePathEqualTo(path)
            .findFirst();
        if (entry == null) throw StateError(l10n.noLibraryFilesForThisAlbum);
        final old = entry.albumArtPath;
        if (old != null) previous.add(old);
        entry.albumArtPath = artwork;
        entry.artworkSourceKind = null;
        entry.artworkSourceFingerprint = null;
        entry.cachedNetworkArtworkPath = null;
        await _isar.songEntitys.put(entry);
      }
      return previous;
    });
  }

  Future<Set<String>> getReferencedAlbumArtPaths() async {
    final paths = await _isar.songEntitys
        .where()
        .albumArtPathProperty()
        .findAll();
    final networkPaths = await _isar.songEntitys
        .where()
        .cachedNetworkArtworkPathProperty()
        .findAll();
    return {
      for (final path in paths)
        if (path != null && path.isNotEmpty) path,
      for (final path in networkPaths)
        if (path != null && path.isNotEmpty) path,
    };
  }

  Future<void> updateSongMetadata(
    String filePath, {
    String? title,
    String? artist,
    String? album,
    String? albumArtist,
    int? trackNumber,
    int? discNumber,
    int? year,
    String? genre,
  }) async {
    await _isar.writeTxn(() async {
      final existing = await _isar.songEntitys
          .filter()
          .filePathEqualTo(filePath)
          .findFirst();
      if (existing == null) return;

      if (title != null) existing.title = title;
      if (artist != null && artist != existing.artist) {
        existing.artist = artist;
        // The display credit is now the source of truth; stale native values
        // would otherwise win during parsing.
        existing.nativeArtists = const [];
      }
      if (album != null) existing.album = album;
      if (albumArtist != null) existing.albumArtist = albumArtist;
      if (trackNumber != null) existing.trackNumber = trackNumber;
      if (discNumber != null) existing.discNumber = discNumber;
      if (year != null) existing.year = year;
      if (genre != null) existing.genre = genre;
      existing.hasLocalEdits = true;

      await _isar.songEntitys.put(existing);
    });
  }

  /// Persist probed audio format for songs whose sync couldn't read tags
  /// (SMB/WebDAV). Only fills missing fields, leaving identity and edits intact.
  Future<void> updateAudioFormat(
    String filePath, {
    int? sampleRate,
    int? bitDepth,
    int? durationMs,
  }) async {
    await _isar.writeTxn(() async {
      final existing = await _isar.songEntitys
          .filter()
          .filePathEqualTo(filePath)
          .findFirst();
      if (existing == null) return;
      final changed = fillMissingAudioMetadata(
        existing,
        sampleRate: sampleRate,
        bitDepth: bitDepth,
        durationMs: durationMs,
      );
      if (changed) await _isar.songEntitys.put(existing);
    });
  }

  static bool fillMissingAudioMetadata(
    SongEntity song, {
    int? sampleRate,
    int? bitDepth,
    int? durationMs,
  }) {
    var changed = false;
    if (sampleRate != null && sampleRate > 0 && song.sampleRate == null) {
      song.sampleRate = sampleRate;
      changed = true;
    }
    if (bitDepth != null && bitDepth > 0 && song.bitDepth == null) {
      song.bitDepth = bitDepth;
      changed = true;
    }
    if (durationMs != null && durationMs > 0 && (song.durationMs ?? 0) <= 0) {
      song.durationMs = durationMs;
      changed = true;
    }
    return changed;
  }

  /// Count songs in a folder.
  Future<int> countSongsInFolder(String folderUri) async {
    return await _isar.songEntitys.where().folderUriEqualTo(folderUri).count();
  }

  Future<List<SongEntity>> getIncompleteMetadataSongs() async {
    return await _isar.songEntitys
        .where()
        .metadataCompleteEqualTo(false)
        .filter()
        .metadataFailureCountLessThan(3)
        .findAll();
  }

  /// Bounded metadata backlog page. Rows that failed three times leave the
  /// automatic retry queue until a file change or explicit full scan resets
  /// their state.
  Future<List<SongEntity>> getIncompleteMetadataSongsChunk({
    required int afterId,
    required int limit,
  }) {
    return _isar.songEntitys
        .where()
        .idGreaterThan(afterId)
        .filter()
        .metadataCompleteEqualTo(false)
        .metadataFailureCountLessThan(3)
        .limit(limit)
        .findAll();
  }

  /// Existing local tracks whose individual artist tags weren't imported.
  Future<List<SongEntity>> getSongsMissingNativeArtistTags({
    required int afterId,
    required int limit,
  }) {
    return _isar.songEntitys
        .where()
        .idGreaterThan(afterId)
        .filter()
        .nativeArtistsIsNull()
        .metadataCompleteEqualTo(true)
        .sourceTypeIsNull()
        .startOffsetMsIsNull()
        .hasLocalEditsEqualTo(false)
        .limit(limit)
        .findAll();
  }

  /// Apply a read-only tag refresh without overwriting newer scans or edits.
  Future<void> saveRefreshedNativeArtistTags(
    List<({SongEntity song, List<String> artists})> results,
  ) async {
    if (results.isEmpty) return;
    await _isar.writeTxn(() async {
      final updates = <SongEntity>[];
      for (final result in results) {
        final old = result.song;
        final current = await _isar.songEntitys.get(old.id);
        if (current == null ||
            current.nativeArtists != null ||
            !current.metadataComplete ||
            current.hasLocalEdits ||
            current.sourceType != null ||
            current.startOffsetMs != null ||
            current.filePath != old.filePath ||
            current.lastModified != old.lastModified ||
            current.fileSize != old.fileSize) {
          continue;
        }
        current.nativeArtists = result.artists;
        updates.add(current);
      }
      if (updates.isNotEmpty) await _isar.songEntitys.putAll(updates);
    });
  }

  /// Count songs still awaiting background metadata extraction.
  /// Cheaper than [getIncompleteMetadataSongs] (no entity deserialization);
  /// uses the metadataComplete index.
  Future<int> countIncompleteMetadataSongs() async {
    return await _isar.songEntitys
        .where()
        .metadataCompleteEqualTo(false)
        .filter()
        .metadataFailureCountLessThan(3)
        .count();
  }

  /// Delete all songs.
  Future<void> deleteAllSongs() async {
    await _isar.writeTxn(() async {
      await _isar.songEntitys.clear();
    });
  }

  /// Get all unique albums with their songs.
  Future<Map<String, List<Song>>> getSongsByAlbum() async {
    final songs = await getAllSongs();
    final albumMap = <String, List<Song>>{};
    for (final song in songs) {
      final album = song.album ?? l10n.unknownAlbum;
      albumMap.putIfAbsent(album, () => []).add(song);
    }
    for (final albumSongs in albumMap.values) {
      albumSongs.sort(SongRepository._compareAlbumSongs);
    }
    return albumMap;
  }

  Future<List<AlbumGroup>> getAlbumGroups({
    LibrarySource source = const AllMusic(),
  }) async {
    final songs = await getSongsForSource(source);
    return groupAlbumSongs(songs);
  }

  /// Shared source-aware album grouping used by every screen and surface.
  static List<AlbumGroup> groupAlbumSongs(Iterable<Song> songs) {
    final groupedSongs = <String, List<Song>>{};
    final albumNames = <String, String>{};
    final albumArtistsByKey = <String, Set<String>>{};
    final sources = <String, Song>{};

    for (final song in songs) {
      final albumName = song.album?.trim().isNotEmpty == true
          ? song.album!.trim()
          : l10n.unknownAlbum;
      final albumArtist = albumArtistForSong(song);
      final key = _albumGroupKey(
        albumName,
        sourceType: song.sourceType,
        remoteServerId: song.remoteServerId,
      );

      groupedSongs.putIfAbsent(key, () => []).add(song);
      albumNames[key] = albumName;
      albumArtistsByKey.putIfAbsent(key, () => <String>{}).add(albumArtist);
      sources[key] ??= song;
    }

    final groups = groupedSongs.entries.map((entry) {
      final groupSongs = List<Song>.from(entry.value)
        ..sort(SongRepository._compareAlbumSongs);
      final source = sources[entry.key];
      return AlbumGroup(
        key: entry.key,
        albumName: albumNames[entry.key] ?? l10n.unknownAlbum,
        albumArtist: resolveGroupArtist(
          albumArtistsByKey[entry.key] ?? const {},
        ),
        songs: groupSongs,
        releaseYear: releaseYearForSongs(groupSongs),
        sourceType: source?.sourceType,
        remoteServerId: source?.remoteServerId,
      );
    }).toList();

    groups.sort((a, b) {
      final artistCompare = compareCaseInsensitive(
        a.albumArtist,
        b.albumArtist,
      );
      if (artistCompare != 0) return artistCompare;
      return compareCaseInsensitive(a.albumName, b.albumName);
    });

    return groups;
  }

  Future<AlbumGroup?> getAlbumGroupForSong(Song song) async {
    final targetKey = _albumGroupKey(
      _albumNameForSong(song),
      sourceType: song.sourceType,
      remoteServerId: song.remoteServerId,
    );
    final groups = await getAlbumGroups();

    for (final group in groups) {
      if (group.key == targetKey) return group;
    }

    return null;
  }

  /// Resolve against full library groups, never the subset passed by search.
  /// A missing or ambiguous identity is not evidence about the whole album.
  static AlbumCompleteness resolveAlbumCompleteness(
    Iterable<AlbumGroup> libraryAlbums, {
    required String albumName,
    required String albumArtist,
  }) {
    final name = albumName.trim().toLowerCase();
    final artist = albumArtist.trim().toLowerCase();
    final matches = libraryAlbums
        .where(
          (album) =>
              album.albumName.trim().toLowerCase() == name &&
              album.albumArtist.trim().toLowerCase() == artist,
        )
        .toList();
    return matches.length == 1
        ? AlbumCompleteness.resolve(matches.single.songs)
        : AlbumCompleteness.unknown;
  }

  /// Get all unique artists with their songs.
  ///
  /// A collaboration is listed under every credited artist. The display
  /// credit on each song is left untouched.
  Future<Map<String, List<Song>>> getSongsByArtist() async {
    final artistMap = groupSongsByArtist(await getAllSongs());
    for (final entry in artistMap.entries) {
      artistMap[entry.key] = SongRepository.sortSongsByAlbum(entry.value);
    }
    return artistMap;
  }

  /// Source-aware artist groups.
  Future<List<ArtistGroup>> getArtistGroups({
    LibrarySource source = const AllMusic(),
  }) async {
    final songs = await getSongsForSource(source);
    return groupSongsByArtistSource(songs);
  }

  static List<ArtistGroup> groupSongsByArtistSource(Iterable<Song> songs) {
    final names = <String, String>{};
    final sources = <String, Song>{};
    final groups = <String, List<Song>>{};
    final keysByIdentity = <String, String>{};
    for (final song in songs) {
      final sourceId = song.sourceIdentity;
      for (final artist in song.resolvedArtists) {
        final identity = '$sourceId|${artist.toLowerCase()}';
        final display = names.putIfAbsent(identity, () => artist);
        final key = keysByIdentity.putIfAbsent(
          identity,
          () => sourceId == 'local' ? display : '$sourceId|$display',
        );
        sources[key] ??= song;
        groups.putIfAbsent(key, () => []).add(song);
      }
    }
    return groups.entries.map((entry) {
      final source = sources[entry.key];
      return ArtistGroup(
        key: entry.key,
        name: source == null
            ? entry.key
            : (entry.key.startsWith('local|')
                  ? entry.key.substring(6)
                  : (entry.key.contains('|')
                        ? entry.key.substring(entry.key.indexOf('|') + 1)
                        : entry.key)),
        songs: sortSongsByAlbum(entry.value),
        sourceType: source?.sourceType,
        remoteServerId: source?.remoteServerId,
      );
    }).toList()..sort((a, b) {
      final name = compareCaseInsensitive(a.name, b.name);
      if (name != 0) return name;
      return compareCaseInsensitive(a.sourceIdentity, b.sourceIdentity);
    });
  }

  /// Source-aware genre browser groups.
  Future<List<GenreGroup>> getGenreGroups({
    LibrarySource source = const AllMusic(),
  }) async {
    final songs = await getSongsForSource(source);
    final groups = <String, List<Song>>{};
    final names = <String, String>{};
    for (final song in songs) {
      final raw = song.genre?.trim() ?? '';
      final name = raw.isEmpty ? l10n.unknownGenre : raw;
      final key = name.toLowerCase();
      names.putIfAbsent(key, () => name);
      groups.putIfAbsent(key, () => []).add(song);
    }
    return groups.entries.map((entry) {
      return GenreGroup(
        name: names[entry.key] ?? l10n.unknownGenre,
        songs: entry.value,
      );
    }).toList()..sort((a, b) => compareCaseInsensitive(a.name, b.name));
  }

  Future<int> countSongsForSource(LibrarySource source) async {
    final songs = await getSongsForSource(source);
    return songs.length;
  }

  /// Groups spelling variants that differ only in case under the first
  /// credited spelling. The original spelling on every track is preserved.
  static Map<String, List<Song>> groupSongsByArtist(Iterable<Song> songs) {
    final namesByKey = <String, String>{};
    final groups = <String, List<Song>>{};
    for (final song in songs) {
      for (final artist in song.resolvedArtists) {
        final name = namesByKey.putIfAbsent(artist.toLowerCase(), () => artist);
        groups.putIfAbsent(name, () => []).add(song);
      }
    }
    return groups;
  }

  /// Get unique folder URIs from songs.
  Future<List<String>> getUniqueFolderUris() async {
    final entities = await _isar.songEntitys.where().findAll();
    final uris = entities.map((e) => e.folderUri).whereType<String>().toSet();
    return uris.toList();
  }

  /// Watch for changes in the songs collection.
  Stream<void> watchSongs() {
    return Database.trackWatcher(_isar.songEntitys.watchLazy());
  }

  /// Convert entity to Song model.
  Song _entityToSong(SongEntity entity) {
    return Song(
      id: entity.id.toString(),
      title: entity.title,
      artist: entity.artist,
      nativeArtists: entity.nativeArtists ?? const [],
      albumArt: entity.albumArtPath,
      duration: Duration(milliseconds: entity.durationMs ?? 0),
      fileType: entity.fileType ?? 'unknown',
      resolution: _buildResolutionString(entity),
      sampleRate: entity.sampleRate,
      bitDepth: entity.bitDepth,
      replaygainTrackGain: entity.replaygainTrackGain,
      replaygainTrackPeak: entity.replaygainTrackPeak,
      replaygainAlbumGain: entity.replaygainAlbumGain,
      replaygainAlbumPeak: entity.replaygainAlbumPeak,
      startOffsetMs: entity.startOffsetMs,
      endOffsetMs: entity.endOffsetMs,
      ripper: entity.ripper,
      readMode: entity.readMode,
      accurateRip: entity.accurateRip,
      testCrc: entity.testCrc,
      copyCrc: entity.copyCrc,
      album: entity.album,
      albumArtist: entity.albumArtist,
      trackNumber: entity.trackNumber,
      trackTotal: entity.trackTotal,
      discNumber: entity.discNumber,
      discTotal: entity.discTotal,
      year: entity.year,
      genre: entity.genre,
      filePath: entity.filePath,
      mediaStoreUri: entity.mediaStoreUri,
      folderUri: entity.folderUri,
      relativeFolderPath: entity.relativeFolderPath,
      dateAdded: entity.dateAdded,
      sourceType: entity.sourceType,
      remoteId: entity.remoteId,
      remoteServerId: entity.remoteServerId,
      hiddenBySourceScope: entity.hiddenBySourceScope,
    );
  }

  /// Sort songs by album grouping, with tracks sorted by disc/track number.
  /// Albums are sorted alphabetically; within each album, tracks are sorted
  /// by disc number, then track number, then title.
  static List<Song> sortSongsByAlbum(List<Song> songs) {
    final albumMap = <String, List<Song>>{};
    for (final song in songs) {
      final albumName = _albumNameFor(song);
      albumMap.putIfAbsent(albumName, () => []).add(song);
    }
    final sorted = <Song>[];
    final albumNames = albumMap.keys.toList()..sort(compareCaseInsensitive);
    for (final albumName in albumNames) {
      final albumSongs = albumMap[albumName]!;
      albumSongs.sort(SongRepository._compareAlbumSongs);
      sorted.addAll(albumSongs);
    }
    return sorted;
  }

  static int? releaseYearForSongs(Iterable<Song> songs) {
    for (final song in songs) {
      final year = song.year;
      if (year != null && year > 0) return year;
    }
    return null;
  }

  static String _albumNameFor(Song song) {
    final album = song.album?.trim() ?? '';
    return album.isEmpty ? l10n.unknownAlbum : album;
  }

  static int _compareAlbumSongs(Song a, Song b) {
    final discA = (a.discNumber != null && a.discNumber! > 0)
        ? a.discNumber!
        : 1;
    final discB = (b.discNumber != null && b.discNumber! > 0)
        ? b.discNumber!
        : 1;
    final discCompare = discA.compareTo(discB);
    if (discCompare != 0) return discCompare;

    final trackA = (a.trackNumber != null && a.trackNumber! > 0)
        ? a.trackNumber
        : null;
    final trackB = (b.trackNumber != null && b.trackNumber! > 0)
        ? b.trackNumber
        : null;
    final hasTrackA = trackA != null;
    final hasTrackB = trackB != null;
    if (hasTrackA && hasTrackB) {
      final trackCompare = trackA.compareTo(trackB);
      if (trackCompare != 0) return trackCompare;
    } else if (hasTrackA != hasTrackB) {
      return hasTrackA ? -1 : 1;
    }

    final titleCompare = compareCaseInsensitive(a.title, b.title);
    if (titleCompare != 0) return titleCompare;

    return compareCaseInsensitive(a.artist, b.artist);
  }

  String _albumNameForSong(Song song) {
    final albumName = song.album?.trim();
    if (albumName == null || albumName.isEmpty) {
      return l10n.unknownAlbum;
    }
    return albumName;
  }

  static bool _isVariousArtistsTag(String value) =>
      value.toLowerCase() == 'various artists';

  static String albumArtistForSong(Song song) {
    final albumArtist = song.albumArtist?.trim();
    if (albumArtist != null && albumArtist.isNotEmpty) {
      // A literal "Various Artists" albumartist tag is a placeholder, not a
      // name; prefer the per-track artist so real names surface.
      if (_isVariousArtistsTag(albumArtist)) {
        final artist = song.artist.trim();
        if (artist.isNotEmpty && !_isVariousArtistsTag(artist)) return artist;
      }
      return albumArtist;
    }

    final artist = song.artist.trim();
    if (artist.isNotEmpty) return artist;
    return l10n.unknownArtist;
  }

  // ponytail: >1 distinct albumArtist ⇒ untagged compilation (scanner bakes
  // per-track artist in when the tag's missing). Show the actual names
  // comma-joined; only an explicit "Various Artists" tag collapses to itself.
  // Ceiling: a regular album with a few mistagged tracks shows a noisy
  // artist list; upgrade to grouping by MediaStore ALBUM_ID if that bites.
  static String resolveGroupArtist(Set<String> artists) {
    final distinct = artists
        .map((a) => a.trim())
        .where((a) => a.isNotEmpty)
        .toSet();
    if (distinct.length > 1) {
      if (distinct.contains('Various Artists')) return l10n.variousArtists2;
      return (distinct.toList()..sort()).join(', ');
    }
    if (distinct.length == 1) return distinct.first;
    return l10n.unknownArtist;
  }

  static String _albumGroupKey(
    String albumName, {
    String? sourceType,
    int? remoteServerId,
  }) {
    if (remoteServerId != null) return 'server:$remoteServerId:$albumName';
    if (sourceType != null) return 'type:$sourceType:$albumName';
    return albumName;
  }

  static bool _songMatchesSource(Song song, LibrarySource source) {
    return switch (source) {
      AllMusic() => true,
      OnDevice() => !song.isNetworkSource,
      ServerSource(:final serverId) => song.remoteServerId == serverId,
      Downloaded() => song.hasPermanentDownload,
    };
  }

  /// Build a resolution string from entity properties. Null when the source
  /// sync had no audio metrics (SMB/WebDAV) — callers hide the chip instead
  /// of showing a placeholder.
  String? _buildResolutionString(SongEntity entity) {
    final parts = <String>[];
    if (entity.bitDepth != null) {
      parts.add('${entity.bitDepth}-bit');
    }
    if (entity.sampleRate != null) {
      parts.add('${_formatSampleRateKhz(entity.sampleRate!)}kHz');
    }
    final bitrateLabel = AudioMetadataUtils.formatBitrateLabel(
      entity.bitrate,
      sampleRate: entity.sampleRate,
      bitDepth: entity.bitDepth,
    );
    if (bitrateLabel != null) {
      parts.add(bitrateLabel);
    }
    return parts.isEmpty ? null : parts.join(' / ');
  }

  String _formatSampleRateKhz(int sampleRateHz) {
    final khz = sampleRateHz / 1000;
    if (sampleRateHz % 1000 == 0) {
      return khz.toStringAsFixed(0);
    }
    return khz.toStringAsFixed(1);
  }

  // --- Audio cache (preload scan) ---

  Future<SongAudioCacheEntity?> getAudioCache(int songId) async {
    return await _isar.songAudioCacheEntitys
        .where()
        .songIdEqualTo(songId)
        .findFirst();
  }

  Future<Map<int, SongAudioCacheEntity>> getAudioCacheMap(
    Iterable<int> songIds,
  ) async {
    final ids = songIds.toSet();
    if (ids.isEmpty) return {};
    final rows = await _isar.songAudioCacheEntitys
        .where()
        .anyOf(ids.toList(), (q, id) => q.songIdEqualTo(id))
        .findAll();
    return {for (final r in rows) r.songId: r};
  }

  Future<void> upsertAudioCache(SongAudioCacheEntity entity) async {
    await _isar.writeTxn(() async {
      await _isar.songAudioCacheEntitys.put(entity);
    });
  }

  Future<void> upsertAudioCacheBatch(
    List<SongAudioCacheEntity> entities,
  ) async {
    if (entities.isEmpty) return;
    await _isar.writeTxn(() async {
      await _isar.songAudioCacheEntitys.putAll(entities);
    });
  }

  Future<void> deleteAudioCacheBySongIds(List<int> songIds) async {
    if (songIds.isEmpty) return;
    await _isar.writeTxn(() async {
      await _isar.songAudioCacheEntitys.deleteAll(songIds);
    });
  }

  Future<void> clearAllAudioCache() async {
    await _isar.writeTxn(() async {
      await _isar.songAudioCacheEntitys.clear();
    });
  }
}
