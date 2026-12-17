import 'package:flick/models/song.dart';

/// Why a library song cannot be opened by the offline Listening Lab.
enum LabSongAvailability {
  eligible,
  network,
  dsd,
  wavPack,
  missingFile,
  missingDuration,
}

LabSongAvailability labSongAvailability(Song song) {
  if (song.isNetworkSource) return LabSongAvailability.network;
  if (song.isDsd) return LabSongAvailability.dsd;
  if (song.isWavPack) return LabSongAvailability.wavPack;
  final path = song.filePath;
  if (path == null || path.isEmpty) return LabSongAvailability.missingFile;
  return LabSongAvailability.eligible;
}

bool labSongEligible(Song song) =>
    labSongAvailability(song) == LabSongAvailability.eligible;

/// Start offset of a CUE-sheet track inside its backing file, in seconds.
double labSongBaseOffsetSeconds(Song song) {
  final startMs = song.startOffsetMs;
  if (startMs == null || startMs <= 0) return 0.0;
  return startMs / 1000.0;
}

/// Duration of the selected track, excluding CUE padding before/after it.
double labSongDurationSeconds(Song song) {
  final startMs = song.startOffsetMs ?? 0;
  final endMs = song.endOffsetMs;
  if (endMs != null && endMs > startMs) {
    return (endMs - startMs) / 1000.0;
  }
  return song.duration.inMilliseconds / 1000.0;
}

/// Lossless containers that can sensibly be used as the source of a lossy
/// comparison. Ambiguous containers such as M4A are intentionally excluded.
bool labSongIsClearlyLossless(Song song) {
  final type = song.fileType.trim().toLowerCase();
  if (type.isEmpty) {
    final path = song.filePath ?? '';
    final dot = path.lastIndexOf('.');
    if (dot < 0 || dot == path.length - 1) return false;
    return _losslessExtensions.contains(path.substring(dot + 1).toLowerCase());
  }
  return _losslessTypes.contains(type);
}

const _losslessTypes = {
  'flac',
  'wav',
  'wave',
  'aiff',
  'aif',
  'alac',
  'ape',
  'tak',
  'tta',
  'shn',
};

const _losslessExtensions = {
  'flac',
  'wav',
  'aiff',
  'aif',
  'alac',
  'ape',
  'tak',
  'tta',
  'shn',
};

bool labSameRecording(Song a, Song b) {
  if (a.id == b.id) return false;
  if (a.filePath != null && a.filePath == b.filePath) {
    final aStart = a.startOffsetMs ?? 0;
    final bStart = b.startOffsetMs ?? 0;
    return aStart == bStart;
  }
  return _normalize(a.title) == _normalize(b.title) &&
      _normalize(a.artist) == _normalize(b.artist);
}

String _normalize(String value) {
  return value
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');
}

/// Songs in the library that look like another version of [song].
List<Song> labVersionSuggestions(List<Song> songs, Song song) {
  final title = _normalize(song.title);
  if (title.isEmpty) return const [];
  final matches = songs
      .where((other) => labSongEligible(other) && labSameRecording(song, other))
      .toList();
  matches.sort((a, b) {
    final albumA = _normalize(a.album ?? '');
    final albumB = _normalize(b.album ?? '');
    final albumCompare = albumA.compareTo(albumB);
    if (albumCompare != 0) return albumCompare;
    return a.fileType.compareTo(b.fileType);
  });
  return matches;
}
