import 'package:flick/core/constants/metadata_constants.dart';
import 'package:flick/data/entities/song_entity.dart';

/// Deterministic synthetic library used for repeatable scan baselines.
///
/// The mix is intentionally not uniform: it includes DSD, WavPack, CUE-derived
/// track pairs sharing one source file, and artwork-bearing albums so scan
/// costs are not estimated from a FLAC-only fixture.
class SyntheticScanLibrary {
  SyntheticScanLibrary({
    required this.tracks,
    required this.mix,
    required this.folderUri,
  });

  final List<SongEntity> tracks;
  final Map<String, int> mix;
  final String folderUri;
}

SyntheticScanLibrary buildSyntheticScanLibrary({
  required int trackCount,
  String folderUri = '/storage/emulated/0/Music',
  String rootPath = '/storage/emulated/0/Music',
}) {
  if (trackCount < 0) {
    throw ArgumentError.value(trackCount, 'trackCount', 'must be >= 0');
  }

  final tracks = <SongEntity>[];
  final mix = <String, int>{
    'flac': 0,
    'mp3': 0,
    'wav': 0,
    'm4a': 0,
    'ogg': 0,
    'wavpack': 0,
    'dsd': 0,
    'cueTracks': 0,
    'largeArtwork': 0,
  };

  for (var i = 0; i < trackCount; i++) {
    final cueSlot = i % 50;
    final isCueTrack = cueSlot == 3 || cueSlot == 4;
    final isDsd = i % 100 == 0 || i % 100 == 1;
    final isWavPack = !isDsd && i % 25 == 2;

    late String extension;
    late String fileType;
    late String filePath;
    int? startOffsetMs;
    int? endOffsetMs;

    if (isCueTrack) {
      final cueGroup = (i - cueSlot) ~/ 50;
      filePath = '$rootPath/cue/cue_$cueGroup/album.flac';
      startOffsetMs = cueSlot == 3 ? 0 : 240000;
      endOffsetMs = cueSlot == 3 ? 240000 : 480000;
      extension = 'flac';
      fileType = 'FLAC';
      mix['cueTracks'] = mix['cueTracks']! + 1;
      mix['flac'] = mix['flac']! + 1;
    } else if (i % 100 == 0) {
      extension = 'dsf';
      fileType = 'DSF';
      filePath = '$rootPath/dsd/track_$i.dsf';
      mix['dsd'] = mix['dsd']! + 1;
    } else if (i % 100 == 1) {
      extension = 'dff';
      fileType = 'DFF';
      filePath = '$rootPath/dsd/track_$i.dff';
      mix['dsd'] = mix['dsd']! + 1;
    } else if (isWavPack) {
      extension = 'wv';
      fileType = 'WV';
      filePath = '$rootPath/wavpack/track_$i.wv';
      mix['wavpack'] = mix['wavpack']! + 1;
    } else {
      switch (i % 10) {
        case 0:
        case 1:
        case 6:
          extension = 'flac';
          fileType = 'FLAC';
          mix['flac'] = mix['flac']! + 1;
        case 5:
          extension = 'mp3';
          fileType = 'MP3';
          mix['mp3'] = mix['mp3']! + 1;
        case 7:
          extension = 'wav';
          fileType = 'WAV';
          mix['wav'] = mix['wav']! + 1;
        case 8:
          extension = 'm4a';
          fileType = 'M4A';
          mix['m4a'] = mix['m4a']! + 1;
        case 9:
          extension = 'ogg';
          fileType = 'OGG';
          mix['ogg'] = mix['ogg']! + 1;
        default:
          extension = 'flac';
          fileType = 'FLAC';
          mix['flac'] = mix['flac']! + 1;
      }
      final subfolder = i % 10;
      filePath = '$rootPath/library/$subfolder/track_$i.$extension';
    }

    final hasArtwork = !isCueTrack
        ? i % 8 == 0
        : (i - cueSlot - 3) % 8 == 0 && cueSlot == 3;
    if (hasArtwork) {
      mix['largeArtwork'] = mix['largeArtwork']! + 1;
    }

    final isHighRes = isDsd || isWavPack || i % 4 == 0;
    final sampleRate = isDsd
        ? 2822400
        : isHighRes
        ? 96000
        : 44100;
    final bitDepth = isDsd
        ? 1
        : isHighRes
        ? 24
        : 16;
    final durationMs = isCueTrack ? 240000 : 150000 + (i % 180) * 1000;
    final fileSize = isDsd
        ? 180 * 1024 * 1024
        : isWavPack
        ? 90 * 1024 * 1024
        : isHighRes
        ? 45 * 1024 * 1024
        : 8 * 1024 * 1024;

    final artist = 'Artist ${i ~/ 37}';
    final album = 'Album ${i ~/ 11}';
    final track = SongEntity()
      ..filePath = filePath
      ..mediaStoreUri = 'content://media/external/audio/media/${i + 1}'
      ..startOffsetMs = startOffsetMs
      ..endOffsetMs = endOffsetMs
      ..title = isCueTrack
          ? 'Cue Group ${(i - cueSlot) ~/ 50} Track ${cueSlot - 2}'
          : 'Synthetic Track $i'
      ..artist = artist
      ..nativeArtists = i % 13 == 0 ? [artist, 'Featured ${i % 7}'] : [artist]
      ..album = album
      ..albumArtist = artist
      ..durationMs = durationMs
      ..trackNumber = (i % 20) + 1
      ..trackTotal = 20
      ..discNumber = (i ~/ 200) + 1
      ..discTotal = 1
      ..year = 1990 + (i % 35)
      ..genre = i % 5 == 0 ? 'Classical' : 'Rock'
      ..fileSize = fileSize
      ..fileType = fileType
      ..bitrate = isDsd ? null : (isHighRes ? 2304 : 1000)
      ..sampleRate = sampleRate
      ..bitDepth = bitDepth
      ..channels = 2
      ..albumArtPath = hasArtwork ? '/art/large_cover_${i ~/ 8}.jpg' : null
      ..folderUri = folderUri
      ..relativeFolderPath = 'Artist ${i ~/ 37}/Album ${i ~/ 11}'
      ..dateAdded = DateTime.utc(2024, 1, 1).add(Duration(seconds: i))
      ..lastModified = DateTime.utc(2025, 1, 1).add(Duration(minutes: i ~/ 10))
      ..metadataComplete = true
      ..metadataVersion = kCurrentTrackMetadataVersion
      ..hasLocalEdits = i % 97 == 0;
    tracks.add(track);
  }

  return SyntheticScanLibrary(tracks: tracks, mix: mix, folderUri: folderUri);
}
