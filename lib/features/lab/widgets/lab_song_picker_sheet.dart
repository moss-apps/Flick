import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/features/lab/lab_song_support.dart';
import 'package:flick/l10n/settings_l10n.dart';
import 'package:flick/models/song.dart';
import 'package:flick/providers/songs_provider.dart';
import 'package:flick/widgets/common/cached_image_widget.dart';
import 'package:flick/widgets/common/flick_artwork_placeholder.dart';

Future<Song?> showLabSongPickerSheet(
  BuildContext context, {
  Song? exclude,
  Song? suggestionFor,
  String? title,
}) {
  return showModalBottomSheet<Song>(
    useRootNavigator: true,
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => _LabSongPickerSheet(
      exclude: exclude,
      suggestionFor: suggestionFor,
      title: title,
    ),
  );
}

class _LabSongPickerSheet extends ConsumerStatefulWidget {
  const _LabSongPickerSheet({
    required this.exclude,
    required this.suggestionFor,
    required this.title,
  });

  final Song? exclude;
  final Song? suggestionFor;
  final String? title;

  @override
  ConsumerState<_LabSongPickerSheet> createState() =>
      _LabSongPickerSheetState();
}

class _LabSongPickerSheetState extends ConsumerState<_LabSongPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final songsAsync = ref.watch(sortedSongsProvider);
    final theme = Theme.of(context);
    return DraggableScrollableSheet(
      initialChildSize: 0.86,
      minChildSize: 0.5,
      maxChildSize: 0.96,
      expand: false,
      builder: (context, scrollController) {
        return Material(
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppConstants.radiusLg),
          ),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                const SizedBox(height: AppConstants.spacingSm),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.adaptiveTextTertiary.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppConstants.spacingLg,
                    AppConstants.spacingMd,
                    AppConstants.spacingLg,
                    AppConstants.spacingSm,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.title ?? l10n.labPickSongTitle,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: context.adaptiveTextPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).closeButtonTooltip,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(LucideIcons.x),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.spacingLg,
                  ),
                  child: TextField(
                    controller: _searchController,
                    autofocus: false,
                    onChanged: (value) => setState(() => _query = value.trim()),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: context.adaptiveTextPrimary,
                    ),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(LucideIcons.search, size: 18),
                      hintText: l10n.labSongSearchHint,
                      hintStyle: TextStyle(color: context.adaptiveTextTertiary),
                      filled: true,
                      fillColor: context.adaptiveTextPrimary.withValues(
                        alpha: 0.05,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          AppConstants.radiusMd,
                        ),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppConstants.spacingSm),
                Expanded(
                  child: songsAsync.when(
                    loading: () => const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    error: (_, _) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppConstants.spacingLg),
                        child: Text(
                          l10n.labErrorFile,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: context.adaptiveTextSecondary,
                          ),
                        ),
                      ),
                    ),
                    data: (songs) =>
                        _buildList(context, songs, scrollController),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildList(
    BuildContext context,
    List<Song> allSongs,
    ScrollController scrollController,
  ) {
    final query = _query.toLowerCase();
    bool matches(Song song) {
      if (query.isEmpty) return true;
      return song.title.toLowerCase().contains(query) ||
          song.artist.toLowerCase().contains(query) ||
          (song.album ?? '').toLowerCase().contains(query);
    }

    final available = allSongs
        .where((song) => song.id != widget.exclude?.id && matches(song))
        .toList();
    if (allSongs.isEmpty) {
      return Center(
        child: Text(
          l10n.labLibraryEmpty,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: context.adaptiveTextSecondary,
          ),
        ),
      );
    }
    if (available.isEmpty) {
      return Center(
        child: Text(
          l10n.labSongSearchEmpty,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: context.adaptiveTextSecondary,
          ),
        ),
      );
    }

    final suggestions = widget.suggestionFor == null
        ? const <Song>[]
        : labVersionSuggestions(
            available,
            widget.suggestionFor!,
          ).where((song) => matches(song)).toList();
    final suggestionIds = suggestions.map((song) => song.id).toSet();
    final rest = available
        .where((song) => !suggestionIds.contains(song.id))
        .toList();

    final children = <Widget>[];
    if (suggestions.isNotEmpty) {
      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.spacingLg,
            AppConstants.spacingSm,
            AppConstants.spacingLg,
            AppConstants.spacingXs,
          ),
          child: Text(
            l10n.labSuggestedVersions,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: context.adaptiveTextSecondary,
            ),
          ),
        ),
      );
      for (final song in suggestions) {
        children.add(_buildSongTile(context, song, suggested: true));
      }
      if (rest.isNotEmpty) {
        children.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spacingLg,
              AppConstants.spacingMd,
              AppConstants.spacingLg,
              AppConstants.spacingXs,
            ),
            child: Text(
              l10n.labPickSongTitle,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: context.adaptiveTextSecondary,
              ),
            ),
          ),
        );
      }
    }
    for (final song in rest) {
      children.add(_buildSongTile(context, song));
    }
    children.add(const SizedBox(height: AppConstants.spacingLg));
    return ListView(controller: scrollController, children: children);
  }

  Widget _buildSongTile(
    BuildContext context,
    Song song, {
    bool suggested = false,
  }) {
    final availability = labSongAvailability(song);
    final enabled = availability == LabSongAvailability.eligible;
    final reason = switch (availability) {
      LabSongAvailability.eligible => null,
      LabSongAvailability.network => l10n.labSongUnavailableNetwork,
      LabSongAvailability.dsd => l10n.labSongUnavailableDsd,
      LabSongAvailability.wavPack => l10n.labSongUnavailableWavPack,
      LabSongAvailability.missingFile ||
      LabSongAvailability.missingDuration => l10n.labSongUnavailableMissing,
    };
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingMd,
        vertical: 2,
      ),
      child: Material(
        color: suggested
            ? theme.colorScheme.primary.withValues(alpha: 0.08)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          onTap: enabled ? () => Navigator.of(context).pop(song) : null,
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.spacingSm),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: CachedImageWidget(
                      imagePath: song.albumArt,
                      audioSourcePath: song.filePath,
                      fit: BoxFit.cover,
                      useThumbnail: true,
                      thumbnailWidth: 88,
                      thumbnailHeight: 88,
                      placeholder: const FlickArtworkPlaceholder(
                        size: 20,
                        opacity: 0.9,
                      ),
                      errorWidget: const FlickArtworkPlaceholder(
                        size: 20,
                        opacity: 0.9,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppConstants.spacingMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: context.adaptiveTextPrimary.withValues(
                            alpha: enabled ? 1 : 0.55,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${song.artist} · ${song.fileType.toUpperCase()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: context.adaptiveTextTertiary,
                        ),
                      ),
                      if (reason != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          reason,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (enabled)
                  Icon(
                    LucideIcons.chevronRight,
                    size: 18,
                    color: context.adaptiveTextTertiary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
