import 'package:flutter_test/flutter_test.dart';

import 'package:flick/core/constants/metadata_constants.dart';
import 'package:flick/core/constants/metadata_inspection.dart';
import 'package:flick/data/entities/song_entity.dart';
import 'package:flick/services/music_folder_service.dart';
import 'package:flick/services/scanner/metadata_planner.dart';

AudioFileInfo _file({
  String extension = 'flac',
  int? duration = 60000,
  int? sampleRate = 96000,
  int? bitDepth = 24,
  String? bitrate = '900000',
  String? title,
  String? artist,
  String? album,
  bool metadataRead = false,
}) {
  return AudioFileInfo(
    uri: 'content://media/external/audio/media/1',
    name: 'track.$extension',
    size: 1000,
    lastModified: 1000,
    extension: extension,
    duration: duration,
    sampleRate: sampleRate,
    bitDepth: bitDepth,
    bitrate: bitrate,
    title: title,
    artist: artist,
    album: album,
    metadataRead: metadataRead,
  );
}

int _mask({
  MetadataInspectionState technical = MetadataInspectionState.verified,
  MetadataInspectionState tags = MetadataInspectionState.verified,
  MetadataInspectionState totals = MetadataInspectionState.verified,
  MetadataInspectionState nativeArtists = MetadataInspectionState.uninspected,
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
  mask = withMetadataInspectionState(
    mask,
    MetadataInspectionGroup.nativeArtists,
    nativeArtists,
  );
  return mask;
}

SongEntity _song({
  String fileType = 'FLAC',
  int? durationMs = 60000,
  int? sampleRate = 96000,
  int? bitDepth = 24,
  int? bitrate = 900,
  int metadataInspection = 0,
  bool metadataComplete = true,
  int metadataVersion = kCurrentTrackMetadataVersion,
  int metadataFailureCount = 0,
  DateTime? metadataLastAttempt,
}) {
  return SongEntity()
    ..filePath = '/music/track.flac'
    ..title = 'Track'
    ..artist = 'Artist'
    ..album = 'Album'
    ..fileType = fileType
    ..durationMs = durationMs
    ..sampleRate = sampleRate
    ..bitDepth = bitDepth
    ..bitrate = bitrate
    ..metadataInspection = metadataInspection
    ..metadataComplete = metadataComplete
    ..metadataVersion = metadataVersion
    ..metadataFailureCount = metadataFailureCount
    ..metadataLastAttempt = metadataLastAttempt;
}

void main() {
  test('sufficient indexed metadata needs no file-open extraction', () {
    final plan = MetadataPlanner.planForDiscovered(
      file: _file(),
      fingerprintMatches: false,
    );
    expect(plan.action, MetadataAction.useIndexed);
    expect(plan.needsExtraction, isFalse);
    expect(plan.engine, MetadataEngine.none);
  });

  test('lossless missing bit depth triggers a technical-only probe', () {
    final plan = MetadataPlanner.planForDiscovered(
      file: _file(
        bitDepth: null,
        title: 'Track',
        artist: 'Artist',
        album: 'Album',
      ),
      fingerprintMatches: false,
    );
    expect(plan.action, MetadataAction.technicalProbe);
    expect(plan.technicalOnly, isTrue);
    expect(plan.engine, MetadataEngine.android);
    expect(plan.requestedGroups, {MetadataInspectionGroup.technical});
  });

  test('lossy formats legitimately lack bit depth and stay indexed', () {
    final plan = MetadataPlanner.planForDiscovered(
      file: _file(extension: 'mp3', bitDepth: null),
      fingerprintMatches: false,
    );
    expect(plan.action, MetadataAction.useIndexed);
  });

  test('WavPack and DSD route to Rust extraction', () {
    for (final extension in ['wv', 'dsf', 'dff']) {
      final plan = MetadataPlanner.planForDiscovered(
        file: _file(extension: extension),
        fingerprintMatches: false,
        includeRust: true,
      );
      expect(plan.action, MetadataAction.fullExtraction, reason: extension);
      expect(plan.engine, MetadataEngine.rust, reason: extension);
      expect(plan.isRustExtraction, isTrue, reason: extension);
    }
  });

  test('legacy adoption requires seeded technical fields', () {
    final missingRate = _song(sampleRate: null);
    expect(MetadataPlanner.effectiveInspectionMask(missingRate), 0);
    expect(
      MetadataPlanner.planForExisting(missingRate).action,
      isNot(MetadataAction.skip),
    );

    final complete = _song();
    expect(
      MetadataPlanner.planForExisting(complete).skipReason,
      MetadataSkipReason.legacyAdopted,
    );
  });

  test('verified unchanged rows skip; native artist refresh is detached', () {
    final song = _song(
      metadataInspection: _mask(
        nativeArtists: MetadataInspectionState.uninspected,
      ),
    );
    final plan = MetadataPlanner.planForExisting(song);
    expect(plan.action, MetadataAction.skip);
    expect(plan.skipReason, MetadataSkipReason.unchangedVerified);
  });

  test('old metadata version requests a full extraction', () {
    final song = _song(
      metadataInspection: _mask(),
      metadataVersion: kCurrentTrackMetadataVersion - 1,
    );
    final plan = MetadataPlanner.planForExisting(song);
    expect(plan.action, MetadataAction.fullExtraction);
    expect(plan.reason, contains('outdated'));
  });

  test('failed extraction is retried with bounded backoff', () {
    final last = DateTime(2026, 1, 1, 12);
    final song = _song(
      metadataInspection: _mask(
        technical: MetadataInspectionState.failed,
        tags: MetadataInspectionState.uninspected,
        totals: MetadataInspectionState.uninspected,
      ),
      metadataComplete: false,
      metadataFailureCount: 1,
      metadataLastAttempt: last,
    );

    expect(
      MetadataPlanner.planForExisting(song).skipReason,
      MetadataSkipReason.failedAwaitingRetry,
    );
    expect(
      MetadataPlanner.planForExisting(
        song,
        allowFailedRetry: true,
        now: last.add(const Duration(minutes: 30)),
      ).skipReason,
      MetadataSkipReason.failedAwaitingRetry,
    );
    final due = MetadataPlanner.planForExisting(
      song,
      allowFailedRetry: true,
      now: last.add(const Duration(hours: 2)),
    );
    expect(due.action, MetadataAction.fullExtraction);

    final exhausted = _song(
      metadataInspection: _mask(
        technical: MetadataInspectionState.failed,
        tags: MetadataInspectionState.uninspected,
        totals: MetadataInspectionState.uninspected,
      ),
      metadataComplete: false,
      metadataFailureCount: 3,
      metadataLastAttempt: last,
    );
    expect(
      MetadataPlanner.planForExisting(
        exhausted,
        allowFailedRetry: true,
        now: last.add(const Duration(days: 30)),
      ).skipReason,
      MetadataSkipReason.failedAwaitingRetry,
    );
  });

  test('indexed technical gap plans a targeted repair probe', () {
    final song = _song(
      metadataInspection: _mask(technical: MetadataInspectionState.indexed),
      bitDepth: null,
    );
    final plan = MetadataPlanner.planForExisting(song);
    expect(plan.action, MetadataAction.technicalProbe);
    expect(plan.requestedGroups, {MetadataInspectionGroup.technical});
  });

  test('discovery can repair a stale indexed row from rich file fields', () {
    final song = _song(
      metadataInspection: _mask(technical: MetadataInspectionState.indexed),
      bitDepth: null,
    );
    final plan = MetadataPlanner.planForDiscovered(
      file: _file(bitDepth: 24),
      existing: song,
      fingerprintMatches: true,
    );
    expect(plan.action, MetadataAction.useIndexed);
  });
}
