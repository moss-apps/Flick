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

enum _ArtworkSaveMode { flick, embed }

class _AlbumArtPickerBottomSheetState extends State<AlbumArtPickerBottomSheet> {
  late final _service = widget.service ?? AlbumArtImportService.instance;

  List<AlbumArtCandidate> _candidates = const [];
  String? _searchError;
  AlbumArtCandidate? _choice;
  bool _userSelected = false;
  bool _showBroader = false;
  late String _album;
  late String _artist;
  int _searchId = 0;
  bool _savingCover = false;
  String? _saveError;
  bool _isSearching = false;
  bool _isWorking = false;
  late bool _hasCustomArtwork;
  late final bool _canEmbedArtwork;
  _ArtworkSaveMode _saveMode = _ArtworkSaveMode.flick;
  AlbumArtScope _scope = AlbumArtScope.wholeAlbum;

  @override
  void initState() {
    super.initState();
    _album = widget.song.album?.trim() ?? '';
    final artist = widget.song.albumArtist?.trim() ?? '';
    _artist = artist.isEmpty ? widget.song.artist.trim() : artist;
    _hasCustomArtwork = _service.isCustomArtworkPath(widget.song.albumArt);
    _canEmbedArtwork = _isEmbeddableSong(widget.song);
    _searchOnlineCandidates();
  }

  AlbumArtCandidate? get _selectedCandidate =>
      _saveMode == _ArtworkSaveMode.flick ? _choice : null;

  bool get _isEmbedding => _saveMode == _ArtworkSaveMode.embed;

  static bool _isEmbeddableSong(Song song) {
    final filePath = song.filePath;
    if (filePath == null || filePath.isEmpty) return false;
    if (song.isExternal || song.startOffsetMs != null) return false;
    final uri = Uri.tryParse(filePath);
    final scheme = uri?.scheme ?? '';
    if (scheme.isNotEmpty && scheme != 'file' && scheme != 'content') {
      return false;
    }
    final path = scheme == 'content' ? filePath : (uri?.path ?? filePath);
    final name = path.split('/').last;
    final dot = name.lastIndexOf('.');
    if (dot < 0) return false;
    final extension = name.substring(dot + 1).toLowerCase();
    return extension == 'flac' || extension == 'mp3';
  }

  void _setSaveMode(_ArtworkSaveMode mode) {
    if (_isWorking || mode == _saveMode) return;
    setState(() {
      _saveMode = mode;
      _saveError = null;
      if (mode == _ArtworkSaveMode.embed) {
        _scope = AlbumArtScope.songOnly;
      }
    });
  }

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
      _userSelected = false;
      _showBroader = false;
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
        title: widget.song.title,
        trackArtist: widget.song.artist,
        year: widget.song.year,
        isCurrent: current,
        onResults: (results) {
          if (!current()) return;
          setState(() {
            final choice = _choice;
            if (choice != null && _userSelected) {
              // Keep the tapped cover in place as later providers finish,
              // even when it came from the broader-results section.
              final index = _candidates.indexOf(choice);
              final others = results
                  .where((c) => c.imageUrl != choice.imageUrl)
                  .toList();
              others.insert(index.clamp(0, others.length), choice);
              _candidates = others;
              return;
            }
            _candidates = results;
            final currentChoice = _choice;
            if (currentChoice == null ||
                !results.any((c) => c.imageUrl == currentChoice.imageUrl)) {
              // Only an exact match is safe to select without user intent.
              _choice = results
                  .where((c) => c.matchQuality == AlbumArtMatchQuality.exact)
                  .firstOrNull;
            }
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
        allowedExtensions: _isEmbedding
            ? const ['png', 'jpg', 'jpeg']
            : const ['png', 'jpg', 'jpeg', 'webp', 'gif', 'bmp'],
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

      if (_isEmbedding) {
        final confirmed = await _confirmEmbedding(bytes);
        if (confirmed != true || !mounted) return;
        await _runMutation(
          action: () => _service.applyEmbeddedImageBytesToSong(
            song: widget.song,
            bytes: bytes,
          ),
          successMessage: (result) =>
              l10n.englishForFilipino.embeddedArtworkFor(widget.song.title),
        );
        return;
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

  Future<bool?> _confirmEmbedding(Uint8List bytes) {
    var rightsConfirmed = false;
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(l10n.englishForFilipino.embedArtworkConfirmTitle),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.englishForFilipino.embedArtworkConfirmBody),
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: rightsConfirmed,
                onChanged: (value) =>
                    update(() => rightsConfirmed = value ?? false),
                title: Text(
                  l10n.englishForFilipino.embedArtworkRightsConfirmation,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: rightsConfirmed
                  ? () => Navigator.of(dialogContext).pop(true)
                  : null,
              child: Text(l10n.englishForFilipino.embedArtworkConfirmButton),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _applySelectedCandidate() async {
    final candidate = _selectedCandidate;
    if (candidate == null || _isWorking || _isEmbedding) {
      return;
    }

    _choice = candidate;
    _userSelected = true;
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
    final albumName = widget.song.album?.trim();
    final albumArtist = widget.song.albumArtist?.trim();
    final effectiveAlbumArtist = (albumArtist != null && albumArtist.isNotEmpty)
        ? albumArtist
        : widget.song.artist;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
                    _scope == AlbumArtScope.wholeAlbum &&
                            albumName != null &&
                            albumName.isNotEmpty
                        ? '$albumName • $effectiveAlbumArtist'
                        : '${widget.song.title} • ${widget.song.artist}',
                    maxLines: 1,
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
            PopupMenuButton<VoidCallback>(
              enabled: !_isWorking,
              tooltip: l10n.more,
              icon: const Icon(Icons.more_vert),
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: _hasCustomArtwork
                      ? _removeCustomArtwork
                      : _resetArtwork,
                  child: Text(
                    _hasCustomArtwork
                        ? l10n.removeCustomArt
                        : l10n.resetArtwork,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spacingMd),
        if (_canEmbedArtwork) ...[
          _buildSaveModeToggle(context),
          const SizedBox(height: AppConstants.spacingMd),
        ],
        if (_isEmbedding) ...[
          _buildInfoCard(
            context,
            icon: LucideIcons.filePen,
            title: l10n.englishForFilipino.embedInAudioFile,
            subtitle: l10n.englishForFilipino.embedArtworkOnlineUnavailable,
          ),
          const SizedBox(height: AppConstants.spacingSm),
          Text(
            l10n.englishForFilipino.embedArtworkOnlySong,
            style: TextStyle(
              fontFamily: 'GoogleSansFlex',
              fontSize: 13,
              color: context.adaptiveTextSecondary,
            ),
          ),
        ] else ...[
          _buildScopeToggle(context),
          const SizedBox(height: AppConstants.spacingMd),
          Row(
            children: [
              Expanded(
                child: Tooltip(
                  message: l10n.searchOnline,
                  child: OutlinedButton.icon(
                    onPressed: _isWorking ? null : _editSearch,
                    style: OutlinedButton.styleFrom(
                      alignment: AlignmentDirectional.centerStart,
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      foregroundColor: context.adaptiveTextPrimary,
                    ),
                    icon: const Icon(LucideIcons.search, size: 18),
                    label: Text(
                      _album.isEmpty
                          ? l10n.searchOnline
                          : [
                              _album,
                              if (_artist.isNotEmpty) _artist,
                            ].join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: _isSearching || _isWorking || _album.isEmpty
                    ? null
                    : _searchOnlineCandidates,
                icon: _isSearching
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(LucideIcons.refreshCw, size: 18),
                tooltip: _isSearching ? l10n.searchingOnline : l10n.searchAgain,
              ),
            ],
          ),
          if (_searchError != null && _candidates.isNotEmpty)
            Text(_searchError!),
          const SizedBox(height: AppConstants.spacingMd),
          _buildOnlineResults(context),
        ],
        const SizedBox(height: AppConstants.spacingMd),
      ],
    );
    final footer = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Divider(height: 1),
        const SizedBox(height: 12),
        _buildPreviewCard(
          context,
          imagePath: selectedCandidate?.previewUrl ?? widget.song.albumArt,
          audioSourcePath: selectedCandidate == null
              ? widget.song.filePath
              : null,
          title:
              selectedCandidate?.title ??
              (_hasCustomArtwork ? l10n.currentCustomArt : l10n.currentArtwork),
          subtitle: selectedCandidate == null
              ? effectiveAlbumArtist
              : _candidateSubtitle(selectedCandidate),
        ),
        if (_saveError != null)
          Semantics(
            liveRegion: true,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 72),
              child: SingleChildScrollView(
                child: Text(
                  _saveError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ),
          ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              flex: 4,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: _isWorking ? null : _pickLocalImage,
                child: Text(l10n.pickImage, textAlign: TextAlign.center),
              ),
            ),
            if (selectedCandidate != null) ...[
              const SizedBox(width: 10),
              Expanded(
                flex: 5,
                child: FilledButton(
                  onPressed: _isWorking ? null : _applySelectedCandidate,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.black,
                  ),
                  child: Text(
                    _savingCover ? l10n.saving : l10n.applySelected,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
    return Stack(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            // Leave room to browse in landscape and at large accessibility sizes.
            if (constraints.maxHeight < 420 ||
                MediaQuery.textScalerOf(context).scale(14) > 21) {
              return SingleChildScrollView(
                child: Column(children: [content, footer]),
              );
            }
            return Column(
              children: [
                Expanded(child: SingleChildScrollView(child: content)),
                footer,
              ],
            );
          },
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

  Widget _buildSaveModeToggle(BuildContext context) {
    return SegmentedButton<_ArtworkSaveMode>(
      expandedInsets: EdgeInsets.zero,
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        selectedBackgroundColor: AppColors.accent,
        selectedForegroundColor: Colors.black,
        foregroundColor: context.adaptiveTextSecondary,
      ),
      segments: [
        ButtonSegment(
          value: _ArtworkSaveMode.flick,
          label: Text(
            l10n.englishForFilipino.saveInFlick,
            textAlign: TextAlign.center,
          ),
        ),
        ButtonSegment(
          value: _ArtworkSaveMode.embed,
          label: Text(
            l10n.englishForFilipino.embedInAudioFile,
            textAlign: TextAlign.center,
          ),
        ),
      ],
      selected: {_saveMode},
      onSelectionChanged: _isWorking
          ? null
          : (values) => _setSaveMode(values.single),
    );
  }

  Widget _buildScopeToggle(BuildContext context) {
    return SegmentedButton<AlbumArtScope>(
      expandedInsets: EdgeInsets.zero,
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        selectedBackgroundColor: AppColors.accent,
        selectedForegroundColor: Colors.black,
        foregroundColor: context.adaptiveTextSecondary,
      ),
      segments: [
        ButtonSegment(
          value: AlbumArtScope.wholeAlbum,
          label: Text(l10n.wholeAlbum, textAlign: TextAlign.center),
          tooltip: l10n.importedArtIsSavedInsideThe,
        ),
        ButtonSegment(
          value: AlbumArtScope.songOnly,
          label: Text(l10n.thisSongOnly, textAlign: TextAlign.center),
          tooltip: l10n.importedArtIsSavedInsideThe2,
        ),
      ],
      selected: {_scope},
      onSelectionChanged: _isWorking
          ? null
          : (values) => setState(() => _scope = values.single),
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

    final exact = _candidates
        .where((c) => c.matchQuality == AlbumArtMatchQuality.exact)
        .toList();
    final editions = _candidates
        .where((c) => c.matchQuality == AlbumArtMatchQuality.edition)
        .toList();
    final broader = _candidates
        .where((c) => c.matchQuality == AlbumArtMatchQuality.broader)
        .toList();
    final hasConfidentMatch = exact.isNotEmpty || editions.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (exact.isNotEmpty) ...[
          _buildSectionHeading(context, l10n.bestMatches),
          _buildCandidateGrid(context, exact),
        ],
        if (editions.isNotEmpty) ...[
          if (exact.isNotEmpty) const SizedBox(height: AppConstants.spacingMd),
          _buildSectionHeading(context, l10n.otherEditions),
          _buildCandidateGrid(context, editions),
        ],
        if (broader.isNotEmpty) ...[
          if (hasConfidentMatch) const SizedBox(height: AppConstants.spacingMd),
          if (!hasConfidentMatch)
            Text(
              l10n.noConfidentMatch,
              style: TextStyle(
                fontFamily: 'GoogleSansFlex',
                fontSize: 13,
                color: context.adaptiveTextSecondary,
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _isWorking
                  ? null
                  : () => setState(() => _showBroader = !_showBroader),
              icon: Icon(
                _showBroader ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                size: 18,
              ),
              label: Text(
                _showBroader
                    ? l10n.hideBroaderResults
                    : l10n.showBroaderResults,
              ),
            ),
          ),
          if (_showBroader) ...[
            _buildSectionHeading(context, l10n.otherPossibleMatches),
            _buildCandidateGrid(context, broader),
          ],
        ],
      ],
    );
  }

  Widget _buildSectionHeading(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'GoogleSansFlex',
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: context.adaptiveTextPrimary,
        ),
      ),
    );
  }

  Widget _buildCandidateGrid(
    BuildContext context,
    List<AlbumArtCandidate> candidates,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final labelSize = MediaQuery.textScalerOf(context).scale(13);
        final columns = (constraints.maxWidth / (labelSize > 17 ? 160 : 112))
            .floor()
            .clamp(2, 6);
        const gap = 12.0;
        final side = (constraints.maxWidth - (columns - 1) * gap) / columns;
        return GridView.builder(
          padding: EdgeInsets.zero,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: candidates.length,
          findChildIndexCallback: (key) {
            final index = candidates.indexWhere(
              (c) => ValueKey(c.imageUrl) == key,
            );
            return index < 0 ? null : index;
          },
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: gap,
            mainAxisSpacing: 16,
            mainAxisExtent: side + 10 + 2.8 * labelSize,
          ),
          itemBuilder: (context, index) {
            final candidate = candidates[index];
            final isSelected =
                candidate.imageUrl == _selectedCandidate?.imageUrl;
            return Semantics(
              key: ValueKey(candidate.imageUrl),
              selected: isSelected,
              button: true,
              child: InkWell(
                onTap: _isWorking
                    ? null
                    : () {
                        setState(() {
                          _choice = candidate;
                          _userSelected = true;
                          _showBroader =
                              _showBroader ||
                              candidate.matchQuality ==
                                  AlbumArtMatchQuality.broader;
                          _saveError = null;
                        });
                      },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AspectRatio(
                      aspectRatio: 1,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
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
                          if (isSelected) ...[
                            DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.accent,
                                  width: 3,
                                ),
                              ),
                            ),
                            const PositionedDirectional(
                              end: 7,
                              top: 7,
                              child: CircleAvatar(
                                radius: 12,
                                backgroundColor: AppColors.accent,
                                child: Icon(
                                  LucideIcons.check,
                                  size: 16,
                                  color: Colors.black,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      candidate.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'GoogleSansFlex',
                        fontSize: 13,
                        height: 1.3,
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? AppColors.accent
                            : context.adaptiveTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      candidate.artist.isEmpty
                          ? candidate.sourceLabel
                          : candidate.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'GoogleSansFlex',
                        fontSize: 12,
                        height: 1.3,
                        color: context.adaptiveTextSecondary,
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
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 64,
            height: 64,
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
                maxLines: 1,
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
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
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
