import 'package:flutter_test/flutter_test.dart';

import 'package:flick/core/constants/metadata_inspection.dart';

void main() {
  test('packed inspection states round-trip per group', () {
    var mask = 0;
    mask = withMetadataInspectionState(
      mask,
      MetadataInspectionGroup.technical,
      MetadataInspectionState.verified,
    );
    mask = withMetadataInspectionState(
      mask,
      MetadataInspectionGroup.tags,
      MetadataInspectionState.indexed,
    );
    mask = withMetadataInspectionState(
      mask,
      MetadataInspectionGroup.totals,
      MetadataInspectionState.failed,
    );

    expect(
      metadataInspectionState(mask, MetadataInspectionGroup.technical),
      MetadataInspectionState.verified,
    );
    expect(
      metadataInspectionState(mask, MetadataInspectionGroup.tags),
      MetadataInspectionState.indexed,
    );
    expect(
      metadataInspectionState(mask, MetadataInspectionGroup.totals),
      MetadataInspectionState.failed,
    );
    expect(
      metadataInspectionState(mask, MetadataInspectionGroup.nativeArtists),
      MetadataInspectionState.uninspected,
    );
    expect(
      isMetadataInspectionCompleteForGroup(
        mask,
        MetadataInspectionGroup.technical,
      ),
      isTrue,
    );
    expect(
      isMetadataInspectionCompleteForGroup(
        mask,
        MetadataInspectionGroup.totals,
      ),
      isFalse,
    );
  });

  test('mask for all sets every group without leaking bits', () {
    final verified = metadataInspectionMaskForAll(
      MetadataInspectionState.verified,
    );
    for (final group in MetadataInspectionGroup.values) {
      expect(
        metadataInspectionState(verified, group),
        MetadataInspectionState.verified,
      );
    }

    final failed = metadataInspectionMaskForAll(MetadataInspectionState.failed);
    final replaced = withMetadataInspectionState(
      failed,
      MetadataInspectionGroup.tags,
      MetadataInspectionState.uninspected,
    );
    expect(
      metadataInspectionState(replaced, MetadataInspectionGroup.tags),
      MetadataInspectionState.uninspected,
    );
    expect(
      metadataInspectionState(replaced, MetadataInspectionGroup.technical),
      MetadataInspectionState.failed,
    );
  });
}
