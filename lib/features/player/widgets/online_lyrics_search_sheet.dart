import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/models/song.dart';
import 'package:flick/services/lyrics_service.dart';
import 'package:flick/services/metadata_editor_service.dart';
import 'package:flick/services/online_lyrics_service.dart';
import 'package:flick/src/rust/api/metadata_editor.dart' as rust_metadata;
import 'package:flick/widgets/common/flick_dialog.dart';
import 'package:flick/widgets/common/flick_snackbar.dart';
import 'package:flick/widgets/common/glass_bottom_sheet.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flick/l10n/english_l10n.dart';

enum _LyricsSourceChoice {
  auto,
  lrclib,
  lyricsOvh,
  betterLyrics,
  kugou,
  qqMusic,
}

class OnlineLyricsSearchSheet extends StatefulWidget {
  final Song song;
  final LyricsService lyricsService;

  const OnlineLyricsSearchSheet({
    required this.song,
    required this.lyricsService,
    super.key,
  });

  static Future<OnlineLyricsProvider?> show({
    required BuildContext context,
    required Song song,
    required LyricsService lyricsService,
  }) {
    return showModalBottomSheet<OnlineLyricsProvider>(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => AppBottomSheetSurface(
        maxHeightRatio: 0.92,
        child: OnlineLyricsSearchSheet(
          song: song,
          lyricsService: lyricsService,
        ),
      ),
    );
  }

  @override
  State<OnlineLyricsSearchSheet> createState() =>
      _OnlineLyricsSearchSheetState();
}

class _OnlineLyricsSearchSheetState extends State<OnlineLyricsSearchSheet>
    with TickerProviderStateMixin {
  final OnlineLyricsService _onlineService = OnlineLyricsService();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ScrollController _previewScrollController = ScrollController();

  bool _isInitialLoading = true;
  bool _isSearching = false;
  bool _isSaving = false;
  _LyricsSourceChoice _sourceChoice = _LyricsSourceChoice.auto;
  OnlineLyricsResult? _exactMatch;
  List<OnlineLyricsResult> _rawResults = [];
  List<OnlineLyricsResult> _filteredResults = [];
  String? _errorMessage;
  bool _fuzzySearchDone = false;
  int _searchGeneration = 0;

  // Preview state
  OnlineLyricsResult? _previewResult;

  // Filters
  bool _filterSynced = false;
  bool _filterPlain = false;
  bool _filterInstrumental = false;

  // Stagger animation
  late final AnimationController _staggerController;

  @override
  void initState() {
    super.initState();
    _searchController.text = '${widget.song.artist} ${widget.song.title}';
    _doInitialSearch();
    _searchController.addListener(() => setState(() {}));

    _staggerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _previewScrollController.dispose();
    _staggerController.dispose();
    super.dispose();
  }

  void _triggerStagger() {
    _staggerController.forward(from: 0);
  }

  void _applyFilters() {
    var results = List<OnlineLyricsResult>.from(_rawResults);
    if (_filterSynced) {
      results = results.where((r) => r.hasSyncedLyrics).toList();
    }
    if (_filterPlain) {
      results = results
          .where((r) => r.hasPlainLyrics && !r.hasSyncedLyrics)
          .toList();
    }
    if (_filterInstrumental) {
      results = results.where((r) => r.instrumental).toList();
    }
    setState(() => _filteredResults = results);
    _triggerStagger();
  }

  OnlineLyricsProvider? get _selectedProvider => switch (_sourceChoice) {
    _LyricsSourceChoice.auto => null,
    _LyricsSourceChoice.lrclib => OnlineLyricsProvider.lrclib,
    _LyricsSourceChoice.lyricsOvh => OnlineLyricsProvider.lyricsOvh,
    _LyricsSourceChoice.betterLyrics => OnlineLyricsProvider.betterLyrics,
    _LyricsSourceChoice.kugou => OnlineLyricsProvider.kugou,
    _LyricsSourceChoice.qqMusic => OnlineLyricsProvider.qqMusic,
  };

  String _providerLabel(OnlineLyricsProvider provider) => switch (provider) {
    OnlineLyricsProvider.lrclib => l10n.lrclib,
    OnlineLyricsProvider.lyricsOvh => 'lyrics.ovh',
    OnlineLyricsProvider.betterLyrics => l10n.betterLyrics,
    OnlineLyricsProvider.kugou => l10n.kugou,
    OnlineLyricsProvider.qqMusic => l10n.qqMusic,
  };

  String _sourceError(OnlineLyricsException exception) {
    if (exception.isKeyRequired) {
      return l10n.betterLyricsKeyRequired;
    }
    if (exception.isRateLimited) {
      return l10n.lyricsSourceRateLimited(exception.provider.displayName);
    }
    return l10n.lyricsSourceUnavailable(exception.provider.displayName);
  }

  Future<({OnlineLyricsResult? exact, List<OnlineLyricsResult> results})>
  _searchProvider(OnlineLyricsProvider provider) async {
    if (provider == OnlineLyricsProvider.lyricsOvh) {
      final results = await _onlineService.search(
        artist: widget.song.artist,
        title: widget.song.title,
        provider: provider,
      );
      return (exact: results.isEmpty ? null : results.first, results: results);
    }

    if (provider.isBetterLyricsBacked) {
      final exact = await _onlineService.fetchExact(
        artist: widget.song.artist,
        title: widget.song.title,
        album: widget.song.album,
        duration: widget.song.duration,
        provider: provider,
      );
      return (
        exact: exact,
        results: exact == null
            ? <OnlineLyricsResult>[]
            : <OnlineLyricsResult>[exact],
      );
    }

    // Run exact + fuzzy in parallel — both hit LRCLIB independently, so the
    // initial wait is one round trip (the slower of the two), not two in series.
    final exactFuture = _onlineService.fetchExact(
      artist: widget.song.artist,
      title: widget.song.title,
      album: widget.song.album,
      duration: widget.song.duration,
      provider: provider,
    );
    final fuzzyFuture = _onlineService.search(
      query: _searchController.text,
      artist: widget.song.artist,
      title: widget.song.title,
      provider: provider,
    );
    // Future.wait attaches listeners to both immediately, so a failure from one
    // cannot surface later as an unhandled async error.
    final values = await Future.wait<Object?>([exactFuture, fuzzyFuture]);
    return (
      exact: values[0] as OnlineLyricsResult?,
      results: values[1] as List<OnlineLyricsResult>,
    );
  }

  Future<void> _doInitialSearch() async {
    final gen = ++_searchGeneration;
    final selected = _selectedProvider;
    setState(() {
      _isInitialLoading = true;
      _isSearching = true;
      _errorMessage = null;
      _exactMatch = null;
      _fuzzySearchDone = false;
      _rawResults = [];
      _filteredResults = [];
      _previewResult = null;
    });

    OnlineLyricsResult? exact;
    var results = <OnlineLyricsResult>[];
    String? error;
    try {
      final primary = await _searchProvider(
        selected ?? OnlineLyricsProvider.lrclib,
      );
      exact = primary.exact;
      results = primary.results;

      // "Auto" falls back only after the primary source has definitively
      // missed. That keeps the common path to one provider while making a
      // second, independently-licensed catalog available for gaps.
      if (selected == null &&
          (exact == null || !exact.hasSyncedLyrics && !exact.hasPlainLyrics) &&
          results.isEmpty) {
        try {
          final fallback = await _searchProvider(
            OnlineLyricsProvider.lyricsOvh,
          );
          exact = fallback.exact;
          results = fallback.results;
        } on OnlineLyricsException {
          // The primary source already answered; a fallback outage should not
          // turn a legitimate "no lyrics" result into an error.
        }
      }
    } on OnlineLyricsException catch (e) {
      if (selected == null && e.provider == OnlineLyricsProvider.lrclib) {
        try {
          final fallback = await _searchProvider(
            OnlineLyricsProvider.lyricsOvh,
          );
          exact = fallback.exact;
          results = fallback.results;
        } on OnlineLyricsException {
          error = _sourceError(e);
        }
      } else {
        error = _sourceError(e);
      }
    } catch (_) {
      error = l10n.lyricsSourceUnavailable(
        (selected ?? OnlineLyricsProvider.lrclib).displayName,
      );
    }

    if (gen != _searchGeneration || !mounted) return;

    setState(() {
      _exactMatch =
          (exact != null && (exact.hasSyncedLyrics || exact.hasPlainLyrics))
          ? exact
          : null;
      _rawResults = results;
      _isInitialLoading = false;
      _isSearching = false;
      _fuzzySearchDone = true;
      _errorMessage =
          error ??
          (results.isEmpty && _exactMatch == null
              ? l10n.noLyricsFoundOnlineForThis
              : null);
    });
    _applyFilters();
  }

  Future<void> _doCustomSearch(String query) async {
    if (query.trim().isEmpty) return;

    final gen = ++_searchGeneration;
    final selected = _selectedProvider;
    setState(() {
      _isSearching = true;
      _errorMessage = null;
      _previewResult = null;
    });

    var results = <OnlineLyricsResult>[];
    String? error;
    try {
      final provider = selected ?? OnlineLyricsProvider.lrclib;
      if (provider == OnlineLyricsProvider.lyricsOvh) {
        results = await _searchLyricsOvhQuery(query);
      } else {
        results = await _onlineService.search(
          query: query,
          artist: widget.song.artist,
          title: widget.song.title,
          provider: provider,
        );
        if (selected == null && results.isEmpty) {
          try {
            results = await _searchLyricsOvhQuery(query);
          } on OnlineLyricsException {
            // Keep the primary provider's definitive empty result.
          }
        }
      }
    } on OnlineLyricsException catch (e) {
      error = _sourceError(e);
    } catch (_) {
      error = l10n.lyricsSourceUnavailable(
        (selected ?? OnlineLyricsProvider.lrclib).displayName,
      );
    }

    if (gen != _searchGeneration || !mounted) return;

    setState(() {
      _rawResults = results;
      _isSearching = false;
      _fuzzySearchDone = true;
      _errorMessage =
          error ?? (results.isEmpty ? l10n.noResultsFoundFor(query) : null);
    });
    _applyFilters();
  }

  void _tryOtherSource() {
    const order = [
      _LyricsSourceChoice.lyricsOvh,
      _LyricsSourceChoice.betterLyrics,
      _LyricsSourceChoice.kugou,
      _LyricsSourceChoice.qqMusic,
    ];
    final current = order.indexOf(_sourceChoice);
    final next = current < 0
        ? order.first
        : order[(current + 1) % order.length];
    setState(() => _sourceChoice = next);
    _doInitialSearch();
  }

  Future<List<OnlineLyricsResult>> _searchLyricsOvhQuery(String query) async {
    final raw = query.trim();
    final separator = raw.indexOf(' - ');
    if (separator > 0) {
      return _onlineService.search(
        artist: raw.substring(0, separator).trim(),
        title: raw.substring(separator + 3).trim(),
        provider: OnlineLyricsProvider.lyricsOvh,
      );
    }
    return _onlineService.search(
      artist: widget.song.artist,
      title: raw,
      provider: OnlineLyricsProvider.lyricsOvh,
    );
  }

  String _injectLengthTag(String lrcContent, Duration length) {
    final lengthTag = widget.lyricsService.formatLengthTag(length);
    final metadataPattern = LyricsService.metadataTagPattern;
    final lines = lrcContent.split('\n');
    var lastMetadataIndex = -1;
    for (var i = 0; i < lines.length; i++) {
      if (metadataPattern.hasMatch(lines[i])) {
        lastMetadataIndex = i;
      } else if (lastMetadataIndex != -1) {
        break;
      }
    }
    if (lastMetadataIndex >= 0) {
      lines.insert(lastMetadataIndex + 1, lengthTag);
      return lines.join('\n');
    }
    return '$lengthTag\n$lrcContent';
  }

  Future<void> _saveResult(OnlineLyricsResult result) async {
    setState(() => _isSaving = true);

    final isSynced = result.hasSyncedLyrics;
    String content = isSynced ? result.syncedLyrics! : result.plainLyrics!;
    final fileName = isSynced ? 'online.lrc' : 'online.txt';

    if (isSynced && widget.song.duration.inSeconds > 0) {
      content = _injectLengthTag(content, widget.song.duration);
    }

    await widget.lyricsService.importLyricsForSong(
      song: widget.song,
      fileName: fileName,
      content: content,
    );

    if (!mounted) return;
    Navigator.of(context).pop(result.provider);
  }

  String _safeFileStem() {
    final title = widget.song.title.trim();
    final stem = title.isEmpty ? 'lyrics' : title;
    return stem.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
  }

  Future<void> _exportResult(OnlineLyricsResult result) async {
    if (_isSaving || !result.hasSyncedLyrics && !result.hasPlainLyrics) return;
    final isSynced = result.hasSyncedLyrics;
    final content = isSynced ? result.syncedLyrics! : result.plainLyrics!;

    setState(() => _isSaving = true);
    try {
      final path = await FilePicker.saveFile(
        dialogTitle: l10n.saveLyricsFile,
        fileName: '${_safeFileStem()}.${isSynced ? 'lrc' : 'txt'}',
        type: FileType.custom,
        allowedExtensions: [isSynced ? 'lrc' : 'txt'],
        bytes: Uint8List.fromList(utf8.encode(content)),
      );
      if (path == null || !mounted) return;
      _showMessage(l10n.lyricsExported);
    } catch (_) {
      if (mounted) _showMessage(l10n.couldNotSaveTheLyricsFile);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String? _extensionOf(String path) {
    final cleaned = Uri.tryParse(path)?.path ?? path;
    final dot = cleaned.lastIndexOf('.');
    if (dot < 0 || dot == cleaned.length - 1) return null;
    return cleaned.substring(dot + 1).toLowerCase();
  }

  String? _songFormat() {
    final path = widget.song.filePath;
    if (path == null) return null;
    return _extensionOf(path) ?? widget.song.fileType.toLowerCase();
  }

  bool _canEmbedLyrics() {
    final path = widget.song.filePath;
    if (path == null ||
        widget.song.isExternal ||
        widget.song.startOffsetMs != null) {
      return false;
    }
    if (widget.song.remoteId != null && widget.song.remoteServerId != null) {
      return false;
    }
    final format = _songFormat();
    if (format == null || format.isEmpty) return false;
    if (format.contains('dsd')) return false;
    return !const {'dsf', 'dff', 'ape', 'wv'}.contains(format);
  }

  String _plainLyricsFromLrc(String lrc) {
    return lrc
        .split('\n')
        .map(
          (line) => line
              .replaceAll(RegExp(r'\[[^\]]*\]'), '')
              .replaceAll(RegExp(r'<[^>]+>'), '')
              .trim(),
        )
        .where((line) => line.isNotEmpty)
        .join('\n');
  }

  Future<void> _embedResult(OnlineLyricsResult result) async {
    if (_isSaving) return;
    if (!_canEmbedLyrics()) {
      _showMessage(l10n.thisSongCannotStoreEmbeddedLyrics);
      return;
    }

    final extension = _songFormat() ?? '';
    final preservesTiming = const {
      'flac',
      'ogg',
      'oga',
      'opus',
    }.contains(extension);
    var synchronized = result.hasSyncedLyrics;
    String content;

    if (result.hasSyncedLyrics) {
      content = result.syncedLyrics!;
      if (!preservesTiming) {
        final proceed = await showFlickDialog<bool>(
          context: context,
          barrierLabel: l10n.embedLyrics,
          builder: (ctx) => FlickDialog(
            title: l10n.embedLyrics,
            content: Text(l10n.embedTimingsWarning),
            actions: [
              FlickDialogButton(
                label: l10n.cancel,
                onPressed: () => Navigator.pop(ctx, false),
              ),
              FlickDialogButton(
                label: l10n.embedWithoutTimings,
                style: FlickDialogButtonStyle.primary,
                onPressed: () => Navigator.pop(ctx, true),
              ),
            ],
          ),
        );
        if (proceed != true || !mounted) return;
        content = _plainLyricsFromLrc(content);
        synchronized = false;
      }
    } else {
      content = result.plainLyrics!;
      synchronized = false;
    }

    if (content.trim().isEmpty) {
      _showMessage(l10n.thisSongCannotStoreEmbeddedLyrics);
      return;
    }

    setState(() => _isSaving = true);
    try {
      final write = await MetadataEditorService.instance.writeTags(
        widget.song,
        rust_metadata.TagEditFields(
          lyrics: content,
          lyricsSynchronized: synchronized,
        ),
      );
      if (!mounted) return;
      if (!write.saved) {
        _showMessage(write.message ?? l10n.couldNotEmbedLyrics);
      } else if (write.verified) {
        _showMessage(l10n.lyricsEmbedded);
      } else {
        _showMessage(l10n.lyricsEmbeddedButCouldNotVerify);
      }
    } catch (_) {
      if (mounted) _showMessage(l10n.couldNotEmbedLyrics);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showFlickSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  void _openPreview(OnlineLyricsResult result) {
    setState(() => _previewResult = result);
  }

  void _closePreview() {
    setState(() => _previewResult = null);
  }

  bool _isDurationMatch(OnlineLyricsResult result) {
    if (result.duration == null || widget.song.duration.inSeconds <= 0) {
      return false;
    }
    final diff = (result.duration! - widget.song.duration.inSeconds).abs();
    return diff <= 5;
  }

  Widget _buildHandle() {
    return Center(
      child: Container(
        width: 36,
        height: 4,
        decoration: BoxDecoration(
          color: AppColors.accentDim.withValues(alpha: 0.32),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Icon(LucideIcons.globe, size: 20, color: AppColors.accent),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            l10n.searchOnlineLyrics,
            style: TextStyle(
              fontFamily: 'GoogleSansFlex',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(LucideIcons.x, size: 20, color: AppColors.textSecondary),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          style: IconButton.styleFrom(
            backgroundColor: AppColors.glassBackgroundStrong,
          ),
        ),
      ],
    );
  }

  Widget _buildSourceChips() {
    Widget chip(String label, _LyricsSourceChoice choice) {
      final selected = _sourceChoice == choice;
      return GestureDetector(
        onTap: () {
          if (selected) return;
          setState(() => _sourceChoice = choice);
          _doInitialSearch();
        },
        child: AnimatedContainer(
          duration: AppConstants.animationFast,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.accent.withValues(alpha: 0.18)
                : Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected
                  ? AppColors.accent.withValues(alpha: 0.5)
                  : context.flickOutlineColor(AppColors.glassBorder),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'GoogleSansFlex',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: selected ? AppColors.accent : AppColors.textSecondary,
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            Text(
              l10n.source,
              style: TextStyle(
                fontFamily: 'GoogleSansFlex',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textTertiary,
              ),
            ),
            const SizedBox(width: 8),
            chip(l10n.auto, _LyricsSourceChoice.auto),
            const SizedBox(width: 6),
            chip(
              _providerLabel(OnlineLyricsProvider.lrclib),
              _LyricsSourceChoice.lrclib,
            ),
            const SizedBox(width: 6),
            chip(
              OnlineLyricsProvider.lyricsOvh.displayName,
              _LyricsSourceChoice.lyricsOvh,
            ),
            const SizedBox(width: 6),
            chip(
              _providerLabel(OnlineLyricsProvider.betterLyrics),
              _LyricsSourceChoice.betterLyrics,
            ),
            const SizedBox(width: 6),
            chip(
              _providerLabel(OnlineLyricsProvider.kugou),
              _LyricsSourceChoice.kugou,
            ),
            const SizedBox(width: 6),
            chip(
              _providerLabel(OnlineLyricsProvider.qqMusic),
              _LyricsSourceChoice.qqMusic,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingSection() {
    return AnimatedSwitcher(
      duration: AppConstants.animationFast,
      child: const Padding(
        key: ValueKey('loading'),
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: CircularProgressIndicator(
            color: AppColors.accent,
            strokeWidth: 2.5,
          ),
        ),
      ),
    );
  }

  Widget _buildExactMatchSection(OnlineLyricsResult result) {
    final textColor = AppColors.textPrimary;
    final secondaryColor = AppColors.textSecondary;
    final subtitleColor = Colors.white.withValues(alpha: 0.56);

    return AnimatedSwitcher(
      duration: AppConstants.animationNormal,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position:
                Tween<Offset>(
                  begin: const Offset(0, -0.08),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  ),
                ),
            child: child,
          ),
        );
      },
      child: Container(
        key: ValueKey('exact-match-${result.provider.name}-${result.id}'),
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.glassBackgroundStrong,
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          border: Border.all(color: AppColors.accent.withValues(alpha: 0.24)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    l10n.exactMatch,
                    style: TextStyle(
                      fontFamily: 'GoogleSansFlex',
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accent,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const Spacer(),
                if (result.instrumental)
                  _buildTypeChip(l10n.instrumental, LucideIcons.music2),
                if (!result.instrumental && result.hasSyncedLyrics)
                  _buildTypeChip(l10n.syncedLrc, LucideIcons.clock3),
                if (!result.instrumental && !result.hasSyncedLyrics)
                  _buildTypeChip(l10n.plainText, LucideIcons.fileText),
                const SizedBox(width: 4),
                _buildTypeChip(
                  _providerLabel(result.provider),
                  LucideIcons.globe,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              result.trackName ?? widget.song.title,
              style: TextStyle(
                fontFamily: 'GoogleSansFlex',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              result.artistName ?? widget.song.artist,
              style: TextStyle(
                fontFamily: 'GoogleSansFlex',
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: secondaryColor,
              ),
            ),
            if (result.albumName != null && result.albumName!.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                result.albumName!,
                style: TextStyle(
                  fontFamily: 'GoogleSansFlex',
                  fontSize: 12,
                  color: subtitleColor,
                ),
              ),
            ],
            if (result.snippet != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  border: Border.all(
                    color: context.flickOutlineColor(
                      Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                ),
                child: Text(
                  result.snippet!,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontSize: 12,
                    height: 1.5,
                    color: AppColors.textSecondary.withValues(alpha: 0.8),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSaving ? null : () => _openPreview(result),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.background,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  ),
                  disabledBackgroundColor: AppColors.accent.withValues(
                    alpha: 0.4,
                  ),
                ),
                child: Text(
                  l10n.previewUse,
                  style: TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.background,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeChip(String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: AppColors.textSecondary),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'GoogleSansFlex',
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    Widget filterChip({
      required String label,
      required IconData icon,
      required bool active,
      required VoidCallback onTap,
    }) {
      return GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppConstants.animationFast,
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: active
                ? AppColors.accent.withValues(alpha: 0.18)
                : Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: active
                  ? AppColors.accent.withValues(alpha: 0.5)
                  : context.flickOutlineColor(AppColors.glassBorder),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (child, anim) {
                  return ScaleTransition(
                    scale: anim,
                    child: FadeTransition(opacity: anim, child: child),
                  );
                },
                child: Icon(
                  icon,
                  key: ValueKey('icon-$active'),
                  size: 12,
                  color: active ? AppColors.accent : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'GoogleSansFlex',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: active ? AppColors.accent : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            filterChip(
              label: l10n.synced,
              icon: LucideIcons.clock3,
              active: _filterSynced,
              onTap: () {
                setState(() {
                  _filterSynced = !_filterSynced;
                  if (_filterSynced) _filterPlain = false;
                });
                _applyFilters();
              },
            ),
            const SizedBox(width: 8),
            filterChip(
              label: l10n.plain,
              icon: LucideIcons.fileText,
              active: _filterPlain,
              onTap: () {
                setState(() {
                  _filterPlain = !_filterPlain;
                  if (_filterPlain) _filterSynced = false;
                });
                _applyFilters();
              },
            ),
            const SizedBox(width: 8),
            filterChip(
              label: l10n.instrumental,
              icon: LucideIcons.music2,
              active: _filterInstrumental,
              onTap: () {
                setState(() => _filterInstrumental = !_filterInstrumental);
                _applyFilters();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return TextField(
      controller: _searchController,
      onSubmitted: _doCustomSearch,
      style: TextStyle(
        fontFamily: 'GoogleSansFlex',
        fontSize: 14,
        color: AppColors.textPrimary,
      ),
      decoration: InputDecoration(
        hintText: l10n.searchArtistTitle,
        hintStyle: TextStyle(
          fontFamily: 'GoogleSansFlex',
          color: AppColors.textSecondary,
        ),
        prefixIcon: const Icon(LucideIcons.search, size: 18),
        prefixIconColor: AppColors.textSecondary,
        suffixIcon: _searchController.text.isNotEmpty
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_searchController.text !=
                      '${widget.song.artist} ${widget.song.title}')
                    IconButton(
                      icon: const Icon(LucideIcons.rotateCcw, size: 16),
                      onPressed: () {
                        _searchController.text =
                            '${widget.song.artist} ${widget.song.title}';
                        _doCustomSearch(_searchController.text);
                      },
                      color: AppColors.textSecondary,
                    ),
                  IconButton(
                    icon: const Icon(LucideIcons.x, size: 16),
                    onPressed: () {
                      _searchController.clear();
                      _doCustomSearch(_searchController.text);
                    },
                    color: AppColors.textSecondary,
                  ),
                ],
              )
            : null,
        filled: true,
        fillColor: AppColors.glassBackground,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 11,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          borderSide: BorderSide(
            color: context.flickOutlineColor(AppColors.glassBorder),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          borderSide: BorderSide(
            color: AppColors.accent.withValues(alpha: 0.4),
          ),
        ),
      ),
    );
  }

  Widget _buildResultsList() {
    if (_isSearching) {
      return AnimatedSwitcher(
        duration: AppConstants.animationFast,
        child: const Padding(
          key: ValueKey('results-loading'),
          padding: EdgeInsets.only(top: 32),
          child: Center(
            child: CircularProgressIndicator(
              color: AppColors.accent,
              strokeWidth: 2.5,
            ),
          ),
        ),
      );
    }

    if (_errorMessage != null && _filteredResults.isEmpty) {
      return AnimatedSwitcher(
        duration: AppConstants.animationFast,
        child: _buildEmptyState(
          _errorMessage!,
          key: const ValueKey('empty-error'),
        ),
      );
    }

    if (_filteredResults.isEmpty && _fuzzySearchDone) {
      if (_rawResults.isNotEmpty) {
        return AnimatedSwitcher(
          duration: AppConstants.animationFast,
          child: _buildEmptyState(
            l10n.allResultsAreHiddenByActive,
            key: const ValueKey('empty-filters'),
          ),
        );
      }
      return const SizedBox.shrink();
    }

    return AnimatedSwitcher(
      duration: AppConstants.animationFast,
      child: ListView.separated(
        key: ValueKey('results-list-${_filteredResults.length}'),
        controller: _scrollController,
        padding: const EdgeInsets.only(bottom: 16),
        itemCount: _filteredResults.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final result = _filteredResults[index];
          final delay = index * 0.05;
          final animation = CurvedAnimation(
            parent: _staggerController,
            curve: Interval(
              math.min(delay, 0.6),
              math.min(delay + 0.3, 1.0),
              curve: Curves.easeOutCubic,
            ),
          );
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.12),
                end: Offset.zero,
              ).animate(animation),
              child: _buildResultCard(result),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(String message, {required Key key}) {
    return Center(
      key: key,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              LucideIcons.searchX,
              size: 36,
              color: AppColors.textTertiary.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'GoogleSansFlex',
                fontSize: 14,
                height: 1.5,
                color: AppColors.textTertiary,
              ),
            ),
            const SizedBox(height: 14),
            if (_searchController.text !=
                '${widget.song.artist} ${widget.song.title}')
              TextButton.icon(
                onPressed: () {
                  _searchController.text =
                      '${widget.song.artist} ${widget.song.title}';
                  _doCustomSearch(_searchController.text);
                },
                icon: Icon(
                  LucideIcons.rotateCcw,
                  size: 14,
                  color: AppColors.accent,
                ),
                label: Text(
                  l10n.tryOriginalSearch,
                  style: TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontSize: 13,
                    color: AppColors.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            if (_sourceChoice != _LyricsSourceChoice.qqMusic)
              TextButton.icon(
                onPressed: _tryOtherSource,
                icon: Icon(
                  LucideIcons.globe,
                  size: 14,
                  color: AppColors.accent,
                ),
                label: Text(
                  l10n.tryAnotherSource,
                  style: TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontSize: 13,
                    color: AppColors.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            if (_filterSynced || _filterPlain || _filterInstrumental)
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _filterSynced = false;
                    _filterPlain = false;
                    _filterInstrumental = false;
                  });
                  _applyFilters();
                },
                icon: Icon(
                  Icons.filter_list_off,
                  size: 14,
                  color: AppColors.accent,
                ),
                label: Text(
                  l10n.clearFilters,
                  style: TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontSize: 13,
                    color: AppColors.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard(OnlineLyricsResult result) {
    final isExact =
        _exactMatch?.id == result.id &&
        _exactMatch?.provider == result.provider;
    final durationMatch = _isDurationMatch(result);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _isSaving ? null : () => _openPreview(result),
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        splashColor: AppColors.glassBackgroundStrong,
        child: AnimatedContainer(
          duration: AppConstants.animationFast,
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isExact ? AppColors.glassBackgroundStrong : null,
            borderRadius: BorderRadius.circular(AppConstants.radiusMd),
            border: Border.all(
              color: isExact
                  ? AppColors.accent.withValues(alpha: 0.18)
                  : context.flickOutlineColor(AppColors.glassBorder),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      result.trackName ?? '',
                      style: TextStyle(
                        fontFamily: 'GoogleSansFlex',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (durationMatch)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          l10n.durationMatch,
                          style: TextStyle(
                            fontFamily: 'GoogleSansFlex',
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: Colors.green.shade300,
                          ),
                        ),
                      ),
                    ),
                  if (result.instrumental)
                    _buildTypeChip(l10n.inst, LucideIcons.music2),
                  if (!result.instrumental && result.hasSyncedLyrics)
                    _buildTypeChip('LRC', LucideIcons.clock3),
                  if (!result.instrumental && !result.hasSyncedLyrics)
                    _buildTypeChip('TXT', LucideIcons.fileText),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                result.artistName ?? '',
                style: TextStyle(
                  fontFamily: 'GoogleSansFlex',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
              if (result.albumName != null && result.albumName!.isNotEmpty)
                Text(
                  result.albumName!,
                  style: TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontSize: 11,
                    color: AppColors.textTertiary,
                  ),
                ),
              if (result.duration != null) ...[
                const SizedBox(height: 4),
                Text(
                  _formatDuration(Duration(seconds: result.duration!.round())),
                  style: TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontSize: 10,
                    color: AppColors.textTertiary.withValues(alpha: 0.7),
                  ),
                ),
              ],
              if (result.snippet != null) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: context.flickOutlineColor(
                        Colors.white.withValues(alpha: 0.06),
                      ),
                    ),
                  ),
                  child: Text(
                    result.snippet!,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'GoogleSansFlex',
                      fontSize: 12,
                      height: 1.5,
                      color: AppColors.textSecondary.withValues(alpha: 0.75),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  if (result.lineCount > 0)
                    _buildMetaChip(l10n.lines2(result.lineCount)),
                  const SizedBox(width: 6),
                  _buildMetaChip(_providerLabel(result.provider)),
                  const Spacer(),
                  Text(
                    l10n.tapToPreview,
                    style: TextStyle(
                      fontFamily: 'GoogleSansFlex',
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.accent.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    LucideIcons.chevronRight,
                    size: 14,
                    color: AppColors.accent.withValues(alpha: 0.7),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetaChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'GoogleSansFlex',
          fontSize: 10,
          color: AppColors.textTertiary,
        ),
      ),
    );
  }

  Widget _buildPreviewPanel() {
    final result = _previewResult!;
    final lyrics = result.bestLyrics;
    final isSynced = result.hasSyncedLyrics;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHandle(),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(LucideIcons.eye, size: 18, color: AppColors.accent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.lyricsPreview,
                style: TextStyle(
                  fontFamily: 'GoogleSansFlex',
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            IconButton(
              onPressed: _closePreview,
              icon: Icon(
                LucideIcons.x,
                size: 18,
                color: AppColors.textSecondary,
              ),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.glassBackgroundStrong,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: AppColors.glassBackgroundStrong,
            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
            border: Border.all(color: AppColors.accent.withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      result.trackName ?? l10n.unknownTrack,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'GoogleSansFlex',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${result.artistName ?? ''}${result.albumName != null && result.albumName!.isNotEmpty ? ' · ${result.albumName}' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'GoogleSansFlex',
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _buildTypeChip(
                      _providerLabel(result.provider),
                      LucideIcons.globe,
                    ),
                    _buildTypeChip(
                      result.formatLabel,
                      isSynced ? LucideIcons.clock3 : LucideIcons.fileText,
                    ),
                    if (result.lineCount > 0)
                      _buildTypeChip(
                        l10n.lines2(result.lineCount),
                        Icons.format_align_left,
                      ),
                    if (result.duration != null)
                      _buildTypeChip(
                        _formatDuration(
                          Duration(seconds: result.duration!.round()),
                        ),
                        LucideIcons.timer,
                      ),
                    if (_isDurationMatch(result))
                      _buildTypeChip(
                        l10n.durationMatch,
                        Icons.check_circle_outline,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              border: Border.all(
                color: context.flickOutlineColor(
                  Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              child: Scrollbar(
                controller: _previewScrollController,
                thumbVisibility: true,
                child: SingleChildScrollView(
                  controller: _previewScrollController,
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    lyrics,
                    style: TextStyle(
                      fontFamily: 'GoogleSansFlex',
                      fontSize: 13,
                      height: 1.7,
                      color: AppColors.textSecondary.withValues(alpha: 0.9),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isSaving ? null : () => _exportResult(result),
                icon: const Icon(LucideIcons.download, size: 16),
                label: Text(l10n.saveLyricsFile),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  side: BorderSide(
                    color: context.flickOutlineColor(AppColors.glassBorder),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isSaving ? null : () => _embedResult(result),
                icon: const Icon(LucideIcons.tag, size: 16),
                label: Text(l10n.embedLyrics),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  side: BorderSide(
                    color: context.flickOutlineColor(AppColors.glassBorder),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _closePreview,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textSecondary,
                  side: BorderSide(
                    color: context.flickOutlineColor(AppColors.glassBorder),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  ),
                ),
                child: Text(
                  l10n.cancel,
                  style: TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                onPressed: _isSaving ? null : () => _saveResult(result),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.background,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  ),
                  disabledBackgroundColor: AppColors.accent.withValues(
                    alpha: 0.4,
                  ),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.background,
                        ),
                      )
                    : Text(
                        l10n.saveLyrics,
                        style: TextStyle(
                          fontFamily: 'GoogleSansFlex',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.background,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60);
    return '${minutes}m ${seconds.toString().padLeft(2, '0')}s';
  }

  @override
  Widget build(BuildContext context) {
    if (_previewResult != null) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: _buildPreviewPanel(),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHandle(),
            const SizedBox(height: 8),
            _buildHeader(),
            const SizedBox(height: 12),
            _buildSourceChips(),
            AnimatedSwitcher(
              duration: AppConstants.animationFast,
              child: _isInitialLoading
                  ? _buildLoadingSection()
                  : _exactMatch != null
                  ? _buildExactMatchSection(_exactMatch!)
                  : const SizedBox.shrink(key: ValueKey('no-exact')),
            ),
            _buildFilterChips(),
            _buildSearchBar(),
            const SizedBox(height: 12),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: SizeTransition(
                      sizeFactor: animation,
                      alignment: const Alignment(-1.0, -1.0),
                      child: child,
                    ),
                  );
                },
                child: _buildResultsList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
