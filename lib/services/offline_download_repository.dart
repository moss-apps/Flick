import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:isar_community/isar.dart';

import '../data/database.dart';
import '../models/song.dart';

class OfflineStorageUsage {
  const OfflineStorageUsage({
    required this.bytes,
    required this.files,
    required this.unavailableFiles,
  });

  final int bytes;
  final int files;
  final int unavailableFiles;
}

class OfflineDownloadRepository {
  OfflineDownloadRepository({Isar? isar}) : _isar = isar ?? Database.instance;

  final Isar _isar;

  Isar get isar => _isar;

  static String familyKey(int serverId, String remoteId) {
    final digest = md5.convert(utf8.encode('$serverId:$remoteId')).toString();
    return '$serverId:$digest';
  }

  static String trackOwner(String songId) => 'track:$songId';
  static String albumOwner(int serverId, String albumName) =>
      'album:$serverId:$albumName';
  static String playlistOwner(String playlistId) => 'playlist:$playlistId';

  Future<OfflineDownloadEntity?> getByTrack(
    int serverId,
    String remoteId,
  ) async {
    final row = await _isar.offlineDownloadEntitys.getByIdentityKey(
      familyKey(serverId, remoteId),
    );
    if (row == null || row.pendingDeletion) return null;
    return row;
  }

  Future<List<OfflineDownloadEntity>> listForServer(int serverId) async {
    final rows = await _isar.offlineDownloadEntitys
        .where()
        .serverIdEqualTo(serverId)
        .findAll();
    return rows.where((row) => !row.pendingDeletion).toList();
  }

  Future<List<OfflineDownloadEntity>> listAll() async {
    final rows = await _isar.offlineDownloadEntitys.where().findAll();
    return rows.where((row) => !row.pendingDeletion).toList();
  }

  Future<OfflineStorageUsage> usageForServer(int serverId) async {
    final rows = await listForServer(serverId);
    var bytes = 0;
    var unavailable = 0;
    for (final row in rows) {
      bytes += row.sizeBytes;
      if (!row.available) unavailable++;
    }
    return OfflineStorageUsage(
      bytes: bytes,
      files: rows.length,
      unavailableFiles: unavailable,
    );
  }

  Future<OfflineStorageUsage> usageTotal() async {
    final rows = await listAll();
    var bytes = 0;
    var unavailable = 0;
    for (final row in rows) {
      bytes += row.sizeBytes;
      if (!row.available) unavailable++;
    }
    return OfflineStorageUsage(
      bytes: bytes,
      files: rows.length,
      unavailableFiles: unavailable,
    );
  }

  Future<void> addMembership({
    required String ownerKey,
    required String downloadKey,
    required int serverId,
  }) async {
    final key = '$ownerKey|$downloadKey';
    final existing = await _isar.offlineDownloadMembershipEntitys
        .getByIdentityKey(key);
    if (existing != null) return;
    final row = OfflineDownloadMembershipEntity()
      ..identityKey = key
      ..ownerKey = ownerKey
      ..downloadKey = downloadKey
      ..serverId = serverId
      ..addedAt = DateTime.now();
    await _isar.writeTxn(() => _isar.offlineDownloadMembershipEntitys.put(row));
  }

  Future<void> queueJob({
    required Song song,
    required int serverId,
    required String protocol,
    String? ownerKey,
  }) async {
    final remoteId = song.remoteId;
    if (remoteId == null || remoteId.isEmpty) return;
    final key = familyKey(serverId, remoteId);
    final owner = ownerKey ?? trackOwner(song.id);
    await addMembership(
      ownerKey: owner,
      downloadKey: key,
      serverId: serverId,
    );
    final now = DateTime.now();
    final existing = await _isar.offlineDownloadJobEntitys
        .getByIdentityKey(key);
    final job =
        existing ??
        (OfflineDownloadJobEntity()
          ..identityKey = key
          ..serverId = serverId
          ..remoteId = remoteId
          ..songId = song.id
          ..createdAt = now);
    // A completed track refresh keeps its prior playable file until the new
    // transfer atomically replaces it. Requeueing starts progress at zero.
    if (existing == null || existing.status != 'running') {
      job.receivedBytes = 0;
    }
    job
      ..protocol = protocol
      ..extension = (song.fileType.isEmpty ? 'bin' : song.fileType)
          .toLowerCase()
      ..ownerKey = owner
      ..priority = 0
      ..status = existing?.status == 'running' ? 'running' : 'queued'
      ..metadataJson = encodeSongMetadata(song)
      ..updatedAt = now;
    await _isar.writeTxn(() => _isar.offlineDownloadJobEntitys.put(job));
  }

  Future<List<OfflineDownloadJobEntity>> getJobs() =>
      _isar.offlineDownloadJobEntitys.where().findAll();

  Future<void> updateJob(OfflineDownloadJobEntity job) async {
    job.updatedAt = DateTime.now();
    await _isar.writeTxn(() => _isar.offlineDownloadJobEntitys.put(job));
  }

  Future<void> deleteJob(String identityKey) async {
    final job = await _isar.offlineDownloadJobEntitys.getByIdentityKey(
      identityKey,
    );
    if (job == null) return;
    await _isar.writeTxn(
      () => _isar.offlineDownloadJobEntitys.delete(job.id),
    );
  }

  /// Record a published permanent file. The prior file remains playable until
  /// the replacement has been fully written and validated by the downloader.
  Future<void> completeJob({
    required OfflineDownloadJobEntity job,
    required String localPath,
    required String volumeId,
    required String relativePath,
    required int sizeBytes,
    required String extension,
    String? downloadedRevision,
  }) async {
    final now = DateTime.now();
    final existing = await _isar.offlineDownloadEntitys.getByIdentityKey(
      job.identityKey,
    );
    final row =
        existing ??
        (OfflineDownloadEntity()
          ..identityKey = job.identityKey
          ..serverId = job.serverId
          ..remoteId = job.remoteId
          ..savedAt = now);
    row
      ..protocol = job.protocol
      ..songId = job.songId
      ..localPath = localPath
      ..volumeId = volumeId
      ..relativePath = relativePath
      ..sizeBytes = sizeBytes
      ..extension = extension
      ..fileType = extension.toUpperCase()
      ..contentRevision = downloadedRevision
      ..downloadedRevision = downloadedRevision
      ..downloadedRemoteSize = sizeBytes
      ..remoteRevision = downloadedRevision
      ..remoteSize = sizeBytes
      ..updateAvailable = false
      ..sourceMissing = false
      ..available = true
      ..pendingDeletion = false
      ..verifiedAt = now
      ..metadataJson = job.metadataJson;
    await _isar.writeTxn(() async {
      await _isar.offlineDownloadEntitys.put(row);
      await _isar.offlineDownloadJobEntitys.delete(job.id);
    });
  }

  /// Remove one owner's snapshot membership. Files shared with any other owner
  /// remain. Orphaned files are deleted from disk.
  Future<void> removeOwner(String ownerKey) async {
    final memberships = await _isar.offlineDownloadMembershipEntitys
        .where()
        .ownerKeyEqualTo(ownerKey)
        .findAll();
    if (memberships.isEmpty) return;
    final keys = memberships.map((m) => m.downloadKey).toSet();
    await _isar.writeTxn(() async {
      await _isar.offlineDownloadMembershipEntitys
          .deleteAll(memberships.map((m) => m.id).toList());
    });
    for (final key in keys) {
      final remaining = await _isar.offlineDownloadMembershipEntitys
          .where()
          .downloadKeyEqualTo(key)
          .count();
      if (remaining == 0) await _removeOrphan(key);
    }
  }

  /// Move a permanent download, its pending job and every owner membership to
  /// a new stable remote identity. Used for the UPnP URL-id migration so saved
  /// originals remain playable and owned by the same track/album/playlist.
  Future<void> migrateRemoteIdentity({
    required int serverId,
    required String oldRemoteId,
    required String newRemoteId,
  }) async {
    if (oldRemoteId == newRemoteId) return;
    final oldKey = familyKey(serverId, oldRemoteId);
    final newKey = familyKey(serverId, newRemoteId);
    final oldRow = await _isar.offlineDownloadEntitys.getByIdentityKey(oldKey);
    final oldJob = await _isar.offlineDownloadJobEntitys.getByIdentityKey(oldKey);
    final existingNew = await _isar.offlineDownloadEntitys
        .getByIdentityKey(newKey);
    final memberships = await _isar.offlineDownloadMembershipEntitys
        .where()
        .downloadKeyEqualTo(oldKey)
        .findAll();
    if (oldRow == null && oldJob == null && memberships.isEmpty) return;
    await _isar.writeTxn(() async {
      if (oldRow != null && existingNew == null) {
        oldRow
          ..identityKey = newKey
          ..remoteId = newRemoteId;
        await _isar.offlineDownloadEntitys.put(oldRow);
      }
      if (oldJob != null) {
        final duplicate = await _isar.offlineDownloadJobEntitys
            .getByIdentityKey(newKey);
        if (duplicate == null) {
          oldJob
            ..identityKey = newKey
            ..remoteId = newRemoteId;
          await _isar.offlineDownloadJobEntitys.put(oldJob);
        } else {
          await _isar.offlineDownloadJobEntitys.delete(oldJob.id);
        }
      }
      for (final membership in memberships) {
        final owner = membership.ownerKey;
        final newMembershipKey = '$owner|$newKey';
        final duplicate = await _isar.offlineDownloadMembershipEntitys
            .getByIdentityKey(newMembershipKey);
        if (duplicate == null) {
          membership
            ..identityKey = newMembershipKey
            ..downloadKey = newKey;
          await _isar.offlineDownloadMembershipEntitys.put(membership);
        } else {
          await _isar.offlineDownloadMembershipEntitys.delete(membership.id);
        }
      }
    });
  }

  Future<void> removeDownload(int serverId, String remoteId) async {
    final key = familyKey(serverId, remoteId);
    await _isar.writeTxn(() async {
      await _isar.offlineDownloadMembershipEntitys
          .filter()
          .downloadKeyEqualTo(key)
          .deleteAll();
    });
    await _removeOrphan(key);
  }

  Future<void> _removeOrphan(String key) async {
    final row = await _isar.offlineDownloadEntitys.getByIdentityKey(key);
    final job = await _isar.offlineDownloadJobEntitys.getByIdentityKey(key);
    if (row == null && job == null) return;
    if (job != null) {
      await _isar.writeTxn(
        () => _isar.offlineDownloadJobEntitys.delete(job.id),
      );
    }
    if (row == null) return;
    await _deleteRowOrMarkPending(row);
  }

  Future<void> _deleteRowOrMarkPending(OfflineDownloadEntity row) async {
    try {
      final file = File(row.localPath);
      if (await file.exists()) {
        await file.delete();
      } else if (!row.available) {
        // The SD card may simply be absent. Keep a hidden tombstone and retry
        // cleanup when that volume returns.
        row
          ..pendingDeletion = true
          ..updateAvailable = false
          ..sourceMissing = false;
        await _isar.writeTxn(
          () => _isar.offlineDownloadEntitys.put(row),
        );
        return;
      }
    } on FileSystemException {
      row
        ..pendingDeletion = true
        ..updateAvailable = false
        ..sourceMissing = false;
      await _isar.writeTxn(() => _isar.offlineDownloadEntitys.put(row));
      return;
    }
    await _isar.writeTxn(
      () => _isar.offlineDownloadEntitys.delete(row.id),
    );
  }

  /// Hidden tombstones awaiting cleanup on a volume that was not mounted.
  Future<List<OfflineDownloadEntity>> listPendingDeletions() async {
    final rows = await _isar.offlineDownloadEntitys.where().findAll();
    return rows.where((row) => row.pendingDeletion).toList();
  }

  Future<void> removeAllForServer(int serverId) async {
    final rows = await _isar.offlineDownloadEntitys
        .where()
        .serverIdEqualTo(serverId)
        .findAll();
    final jobs = await _isar.offlineDownloadJobEntitys
        .where()
        .serverIdEqualTo(serverId)
        .findAll();
    final memberships = await _isar.offlineDownloadMembershipEntitys
        .where()
        .serverIdEqualTo(serverId)
        .findAll();
    await _isar.writeTxn(() async {
      await _isar.offlineDownloadJobEntitys
          .deleteAll(jobs.map((j) => j.id).toList());
      await _isar.offlineDownloadMembershipEntitys
          .deleteAll(memberships.map((m) => m.id).toList());
    });
    for (final row in rows) {
      await _deleteRowOrMarkPending(row);
    }
  }

  Future<List<Song>> downloadedSongs() async {
    final rows = await listAll();
    // Temporarily unavailable SD-card entries stay visible so the user can
    // see why they cannot play until the same volume is reinserted.
    final songs = rows.map(toSong).toList();
    songs.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    return songs;
  }

  Song toSong(OfflineDownloadEntity row) {
    final metadata =
        (jsonDecode(row.metadataJson) as Map).cast<String, dynamic>();
    final originalFilePath = metadata['filePath'] as String?;
    return Song(
      id: row.songId,
      title: metadata['title'] as String? ?? '',
      artist: metadata['artist'] as String? ?? '',
      nativeArtists:
          (metadata['nativeArtists'] as List?)?.cast<String>() ?? const [],
      albumArt: metadata['albumArt'] as String?,
      duration: Duration(milliseconds: metadata['durationMs'] as int? ?? 0),
      fileType: metadata['fileType'] as String? ?? row.fileType,
      sampleRate: metadata['sampleRate'] as int?,
      bitDepth: metadata['bitDepth'] as int?,
      replaygainTrackGain: (metadata['replaygainTrackGain'] as num?)?.toDouble(),
      replaygainTrackPeak: (metadata['replaygainTrackPeak'] as num?)?.toDouble(),
      replaygainAlbumGain: (metadata['replaygainAlbumGain'] as num?)?.toDouble(),
      replaygainAlbumPeak: (metadata['replaygainAlbumPeak'] as num?)?.toDouble(),
      album: metadata['album'] as String?,
      albumArtist: metadata['albumArtist'] as String?,
      trackNumber: metadata['trackNumber'] as int?,
      trackTotal: metadata['trackTotal'] as int?,
      discNumber: metadata['discNumber'] as int?,
      discTotal: metadata['discTotal'] as int?,
      year: metadata['year'] as int?,
      genre: metadata['genre'] as String?,
      filePath: originalFilePath,
      folderUri: metadata['folderUri'] as String?,
      relativeFolderPath: metadata['relativeFolderPath'] as String?,
      dateAdded: metadata['dateAdded'] == null
          ? row.savedAt
          : DateTime.tryParse(metadata['dateAdded'] as String) ?? row.savedAt,
      sourceType: row.protocol,
      remoteId: row.remoteId,
      remoteServerId: row.serverId,
      localDownloadPath: row.localPath,
      downloadAvailable: row.available,
      downloadUpdateAvailable: row.updateAvailable,
      downloadSourceMissing: row.sourceMissing,
    );
  }

  static String encodeSongMetadata(Song song) => jsonEncode({
    'title': song.title,
    'artist': song.artist,
    'nativeArtists': song.nativeArtists,
    'albumArt': song.albumArt,
    'durationMs': song.duration.inMilliseconds,
    'fileType': song.fileType,
    'sampleRate': song.sampleRate,
    'bitDepth': song.bitDepth,
    'replaygainTrackGain': song.replaygainTrackGain,
    'replaygainTrackPeak': song.replaygainTrackPeak,
    'replaygainAlbumGain': song.replaygainAlbumGain,
    'replaygainAlbumPeak': song.replaygainAlbumPeak,
    'album': song.album,
    'albumArtist': song.albumArtist,
    'trackNumber': song.trackNumber,
    'trackTotal': song.trackTotal,
    'discNumber': song.discNumber,
    'discTotal': song.discTotal,
    'year': song.year,
    'genre': song.genre,
    'filePath': song.filePath,
    'folderUri': song.folderUri,
    'relativeFolderPath': song.relativeFolderPath,
    'dateAdded': song.dateAdded?.toIso8601String(),
  });
}
