import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/utils/album_grid_layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sanitizes stored column preferences', () {
    expect(AlbumGridLayout.sanitizePreference(null), 0);
    expect(AlbumGridLayout.sanitizePreference(-2), 0);
    expect(AlbumGridLayout.sanitizePreference(0), 0);
    expect(AlbumGridLayout.sanitizePreference(1), 1);
    expect(AlbumGridLayout.sanitizePreference(4), 4);
    expect(AlbumGridLayout.sanitizePreference(9), 4);
  });

  test('automatic columns adapt to available width', () {
    expect(AlbumGridLayout.resolveColumns(0, 359), 2);
    expect(AlbumGridLayout.resolveColumns(0, 360), 2);
    expect(AlbumGridLayout.resolveColumns(0, 599), 2);
    expect(AlbumGridLayout.resolveColumns(0, 600), 3);
    expect(AlbumGridLayout.resolveColumns(0, 899), 3);
    expect(AlbumGridLayout.resolveColumns(0, 900), 4);
    expect(AlbumGridLayout.resolveColumns(3, 360), 3);
  });

  test('dense grids use tighter horizontal spacing', () {
    expect(AlbumGridLayout.crossAxisSpacing(1), AppConstants.spacingMd);
    expect(AlbumGridLayout.crossAxisSpacing(2), AppConstants.spacingMd);
    expect(AlbumGridLayout.crossAxisSpacing(3), AppConstants.spacingSm);
    expect(AlbumGridLayout.crossAxisSpacing(4), AppConstants.spacingSm);
  });

  test('card width subtracts padding and spacing', () {
    expect(
      AlbumGridLayout.cardWidth(availableWidth: 396, columns: 2),
      (396 - AppConstants.spacingLg * 2 - AppConstants.spacingMd) / 2,
    );
    expect(
      AlbumGridLayout.cardWidth(availableWidth: 396, columns: 3),
      (396 - AppConstants.spacingLg * 2 - AppConstants.spacingSm * 2) / 3,
    );
    expect(AlbumGridLayout.cardWidth(availableWidth: 20, columns: 4), 0);
  });

  test('page sizes round up to complete rows', () {
    expect(AlbumGridLayout.roundUpToRow(0, 3), 0);
    expect(AlbumGridLayout.roundUpToRow(8, 3), 9);
    expect(AlbumGridLayout.effectivePageSize(8, 1), 8);
    expect(AlbumGridLayout.effectivePageSize(8, 2), 8);
    expect(AlbumGridLayout.effectivePageSize(8, 3), 9);
    expect(AlbumGridLayout.effectivePageSize(8, 4), 8);
    expect(AlbumGridLayout.effectivePageSize(0, 3), 3);
    expect(AlbumGridLayout.effectivePageSize(30, 4), 32);
  });
}
