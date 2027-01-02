import 'dart:math' as math;

import 'package:flick/core/constants/app_constants.dart';
import 'package:flutter/material.dart';

/// Shared column, spacing, and pagination math for album grids.
class AlbumGridLayout {
  AlbumGridLayout._();

  /// Stored preference value that lets the grid adapt to available width.
  static const int automaticColumns = 0;
  static const int minColumns = 1;
  static const int maxColumns = 4;

  static const int defaultPageSize = 8;
  static const int minPageSize = 1;
  static const int maxPageSize = 30;

  static const double phoneBreakpoint = 600;
  static const double tabletBreakpoint = 900;

  /// Gap between the album title and artist lines in grid cards.
  static const double lineGap = 2;

  /// Returns a valid stored preference: 0 for automatic, or 1–4.
  static int sanitizePreference(int? value) {
    if (value == null || value <= automaticColumns) return automaticColumns;
    return value.clamp(minColumns, maxColumns);
  }

  /// Default responsive column count for unconstrained (automatic) mode.
  static int automaticColumnsForWidth(double availableWidth) {
    if (availableWidth < phoneBreakpoint) return 2;
    if (availableWidth < tabletBreakpoint) return 3;
    return 4;
  }

  /// Resolves the configured preference against the width available to the grid.
  static int resolveColumns(int preference, double availableWidth) {
    final sanitized = sanitizePreference(preference);
    if (sanitized == automaticColumns) {
      return automaticColumnsForWidth(availableWidth);
    }
    return sanitized;
  }

  /// Horizontal gap between tiles; denser grids use slightly tighter spacing.
  static double crossAxisSpacing(int columns) {
    final safeColumns = columns.clamp(minColumns, maxColumns);
    return safeColumns >= 3 ? AppConstants.spacingSm : AppConstants.spacingMd;
  }

  /// Width of a single square-artwork tile, excluding the grid's outer padding.
  static double cardWidth({
    required double availableWidth,
    required int columns,
  }) {
    final safeColumns = columns.clamp(minColumns, maxColumns);
    final contentWidth = math.max(
      0.0,
      availableWidth - AppConstants.spacingLg * 2,
    );
    final spacing = crossAxisSpacing(safeColumns);
    return math.max(
      0.0,
      (contentWidth - spacing * (safeColumns - 1)) / safeColumns,
    );
  }

  /// Rounds [count] up to a complete grid row. Zero stays zero.
  static int roundUpToRow(int count, int columns) {
    if (count <= 0) return 0;
    final safeColumns = columns.clamp(minColumns, maxColumns);
    return ((count + safeColumns - 1) ~/ safeColumns) * safeColumns;
  }

  /// Album page size rounded up to complete rows for [columns].
  static int effectivePageSize(int basePageSize, int columns) {
    final base = basePageSize.clamp(minPageSize, maxPageSize);
    return roundUpToRow(base, columns);
  }

  /// Height of the two-line metadata block below each album artwork.
  ///
  /// Measured with the active text theme and text scaler instead of a fixed
  /// value so tiles grow with the system font size and nothing gets clipped.
  static double textSectionHeight(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);

    final title = TextPainter(
      text: TextSpan(
        text: 'Ag',
        style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      ),
      textDirection: textDirection,
      textScaler: textScaler,
      maxLines: 1,
    )..layout();
    final artist = TextPainter(
      text: TextSpan(text: 'Ag', style: textTheme.bodySmall),
      textDirection: textDirection,
      textScaler: textScaler,
      maxLines: 1,
    )..layout();

    // Leave a little slack for fractional font metrics at non-integer scales.
    final height =
        AppConstants.spacingMd +
        title.height +
        lineGap +
        artist.height +
        AppConstants.spacingSm +
        2;

    title.dispose();
    artist.dispose();
    return height;
  }
}
