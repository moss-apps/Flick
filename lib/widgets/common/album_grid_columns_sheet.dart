import 'dart:math' as math;

import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/utils/album_grid_layout.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/widgets/common/glass_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Opens the shared album grid column picker.
///
/// Returns the chosen stored preference (0 for automatic, 1–4), or `null` if
/// the sheet was dismissed without a selection.
Future<int?> showAlbumGridColumnsSheet({
  required BuildContext context,
  required int selectedColumns,
}) {
  return _showGridColumnsSheet(
    context: context,
    selectedColumns: selectedColumns,
    keyPrefix: 'album_grid_columns_option',
  );
}

/// Opens the shared grid column picker for the individual-song grid.
Future<int?> showSongGridColumnsSheet({
  required BuildContext context,
  required int selectedColumns,
}) {
  return _showGridColumnsSheet(
    context: context,
    selectedColumns: selectedColumns,
    keyPrefix: 'song_grid_columns_option',
  );
}

Future<int?> _showGridColumnsSheet({
  required BuildContext context,
  required int selectedColumns,
  required String keyPrefix,
}) {
  return GlassBottomSheet.show<int>(
    context: context,
    title: context.l10n.englishForFilipino.gridColumns,
    maxHeightRatio: 0.72,
    content: AlbumGridColumnsSheet(
      selectedColumns: AlbumGridLayout.sanitizePreference(selectedColumns),
      keyPrefix: keyPrefix,
    ),
  );
}

class AlbumGridColumnsSheet extends StatelessWidget {
  const AlbumGridColumnsSheet({
    super.key,
    required this.selectedColumns,
    this.keyPrefix = 'album_grid_columns_option',
  });

  final int selectedColumns;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n.englishForFilipino;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: AppConstants.spacingXs),
        for (final value in const [
          AlbumGridLayout.automaticColumns,
          1,
          2,
          3,
          4,
        ])
          _ColumnOption(
            value: value,
            keyPrefix: keyPrefix,
            selected: selectedColumns == value,
            title: value == AlbumGridLayout.automaticColumns
                ? l10n.automatic
                : l10n.albumGridColumnsValue(value),
            subtitle: value == AlbumGridLayout.automaticColumns
                ? l10n.gridColumnsAutomaticHint
                : null,
            onTap: () => Navigator.of(context).pop(value),
          ),
        const SizedBox(height: AppConstants.spacingSm),
      ],
    );
  }
}

class _ColumnOption extends StatelessWidget {
  const _ColumnOption({
    required this.value,
    required this.keyPrefix,
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final int value;
  final String keyPrefix;
  final bool selected;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final previewColumns = value == AlbumGridLayout.automaticColumns
        ? 2
        : value;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected
              ? AppColors.accent.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          border: Border.all(
            color: selected
                ? AppColors.accent.withValues(alpha: 0.45)
                : Colors.transparent,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: ValueKey('${keyPrefix}_$value'),
            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.spacingMd,
                vertical: AppConstants.spacingSm,
              ),
              child: Row(
                children: [
                  _GridPreview(
                    columns: previewColumns,
                    automatic: value == AlbumGridLayout.automaticColumns,
                    selected: selected,
                  ),
                  const SizedBox(width: AppConstants.spacingMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                color: selected
                                    ? AppColors.accent
                                    : context.adaptiveTextPrimary,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: context.adaptiveTextTertiary),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (selected)
                    Icon(LucideIcons.check, size: 20, color: AppColors.accent),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GridPreview extends StatelessWidget {
  const _GridPreview({
    required this.columns,
    required this.automatic,
    required this.selected,
  });

  final int columns;
  final bool automatic;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final tile = math.min((72 - 4.0 * columns) / columns, 22.0);
    final radius = math.max(2.0, tile * 0.2);
    return SizedBox(
      width: 80,
      height: 56,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceLight.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          border: Border.all(
            color: selected
                ? AppColors.accent.withValues(alpha: 0.35)
                : AppColors.glassBorder,
          ),
        ),
        child: Center(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var column = 0; column < columns; column++)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _PreviewTile(
                            size: tile,
                            radius: radius,
                            opacity: 0.65,
                          ),
                          const SizedBox(height: 4),
                          _PreviewTile(
                            size: tile,
                            radius: radius,
                            opacity: 0.35,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              if (automatic)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.glassBorder),
                    ),
                    child: const Icon(
                      LucideIcons.sparkles,
                      size: 11,
                      color: AppColors.accent,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewTile extends StatelessWidget {
  const _PreviewTile({
    required this.size,
    required this.radius,
    required this.opacity,
  });

  final double size;
  final double radius;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: opacity),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
