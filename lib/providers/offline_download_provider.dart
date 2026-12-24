import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database.dart';
import '../models/song.dart';
import '../services/offline_download_manager.dart';
import '../services/offline_download_repository.dart';

/// Badge-visible state for one network track's permanent offline copy.
///
/// Temporary streaming cache rows never appear here; only rows persisted in
/// [OfflineDownloadEntity] (plus their active download jobs) count.
enum OfflineBadgeStatus {
  none,
  queued,
  downloading,
  downloaded,
  updateAvailable,
  sourceMissing,
  storageUnavailable,
}

class OfflineBadgeState {
  const OfflineBadgeState(this.status, {this.percent});

  static const none = OfflineBadgeState(OfflineBadgeStatus.none);

  final OfflineBadgeStatus status;
  final int? percent;

  @override
  bool operator ==(Object other) =>
      other is OfflineBadgeState &&
      other.status == status &&
      other.percent == percent;

  @override
  int get hashCode => Object.hash(status, percent);

  @override
  String toString() =>
      'OfflineBadgeState(${status.name}${percent == null ? '' : ', $percent%'})';
}

String? offlineKeyForSong(Song song) {
  final serverId = song.remoteServerId;
  final remoteId = song.remoteId;
  if (serverId == null || remoteId == null || remoteId.isEmpty) return null;
  return OfflineDownloadRepository.familyKey(serverId, remoteId);
}

Future<Map<String, OfflineDownloadEntity>> _loadRows() async {
  if (!Database.isOpen) return const {};
  try {
    final rows = await OfflineDownloadRepository().listAll();
    return {for (final row in rows) row.identityKey: row};
  } catch (_) {
    return const {};
  }
}

Future<Map<String, OfflineDownloadJobEntity>> _loadJobs() async {
  final managerJobs = OfflineDownloadManager.instance.jobs;
  final result = <String, OfflineDownloadJobEntity>{
    for (final job in managerJobs) job.identityKey: job,
  };
  if (!Database.isOpen) return result;
  try {
    final stored = await OfflineDownloadRepository().getJobs();
    for (final job in stored) {
      result.putIfAbsent(job.identityKey, () => job);
    }
  } catch (_) {
    // Fall back to the manager's in-memory view.
  }
  return result;
}

Stream<Map<String, OfflineDownloadEntity>> _watchRows() async* {
  final trigger = StreamController<void>.broadcast();
  StreamSubscription<void>? databaseSub;
  try {
    if (Database.isOpen) {
      databaseSub =
          Database.trackWatcher(
            Database.instance.offlineDownloadEntitys.watchLazy(),
          ).listen((_) {
            if (!trigger.isClosed) trigger.add(null);
          });
    }
  } catch (_) {
    // Older test schemas may not include offline download collections.
  }
  final managerSub = OfflineDownloadManager.changes.stream.listen((_) {
    if (!trigger.isClosed) trigger.add(null);
  });
  try {
    yield await _loadRows();
    await for (final _ in trigger.stream) {
      yield await _loadRows();
    }
  } finally {
    await databaseSub?.cancel();
    await managerSub.cancel();
    await trigger.close();
  }
}

Stream<Map<String, OfflineDownloadJobEntity>> _watchJobs() async* {
  final trigger = StreamController<void>.broadcast();
  StreamSubscription<void>? databaseSub;
  try {
    if (Database.isOpen) {
      databaseSub =
          Database.trackWatcher(
            Database.instance.offlineDownloadJobEntitys.watchLazy(),
          ).listen((_) {
            if (!trigger.isClosed) trigger.add(null);
          });
    }
  } catch (_) {
    // Legacy test schemas may not include download job collections.
  }
  final managerSub = OfflineDownloadManager.changes.stream.listen((_) {
    if (!trigger.isClosed) trigger.add(null);
  });
  try {
    yield await _loadJobs();
    await for (final _ in trigger.stream) {
      yield await _loadJobs();
    }
  } finally {
    await databaseSub?.cancel();
    await managerSub.cancel();
    await trigger.close();
  }
}

/// All completed permanent download rows, keyed by [familyKey].
final offlineDownloadRowsProvider =
    StreamProvider<Map<String, OfflineDownloadEntity>>(
      (ref) => _watchRows(),
      name: 'offlineDownloadRowsProvider',
    );

/// All permanent download jobs, keyed by [familyKey].
final offlineDownloadJobsProvider =
    StreamProvider<Map<String, OfflineDownloadJobEntity>>(
      (ref) => _watchJobs(),
      name: 'offlineDownloadJobsProvider',
    );

class OfflineDownloadProgressNotifier
    extends Notifier<Map<String, OfflineDownloadProgress>> {
  @override
  Map<String, OfflineDownloadProgress> build() {
    final manager = OfflineDownloadManager.instance;
    void update() {
      state = Map<String, OfflineDownloadProgress>.unmodifiable(
        manager.progress,
      );
    }

    manager.addListener(update);
    ref.onDispose(() => manager.removeListener(update));
    return Map<String, OfflineDownloadProgress>.unmodifiable(manager.progress);
  }
}

/// Live transfer progress for active downloads, keyed by [familyKey].
/// Progress ticks are intentionally separate from persisted rows so dense song
/// lists only rebuild the single badge whose percentage changed.
final offlineDownloadProgressProvider =
    NotifierProvider<
      OfflineDownloadProgressNotifier,
      Map<String, OfflineDownloadProgress>
    >(OfflineDownloadProgressNotifier.new);

OfflineBadgeStatus _jobStatus(String? status) {
  return switch (status) {
    'running' => OfflineBadgeStatus.downloading,
    'queued' || 'waiting_wifi' => OfflineBadgeStatus.queued,
    'waiting_storage' || 'waiting_sd' => OfflineBadgeStatus.storageUnavailable,
    _ => OfflineBadgeStatus.none,
  };
}

/// Resolves one track's offline badge state from the shared snapshot.
final offlineBadgeStateProvider = Provider.family<OfflineBadgeState, String>((
  ref,
  key,
) {
  final row = ref.watch(
    offlineDownloadRowsProvider.select((async) {
      final row = async.value?[key];
      if (row == null) return null;
      return (row.available, row.updateAvailable, row.sourceMissing);
    }),
  );
  final job = ref.watch(
    offlineDownloadJobsProvider.select((async) {
      final job = async.value?[key];
      if (job == null) return null;
      return (job.status, job.receivedBytes, job.totalBytes);
    }),
  );
  final progress = ref.watch(
    offlineDownloadProgressProvider.select((map) {
      final active = map[key];
      if (active == null) return null;
      final fraction = active.fraction;
      return (active.status, fraction == null ? -1 : (fraction * 100).round());
    }),
  );

  if (job != null) {
    final status = _jobStatus(job.$1);
    if (status != OfflineBadgeStatus.none) {
      if (status == OfflineBadgeStatus.downloading) {
        if (progress != null && progress.$2 >= 0) {
          return OfflineBadgeState(status, percent: progress.$2);
        }
        if (job.$3 > 0) {
          final percent = ((job.$2 / job.$3).clamp(0.0, 1.0) * 100).round();
          return OfflineBadgeState(status, percent: percent);
        }
      }
      return OfflineBadgeState(status);
    }
  }

  if (row == null) return OfflineBadgeState.none;
  final (available, updateAvailable, sourceMissing) = row;
  if (!available) {
    return const OfflineBadgeState(OfflineBadgeStatus.storageUnavailable);
  }
  if (sourceMissing) {
    return const OfflineBadgeState(OfflineBadgeStatus.sourceMissing);
  }
  if (updateAvailable) {
    return const OfflineBadgeState(OfflineBadgeStatus.updateAvailable);
  }
  return const OfflineBadgeState(OfflineBadgeStatus.downloaded);
});

/// Aggregate offline state for an album, playlist or other track collection.
class OfflineDownloadSummary {
  const OfflineDownloadSummary({
    required this.total,
    required this.downloaded,
    required this.updateAvailable,
    required this.sourceMissing,
    required this.unavailable,
    required this.active,
    required this.receivedBytes,
    required this.totalBytes,
  });

  static const empty = OfflineDownloadSummary(
    total: 0,
    downloaded: 0,
    updateAvailable: 0,
    sourceMissing: 0,
    unavailable: 0,
    active: 0,
    receivedBytes: 0,
    totalBytes: 0,
  );

  final int total;
  final int downloaded;
  final int updateAvailable;
  final int sourceMissing;
  final int unavailable;
  final int active;
  final int receivedBytes;
  final int totalBytes;

  bool get hasAnyDownloaded => downloaded > 0;
  bool get hasAnyActive => active > 0;
  bool get isComplete =>
      total > 0 &&
      downloaded == total &&
      updateAvailable == 0 &&
      sourceMissing == 0 &&
      unavailable == 0;
  bool get hasUpdates => updateAvailable > 0;
  bool get hasMissingSource => sourceMissing > 0;
  bool get hasUnavailable => unavailable > 0;

  double? get progress {
    if (total <= 0) return null;
    return ((downloaded + activeProgress) / total).clamp(0.0, 1.0).toDouble();
  }

  double get activeProgress =>
      totalBytes > 0 ? (receivedBytes / totalBytes).clamp(0.0, 1.0) : 0.0;
}

/// Computes collection state from the already-watched maps; no Isar queries.
OfflineDownloadSummary summarizeOfflineSongs(
  Iterable<Song> songs,
  Map<String, OfflineDownloadEntity> rows,
  Map<String, OfflineDownloadJobEntity> jobs,
) {
  var total = 0;
  var downloaded = 0;
  var updateAvailable = 0;
  var sourceMissing = 0;
  var unavailable = 0;
  var active = 0;
  var receivedBytes = 0;
  var totalBytes = 0;
  final seen = <String>{};
  for (final song in songs) {
    final key = offlineKeyForSong(song);
    if (key == null || !seen.add(key)) continue;
    total++;
    final jobStatus = _jobStatus(jobs[key]?.status);
    if (jobStatus == OfflineBadgeStatus.downloading) {
      active++;
      receivedBytes += jobs[key]!.receivedBytes;
      totalBytes += jobs[key]!.totalBytes;
    } else if (jobStatus == OfflineBadgeStatus.queued) {
      active++;
    }
    final row = rows[key];
    if (row == null) {
      if (jobStatus == OfflineBadgeStatus.storageUnavailable) unavailable++;
      continue;
    }
    if (!row.available) {
      unavailable++;
    } else if (row.sourceMissing) {
      sourceMissing++;
    } else if (row.updateAvailable) {
      updateAvailable++;
    } else {
      downloaded++;
    }
  }
  return OfflineDownloadSummary(
    total: total,
    downloaded: downloaded,
    updateAvailable: updateAvailable,
    sourceMissing: sourceMissing,
    unavailable: unavailable,
    active: active,
    receivedBytes: receivedBytes,
    totalBytes: totalBytes,
  );
}
