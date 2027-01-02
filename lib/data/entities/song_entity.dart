import 'package:isar_community/isar.dart';

part 'song_entity.g.dart';

/// Database entity for storing song metadata.
@collection
class SongEntity {
  Id id = Isar.autoIncrement;

  /// File path or content URI for the song
  @Index(composite: [CompositeIndex('startOffsetMs')], unique: true)
  late String filePath;

  /// MediaStore content URI used for Android metadata refreshes.
  @Index()
  String? mediaStoreUri;

  /// Start offset in milliseconds (for CUE sheet tracks)
  int? startOffsetMs;

  /// End offset in milliseconds (for CUE sheet tracks)
  int? endOffsetMs;

  /// Title of the song
  @Index()
  late String title;

  /// Artist name
  late String artist;

  /// Album name
  String? album;

  /// Album artist
  String? albumArtist;

  /// Duration in milliseconds
  int? durationMs;

  /// Track number
  int? trackNumber;

  /// Total number of tracks on this disc, when tagged.
  int? trackTotal;

  /// Disc number
  int? discNumber;

  /// Total number of discs in the release, when tagged.
  int? discTotal;

  /// Year of release
  int? year;

  /// Genre
  String? genre;

  /// File size in bytes
  int? fileSize;

  /// File type (e.g., mp3, flac, wav)
  String? fileType;

  /// Bitrate in kbps
  int? bitrate;

  /// Sample rate in Hz
  int? sampleRate;

  /// Number of audio channels
  int? channels;

  /// Bit depth
  int? bitDepth;

  /// ReplayGain loudness gain for the track (dB).
  double? replaygainTrackGain;

  /// ReplayGain track peak (linear).
  double? replaygainTrackPeak;

  /// ReplayGain loudness gain for the whole album (dB).
  double? replaygainAlbumGain;

  /// ReplayGain album peak (linear).
  double? replaygainAlbumPeak;

  /// Ripper name from log file
  String? ripper;

  /// Read mode from log file
  String? readMode;

  /// AccurateRip verified status
  bool? accurateRip;

  /// Test CRC from log file
  String? testCrc;

  /// Copy CRC from log file
  String? copyCrc;

  /// Path to album art (if extracted)
  String? albumArtPath;

  /// URI of the folder containing this song
  @Index()
  String? folderUri;

  /// Directory path relative to the scanned root, recorded during scans using
  /// on-disk display names ('Hindi/Album'; '' directly under the root). Null
  /// when unresolved, including legacy rows not yet backfilled by a scan.
  String? relativeFolderPath;

  /// Date the song was added to the library
  @Index()
  late DateTime dateAdded;

  /// Last time metadata was updated
  @Index()
  DateTime? lastModified;

  /// Whether all metadata fields (sampleRate, bitDepth, discNumber) have been
  /// extracted. false means background extraction is still pending.
  @Index()
  bool metadataComplete = false;

  /// Version of the metadata extraction pass that produced this row. Rows with
  /// an older version are re-read on the next library scan so newly supported
  /// fields (such as track/disc totals) are backfilled.
  int metadataVersion = 0;

  /// Two-bit inspection state per [MetadataInspectionGroup], packed into an
  /// int. Distinguishes indexed-only acceptance, successful extraction
  /// (including confirmed absence), and failed extraction.
  int metadataInspection = 0;

  /// Bounded retry bookkeeping for failed metadata extraction.
  int metadataFailureCount = 0;

  /// Time of the most recent extraction attempt, used for retry backoff.
  DateTime? metadataLastAttempt;

  /// Whether the user has edited metadata locally (title, artist, album, etc.).
  /// When true, text metadata fields are preserved during library rescans instead
  /// of being overwritten by file tags.
  @Index()
  bool hasLocalEdits = false;

  /// Where this song came from: null = local file, otherwise one of
  /// 'subsonic' | 'webdav' | 'jellyfin' | 'upnp' | 'smb'.
  @Index()
  String? sourceType;

  /// The server's song id (Subsonic song id, WebDAV file URL, Jellyfin Item.Id).
  @Index()
  String? remoteId;

  /// [NetworkServerEntity.id] of the server this song was synced from.
  @Index()
  int? remoteServerId;

  /// Hidden from normal library browsing because its folder/library is outside
  /// the selected sync scope. The row, edits and playlist references are kept.
  ///
  /// Deliberately not indexed and never queried through an Isar bool filter:
  /// Isar does not backfill a property added to a legacy collection, so an
  /// index or filter would silently omit every pre-existing local song. Scope
  /// visibility is applied in Dart after reading rows instead.
  bool hiddenBySourceScope = false;

  /// Artist tag values read from the file. Null means they have not been read;
  /// an empty list means there are no values or the artist was edited locally.
  List<String>? nativeArtists;

  /// Preferred remote stream location for protocols whose stable track id is
  /// not itself a URL (currently UPnP/DLNA).
  String? networkResourceUrl;

  /// Ordered original-quality fallback locations for the current track.
  List<String> networkResourceUrls = [];

  /// Content revision whose remote tags were already read and applied. A later
  /// listing with the same revision must not overwrite those tags with
  /// path-derived placeholders.
  String? remoteMetadataRevision;

  /// How managed artwork referenced by [albumArtPath] was obtained: 'e'
  /// (embedded), 'f' (folder cover), 'n' (network), or 'x' (other). Kept
  /// separate from the content-addressed filename so identical images share
  /// one file without losing per-song freshness information.
  ///
  /// The Isar name sorts after existing properties so legacy property ids stay
  /// stable when these fields are added to an existing database.
  @Name('zArtworkSourceKind')
  String? artworkSourceKind;

  /// Digest of the source fingerprint that produced [albumArtPath]. Compared
  /// with the current source to detect replaced folder covers or audio files.
  @Name('zArtworkSourceFingerprint')
  String? artworkSourceFingerprint;

  /// Resolved file for a protocol cover marker in [albumArtPath].
  @Name('zCachedNetworkArtworkPath')
  String? cachedNetworkArtworkPath;
}
