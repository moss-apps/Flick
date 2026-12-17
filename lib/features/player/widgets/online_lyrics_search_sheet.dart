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
  lyricsPlus,
  lyricsOvh,
  betterLyrics,
  kugou,
  qqMusic,
}

class OnlineLyricsSearchSheet extends StatefulWidget {
  final Song song;
  final LyricsService lyricsService;
  final OnlineLyricsService? onlineService;

  const OnlineLyricsSearchSheet({
    required this.song,
    required this.lyricsService,
    this.onlineService,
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
        padding: EdgeInsets.zero,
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
  late final OnlineLyricsService _onlineService =
      widget.onlineService ?? OnlineLyricsService();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ScrollController _previewScrollController = ScrollController();

  bool _isSearching = false;
  bool _isSaving = false;
  _LyricsSourceChoice _sourceChoice = _LyricsSourceChoice.auto;
  OnlineLyricsResult? _exactMatch;
  List<OnlineLyricsResult> _rawResults = [];
  List<OnlineLyricsResult> _filteredResults = [];
  String? _errorMessage;
  bool _fuzzySearchDone = false;
  int _searchGeneration = 0;

  // Progressive search bookkeeping. Each provider lane reports in as soon as
  // it resolves; the sheet never waits for the slowest source to show results.
  int _pendingRequests = 0;
  int _successfulRequests = 0;
  final List<String> _searchFailures = [];
  String _activeQuery = '';
  bool _activeQueryIsDefault = true;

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

    _staggerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    // Start after the stagger controller exists: cached lanes can report
    // synchronously and trigger it during the first search.
    _doInitialSearch();
    _searchController.addListener(() => setState(() {}));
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
    setState(() => _filteredResults = _filterResults(_rawResults));
    _triggerStagger();
  }

  List<OnlineLyricsResult> _filterResults(List<OnlineLyricsResult> source) {
    var results = List<OnlineLyricsResult>.from(source);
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
    return results;
  }

  static String _normalize(String? value) =>
      (value ?? '').trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  /// Ranks a result against the song being edited. Used both for ordering and
  /// for choosing which exact hit deserves the highlighted slot.
  double _scoreResult(OnlineLyricsResult result) {
    final wantedTitle = _normalize(widget.song.title);
    final wantedArtist = _normalize(widget.song.artist);
    final title = _normalize(result.trackName);
    final artist = _normalize(result.artistName);

    var score = 0.0;
    if (title.isNotEmpty && title == wantedTitle) {
      score += 40;
    } else if (title.isNotEmpty &&
        wantedTitle.isNotEmpty &&
        (title.contains(wantedTitle) || wantedTitle.contains(title))) {
      score += 25;
    }
    if (artist.isNotEmpty && artist == wantedArtist) {
      score += 24;
    } else if (artist.isNotEmpty &&
        wantedArtist.isNotEmpty &&
        (artist.contains(wantedArtist) || wantedArtist.contains(artist))) {
      score += 12;
    }
    if (result.hasSyncedLyrics) score += 20;
    if (result.hasPlainLyrics) score += 4;

    final duration = result.duration;
    final target = widget.song.duration.inSeconds;
    if (duration != null && target > 0) {
      final diff = (duration - target).abs();
      if (diff <= 2) {
        score += 16;
      } else if (diff <= 5) {
        score += 10;
      } else if (diff <= 15) {
        score += 3;
      } else if (diff > 60) {
        score -= 8;
      }
    }
    return score;
  }

  /// Merges newly arrived results without disturbing what is already on
  /// screen more than necessary. Results only move when a better-ranked hit
  /// arrives; duplicates from the same provider collapse.
  List<OnlineLyricsResult> _mergeResults(List<OnlineLyricsResult> incoming) {
    final merged = <String, OnlineLyricsResult>{};
    for (final result in incoming) {
      final key = '${result.provider.name}|${result.id}';
      final existing = merged[key];
      if (existing == null ||
          (!existing.hasSyncedLyrics && result.hasSyncedLyrics)) {
        merged[key] = result;
      }
    }
    final results = merged.values.toList();
    results.sort((a, b) => _scoreResult(b).compareTo(_scoreResult(a)));
    return results;
  }

  ({String artist, String title}) _lookupFor(String query) {
    final raw = query.trim();
    final separator = raw.indexOf(' - ');
    if (separator > 0) {
      return (
        artist: raw.substring(0, separator).trim(),
        title: raw.substring(separator + 3).trim(),
      );
    }
    return (
      artist: widget.song.artist,
      title: raw.isEmpty ? widget.song.title : raw,
    );
  }

  OnlineLyricsProvider? get _selectedProvider => switch (_sourceChoice) {
    _LyricsSourceChoice.auto => null,
    _LyricsSourceChoice.lrclib => OnlineLyricsProvider.lrclib,
    _LyricsSourceChoice.lyricsPlus => OnlineLyricsProvider.lyricsPlus,
    _LyricsSourceChoice.lyricsOvh => OnlineLyricsProvider.lyricsOvh,
    _LyricsSourceChoice.betterLyrics => OnlineLyricsProvider.betterLyrics,
    _LyricsSourceChoice.kugou => OnlineLyricsProvider.kugou,
    _LyricsSourceChoice.qqMusic => OnlineLyricsProvider.qqMusic,
  };

  String _providerLabel(OnlineLyricsProvider provider) => switch (provider) {
    OnlineLyricsProvider.lrclib => l10n.lrclib,
    OnlineLyricsProvider.lyricsPlus => l10n.lyricsPlus,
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

  void _runLane(
    int gen,
    Future<({OnlineLyricsResult? exact, List<OnlineLyricsResult> results})>
    Function()
    task, {
    VoidCallback? onDone,
  }) {
    _pendingRequests++;
    task().then(
      (value) {
        if (!mounted || gen != _searchGeneration) return;
        _successfulRequests++;
        _absorbLane(gen, exact: value.exact, results: value.results);
        onDone?.call();
        _completeLane(gen);
      },
      onError: (Object error, StackTrace _) {
        if (!mounted || gen != _searchGeneration) return;
        _searchFailures.add(
          error is OnlineLyricsException
              ? _sourceError(error)
              : l10n.lyricsSourceUnavailable(
                  (_selectedProvider ?? OnlineLyricsProvider.lrclib)
                      .displayName,
                ),
        );
        onDone?.call();
        _completeLane(gen);
      },
    );
  }

  void _absorbLane(
    int gen, {
    OnlineLyricsResult? exact,
    List<OnlineLyricsResult> results = const <OnlineLyricsResult>[],
  }) {
    if (!mounted || gen != _searchGeneration) return;
    final hadContent = _rawResults.isNotEmpty || _exactMatch != null;
    final merged = _mergeResults([..._rawResults, ...results]);
    setState(() {
      _rawResults = merged;
      _filteredResults = _filterResults(merged);
      if (exact != null &&
          (exact.hasSyncedLyrics || exact.hasPlainLyrics) &&
          (_exactMatch == null ||
              _scoreResult(exact) > _scoreResult(_exactMatch!))) {
        _exactMatch = exact;
      }
    });
    // Only animate the first batch. Re-running the stagger when a slower lane
    // reports would flash every card already on screen.
    if (!hadContent && (results.isNotEmpty || exact != null)) {
      _triggerStagger();
    }
  }

  String? _resolveFinalMessage() {
    if (_rawResults.isNotEmpty || _exactMatch != null) return null;
    if (_searchFailures.isNotEmpty && _successfulRequests == 0) {
      return _searchFailures.first;
    }
    return _activeQueryIsDefault || _activeQuery.isEmpty
        ? l10n.noLyricsFoundOnlineForThis
        : l10n.noResultsFoundFor(_activeQuery);
  }

  void _completeLane(int gen) {
    if (!mounted || gen != _searchGeneration) return;
    setState(() {
      if (_pendingRequests > 0) _pendingRequests--;
      _isSearching = _pendingRequests > 0;
      if (_pendingRequests == 0) {
        _fuzzySearchDone = true;
        _errorMessage = _resolveFinalMessage();
      }
    });
  }

  void _settleIfIdle(int gen) {
    if (!mounted || gen != _searchGeneration || _pendingRequests > 0) return;
    setState(() {
      _isSearching = false;
      _fuzzySearchDone = true;
      _errorMessage = _resolveFinalMessage();
    });
  }

  void _startExactLane(
    int gen,
    OnlineLyricsProvider provider, {
    required String artist,
    required String title,
    VoidCallback? onDone,
  }) {
    final cached = _onlineService.exactCacheEntry(
      provider: provider,
      artist: artist,
      title: title,
      album: widget.song.album,
      duration: widget.song.duration,
    );
    if (cached.cached) {
      _successfulRequests++;
      _absorbLane(gen, exact: cached.value);
      onDone?.call();
      return;
    }

    _runLane(gen, () async {
      final result = await _onlineService.fetchExact(
        artist: artist,
        title: title,
        album: widget.song.album,
        duration: widget.song.duration,
        provider: provider,
      );
      return (
        exact: result,
        results: result == null
            ? const <OnlineLyricsResult>[]
            : <OnlineLyricsResult>[result],
      );
    }, onDone: onDone);
  }

  void _startLrclibFuzzyLane(int gen, String query, {VoidCallback? onDone}) {
    final cached = _onlineService.cachedSearch(
      provider: OnlineLyricsProvider.lrclib,
      query: query,
      artist: widget.song.artist,
      title: widget.song.title,
    );
    if (cached != null) {
      _successfulRequests++;
      _absorbLane(gen, results: cached);
      onDone?.call();
      return;
    }

    _runLane(gen, () async {
      final results = await _onlineService.search(
        query: query,
        artist: widget.song.artist,
        title: widget.song.title,
        provider: OnlineLyricsProvider.lrclib,
      );
      return (exact: null, results: results);
    }, onDone: onDone);
  }

  void _startLyricsOvhLane(int gen, String artist, String title) {
    if (artist.trim().isEmpty || title.trim().isEmpty) {
      _successfulRequests++;
      _absorbLane(gen);
      return;
    }

    final cached = _onlineService.cachedSearch(
      provider: OnlineLyricsProvider.lyricsOvh,
      artist: artist,
      title: title,
    );
    if (cached != null) {
      _successfulRequests++;
      _absorbLane(gen, results: cached);
      return;
    }

    _runLane(gen, () async {
      final results = await _onlineService.search(
        artist: artist,
        title: title,
        provider: OnlineLyricsProvider.lyricsOvh,
      );
      return (exact: results.isEmpty ? null : results.first, results: results);
    });
  }

  void _startAutoLanes(
    int gen, {
    required String artist,
    required String title,
    required String query,
  }) {
    // LRCLIB is the primary catalog; LyricsPlus races it so word-synced hits
    // can appear without making everyone wait for the scraper.
    var lrclibRemaining = 2;
    void lrclibDone() {
      lrclibRemaining--;
      if (lrclibRemaining != 0 || gen != _searchGeneration) return;
      if (_rawResults.isEmpty && _exactMatch == null) {
        _startLyricsOvhLane(gen, artist, title);
      }
    }

    _startExactLane(
      gen,
      OnlineLyricsProvider.lrclib,
      artist: artist,
      title: title,
      onDone: lrclibDone,
    );
    _startLrclibFuzzyLane(gen, query, onDone: lrclibDone);
    _startExactLane(
      gen,
      OnlineLyricsProvider.lyricsPlus,
      artist: artist,
      title: title,
    );
  }

  void _startProviderLanes(
    int gen,
    OnlineLyricsProvider provider, {
    required String artist,
    required String title,
    required String query,
  }) {
    if (provider == OnlineLyricsProvider.lrclib) {
      _startExactLane(gen, provider, artist: artist, title: title);
      _startLrclibFuzzyLane(gen, query);
      return;
    }
    if (provider == OnlineLyricsProvider.lyricsOvh) {
      _startLyricsOvhLane(gen, artist, title);
      return;
    }
    _startExactLane(gen, provider, artist: artist, title: title);
  }

  Future<void> _doInitialSearch() async {
    _startSearch();
  }

  Future<void> _doCustomSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    _startSearch(customQuery: trimmed);
  }

  void _startSearch({String? customQuery}) {
    final gen = ++_searchGeneration;
    final defaultQuery = '${widget.song.artist} ${widget.song.title}'.trim();
    final requested = customQuery ?? _searchController.text.trim();
    final query = requested.isEmpty ? defaultQuery : requested;
    final isDefaultQuery = _normalize(query) == _normalize(defaultQuery);
    final lookup = isDefaultQuery
        ? (artist: widget.song.artist, title: widget.song.title)
        : _lookupFor(query);

    _activeQuery = query;
    _activeQueryIsDefault = isDefaultQuery;

    setState(() {
      _isSearching = true;
      _errorMessage = null;
      _exactMatch = null;
      _fuzzySearchDone = false;
      _rawResults = [];
      _filteredResults = [];
      _previewResult = null;
      _searchFailures.clear();
      _pendingRequests = 0;
      _successfulRequests = 0;
    });

    final selected = _selectedProvider;
    if (selected != null) {
      _startProviderLanes(
        gen,
        selected,
        artist: lookup.artist,
        title: lookup.title,
        query: query,
      );
    } else {
      _startAutoLanes(
        gen,
        artist: lookup.artist,
        title: lookup.title,
        query: query,
      );
    }
    _settleIfIdle(gen);
  }

  void _tryOtherSource() {
    const order = [
      _LyricsSourceChoice.lyricsPlus,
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
              _providerLabel(OnlineLyricsProvider.lyricsPlus),
              _LyricsSourceChoice.lyricsPlus,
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

  Widget _buildSkeletonResults() {
    return ListView(
      key: const ValueKey('results-skeleton'),
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        _buildSearchingFooter(),
        for (var i = 0; i < 3; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              height: 76,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.glassBackground,
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                border: Border.all(
                  color: context.flickOutlineColor(AppColors.glassBorder),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 200.0 - i * 26,
                    height: 12,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 9),
                  Container(
                    width: 130,
                    height: 9,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSearchingFooter() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 13,
            height: 13,
            child: CircularProgressIndicator(
              color: AppColors.accent,
              strokeWidth: 2,
            ),
          ),
          const SizedBox(width: 9),
          Text(
            l10n.searchingOtherLyricsSources,
            style: TextStyle(
              fontFamily: 'GoogleSansFlex',
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textTertiary,
            ),
          ),
        ],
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
    if (_filteredResults.isEmpty) {
      if (_isSearching) {
        return AnimatedSwitcher(
          duration: AppConstants.animationFast,
          child: _buildSkeletonResults(),
        );
      }
      if (_errorMessage != null) {
        return AnimatedSwitcher(
          duration: AppConstants.animationFast,
          child: _buildEmptyState(
            _errorMessage!,
            key: const ValueKey('empty-error'),
          ),
        );
      }
      if (_fuzzySearchDone) {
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
      return const SizedBox.shrink();
    }

    return AnimatedSwitcher(
      duration: AppConstants.animationFast,
      child: ListView.separated(
        // A stable key keeps scroll position and avoids re-running the entry
        // animation every time another provider appends a result.
        key: const ValueKey('results-list'),
        controller: _scrollController,
        padding: const EdgeInsets.only(bottom: 16),
        itemCount: _filteredResults.length + (_isSearching ? 1 : 0),
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          if (index >= _filteredResults.length) {
            return _buildSearchingFooter();
          }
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
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: _buildPreviewPanel(),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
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
              child: _exactMatch != null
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
