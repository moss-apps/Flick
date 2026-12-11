import 'dart:io';
import 'package:flick/widgets/common/flick_snackbar.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/models/song.dart';
import 'package:flick/services/album_art_import_service.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/widgets/common/cached_image_widget.dart';
import 'package:flick/widgets/common/glass_bottom_sheet.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flick/l10n/english_l10n.dart';

class AlbumArtPickerBottomSheet extends StatefulWidget {
  const AlbumArtPickerBottomSheet({
    super.key,
    required this.song,
    this.service,
  });

  final Song song;
  final AlbumArtImportService? service;

  static Future<bool> show(BuildContext context, Song song) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final result = await showModalBottomSheet<_AlbumArtSheetResult>(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => AppBottomSheetSurface(
        maxHeightRatio: 0.95,
        child: AlbumArtPickerBottomSheet(song: song),
      ),
    );

    final changed = result != null;
    if (!context.mounted || messenger == null || result == null) {
      return changed;
    }

    messenger.showFlickSnackBar(
      SnackBar(
        content: Text(result.message),
        behavior: SnackBarBehavior.floating,
      ),
    );
    return changed;
  }

  @override
  State<AlbumArtPickerBottomSheet> createState() =>
      _AlbumArtPickerBottomSheetState();
}

class _AlbumArtPickerBottomSheetState extends State<AlbumArtPickerBottomSheet> {
  late final _service = widget.service ?? AlbumArtImportService.instance;

  List<AlbumArtCandidate> _candidates = const [];
  String? _searchError;
  AlbumArtCandidate? _choice;
  late String _album;
  late String _artist;
  int _searchId = 0;
  bool _savingCover = false;
  String? _saveError;
  bool _isSearching = false;
  bool _isWorking = false;
  late bool _hasCustomArtwork;
  AlbumArtScope _scope = AlbumArtScope.wholeAlbum;

  @override
  void initState() {
    super.initState();
    _album = widget.song.album?.trim() ?? '';
    final artist = widget.song.albumArtist?.trim() ?? '';
    _artist = artist.isEmpty ? widget.song.artist.trim() : artist;
    _hasCustomArtwork = _service.isCustomArtworkPath(widget.song.albumArt);
    _searchOnlineCandidates();
  }

  AlbumArtCandidate? get _selectedCandidate =>
      _choice ?? _candidates.firstOrNull;

  Future<void> _editSearch() async {
    var album = _album;
    var artist = _artist;
    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(l10n.searchOnline),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: album,
                autofocus: true,
                decoration: InputDecoration(labelText: l10n.album),
                textInputAction: TextInputAction.next,
                onChanged: (value) => update(() => album = value.trim()),
              ),
              TextFormField(
                initialValue: artist,
                decoration: InputDecoration(labelText: l10n.artist),
                textInputAction: TextInputAction.search,
                onChanged: (value) => artist = value.trim(),
                onFieldSubmitted: (_) {
                  if (album.isNotEmpty) Navigator.pop(context, true);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: album.isEmpty
                  ? null
                  : () => Navigator.pop(context, true),
              child: Text(l10n.search),
            ),
          ],
        ),
      ),
    );
    if (!mounted || submitted != true) return;
    if (_album != album || _artist != artist) {
      _album = album;
      _artist = artist;
      _choice = null;
      _saveError = null;
      _candidates = const [];
    }
    await _searchOnlineCandidates();
  }

  Future<void> _searchOnlineCandidates() async {
    if (_isWorking || _album.isEmpty) {
      return;
    }

    final id = ++_searchId;
    bool current() => mounted && id == _searchId;
    setState(() {
      _isSearching = true;
      _searchError = null;
    });

    try {
      await _service.searchOnlineCandidates(
        album: _album,
        artist: _artist,
        isCurrent: current,
        onResults: (results) {
          if (!current()) return;
          setState(() {
            final choice = _choice;
            if (choice == null) {
              _candidates = results;
              return;
            }
            // Keep the tapped cover in place as later providers finish.
            final index = _candidates.indexOf(choice);
            final others = results
                .where((c) => c.imageUrl != choice.imageUrl)
                .take(11)
                .toList();
            others.insert(index.clamp(0, others.length), choice);
            _candidates = others;
          });
        },
      );
    } catch (error) {
      if (current()) setState(() => _searchError = error.toString());
    } finally {
      if (current()) {
        setState(() {
          _isSearching = false;
        });
      }
    }
  }

  Future<void> _pickLocalImage() async {
    if (_isWorking) {
      return;
    }

    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp', 'gif', 'bmp'],
        withData: kIsWeb,
      );
      final file = result?.files.single;
      if (file == null) {
        return;
      }

      final bytes = file.bytes ?? await _readFileBytes(file.path);
      if (bytes == null || bytes.isEmpty) {
        throw AlbumArtImportException(
          l10n.englishForFilipino.couldNotReadTheSelectedImage,
        );
      }

      await _runMutation(
        action: () => _scope == AlbumArtScope.wholeAlbum
            ? _service.applyImageBytes(song: widget.song, bytes: bytes)
            : _service.applyImageBytesToSong(song: widget.song, bytes: bytes),
        successMessage: (result) => _scope == AlbumArtScope.wholeAlbum
            ? l10n.englishForFilipino.updatedAlbumArtFor(result.albumName)
            : l10n.englishForFilipino.updatedAlbumArtFor2(widget.song.title),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      _showInlineMessage(error.toString());
    }
  }

  Future<void> _applySelectedCandidate() async {
    final candidate = _selectedCandidate;
    if (candidate == null || _isWorking) {
      return;
    }

    _choice = candidate;
    await _runMutation(
      savingCover: true,
      action: () => _scope == AlbumArtScope.wholeAlbum
          ? _service.applyOnlineCandidate(
              song: widget.song,
              candidate: candidate,
            )
          : _service.applyOnlineCandidateToSong(
              song: widget.song,
              candidate: candidate,
            ),
      successMessage: (result) => _scope == AlbumArtScope.wholeAlbum
          ? l10n.englishForFilipino.updatedAlbumArtFor(result.albumName)
          : l10n.englishForFilipino.updatedAlbumArtFor2(widget.song.title),
    );
  }

  Future<void> _removeCustomArtwork() async {
    if (_isWorking) {
      return;
    }

    await _runMutation(
      action: () => _scope == AlbumArtScope.wholeAlbum
          ? _service.removeCustomArtwork(widget.song)
          : _service.removeCustomArtworkForSong(widget.song),
      successMessage: (result) => _scope == AlbumArtScope.wholeAlbum
          ? l10n.englishForFilipino.removedCustomAlbumArtFor(result.albumName)
          : l10n.englishForFilipino.removedCustomAlbumArtFor2(
              widget.song.title,
            ),
    );
  }

  Future<void> _resetArtwork() async {
    if (_isWorking) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.resetArtwork),
        content: Text(l10n.resetArtworkDescription),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.reset),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }

    await _runMutation(
      syncPlayer: false,
      action: () => _scope == AlbumArtScope.wholeAlbum
          ? _service.resetArtwork(widget.song)
          : _service.resetArtworkForSong(widget.song),
      successMessage: (result) => _scope == AlbumArtScope.wholeAlbum
          ? l10n.englishForFilipino.resetArtworkFor(result.albumName)
          : l10n.englishForFilipino.resetArtworkFor2(widget.song.title),
    );
  }

  Future<void> _runMutation({
    required Future<AlbumArtUpdateResult> Function() action,
    required String Function(AlbumArtUpdateResult result) successMessage,
    bool syncPlayer = true,
    bool savingCover = false,
  }) async {
    setState(() {
      _isWorking = true;
      _savingCover = savingCover;
      _saveError = null;
    });

    try {
      final result = await action();
      if (syncPlayer) {
        PlayerService().syncAlbumArtPaths(
          filePaths: result.filePaths,
          albumArtPath: result.albumArtPath,
        );
      }
      if (!mounted) {
        return;
      }

      Navigator.of(
        context,
      ).pop(_AlbumArtSheetResult(message: successMessage(result)));
    } catch (error) {
      if (!mounted) {
        return;
      }
      if (savingCover) {
        setState(
          () => _saveError = error is AlbumArtImportException
              ? error.message
              : l10n.failedToSave,
        );
      } else {
        _showInlineMessage(error.toString());
      }
    } finally {
      if (mounted) {
        setState(() {
          _isWorking = false;
          _savingCover = false;
        });
      }
    }
  }

  Future<Uint8List?> _readFileBytes(String? path) async {
    if (path == null || path.isEmpty) {
      return null;
    }

    final file = File(path);
    if (!await file.exists()) {
      return null;
    }

    return file.readAsBytes();
  }

  void _showInlineMessage(String message) {
    ScaffoldMessenger.of(context).showFlickSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedCandidate = _selectedCandidate;
    final previewPath = selectedCandidate?.previewUrl ?? widget.song.albumArt;
    final previewSourcePath = selectedCandidate == null
        ? widget.song.filePath
        : null;
    final albumName = widget.song.album?.trim();
    final albumArtist = widget.song.albumArtist?.trim();
    final effectiveAlbumArtist = (albumArtist != null && albumArtist.isNotEmpty)
        ? albumArtist
        : widget.song.artist;

    return Stack(
      children: [
        SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDragHandle(),
              const SizedBox(height: AppConstants.spacingMd),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.setAlbumArt,
                          style: TextStyle(
                            fontFamily: 'GoogleSansFlex',
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: context.adaptiveTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          albumName != null && albumName.isNotEmpty
                              ? '$albumName • $effectiveAlbumArtist'
                              : widget.song.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'GoogleSansFlex',
                            fontSize: 14,
                            color: context.adaptiveTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _isWorking ? null : _editSearch,
                    icon: const Icon(LucideIcons.search, size: 20),
                    tooltip: l10n.searchOnline,
                  ),
                  IconButton(
                    onPressed: _isSearching || _isWorking || _album.isEmpty
                        ? null
                        : _searchOnlineCandidates,
                    icon: const Icon(LucideIcons.refreshCw, size: 18),
                    color: context.adaptiveTextSecondary,
                    tooltip: l10n.searchAgain,
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spacingSm),
              _buildScopeToggle(context),
              const SizedBox(height: AppConstants.spacingLg),
              _buildPreviewCard(
                context,
                imagePath: previewPath,
                audioSourcePath: previewSourcePath,
                title: selectedCandidate == null
                    ? (_hasCustomArtwork
                          ? l10n.currentCustomArt
                          : l10n.currentArtwork)
                    : selectedCandidate.title,
                subtitle: selectedCandidate == null
                    ? effectiveAlbumArtist
                    : _candidateSubtitle(selectedCandidate),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              Wrap(
                spacing: AppConstants.spacingSm,
                runSpacing: AppConstants.spacingSm,
                children: [
                  FilledButton.icon(
                    onPressed: _isWorking ? null : _pickLocalImage,
                    icon: const Icon(LucideIcons.folderOpen, size: 18),
                    label: Text(l10n.pickImage),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.black,
                    ),
                  ),
                  if (selectedCandidate != null)
                    OutlinedButton.icon(
                      onPressed: _isWorking ? null : _applySelectedCandidate,
                      icon: const Icon(LucideIcons.check, size: 18),
                      label: Text(
                        _savingCover ? l10n.saving : l10n.applySelected,
                      ),
                    ),
                  if (_hasCustomArtwork)
                    OutlinedButton.icon(
                      onPressed: _isWorking ? null : _removeCustomArtwork,
                      icon: const Icon(LucideIcons.trash2, size: 18),
                      label: Text(l10n.removeCustomArt),
                    ),
                  if (!_hasCustomArtwork)
                    OutlinedButton.icon(
                      onPressed: _isWorking ? null : _resetArtwork,
                      icon: const Icon(LucideIcons.rotateCcw, size: 18),
                      label: Text(l10n.resetArtwork),
                    ),
                ],
              ),
              if (_saveError != null)
                Text(
                  _saveError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              const SizedBox(height: AppConstants.spacingLg),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    l10n.onlineResults,
                    style: TextStyle(
                      fontFamily: 'GoogleSansFlex',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: context.adaptiveTextPrimary,
                    ),
                  ),
                  if (_isSearching) ...[
                    const SizedBox(width: AppConstants.spacingSm),
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ],
                ],
              ),
              if (_searchError != null && _candidates.isNotEmpty)
                Text(_searchError!),
              const SizedBox(height: AppConstants.spacingSm),
              _buildOnlineResults(context),
            ],
          ),
        ),
        if (_isWorking && !_savingCover)
          Positioned.fill(
            child: ColoredBox(
              color: Colors.black.withValues(alpha: 0.18),
              child: const Center(child: CircularProgressIndicator()),
            ),
          ),
      ],
    );
  }

  Widget _buildScopeToggle(BuildContext context) {
    return Wrap(
      runSpacing: AppConstants.spacingSm,
      children: [
        _buildScopeChip(
          context,
          label: l10n.wholeAlbum,
          icon: LucideIcons.disc3,
          selected: _scope == AlbumArtScope.wholeAlbum,
          onTap: () => setState(() => _scope = AlbumArtScope.wholeAlbum),
        ),
        const SizedBox(width: AppConstants.spacingSm),
        _buildScopeChip(
          context,
          label: l10n.thisSongOnly,
          icon: LucideIcons.music,
          selected: _scope == AlbumArtScope.songOnly,
          onTap: () => setState(() => _scope = AlbumArtScope.songOnly),
        ),
      ],
    );
  }

  Widget _buildScopeChip(
    BuildContext context, {
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: _isWorking ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.accent.withValues(alpha: 0.15)
              : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? AppColors.accent
                : context.flickOutlineColor(AppColors.glassBorder),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: selected
                  ? AppColors.accent
                  : context.adaptiveTextSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'GoogleSansFlex',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selected
                    ? AppColors.accent
                    : context.adaptiveTextSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOnlineResults(BuildContext context) {
    if (_isSearching && _candidates.isEmpty) {
      return _buildInfoCard(
        context,
        icon: LucideIcons.search,
        title: l10n.searchingOnline,
        subtitle: [_album, if (_artist.isNotEmpty) _artist].join(' • '),
      );
    }

    if (_searchError != null && _candidates.isEmpty) {
      return _buildInfoCard(
        context,
        icon: LucideIcons.wifiOff,
        title: l10n.searchFailed,
        subtitle: _searchError!,
      );
    }

    if (_candidates.isEmpty) {
      return _buildInfoCard(
        context,
        icon: LucideIcons.imageOff,
        title: l10n.noOnlineArtworkFound,
        subtitle: _album.isEmpty
            ? l10n.thisSongIsMissingAlbumMetadata
            : l10n.tryPickingALocalImageIf,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final side = (constraints.maxWidth - 2 * AppConstants.spacingSm) / 3;
        final labelSize = MediaQuery.textScalerOf(context).scale(11);
        return GridView.builder(
          padding: EdgeInsets.zero,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _candidates.length,
          findChildIndexCallback: (key) {
            final index = _candidates.indexWhere(
              (c) => ValueKey(c.imageUrl) == key,
            );
            return index < 0 ? null : index;
          },
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: AppConstants.spacingSm,
            mainAxisSpacing: AppConstants.spacingSm,
            mainAxisExtent: side + 16 + 4.5 * labelSize,
          ),
          itemBuilder: (context, index) {
            final candidate = _candidates[index];
            final isSelected =
                candidate.imageUrl == _selectedCandidate?.imageUrl;
            return GestureDetector(
              key: ValueKey(candidate.imageUrl),
              onTap: _isWorking
                  ? null
                  : () {
                      setState(() {
                        _choice = candidate;
                        _saveError = null;
                      });
                    },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.accent
                        : context.flickOutlineColor(AppColors.glassBorder),
                    width: 1.6,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: CachedImageWidget(
                          imagePath: candidate.previewUrl,
                          useThumbnail: true,
                          thumbnailWidth: _previewPixels,
                          thumbnailHeight: _previewPixels,
                          fit: BoxFit.cover,
                          placeholder: const ColoredBox(
                            color: AppColors.surface,
                            child: Icon(
                              LucideIcons.image,
                              color: AppColors.textTertiary,
                            ),
                          ),
                          errorWidget: const ColoredBox(
                            color: AppColors.surface,
                            child: Icon(
                              LucideIcons.imageOff,
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      candidate.sourceLabel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'GoogleSansFlex',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? AppColors.accent
                            : context.adaptiveTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      candidate.releaseDate?.isNotEmpty == true
                          ? candidate.releaseDate!
                          : candidate.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'GoogleSansFlex',
                        fontSize: 11,
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // Share the decoded thumbnail with the preview, including its exact cache
  // key. Selection only changes paint, never the requested image dimensions.
  int get _previewPixels =>
      (112 * MediaQuery.devicePixelRatioOf(context)).ceil();

  Widget _buildPreviewCard(
    BuildContext context, {
    required String? imagePath,
    required String? audioSourcePath,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: context.flickOutlineColor(AppColors.glassBorder),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              width: 112,
              height: 112,
              child: CachedImageWidget(
                imagePath: imagePath,
                useThumbnail: _selectedCandidate != null,
                thumbnailWidth: _previewPixels,
                thumbnailHeight: _previewPixels,
                audioSourcePath: audioSourcePath,
                fit: BoxFit.cover,
                placeholder: const ColoredBox(
                  color: AppColors.surface,
                  child: Icon(
                    LucideIcons.image,
                    color: AppColors.textTertiary,
                    size: 30,
                  ),
                ),
                errorWidget: const ColoredBox(
                  color: AppColors.surface,
                  child: Icon(
                    LucideIcons.imageOff,
                    color: AppColors.textTertiary,
                    size: 30,
                  ),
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
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: context.adaptiveTextPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontSize: 13,
                    color: context.adaptiveTextSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _scope == AlbumArtScope.wholeAlbum
                      ? l10n.importedArtIsSavedInsideThe
                      : l10n.importedArtIsSavedInsideThe2,
                  style: TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontSize: 12,
                    color: context.adaptiveTextTertiary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: context.flickOutlineColor(AppColors.glassBorder),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 18, color: context.adaptiveTextSecondary),
          ),
          const SizedBox(width: AppConstants.spacingSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: context.adaptiveTextPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontSize: 13,
                    color: context.adaptiveTextSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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

  String _candidateSubtitle(AlbumArtCandidate candidate) {
    if (candidate.releaseDate != null && candidate.releaseDate!.isNotEmpty) {
      return '${candidate.artist} • ${candidate.releaseDate}';
    }
    return candidate.artist;
  }
}

class _AlbumArtSheetResult {
  const _AlbumArtSheetResult({required this.message});

  final String message;
}
