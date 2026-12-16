import '../../core/constants/metadata_constants.dart';
import '../../core/constants/metadata_inspection.dart';
import '../../core/utils/audio_metadata_utils.dart';
import '../../data/entities/song_entity.dart';
import '../music_folder_service.dart';
import 'metadata_planner.dart';

/// Central metadata merge and inspection-state policy.
///
/// Scanner and background paths call this instead of hand-writing field
/// precedence. Local edits always win; verified fidelity is never erased by an
/// absent result for the same fingerprint; successful reads record confirmed
/// absence so optional tags are not retried forever.
class MetadataMergePolicy {
  MetadataMergePolicy._();

  static int? _positive(int? value) =>
      value != null && value > 0 ? value : null;

  static bool _isComplete(MetadataInspectionState state) =>
      state == MetadataInspectionState.indexed ||
      state == MetadataInspectionState.verified;

  static MetadataInspectionState _preserveComplete(
    MetadataInspectionState current,
    MetadataInspectionState incoming,
  ) {
    // Indexed metadata can be upgraded to verified, but a later discovery pass
    // must never downgrade an already verified group.
    if (current == MetadataInspectionState.verified) return current;
    return incoming;
  }

  static void markIndexed(
    SongEntity song, {
    required AudioFileInfo file,
    DateTime? now,
  }) {
    final sampleRate = _positive(file.sampleRate);
    if (sampleRate != null) song.sampleRate = sampleRate;
    final bitDepth = _positive(file.bitDepth);
    if (bitDepth != null) song.bitDepth = bitDepth;
    final duration = _positive(file.duration);
    if (duration != null) song.durationMs = duration;
    final bitrate = int.tryParse(file.bitrate ?? '');
    if (bitrate != null && bitrate > 0) {
      song.bitrate = AudioMetadataUtils.bitrateFromBitsPerSecond(bitrate);
    }

    markIndexedState(song, now: now);
  }

  /// Marks indexed discovery metadata groups without rewriting fields. Used
  /// when a row already has authoritative values from another source (CUE).
  static void markIndexedState(SongEntity song, {DateTime? now}) {
    var mask = song.metadataInspection;
    for (final group in const {
      MetadataInspectionGroup.technical,
      MetadataInspectionGroup.tags,
      MetadataInspectionGroup.totals,
    }) {
      final current = metadataInspectionState(mask, group);
      mask = withMetadataInspectionState(
        mask,
        group,
        _preserveComplete(current, MetadataInspectionState.indexed),
      );
    }
    song.metadataInspection = mask;
    final technicalState = metadataInspectionState(
      mask,
      MetadataInspectionGroup.technical,
    );
    song.metadataComplete = _isComplete(technicalState);
    song.metadataVersion = kCurrentTrackMetadataVersion;
    song.metadataFailureCount = 0;
    song.metadataLastAttempt = now ?? DateTime.now();
  }

  /// Applies a metadata extraction result and updates group states.
  ///
  /// Returns true when the result was a successful inspection that should be
  /// persisted. Failure bookkeeping is handled by [markFailure].
  static bool applyExtraction({
    required SongEntity song,
    required AudioFileInfo meta,
    required MetadataPlan plan,
    required bool fingerprintUnchanged,
    DateTime? now,
  }) {
    if (!meta.metadataRead) return false;

    final priorMask = MetadataPlanner.effectiveInspectionMask(song);
    final priorTechnical = metadataInspectionState(
      priorMask,
      MetadataInspectionGroup.technical,
    );
    final preserveTechnical =
        fingerprintUnchanged && _isComplete(priorTechnical);

    if (plan.requestsGroup(MetadataInspectionGroup.technical)) {
      final sampleRate = _positive(meta.sampleRate);
      final bitDepth = _positive(meta.bitDepth);
      final duration = _positive(meta.duration);
      final rawBitrate = int.tryParse(meta.bitrate ?? '');
      final bitrate = rawBitrate != null && rawBitrate > 0
          ? AudioMetadataUtils.bitrateFromBitsPerSecond(rawBitrate)
          : null;
      // CUE rows own their per-track duration from the sheet indices; a
      // file-level technical probe must not replace it with the whole-file
      // duration.
      final preserveTrackDuration =
          song.startOffsetMs != null || song.endOffsetMs != null;

      if (sampleRate != null) {
        song.sampleRate = sampleRate;
      } else if (!preserveTechnical) {
        song.sampleRate = null;
      }
      if (bitDepth != null) {
        song.bitDepth = bitDepth;
      } else if (!preserveTechnical) {
        song.bitDepth = null;
      }
      if (!preserveTrackDuration) {
        if (duration != null) {
          song.durationMs = duration;
        } else if (!preserveTechnical) {
          song.durationMs = null;
        }
      }
      if (bitrate != null) {
        song.bitrate = bitrate;
      } else if (!preserveTechnical) {
        song.bitrate = null;
      }
    }

    if (plan.requestsGroup(MetadataInspectionGroup.technical) &&
        !MetadataPlanner.isTechnicalFieldsSufficient(
          durationMs: song.durationMs,
          sampleRate: song.sampleRate,
          bitDepth: song.bitDepth,
          extension: song.fileType,
        )) {
      // A partial read (for example an OEM retriever returning a rate but not
      // lossless bit depth) is not a verified technical inspection. Leave the
      // requested groups failed so the bounded retry can use Rust.
      return false;
    }

    if (plan.requestsGroup(MetadataInspectionGroup.tags) &&
        !song.hasLocalEdits) {
      final title = meta.title?.trim();
      if (title != null && title.isNotEmpty) {
        song.title = title;
      } else if (song.title.isEmpty) {
        song.title = meta.name;
      }
      final artist = meta.artist?.trim();
      if (artist != null && artist.isNotEmpty) {
        song.artist = artist;
      }
      final album = meta.album?.trim();
      if (album != null && album.isNotEmpty) {
        song.album = album;
      } else if ((song.album ?? '').isEmpty) {
        song.album = meta.album;
      }
      final albumArtist = meta.albumArtist?.trim();
      if (albumArtist != null && albumArtist.isNotEmpty) {
        song.albumArtist = albumArtist;
      }
      if (meta.trackNumber != null) song.trackNumber = meta.trackNumber;
      if (meta.discNumber != null) song.discNumber = meta.discNumber;
      final genre = meta.genre?.trim();
      if (genre != null && genre.isNotEmpty) song.genre = genre;
      if (meta.year != null) song.year = meta.year;
    }

    if (plan.requestsGroup(MetadataInspectionGroup.totals)) {
      // A successful read with absent totals clears stale cached totals.
      song.trackTotal = meta.trackTotal;
      song.discTotal = meta.discTotal;
    }

    if (plan.requestsGroup(MetadataInspectionGroup.nativeArtists) &&
        !song.hasLocalEdits &&
        meta.nativeArtists != null) {
      song.nativeArtists = meta.nativeArtists;
    }

    if (plan.action == MetadataAction.fullExtraction ||
        plan.requestsGroup(MetadataInspectionGroup.totals)) {
      song.metadataVersion = kCurrentTrackMetadataVersion;
    }

    var mask = song.metadataInspection;
    for (final group in plan.requestedGroups) {
      // Android's MediaMetadataRetriever does not expose raw multi-artist tag
      // values; leave that group pending for the dedicated Rust refresh.
      if (group == MetadataInspectionGroup.nativeArtists &&
          meta.nativeArtists == null) {
        continue;
      }
      mask = withMetadataInspectionState(
        mask,
        group,
        MetadataInspectionState.verified,
      );
    }
    song.metadataInspection = mask;
    final technicalState = metadataInspectionState(
      mask,
      MetadataInspectionGroup.technical,
    );
    song.metadataComplete = _isComplete(technicalState);
    song.metadataFailureCount = 0;
    song.metadataLastAttempt = now ?? DateTime.now();
    return true;
  }

  /// Records a successful authoritative extraction (for example a Rust deep
  /// scan) that produced every metadata group in one pass.
  static void markVerifiedAll(SongEntity song, {DateTime? now}) {
    song.metadataInspection = metadataInspectionMaskForAll(
      MetadataInspectionState.verified,
    );
    song.metadataComplete = true;
    song.metadataVersion = kCurrentTrackMetadataVersion;
    song.metadataFailureCount = 0;
    song.metadataLastAttempt = now ?? DateTime.now();
  }

  static void markFailure({
    required SongEntity song,
    required MetadataPlan plan,
    DateTime? now,
  }) {
    var mask = song.metadataInspection;
    for (final group in plan.requestedGroups) {
      mask = withMetadataInspectionState(
        mask,
        group,
        MetadataInspectionState.failed,
      );
    }
    song.metadataInspection = mask;
    song.metadataComplete = false;
    song.metadataFailureCount += 1;
    song.metadataLastAttempt = now ?? DateTime.now();
  }
}
