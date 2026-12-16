import 'package:flutter_test/flutter_test.dart';

import 'package:flick/core/constants/metadata_constants.dart';
import 'package:flick/core/constants/metadata_inspection.dart';
import 'package:flick/data/entities/song_entity.dart';
import 'package:flick/services/music_folder_service.dart';
import 'package:flick/services/scanner/metadata_merge_policy.dart';
import 'package:flick/services/scanner/metadata_planner.dart';

AudioFileInfo _meta({
  String extension = 'mp3',
  bool metadataRead = true,
  int? duration = 60000,
  int? sampleRate = 48000,
  int? bitDepth,
  String? bitrate = '320000',
  String? title,
  String? artist,
  String? album,
  String? albumArtist,
  int? trackNumber,
  int? discNumber,
  int? trackTotal,
  int? discTotal,
  String? genre,
  int? year,
  List<String>? nativeArtists,
  String name = 'track.mp3',
}) {
  return AudioFileInfo(
    uri: 'content://media/external/audio/media/1',
    name: name,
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
    albumArtist: albumArtist,
    trackNumber: trackNumber,
    discNumber: discNumber,
    trackTotal: trackTotal,
    discTotal: discTotal,
    genre: genre,
    year: year,
    nativeArtists: nativeArtists,
    metadataRead: metadataRead,
  );
}

SongEntity _song() => SongEntity()
  ..filePath = '/music/track.mp3'
  ..title = 'Old'
  ..artist = 'Old Artist'
  ..album = 'Old Album'
  ..fileType = 'MP3'
  ..durationMs = 60000
  ..sampleRate = 48000
  ..bitDepth = null
  ..bitrate = 320;

void main() {
  test('markIndexed records indexed groups and upgrades failures', () {
    final song = _song()
      ..metadataInspection = withMetadataInspectionState(
        0,
        MetadataInspectionGroup.technical,
        MetadataInspectionState.verified,
      )
      ..metadataFailureCount = 2;

    MetadataMergePolicy.markIndexed(song, file: _meta());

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
      MetadataInspectionState.indexed,
    );
    expect(
      metadataInspectionState(
        song.metadataInspection,
        MetadataInspectionGroup.totals,
      ),
      MetadataInspectionState.indexed,
    );
    expect(song.metadataComplete, isTrue);
    expect(song.metadataVersion, kCurrentTrackMetadataVersion);
    expect(song.metadataFailureCount, 0);
  });

  test('full extraction respects local edits and clears absent totals', () {
    final song = _song()
      ..hasLocalEdits = true
      ..trackTotal = 12
      ..discTotal = 2
      ..metadataVersion = 0
      ..metadataFailureCount = 2;
    final plan = MetadataPlanner.fullExtractionFor('mp3');

    final ok = MetadataMergePolicy.applyExtraction(
      song: song,
      meta: _meta(
        title: 'New',
        artist: 'New Artist',
        album: 'New Album',
        albumArtist: 'New Album Artist',
        trackTotal: null,
        discTotal: null,
        nativeArtists: ['New Artist'],
        sampleRate: 44100,
      ),
      plan: plan,
      fingerprintUnchanged: false,
    );

    expect(ok, isTrue);
    expect(song.title, 'Old');
    expect(song.artist, 'Old Artist');
    expect(song.album, 'Old Album');
    expect(song.sampleRate, 44100);
    expect(song.trackTotal, isNull);
    expect(song.discTotal, isNull);
    expect(song.metadataVersion, kCurrentTrackMetadataVersion);
    expect(song.metadataComplete, isTrue);
    expect(song.metadataFailureCount, 0);
    for (final group in [
      MetadataInspectionGroup.technical,
      MetadataInspectionGroup.tags,
      MetadataInspectionGroup.totals,
      MetadataInspectionGroup.nativeArtists,
    ]) {
      expect(
        metadataInspectionState(song.metadataInspection, group),
        MetadataInspectionState.verified,
        reason: group.name,
      );
    }
  });

  test('verified technical fields survive an absent value for same file', () {
    final song = _song()
      ..fileType = 'FLAC'
      ..bitDepth = 24
      ..sampleRate = 96000
      ..bitrate = 900
      ..metadataInspection = withMetadataInspectionState(
        withMetadataInspectionState(
          0,
          MetadataInspectionGroup.technical,
          MetadataInspectionState.verified,
        ),
        MetadataInspectionGroup.tags,
        MetadataInspectionState.verified,
      );
    final plan = MetadataPlanner.technicalProbeFor('flac');

    final ok = MetadataMergePolicy.applyExtraction(
      song: song,
      meta: _meta(
        extension: 'flac',
        duration: 60000,
        sampleRate: 96000,
        bitDepth: null,
        bitrate: null,
      ),
      plan: plan,
      fingerprintUnchanged: true,
    );

    expect(ok, isTrue);
    expect(song.sampleRate, 96000);
    expect(song.bitDepth, 24);
    expect(song.bitrate, 900);
    expect(
      metadataInspectionState(
        song.metadataInspection,
        MetadataInspectionGroup.technical,
      ),
      MetadataInspectionState.verified,
    );
  });

  test('technical probe leaves non-technical groups and version alone', () {
    final song = _song()
      ..metadataComplete = false
      ..metadataInspection = 0
      ..metadataVersion = 0;
    final plan = MetadataPlanner.technicalProbeFor('mp3');

    final ok = MetadataMergePolicy.applyExtraction(
      song: song,
      meta: _meta(sampleRate: 44100, title: 'Should Not Apply'),
      plan: plan,
      fingerprintUnchanged: false,
    );

    expect(ok, isTrue);
    expect(song.title, 'Old');
    expect(song.sampleRate, 44100);
    expect(song.metadataVersion, 0);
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
      MetadataInspectionState.uninspected,
    );
    expect(
      metadataInspectionState(
        song.metadataInspection,
        MetadataInspectionGroup.totals,
      ),
      MetadataInspectionState.uninspected,
    );
  });

  test('lossless extraction without bit depth is rejected as incomplete', () {
    final song = _song()..fileType = 'FLAC';
    final plan = MetadataPlanner.fullExtractionFor('flac');

    final ok = MetadataMergePolicy.applyExtraction(
      song: song,
      meta: _meta(
        extension: 'flac',
        sampleRate: 96000,
        bitDepth: null,
        bitrate: null,
      ),
      plan: plan,
      fingerprintUnchanged: false,
    );

    expect(ok, isFalse);
    expect(song.bitDepth, isNull);
  });

  test('confirmed absence is persisted and prevents repeat work', () {
    final song = _song()..metadataVersion = 0;
    final plan = MetadataPlanner.fullExtractionFor('mp3');
    final ok = MetadataMergePolicy.applyExtraction(
      song: song,
      meta: _meta(
        title: 'Title',
        artist: 'Artist',
        album: 'Album',
        trackTotal: null,
        discTotal: null,
      ),
      plan: plan,
      fingerprintUnchanged: false,
    );
    expect(ok, isTrue);
    expect(song.trackTotal, isNull);
    expect(song.metadataVersion, kCurrentTrackMetadataVersion);
    // Native artists were not present, so that detached group remains pending,
    // while the core metadata plan is complete.
    expect(MetadataPlanner.planForExisting(song).action, MetadataAction.skip);

    final retry = MetadataPlanner.planForExisting(
      song,
      allowFailedRetry: true,
      now: DateTime.now().add(const Duration(days: 1)),
    );
    expect(retry.action, MetadataAction.skip);
  });

  test('technical probe on CUE row preserves track duration', () {
    final song = _song()
      ..fileType = 'FLAC'
      ..startOffsetMs = 0
      ..endOffsetMs = 45000
      ..durationMs = 45000;
    final plan = MetadataPlanner.technicalProbeFor('flac');

    final ok = MetadataMergePolicy.applyExtraction(
      song: song,
      meta: _meta(
        extension: 'flac',
        duration: 240000,
        sampleRate: 96000,
        bitDepth: 24,
        bitrate: '2304000',
      ),
      plan: plan,
      fingerprintUnchanged: true,
    );

    expect(ok, isTrue);
    expect(song.durationMs, 45000);
    expect(song.sampleRate, 96000);
    expect(song.bitDepth, 24);
  });

  test('markFailure records failed groups, count and timestamp', () {
    final song = _song()
      ..metadataInspection = withMetadataInspectionState(
        0,
        MetadataInspectionGroup.tags,
        MetadataInspectionState.verified,
      );
    final now = DateTime(2026, 2, 3);
    MetadataMergePolicy.markFailure(
      song: song,
      plan: MetadataPlanner.technicalProbeFor('mp3'),
      now: now,
    );

    expect(song.metadataFailureCount, 1);
    expect(song.metadataLastAttempt, now);
    expect(song.metadataComplete, isFalse);
    expect(
      metadataInspectionState(
        song.metadataInspection,
        MetadataInspectionGroup.technical,
      ),
      MetadataInspectionState.failed,
    );
    expect(
      metadataInspectionState(
        song.metadataInspection,
        MetadataInspectionGroup.tags,
      ),
      MetadataInspectionState.verified,
    );
  });
}
