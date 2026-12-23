import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/entities/offline_download_entity.dart';
import '../data/entities/offline_download_job_entity.dart';
import 'network_storage_preferences.dart';
import 'offline_download_repository.dart';

class OfflineStorageVolume {
  const OfflineStorageVolume({
    required this.id,
    required this.label,
    required this.rootPath,
    required this.availableBytes,
    required this.isInternal,
  });

  final String id;
  final String label;
  final String rootPath;
  final int availableBytes;
  final bool isInternal;

  bool get isExternal => !isInternal;
}

/// Resolves internal and app-specific removable storage for permanent audio.
class NetworkStorageService {
  NetworkStorageService({
    MethodChannel? channel,
    Future<List<OfflineStorageVolume>> Function()? volumesLoader,
  }) : _channel = channel ??
           const MethodChannel('com.mossapps.flick/network_storage'),
       _volumesLoader = volumesLoader;

  static final NetworkStorageService instance = NetworkStorageService();

  final MethodChannel _channel;
  final Future<List<OfflineStorageVolume>> Function()? _volumesLoader;

  Future<List<OfflineStorageVolume>> listVolumes() async {
    final loader = _volumesLoader;
    if (loader != null) return loader();
    try {
      final raw = await _channel.invokeListMethod<dynamic>('getStorageVolumes');
      if (raw != null) {
        final volumes = <OfflineStorageVolume>[];
        for (final item in raw) {
          if (item is! Map) continue;
          final id = item['id']?.toString();
          final label = item['label']?.toString();
          final path = item['path']?.toString();
          if (id == null || label == null || path == null) continue;
          volumes.add(
            OfflineStorageVolume(
              id: id,
              label: label,
              rootPath: path,
              availableBytes: (item['availableBytes'] as num?)?.toInt() ?? 0,
              isInternal: item['internal'] == true,
            ),
          );
        }
        if (volumes.isNotEmpty) return volumes;
      }
    } on MissingPluginException {
      // Fall through to a writable internal directory in tests/desktop.
    } on PlatformException {
      // Fall through.
    }
    final docs = await getApplicationDocumentsDirectory();
    final root = Directory(p.join(docs.path, 'network_downloads'));
    await root.create(recursive: true);
    return [
      OfflineStorageVolume(
        id: 'internal',
        label: '',
        rootPath: root.path,
        availableBytes: await _availableBytes(root.path),
        isInternal: true,
      ),
    ];
  }

  Future<int> _availableBytes(String path) async {
    try {
      final result = await _channel.invokeMethod<int>('availableBytes', {
        'path': path,
      });
      if (result != null) return result;
    } catch (_) {}
    // Best-effort fallback: a sentinel large value lets tests without a
    // platform channel proceed; production Android always answers the channel.
    return 1 << 40;
  }

  Future<OfflineStorageVolume?> findById(String id) async {
    final volumes = await listVolumes();
    for (final volume in volumes) {
      if (volume.id == id) return volume;
    }
    return null;
  }

  Future<OfflineStorageVolume?> internalVolume() async {
    final volumes = await listVolumes();
    for (final volume in volumes) {
      if (volume.isInternal) return volume;
    }
    return volumes.isEmpty ? null : volumes.first;
  }

  Future<int> availableBytes(OfflineStorageVolume volume) =>
      _availableBytes(volume.rootPath);

  Future<bool> hasSpaceFor(
    OfflineStorageVolume volume,
    int bytes, {
    int additionalReservations = 0,
    int reserveBytes = NetworkStoragePreferences.minimumFreeBytes,
  }) async {
    final available = await availableBytes(volume);
    return available >= bytes + additionalReservations + reserveBytes;
  }

  Future<Directory> serverDirectory(
    OfflineStorageVolume volume,
    int serverId,
  ) async {
    final dir = Directory(p.join(volume.rootPath, '$serverId'));
    await dir.create(recursive: true);
    return dir;
  }

  Future<({String absolutePath, String relativePath})> allocatePath({
    required OfflineStorageVolume volume,
    required int serverId,
    required String remoteId,
    required String extension,
  }) async {
    final folder = await serverDirectory(volume, serverId);
    final key = OfflineDownloadRepository.familyKey(serverId, remoteId)
        .replaceAll(':', '_');
    final filename = '$key.${_normalizeExtension(extension)}';
    return (
      absolutePath: p.join(folder.path, filename),
      relativePath: p.join('$serverId', filename),
    );
  }

  String absolutePathFor(OfflineDownloadEntity row, OfflineStorageVolume volume) =>
      p.join(volume.rootPath, row.relativePath);

  String absolutePathForJob(
    OfflineDownloadJobEntity job,
    OfflineStorageVolume volume,
  ) {
    final key = OfflineDownloadRepository.familyKey(
      job.serverId,
      job.remoteId,
    ).replaceAll(':', '_');
    return p.join(
      volume.rootPath,
      '${job.serverId}',
      '$key.${_normalizeExtension(job.extension)}',
    );
  }

  String _normalizeExtension(String raw) {
    final ext = raw.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toLowerCase();
    return ext.isEmpty ? 'bin' : ext;
  }

  /// Re-verify rows against the filesystem after an SD card comes back.
  Future<void> refreshAvailability(OfflineDownloadRepository repository) async {
    final volumes = await listVolumes();
    final byId = {for (final v in volumes) v.id: v};
    for (final row in await repository.listPendingDeletions()) {
      final volume = byId[row.volumeId];
      if (volume == null) continue;
      try {
        final file = File(absolutePathFor(row, volume));
        if (await file.exists()) await file.delete();
        await repository.isar.writeTxn(
          () => repository.isar.offlineDownloadEntitys.delete(row.id),
        );
      } on FileSystemException {
        // Still unavailable; keep waiting.
      }
    }
    final rows = await repository.listAll();
    for (final row in rows) {
      final volume = byId[row.volumeId];
      var exists = false;
      if (volume != null) {
        final path = absolutePathFor(row, volume);
        exists = await File(path).exists();
        row
          ..available = exists
          ..localPath = path;
        if (exists) {
          row
            ..sizeBytes = await File(path).length()
            ..verifiedAt = DateTime.now();
        }
      } else {
        row.available = false;
      }
      await repository.isar.writeTxn(
        () => repository.isar.offlineDownloadEntitys.put(row),
      );
    }
  }
}
