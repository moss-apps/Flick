import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/widgets/common/flick_snackbar.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/features/lab/lab_song_support.dart';
import 'package:flick/features/lab/screens/listening_lab_screen.dart';
import 'package:flick/features/settings/widgets/network_connection_widgets.dart';
import 'package:flick/features/songs/widgets/album_art_picker_bottom_sheet.dart';
import 'package:flick/features/songs/widgets/metadata_editor_bottom_sheet.dart';
import 'package:flick/widgets/common/flick_artwork_placeholder.dart';
import 'package:flick/widgets/common/flick_dialog.dart';
import 'package:flick/models/song.dart';
import 'package:flick/providers/providers.dart';
import 'package:flick/services/music_folder_service.dart';
import 'package:flick/services/offline_download_manager.dart';
import 'package:flick/services/offline_download_repository.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/widgets/common/cached_image_widget.dart';
import 'package:flick/widgets/common/glass_bottom_sheet.dart';
import 'package:flick/widgets/common/song_file_tag_extras.dart';
import 'package:flick/widgets/common/song_network_source_row.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flick/l10n/english_l10n.dart';

/// Bottom sheet with actions for a song (add to playlist, favorites, view metadata, etc.)
class SongActionsBottomSheet extends ConsumerWidget {
  final Song song;
  final BuildContext rootContext;
  final VoidCallback? onSelect;
  final VoidCallback? onRemoveFromPlaylist;

  const SongActionsBottomSheet({
    super.key,
    required this.song,
    required this.rootContext,
    this.onSelect,
    this.onRemoveFromPlaylist,
  });

  /// Show the song actions bottom sheet
  static Future<void> show(
    BuildContext context,
    Song song, {
    VoidCallback? onSelect,
    VoidCallback? onRemoveFromPlaylist,
  }) {
    final sheet = showModalBottomSheet<void>(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => AppBottomSheetSurface(
        child: SongActionsBottomSheet(
          song: song,
          rootContext: context,
          onSelect: onSelect,
          onRemoveFromPlaylist: onRemoveFromPlaylist,
        ),
      ),
    );
    ProviderScope.containerOf(context)
        .read(tutorialProvider.notifier)
        .onAction(TutorialAction.songActionsOpened);
    return sheet;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = ref.watch(isSongFavoriteProvider(song.id));

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildDragHandle(),
          const SizedBox(height: AppConstants.spacingMd),
          _buildSongHeader(context),
          const SizedBox(height: AppConstants.spacingMd),
          if (onRemoveFromPlaylist != null)
            _buildActionTile(
              context: context,
              icon: LucideIcons.listMinus,
              label: l10n.removeFromPlaylist,
              onTap: () {
                Navigator.pop(context);
                onRemoveFromPlaylist!.call();
              },
            ),
          _buildActionTile(
            context: context,
            icon: LucideIcons.heart,
            highlighted: isFavorite,
            label: isFavorite ? l10n.removeFromFavorites : l10n.addToFavorites2,
            onTap: () async {
              await ref
                  .read(favoritesProvider.notifier)
                  .toggleFavorite(song.id);
              PlayerService().refreshNotificationState();
              if (context.mounted) {
                Navigator.pop(context);
              }
            },
          ),
          if (onSelect != null)
            _buildActionTile(
              context: context,
              icon: LucideIcons.checkCheck,
              label: l10n.select,
              onTap: () {
                Navigator.pop(context);
                onSelect?.call();
              },
            ),
          _buildActionTile(
            context: context,
            icon: LucideIcons.listPlus,
            label: l10n.addToQueue,
            onTap: () async {
              await ref.read(playerProvider.notifier).addToQueue(song);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showFlickSnackBar(
                  SnackBar(
                    content: Text(l10n.englishForFilipino.queued(song.title)),
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
          ),
          _buildActionTile(
            context: context,
            icon: LucideIcons.listMusic,
            label: l10n.addToPlaylist2,
            onTap: () {
              Navigator.pop(context);
              _showAddToPlaylistSheet(context);
            },
          ),
          if (song.isNetworkSource &&
              song.remoteServerId != null &&
              song.remoteId != null)
            _buildOfflineDownloadAction(context, ref, song),
          if (labSongEligible(song))
            _buildActionTile(
              context: context,
              icon: LucideIcons.ear,
              label: l10n.labExperimentWithSong,
              onTap: () {
                Navigator.pop(context);
                Navigator.of(rootContext, rootNavigator: true).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ListeningLabScreen(initialSong: song),
                  ),
                );
              },
            ),
          _buildActionTile(
            context: context,
            icon: LucideIcons.image,
            label: l10n.setAlbumArt,
            onTap: () {
              Navigator.pop(context);
              Future.delayed(Duration.zero, () async {
                final changed = await AlbumArtPickerBottomSheet.show(
                  rootContext,
                  song,
                );
                if (changed && rootContext.mounted) {
                  ref.invalidate(songsProvider);
                }
              });
            },
          ),
          if (song.filePath != null &&
              song.startOffsetMs == null &&
              !song.isExternal)
            _buildActionTile(
              context: context,
              icon: LucideIcons.pencil,
              label: l10n.editMetadata,
              onTap: () {
                Navigator.pop(context);
                Future.delayed(Duration.zero, () async {
                  final saved = await MetadataEditorBottomSheet.show(
                    rootContext,
                    song,
                  );
                  if (saved && rootContext.mounted) {
                    ref.invalidate(songsProvider);
                  }
                });
              },
            ),
          _buildActionTile(
            context: context,
            icon: LucideIcons.info,
            label: l10n.viewMetadata,
            onTap: () {
              Navigator.pop(context);
              _showMetadataSheet(context);
            },
          ),
          if (song.filePath != null && !song.isExternal)
            _buildActionTile(
              context: context,
              icon: LucideIcons.share2,
              label: l10n.share,
              onTap: () {
                Navigator.pop(context);
                unawaited(Share.shareXFiles([XFile(song.filePath!)]));
              },
            ),
          const SizedBox(height: AppConstants.spacingSm),
          Divider(height: 1, color: AppColors.glassBorderStrong),
          const SizedBox(height: AppConstants.spacingSm),
          _buildActionTile(
            context: context,
            icon: LucideIcons.trash2,
            label: l10n.deleteSong,
            onTap: () => _showDeleteWarning(context, ref),
            highlighted: true,
          ),
        ],
      ),
    );
  }

  Widget _buildOfflineDownloadAction(
    BuildContext context,
    WidgetRef ref,
    Song song,
  ) {
    final l10n = context.l10n.englishForFilipino;
    return FutureBuilder(
      future: OfflineDownloadRepository().getByTrack(
        song.remoteServerId!,
        song.remoteId!,
      ),
      builder: (context, snapshot) {
        final row = snapshot.data;
        final saved = row != null || song.localDownloadPath != null;
        final status = row == null
            ? (song.hasPermanentDownload
                  ? (song.downloadAvailable
                        ? l10n.offlineAvailable
                        : l10n.offlineStorageUnavailable)
                  : null)
            : !row.available
            ? l10n.offlineStorageUnavailable
            : row.sourceMissing
            ? l10n.offlineServerCopyMissing
            : row.updateAvailable
            ? l10n.offlineUpdateAvailable
            : l10n.offlineAvailable;
        return ListenableBuilder(
          listenable: OfflineDownloadManager.instance,
          builder: (context, _) {
            final active = OfflineDownloadManager.instance.progressForSong(
              song.id,
            );
            final activeSubtitle = active == null
                ? null
                : formatDownloadProgressText(
                    receivedBytes: active.receivedBytes,
                    totalBytes: active.totalBytes,
                  );
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildActionTile(
                  context: context,
                  icon: LucideIcons.download,
                  label: l10n.downloadForOffline,
                  subtitle: activeSubtitle ?? status,
                  onTap: () async {
                    Navigator.pop(context);
                    await OfflineDownloadManager.instance.enqueueTrack(song);
                    if (rootContext.mounted) {
                      ScaffoldMessenger.of(rootContext).showFlickSnackBar(
                        SnackBar(content: Text(l10n.downloadQueued)),
                      );
                    }
                  },
                ),
                if (saved)
                  _buildActionTile(
                    context: context,
                    icon: LucideIcons.trash2,
                    label: l10n.removeDownload,
                    onTap: () async {
                      final confirmed = await FlickDialogs.confirm(
                        context,
                        title: l10n.removeDownloadConfirmTitle,
                        message: l10n.removeDownloadConfirmBody,
                        confirmLabel: l10n.removeDownload,
                        destructive: true,
                      );
                      if (confirmed != true || !context.mounted) return;
                      Navigator.pop(context);
                      await OfflineDownloadManager.instance.removeTrackDownload(
                        song,
                      );
                      ref.invalidate(songsProvider);
                      if (rootContext.mounted) {
                        ScaffoldMessenger.of(rootContext).showFlickSnackBar(
                          SnackBar(content: Text(l10n.downloadRemoved)),
                        );
                      }
                    },
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildDragHandle() {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: AppColors.glassBorderStrong,
          borderRadius: BorderRadius.circular(AppConstants.radiusSm),
        ),
      ),
    );
  }

  Widget _buildSongHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 68,
            height: 68,
            child: CachedImageWidget(
              imagePath: song.albumArt,
              audioSourcePath: song.filePath,
              fit: BoxFit.cover,
              useThumbnail: true,
              thumbnailWidth: 136,
              thumbnailHeight: 136,
              placeholder: const ColoredBox(
                color: AppColors.surfaceLight,
                child: FlickArtworkPlaceholder(size: 28, opacity: 0.9),
              ),
              errorWidget: const ColoredBox(
                color: AppColors.surfaceLight,
                child: FlickArtworkPlaceholder(size: 28, opacity: 0.9),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                song.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'GoogleSansFlex',
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: context.adaptiveTextPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                song.artist,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'GoogleSansFlex',
                  fontSize: 14,
                  color: context.adaptiveTextSecondary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildInfoChip(context, song.formattedDuration),
                  _buildInfoChip(context, song.fileType.toUpperCase()),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoChip(BuildContext context, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: context.flickOutlineColor(AppColors.glassBorder),
        ),
      ),
      child: Text(
        value,
        style: TextStyle(
          fontFamily: 'GoogleSansFlex',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: context.adaptiveTextSecondary,
        ),
      ),
    );
  }

  Widget _buildActionTile({
    required BuildContext context,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    String? subtitle,
    bool highlighted = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: highlighted
                      ? AppColors.accent.withValues(alpha: 0.16)
                      : AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: highlighted
                      ? AppColors.accent
                      : context.adaptiveTextSecondary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontFamily: 'GoogleSansFlex',
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: context.adaptiveTextPrimary,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontFamily: 'GoogleSansFlex',
                          fontSize: 12,
                          color: context.adaptiveTextTertiary,
                        ),
                      ),
                  ],
                ),
              ),
              Icon(
                LucideIcons.chevronRight,
                size: 16,
                color: context.adaptiveTextTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddToPlaylistSheet(BuildContext context) {
    showModalBottomSheet(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return AppBottomSheetSurface(
          maxHeightRatio: 0.72,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDragHandle(),
              const SizedBox(height: AppConstants.spacingMd),
              Row(
                children: [
                  Icon(
                    LucideIcons.listPlus,
                    color: sheetContext.adaptiveTextSecondary,
                    size: 20,
                  ),
                  const SizedBox(width: AppConstants.spacingSm),
                  Text(
                    l10n.addToPlaylist2,
                    style: TextStyle(
                      fontFamily: 'GoogleSansFlex',
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: sheetContext.adaptiveTextPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spacingSm),
              Flexible(
                fit: FlexFit.loose,
                child: Consumer(
                  builder: (context, sheetRef, _) {
                    final playlistsAsync = sheetRef.watch(playlistsProvider);
                    return playlistsAsync.when(
                      loading: () => const Center(
                        child: Padding(
                          padding: EdgeInsets.all(AppConstants.spacingXl),
                          child: CircularProgressIndicator(),
                        ),
                      ),
                      error: (error, _) => Padding(
                        padding: const EdgeInsets.all(AppConstants.spacingXl),
                        child: Text(l10n.errorLoadingPlaylists2(error)),
                      ),
                      data: (state) {
                        if (state.playlists.isEmpty) {
                          return Padding(
                            padding: const EdgeInsets.all(
                              AppConstants.spacingXl,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  LucideIcons.listMusic,
                                  size: 48,
                                  color: context.adaptiveTextTertiary
                                      .withValues(alpha: 0.5),
                                ),
                                const SizedBox(height: AppConstants.spacingMd),
                                Text(
                                  l10n.noPlaylistsYet,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        color:
                                            sheetContext.adaptiveTextSecondary,
                                      ),
                                ),
                                const SizedBox(height: AppConstants.spacingLg),
                                ElevatedButton.icon(
                                  onPressed: () {
                                    final rootContext = Navigator.of(
                                      context,
                                      rootNavigator: true,
                                    ).context;
                                    Navigator.pop(context);
                                    _showCreatePlaylistDialog(rootContext);
                                  },
                                  icon: const Icon(LucideIcons.plus),
                                  label: Text(l10n.createPlaylist),
                                ),
                              ],
                            ),
                          );
                        }

                        return ListView(
                          shrinkWrap: true,
                          children: [
                            _buildActionTile(
                              context: context,
                              icon: LucideIcons.plus,
                              label: l10n.createNewPlaylist2,
                              onTap: () {
                                final rootContext = Navigator.of(
                                  context,
                                  rootNavigator: true,
                                ).context;
                                Navigator.pop(context);
                                _showCreatePlaylistDialog(rootContext);
                              },
                            ),
                            Divider(
                              height: 1,
                              color: AppColors.glassBorderStrong,
                            ),
                            const SizedBox(height: AppConstants.spacingSm),
                            ...state.playlists.map((playlist) {
                              return _buildActionTile(
                                context: context,
                                icon: LucideIcons.listMusic,
                                label: playlist.name,
                                onTap: () async {
                                  await sheetRef
                                      .read(playlistsProvider.notifier)
                                      .addSongToPlaylist(
                                        playlist.id,
                                        song.id,
                                        song: song,
                                      );
                                  if (context.mounted) {
                                    Navigator.pop(context);
                                    ScaffoldMessenger.of(
                                      context,
                                    ).showFlickSnackBar(
                                      SnackBar(
                                        content: Text(
                                          l10n.englishForFilipino.addedTo(
                                            playlist.name,
                                          ),
                                        ),
                                      ),
                                    );
                                  }
                                },
                              );
                            }),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showCreatePlaylistDialog(BuildContext context) {
    // The creation dialog is an English surface in Taglish. English and
    // Chinese still receive their own copy.
    final l10n = context.l10n.englishForFilipino;
    final container = ProviderScope.containerOf(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);

    unawaited(
      FlickDialogs.input(
        context,
        title: l10n.createPlaylist,
        hintText: l10n.playlistName,
        confirmLabel: l10n.create,
        cancelLabel: l10n.cancel,
      ).then((name) async {
        if (name == null || name.isEmpty) return;

        final playlist = await container
            .read(playlistsProvider.notifier)
            .createPlaylist(name);

        if (playlist == null) {
          messenger.showFlickSnackBar(
            SnackBar(
              content: Text(
                l10n.englishForFilipino.aPlaylistWithThisNameAlready,
              ),
            ),
          );
          return;
        }

        await container
            .read(playlistsProvider.notifier)
            .addSongToPlaylist(playlist.id, song.id, song: song);

        messenger.showFlickSnackBar(
          SnackBar(
            content: Text(
              l10n.englishForFilipino.createdAndAddedSong(playlist.name),
            ),
          ),
        );
      }),
    );
  }

  void _showMetadataSheet(BuildContext context) {
    showModalBottomSheet(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return AppBottomSheetSurface(
          maxHeightRatio: 0.72,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDragHandle(),
              const SizedBox(height: AppConstants.spacingMd),
              Row(
                children: [
                  Icon(
                    LucideIcons.info,
                    size: 20,
                    color: sheetContext.adaptiveTextSecondary,
                  ),
                  const SizedBox(width: AppConstants.spacingSm),
                  Text(
                    l10n.songMetadata,
                    style: TextStyle(
                      fontFamily: 'GoogleSansFlex',
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: sheetContext.adaptiveTextPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spacingSm),
              Flexible(
                fit: FlexFit.loose,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildMetadataRow(sheetContext, l10n.title, song.title),
                      _buildMetadataRow(sheetContext, l10n.artist, song.artist),
                      if (song.album != null)
                        _buildMetadataRow(
                          sheetContext,
                          l10n.album,
                          song.album!,
                        ),
                      SongNetworkSourceRow(song: song),
                      if (song.albumArtist != null)
                        _buildMetadataRow(
                          sheetContext,
                          l10n.albumArtist,
                          song.albumArtist!,
                        ),
                      if (song.genre != null)
                        _buildMetadataRow(
                          sheetContext,
                          l10n.genre,
                          song.genre!,
                        ),
                      if (song.year != null)
                        _buildMetadataRow(
                          sheetContext,
                          l10n.year,
                          song.year!.toString(),
                        ),
                      if (song.trackNumber != null)
                        _buildMetadataRow(
                          sheetContext,
                          l10n.track,
                          song.trackNumber!.toString(),
                        ),
                      if (song.discNumber != null)
                        _buildMetadataRow(
                          sheetContext,
                          l10n.disc,
                          song.discNumber!.toString(),
                        ),
                      SongFileTagExtras(song: song),
                      _buildMetadataRow(
                        sheetContext,
                        l10n.duration,
                        song.formattedDuration,
                      ),
                      _buildMetadataRow(
                        sheetContext,
                        l10n.format,
                        song.fileType.toUpperCase(),
                      ),
                      if (song.resolution != null)
                        _buildMetadataRow(
                          sheetContext,
                          l10n.resolution,
                          song.resolution!,
                        ),
                      if (song.filePath != null)
                        _buildMetadataRow(
                          sheetContext,
                          l10n.filePath,
                          song.filePath!,
                        ),
                      if (song.dateAdded != null)
                        _buildMetadataRow(
                          sheetContext,
                          l10n.dateAdded,
                          '${song.dateAdded!.year}-${song.dateAdded!.month.toString().padLeft(2, '0')}-${song.dateAdded!.day.toString().padLeft(2, '0')}',
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showDeleteWarning(
    BuildContext sheetContext,
    WidgetRef ref,
  ) async {
    final canDeleteFile =
        song.filePath != null && song.filePath!.isNotEmpty && !song.isExternal;

    final action = await showFlickDialog<String>(
      context: sheetContext,
      barrierLabel: l10n.deleteSong3,
      builder: (dialogContext) => FlickDialog(
        title: l10n.deleteSong2,
        icon: Icons.warning_amber_rounded,
        destructive: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.by(song.title, song.artist),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppConstants.spacingSm),
            Text(
              canDeleteFile
                  ? l10n.removeTheDatabaseEntryOrDelete
                  : l10n.removeThisSongFromYourLibrary,
              style: TextStyle(color: AppColors.textSecondary, height: 1.45),
            ),
          ],
        ),
        actions: [
          FlickDialogButton(
            label: l10n.cancel,
            onPressed: () => Navigator.pop(dialogContext, null),
          ),
          FlickDialogButton(
            label: l10n.removeFromLibrary,
            onPressed: () => Navigator.pop(dialogContext, 'remove'),
          ),
          if (canDeleteFile)
            FlickDialogButton(
              label: l10n.deleteFile,
              style: FlickDialogButtonStyle.destructive,
              onPressed: () => Navigator.pop(dialogContext, 'files'),
            ),
        ],
      ),
    );
    if (action == null) return;
    await _deleteSong(ref, sheetContext, deleteFile: action == 'files');
  }

  Future<void> _deleteSong(
    WidgetRef ref,
    BuildContext sheetContext, {
    required bool deleteFile,
  }) async {
    final songId = int.tryParse(song.id);
    if (songId == null) return;

    // Capture repository and container before async work so we don't need
    // `ref`/context after the sheet is popped.
    final repository = ref.read(songRepositoryProvider);
    final container = ProviderScope.containerOf(sheetContext, listen: false);

    if (sheetContext.mounted) {
      Navigator.pop(sheetContext);
    }

    if (!rootContext.mounted) return;

    showDialog(
      context: rootContext,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: Center(child: CircularProgressIndicator()),
      ),
    );

    await repository.deleteSong(songId);

    if (deleteFile && song.filePath != null) {
      var deleted = false;
      try {
        deleted = await MusicFolderService.deleteDocument(
          folderTreeUri: song.folderUri ?? song.filePath!,
          filePath: song.filePath!,
        );
      } catch (_) {}

      if (!deleted) {
        try {
          final file = File(song.filePath!);
          if (await file.exists()) {
            await file.delete();
          }
          deleted = true;
        } catch (_) {}
      }

      if (deleted) {
        await MusicFolderService.removeFromMediaStore(song.filePath!);
      }
    }

    container.invalidate(songsProvider);

    if (rootContext.mounted) {
      Navigator.of(rootContext, rootNavigator: true).pop();
    }

    if (rootContext.mounted) {
      ScaffoldMessenger.of(rootContext).showFlickSnackBar(
        SnackBar(
          content: Text(
            deleteFile
                ? l10n.englishForFilipino.deleted(song.title)
                : l10n.englishForFilipino.removedFromLibrary(song.title),
          ),
        ),
      );
    }
  }

  Widget _buildMetadataRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'GoogleSansFlex',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: context.adaptiveTextSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontFamily: 'GoogleSansFlex',
                fontSize: 13,
                color: context.adaptiveTextPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
