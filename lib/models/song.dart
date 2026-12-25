import 'package:flick/l10n/l10n.dart';
import 'package:flick/services/artist_name_parser.dart';

/// Song data model for Flick Player.
class Song {
  /// Unique identifier for the song
  final String id;

  /// Song title
  final String title;

  /// Artist name as credited in the file (the display string, unchanged).
  final String artist;

  /// Individual artists supplied explicitly by the file's tags.
  final List<String> nativeArtists;

  /// Path or URL to album art (nullable if no art available)
  final String? albumArt;

  /// Duration of the song
  final Duration duration;

  /// File type/codec (e.g., "FLAC", "MP3", "WAV", "AAC")
  final String fileType;

  /// Audio resolution (e.g., "24-bit/96kHz", "16-bit/44.1kHz")
  final String? resolution;

  /// Structured sample rate in Hz when available.
  final int? sampleRate;

  /// Structured bit depth when available.
  final int? bitDepth;

  /// ReplayGain loudness gain for the track (dB).
  final double? replaygainTrackGain;

  /// ReplayGain track peak (linear).
  final double? replaygainTrackPeak;

  /// ReplayGain loudness gain for the whole album (dB).
  final double? replaygainAlbumGain;

  /// ReplayGain album peak (linear).
  final double? replaygainAlbumPeak;

  /// Start offset in milliseconds (for CUE sheet tracks)
  final int? startOffsetMs;

  /// End offset in milliseconds (for CUE sheet tracks)
  final int? endOffsetMs;

  /// Ripper name from log file
  final String? ripper;

  /// Read mode from log file
  final String? readMode;

  /// AccurateRip verified status
  final bool? accurateRip;

  /// Test CRC from log file
  final String? testCrc;

  /// Copy CRC from log file
  final String? copyCrc;

  /// Album name (optional)
  final String? album;

  /// Album artist (optional, used for compilations)
  final String? albumArtist;

  /// Track number within the album
  final int? trackNumber;

  /// Total number of tracks on this disc, when tagged
  final int? trackTotal;

  /// Disc number within a multi-disc release
  final int? discNumber;

  /// Total number of discs in the release, when tagged
  final int? discTotal;

  /// Year of release
  final int? year;

  /// Genre
  final String? genre;

  /// File path on device
  final String? filePath;

  /// MediaStore content URI recorded when this song was indexed from
  /// MediaStore. Used as a fallback when Android denies raw-path access.
  final String? mediaStoreUri;

  /// URI of the folder containing this song
  final String? folderUri;

  /// Directory path relative to the scanned root, recorded at scan time using
  /// on-disk display names ('Hindi/Album'; '' directly under the root). Null
  /// when not recorded; the path is then reconstructed from [folderUri] and
  /// [filePath].
  final String? relativeFolderPath;

  /// Date the song was added to the library
  final DateTime? dateAdded;

  /// True when the song came from an external app handoff.
  final bool isExternal;

  /// Package name of the app that handed this song to Flick.
  final String? sourcePackage;

  /// Where this song came from: null = local file, otherwise one of
  /// 'subsonic' | 'webdav' | 'jellyfin'.
  final String? sourceType;

  /// The server's song id (Subsonic song id, WebDAV file URL, Jellyfin Item.Id).
  final String? remoteId;

  /// [NetworkServerEntity.id] of the server this song was synced from.
  final int? remoteServerId;

  /// Hidden from normal library browsing by a selective server sync scope.
  final bool hiddenBySourceScope;

  /// Permanent offline copy metadata, when one exists for this track.
  final String? localDownloadPath;
  final bool downloadAvailable;
  final bool downloadUpdateAvailable;
  final bool downloadSourceMissing;

  const Song({
    required this.id,
    required this.title,
    required this.artist,
    this.nativeArtists = const [],
    this.albumArt,
    required this.duration,
    required this.fileType,
    this.resolution,
    this.sampleRate,
    this.bitDepth,
    this.replaygainTrackGain,
    this.replaygainTrackPeak,
    this.replaygainAlbumGain,
    this.replaygainAlbumPeak,
    this.startOffsetMs,
    this.endOffsetMs,
    this.ripper,
    this.readMode,
    this.accurateRip,
    this.testCrc,
    this.copyCrc,
    this.album,
    this.albumArtist,
    this.trackNumber,
    this.trackTotal,
    this.discNumber,
    this.discTotal,
    this.year,
    this.genre,
    this.filePath,
    this.mediaStoreUri,
    this.folderUri,
    this.relativeFolderPath,
    this.dateAdded,
    this.isExternal = false,
    this.sourcePackage,
    this.sourceType,
    this.remoteId,
    this.remoteServerId,
    this.hiddenBySourceScope = false,
    this.localDownloadPath,
    this.downloadAvailable = false,
    this.downloadUpdateAvailable = false,
    this.downloadSourceMissing = false,
  });

  bool get hasPermanentDownload => localDownloadPath != null;

  bool get isFromLocker => sourcePackage == 'com.mossapps.locker';

  /// Artists this track belongs to under the current library preferences.
  List<String> get resolvedArtists =>
      ArtistNameParser.resolve(artist: artist, nativeArtists: nativeArtists);

  bool get isNetworkSource => sourceType != null || remoteServerId != null;

  /// Stable source group key used for source-aware album/artist identities.
  String get sourceIdentity =>
      remoteServerId != null ? 'server:$remoteServerId' : 'local';

  static const _dsdExtensions = {'dsf', 'dff'};
  static const _wavpackExtension = 'wv';
  static const _dsdBitRates = {
    2822400,
    5644800,
    11289600,
    22579200,
    45158400,
    90316800,
  };

  static bool _isKnownDsdBitRate(int? rate) =>
      rate != null && _dsdBitRates.contains(rate);

  bool get isDsd {
    final ft = fileType.toUpperCase();
    if (ft == 'DSF' || ft == 'DFF' || ft == 'DSD' || ft == 'WV-DSD') {
      return true;
    }
    final ext = filePath?.split('.').last.toLowerCase() ?? '';
    if (_dsdExtensions.contains(ext)) return true;
    if (ext == _wavpackExtension) {
      return _isKnownDsdBitRate(sampleRate);
    }
    // Rate-only fallback for legacy rows without a container type. Only exact
    // DSD bit rates qualify: a high-rate PCM file must never be labelled DSD.
    return fileType.isEmpty && _isKnownDsdBitRate(sampleRate);
  }

  /// WavPack container (DSD or PCM payload). The Android system tier cannot
  /// open WavPack, so these files always need the Rust engine.
  bool get isWavPack {
    final ft = fileType.toUpperCase();
    if (ft == 'WV' || ft == 'WV-DSD' || ft == 'WAVPACK') return true;
    final ext = filePath?.split('.').last.toLowerCase() ?? '';
    return ext == _wavpackExtension;
  }

  /// Whether playback needs the Rust engine because the Android system
  /// decoder (just_audio/ExoPlayer) cannot decode this container.
  bool get requiresRustDecoder => isDsd || isWavPack;

  String get dsdRateLabel {
    if (!isDsd) return '';
    final rate = sampleRate ?? 0;
    if (rate >= 90316800) return 'DSD2048';
    if (rate >= 45158400) return 'DSD1024';
    if (rate >= 22579200) return 'DSD512';
    if (rate >= 11289600) return 'DSD256';
    if (rate >= 5644800) return 'DSD128';
    if (rate >= 2822400) return 'DSD64';
    return 'DSD';
  }

  /// DSD1024 and DSD2048 are decoded by the Rust engine, but neither rate has
  /// been verified on real DAC hardware. They are surfaced as experimental
  /// until a device test is on record.
  bool get isExperimentalDsd =>
      dsdRateLabel == 'DSD1024' || dsdRateLabel == 'DSD2048';

  /// Acknowledgment key for the experimental-DSD warning, or null when the
  /// track is not an experimental resolution.
  String? get experimentalDsdTier => isExperimentalDsd ? dsdRateLabel : null;

  /// Highest PCM rate the Rust decimator targets for a managed output.
  /// This mirrors `DsdRate::MAX_PCM_TARGET`; the engine may choose a lower
  /// family rate and resample. It is a prewarm hint, not a wire claim.
  static int? dsdToPcmRate(int? dsdRate) {
    if (!_isKnownDsdBitRate(dsdRate)) return null;
    return 176400;
  }

  /// Standard DoP carrier: the DSD bit rate divided by 16. Exact rates only;
  /// an unknown rate must not be guessed into a wire format.
  static int? dsdToDopRate(int? dsdRate) {
    if (!_isKnownDsdBitRate(dsdRate)) return null;
    return dsdRate! ~/ 16;
  }

  /// Format duration as mm:ss or hh:mm:ss
  String get formattedDuration {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  /// Create a copy with modified fields
  Song copyWith({
    String? id,
    String? title,
    String? artist,
    List<String>? nativeArtists,
    String? albumArt,
    Duration? duration,
    String? fileType,
    String? resolution,
    int? sampleRate,
    int? bitDepth,
    double? replaygainTrackGain,
    double? replaygainTrackPeak,
    double? replaygainAlbumGain,
    double? replaygainAlbumPeak,
    int? startOffsetMs,
    int? endOffsetMs,
    String? ripper,
    String? readMode,
    bool? accurateRip,
    String? testCrc,
    String? copyCrc,
    String? album,
    String? albumArtist,
    int? trackNumber,
    int? trackTotal,
    int? discNumber,
    int? discTotal,
    int? year,
    String? genre,
    String? filePath,
    String? mediaStoreUri,
    String? folderUri,
    String? relativeFolderPath,
    DateTime? dateAdded,
    bool? isExternal,
    String? sourcePackage,
    String? sourceType,
    String? remoteId,
    int? remoteServerId,
    bool? hiddenBySourceScope,
    String? localDownloadPath,
    bool? downloadAvailable,
    bool? downloadUpdateAvailable,
    bool? downloadSourceMissing,
  }) {
    return Song(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      nativeArtists:
          nativeArtists ??
          (artist == null || artist == this.artist
              ? this.nativeArtists
              : const []),
      albumArt: albumArt ?? this.albumArt,
      duration: duration ?? this.duration,
      fileType: fileType ?? this.fileType,
      resolution: resolution ?? this.resolution,
      sampleRate: sampleRate ?? this.sampleRate,
      bitDepth: bitDepth ?? this.bitDepth,
      replaygainTrackGain: replaygainTrackGain ?? this.replaygainTrackGain,
      replaygainTrackPeak: replaygainTrackPeak ?? this.replaygainTrackPeak,
      replaygainAlbumGain: replaygainAlbumGain ?? this.replaygainAlbumGain,
      replaygainAlbumPeak: replaygainAlbumPeak ?? this.replaygainAlbumPeak,
      startOffsetMs: startOffsetMs ?? this.startOffsetMs,
      endOffsetMs: endOffsetMs ?? this.endOffsetMs,
      ripper: ripper ?? this.ripper,
      readMode: readMode ?? this.readMode,
      accurateRip: accurateRip ?? this.accurateRip,
      testCrc: testCrc ?? this.testCrc,
      copyCrc: copyCrc ?? this.copyCrc,
      album: album ?? this.album,
      albumArtist: albumArtist ?? this.albumArtist,
      trackNumber: trackNumber ?? this.trackNumber,
      trackTotal: trackTotal ?? this.trackTotal,
      discNumber: discNumber ?? this.discNumber,
      discTotal: discTotal ?? this.discTotal,
      year: year ?? this.year,
      genre: genre ?? this.genre,
      filePath: filePath ?? this.filePath,
      mediaStoreUri: mediaStoreUri ?? this.mediaStoreUri,
      folderUri: folderUri ?? this.folderUri,
      relativeFolderPath: relativeFolderPath ?? this.relativeFolderPath,
      dateAdded: dateAdded ?? this.dateAdded,
      isExternal: isExternal ?? this.isExternal,
      sourcePackage: sourcePackage ?? this.sourcePackage,
      sourceType: sourceType ?? this.sourceType,
      remoteId: remoteId ?? this.remoteId,
      remoteServerId: remoteServerId ?? this.remoteServerId,
      hiddenBySourceScope: hiddenBySourceScope ?? this.hiddenBySourceScope,
      localDownloadPath: localDownloadPath ?? this.localDownloadPath,
      downloadAvailable: downloadAvailable ?? this.downloadAvailable,
      downloadUpdateAvailable:
          downloadUpdateAvailable ?? this.downloadUpdateAvailable,
      downloadSourceMissing:
          downloadSourceMissing ?? this.downloadSourceMissing,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Song && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'Song(id: $id, title: $title, artist: $artist)';
  }

  /// Sample songs for UI development and testing
  static List<Song> get sampleSongs => [
    Song(
      id: '1',
      title: l10n.midnightDreams,
      artist: l10n.auroraSounds,
      duration: const Duration(minutes: 4, seconds: 32),
      fileType: 'FLAC',
      resolution: '24-bit/96kHz',
      album: l10n.nocturnal,
    ),
    Song(
      id: '2',
      title: l10n.electricSunset,
      artist: l10n.neonPulse,
      duration: const Duration(minutes: 3, seconds: 45),
      fileType: 'MP3',
      resolution: '320kbps',
      album: l10n.synthwaveCity,
    ),
    Song(
      id: '3',
      title: l10n.oceanWaves,
      artist: l10n.calmFrequencies,
      duration: Duration(minutes: 5, seconds: 18),
      fileType: 'FLAC',
      resolution: '16-bit/44.1kHz',
      album: l10n.natureAmbient,
    ),
    Song(
      id: '4',
      title: l10n.starlightSerenade,
      artist: l10n.cosmicOrchestra,
      duration: Duration(minutes: 6, seconds: 02),
      fileType: 'WAV',
      resolution: '32-bit/192kHz',
      album: l10n.spaceOdyssey,
    ),
    Song(
      id: '5',
      title: l10n.urbanEchoes,
      artist: l10n.cityBeats,
      duration: Duration(minutes: 3, seconds: 21),
      fileType: 'AAC',
      resolution: '256kbps',
      album: l10n.metropolitan,
    ),
    Song(
      id: '6',
      title: l10n.velvetNoir,
      artist: l10n.shadowJazz,
      duration: Duration(minutes: 4, seconds: 55),
      fileType: 'FLAC',
      resolution: '24-bit/48kHz',
      album: l10n.lateNightSessions,
    ),
    Song(
      id: '7',
      title: l10n.crystalCaverns,
      artist: l10n.etherealTones,
      duration: Duration(minutes: 7, seconds: 12),
      fileType: 'FLAC',
      resolution: '24-bit/96kHz',
      album: l10n.deepEarth,
    ),
    Song(
      id: '8',
      title: l10n.neonNights,
      artist: l10n.retroFuture,
      duration: Duration(minutes: 4, seconds: 08),
      fileType: 'MP3',
      resolution: '320kbps',
      album: '1984',
    ),
    Song(
      id: '9',
      title: l10n.whisperedSecrets,
      artist: l10n.asmrDreams,
      duration: Duration(minutes: 8, seconds: 45),
      fileType: 'WAV',
      resolution: '24-bit/48kHz',
      album: l10n.whisperWorld,
    ),
    Song(
      id: '10',
      title: l10n.thunderRoad,
      artist: l10n.stormChasers,
      duration: Duration(minutes: 5, seconds: 33),
      fileType: 'FLAC',
      resolution: '16-bit/44.1kHz',
      album: l10n.wildWeather,
    ),
  ];
}
