import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:flick/core/constants/metadata_constants.dart';
import 'package:flick/core/constants/metadata_inspection.dart';
import 'package:flick/data/entities/song_entity.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/services/background_metadata_service.dart';
import 'package:flick/services/music_folder_service.dart';
import 'package:flick/services/scanner/extraction_scheduler.dart';

class _FakeSongRepository implements SongRepository {
  _FakeSongRepository(this.rows);

  final List<SongEntity> rows;
  final List<List<SongEntity>> upserted = [];

  @override
  Future<List<SongEntity>> getIncompleteMetadataSongsChunk({
    required int afterId,
    required int limit,
  }) async {
    return rows
        .where((song) => song.id > afterId)
        .take(limit)
        .toList(growable: false);
  }

  @override
  Future<void> upsertScannedSongs(List<SongEntity> songs) async {
    upserted.add(List<SongEntity>.from(songs));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeMusicFolderService extends MusicFolderService {
  _FakeMusicFolderService(this.responder);

  final List<AudioFileInfo> Function(List<String> uris, bool technicalOnly)
  responder;
  final List<({List<String> uris, bool technicalOnly})> calls = [];

  @override
  Future<List<AudioFileInfo>> fetchMetadata(
    List<String> uris, {
    bool technicalOnly = false,
  }) async {
    calls.add((uris: List<String>.from(uris), technicalOnly: technicalOnly));
    return responder(uris, technicalOnly);
  }

  @override
  Future<String?> cacheUriForPlayback(
    String uri, {
    String? extensionHint,
    int? maxSizeBytes,
    int? maxStagingBytes,
  }) async {
    return null;
  }
}

class _FetchGateFolder extends _FakeMusicFolderService {
  _FetchGateFolder(this.pending) : super((_, __) => const <AudioFileInfo>[]);

  final Future<List<AudioFileInfo>> pending;
  final cancelledRequests = <String>[];

  @override
  Future<List<AudioFileInfo>> fetchMetadata(
    List<String> uris, {
    bool technicalOnly = false,
  }) {
    calls.add((uris: List<String>.from(uris), technicalOnly: technicalOnly));
    return pending;
  }

  @override
  Future<void> cancelAudioMetadata(String requestId) async {
    cancelledRequests.add(requestId);
  }
}

int _mask({
  MetadataInspectionState technical = MetadataInspectionState.failed,
  MetadataInspectionState tags = MetadataInspectionState.verified,
  MetadataInspectionState totals = MetadataInspectionState.verified,
}) {
  var mask = 0;
  mask = withMetadataInspectionState(
    mask,
    MetadataInspectionGroup.technical,
    technical,
  );
  mask = withMetadataInspectionState(mask, MetadataInspectionGroup.tags, tags);
  mask = withMetadataInspectionState(
    mask,
    MetadataInspectionGroup.totals,
    totals,
  );
  return mask;
}

SongEntity _song(
  int id, {
  required int metadataInspection,
  bool metadataComplete = false,
  int failureCount = 0,
  DateTime? lastAttempt,
}) {
  return SongEntity()
    ..id = id
    ..filePath = '/music/$id.flac'
    ..mediaStoreUri = 'content://media/external/audio/media/$id'
    ..title = 'Track $id'
    ..artist = 'Artist'
    ..album = 'Album'
    ..dateAdded = DateTime(2025)
    ..fileType = 'FLAC'
    ..durationMs = 60000
    ..sampleRate = 96000
    ..bitDepth = 24
    ..metadataInspection = metadataInspection
    ..metadataComplete = metadataComplete
    ..metadataVersion = kCurrentTrackMetadataVersion
    ..metadataFailureCount = failureCount
    ..metadataLastAttempt = lastAttempt;
}

void main() {
  testWidgets('repairs failed technical metadata with technical-only fetch', (
    tester,
  ) async {
    final now = DateTime(2026, 3, 1, 12);
    final song = _song(
      1,
      metadataInspection: _mask(),
      failureCount: 1,
      lastAttempt: now.subtract(const Duration(hours: 2)),
    );
    final repo = _FakeSongRepository([song]);
    final folder = _FakeMusicFolderService(
      (uris, technicalOnly) => [
        AudioFileInfo(
          uri: uris.single,
          name: '1.flac',
          size: 1000,
          lastModified: 1000,
          extension: 'flac',
          duration: 60000,
          sampleRate: 96000,
          bitDepth: 24,
          bitrate: '900000',
          metadataRead: true,
        ),
      ],
    );

    final service = BackgroundMetadataService(
      musicFolderService: folder,
      songRepository: repo,
      now: () => now,
    );
    final updated = await service.extractPendingMetadata();

    expect(updated, 1);
    expect(folder.calls, hasLength(1));
    expect(folder.calls.single.technicalOnly, isTrue);
    expect(folder.calls.single.uris, [song.mediaStoreUri]);
    expect(song.metadataComplete, isTrue);
    expect(song.metadataFailureCount, 0);
    expect(
      metadataInspectionState(
        song.metadataInspection,
        MetadataInspectionGroup.technical,
      ),
      MetadataInspectionState.verified,
    );
    expect(
      metadataInspectionState(
        song.metadataInspection,
        MetadataInspectionGroup.tags,
      ),
      MetadataInspectionState.verified,
    );
    expect(repo.upserted, hasLength(1));
  });

  testWidgets('backoff skips failed rows that are not due yet', (tester) async {
    final now = DateTime(2026, 3, 1, 12);
    final song = _song(
      1,
      metadataInspection: _mask(),
      failureCount: 1,
      lastAttempt: now.subtract(const Duration(minutes: 5)),
    );
    final repo = _FakeSongRepository([song]);
    final folder = _FakeMusicFolderService((uris, technicalOnly) => []);

    final service = BackgroundMetadataService(
      musicFolderService: folder,
      songRepository: repo,
      now: () => now,
    );
    final updated = await service.extractPendingMetadata();

    expect(updated, 0);
    expect(folder.calls, isEmpty);
    expect(repo.upserted, isEmpty);
  });

  testWidgets('failed extraction persists failure state and retry count', (
    tester,
  ) async {
    final now = DateTime(2026, 3, 1, 12);
    final song = _song(1, metadataInspection: 0, metadataComplete: false)
      ..metadataVersion = 0;
    final repo = _FakeSongRepository([song]);
    final folder = _FakeMusicFolderService((uris, technicalOnly) => []);

    final service = BackgroundMetadataService(
      musicFolderService: folder,
      songRepository: repo,
      now: () => now,
    );
    final updated = await service.extractPendingMetadata();

    expect(updated, 0);
    expect(song.metadataComplete, isFalse);
    expect(song.metadataFailureCount, 1);
    expect(song.metadataLastAttempt, now);
    expect(
      metadataInspectionState(
        song.metadataInspection,
        MetadataInspectionGroup.technical,
      ),
      MetadataInspectionState.failed,
    );
    expect(repo.upserted, hasLength(1));
  });

  testWidgets('cancellation suppresses metadata failure bookkeeping', (
    tester,
  ) async {
    final now = DateTime(2026, 3, 1, 12);
    final song = _song(1, metadataInspection: 0, metadataComplete: false)
      ..metadataVersion = 0;
    final repo = _FakeSongRepository([song]);
    final pending = Completer<List<AudioFileInfo>>();
    final folder = _FetchGateFolder(pending.future);
    final scheduler = ExtractionScheduler();
    addTearDown(scheduler.dispose);
    final service = BackgroundMetadataService(
      musicFolderService: folder,
      songRepository: repo,
      now: () => now,
      scheduler: scheduler,
    );
    final future = service.extractPendingMetadata();
    await tester.pump();
    expect(folder.calls, isNotEmpty);
    service.stop();
    pending.complete(const []);
    final updated = await future;
    expect(updated, 0);
    expect(song.metadataFailureCount, 0);
    expect(song.metadataComplete, isFalse);
    expect(repo.upserted, isEmpty);
    expect(folder.cancelledRequests, isNotEmpty);
  });
}
