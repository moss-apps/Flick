/// Persistent metadata inspection state shared by scanner and enrichment paths.
///
/// Each field group is stored in two bits inside [SongEntity.metadataInspection].
/// A successful inspection (state [verified]) also represents a confirmed
/// absence: for example, a track can be verified with no disc total or no
/// optional bit depth for a lossy codec without being retried forever.
library;

enum MetadataInspectionGroup {
  /// Stream layout: duration, sample rate, applicable bit depth, bitrate.
  technical,

  /// Core browsable tags (title, artist, album, track/disc numbers, genre).
  tags,

  /// Optional totals (trackTotal/discTotal).
  totals,

  /// Individual artist tag values (`nativeArtists`).
  nativeArtists,
}

enum MetadataInspectionState {
  /// No reliable inspection has happened yet.
  uninspected,

  /// MediaStore/indexed metadata is sufficient; no extractor was opened.
  indexed,

  /// A metadata extractor inspected the group successfully. Absent values are
  /// final for this file fingerprint.
  verified,

  /// Extraction was attempted but did not produce a reliable result.
  failed,
}

const int _bitsPerInspectionGroup = 2;
const int _inspectionStateMask = (1 << _bitsPerInspectionGroup) - 1;

MetadataInspectionState metadataInspectionState(
  int mask,
  MetadataInspectionGroup group,
) {
  final index =
      (mask >> (group.index * _bitsPerInspectionGroup)) & _inspectionStateMask;
  return MetadataInspectionState.values[index];
}

int withMetadataInspectionState(
  int mask,
  MetadataInspectionGroup group,
  MetadataInspectionState state,
) {
  final shift = group.index * _bitsPerInspectionGroup;
  final cleared = mask & ~(_inspectionStateMask << shift);
  return cleared | ((state.index & _inspectionStateMask) << shift);
}

bool isMetadataInspectionCompleteForGroup(
  int mask,
  MetadataInspectionGroup group,
) {
  final state = metadataInspectionState(mask, group);
  return state == MetadataInspectionState.indexed ||
      state == MetadataInspectionState.verified;
}

/// Mark every group with the same state, used for legacy-row adoption and
/// successful full extractions.
int metadataInspectionMaskForAll(MetadataInspectionState state) {
  var mask = 0;
  for (final group in MetadataInspectionGroup.values) {
    mask = withMetadataInspectionState(mask, group, state);
  }
  return mask;
}
