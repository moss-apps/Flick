import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/features/library/widgets/flick_song_browser.dart';
import 'package:flick/features/library/widgets/library_source_selector.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/models/song.dart';
import 'package:flick/providers/providers.dart';

/// Source-aware genre browser. Genres aggregate the active [librarySourceProvider]
/// selection; opening a genre shows only its tracks from that source.
class GenresScreen extends ConsumerWidget {
  const GenresScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final genresAsync = ref.watch(genreGroupsProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
                      l10n.genreBrowserTitle,
                      style: TextStyle(
                        fontFamily: 'GoogleSansFlex',
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: context.adaptiveTextPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const LibrarySourceSelector(),
            Expanded(
              child: genresAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                error: (error, _) => Center(
                  child: Text(
                    l10n.searchFailed2(error.toString()),
                    style: TextStyle(color: context.adaptiveTextTertiary),
                  ),
                ),
                data: (groups) {
                  if (groups.isEmpty) {
                    return Center(
                      child: Text(
                        l10n.noSongsFound,
                        style: TextStyle(color: context.adaptiveTextTertiary),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppConstants.spacingLg,
                      AppConstants.spacingSm,
                      AppConstants.spacingLg,
                      120,
                    ),
                    itemCount: groups.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppConstants.spacingSm),
                    itemBuilder: (context, index) {
                      final group = groups[index];
                      return Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(
                            AppConstants.radiusLg,
                          ),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => _GenreDetailScreen(group: group),
                            ),
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppConstants.spacingMd,
                              vertical: AppConstants.spacingMd,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                AppConstants.radiusLg,
                              ),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  AppColors.surfaceLight.withValues(
                                    alpha: 0.65,
                                  ),
                                  AppColors.surface.withValues(alpha: 0.78),
                                ],
                              ),
                              border: Border.all(
                                color: context.flickOutlineColor(
                                  AppColors.glassBorder,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(
                                      AppConstants.radiusMd,
                                    ),
                                  ),
                                  child: Icon(
                                    LucideIcons.tags,
                                    size: 20,
                                    color: context.adaptiveTextSecondary,
                                  ),
                                ),
                                const SizedBox(width: AppConstants.spacingMd),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        group.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                              color:
                                                  context.adaptiveTextPrimary,
                                            ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        l10n.songs2(group.songs.length),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color:
                                                  context.adaptiveTextSecondary,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  LucideIcons.chevronRight,
                                  size: 18,
                                  color: context.adaptiveTextTertiary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GenreDetailScreen extends ConsumerWidget {
  const _GenreDetailScreen({required this.group});

  final GenreGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final songs = group.songs;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spacingXs,
                  vertical: AppConstants.spacingSm,
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(
                        LucideIcons.chevronLeft,
                        color: context.adaptiveTextPrimary,
                      ),
                    ),
                    const SizedBox(width: AppConstants.spacingXs),
                    Expanded(
                      child: Text(
                        group.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: context.adaptiveTextPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(
                        right: AppConstants.spacingMd,
                      ),
                      child: Text(
                        l10n.songs2(songs.length),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.adaptiveTextTertiary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppConstants.spacingLg,
                  AppConstants.spacingXs,
                  AppConstants.spacingLg,
                  AppConstants.spacingMd,
                ),
                child: Row(
                  children: [
                    FilledButton.icon(
                      onPressed: songs.isEmpty
                          ? null
                          : () => ref
                                .read(playerProvider.notifier)
                                .play(songs.first, playlist: songs),
                      icon: const Icon(LucideIcons.play, size: 16),
                      label: Text(l10n.play),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: songs.isEmpty
                          ? null
                          : () {
                              final shuffled = List<Song>.from(songs)
                                ..shuffle();
                              ref
                                  .read(playerProvider.notifier)
                                  .play(shuffled.first, playlist: shuffled);
                            },
                      icon: const Icon(LucideIcons.shuffle, size: 16),
                      label: Text(l10n.shuffle),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: FlickSongBrowser(
                  key: ValueKey('genre-${group.name}'),
                  entries: [
                    for (final song in songs) FlickSongBrowserEntry(song: song),
                  ],
                  sortOption: SongSortOption.title,
                  onPlay: (song, playlist, _) => ref
                      .read(playerProvider.notifier)
                      .play(song, playlist: playlist),
                  listTopPadding: 0,
                  listBottomPadding: 24 + bottomInset,
                  pathOverflowBottom: bottomInset,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
