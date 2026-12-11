import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flick/widgets/common/flick_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:fading_marquee_widget/fading_marquee_widget.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/services/lyrics_romanization_service.dart';
import 'package:flick/services/lyrics_service.dart';
import 'package:flick/models/song.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/features/player/widgets/lyrics_alignment.dart';
import 'package:flick/features/player/screens/lyrics_sync_screen.dart';
import 'package:flick/features/player/widgets/online_lyrics_search_sheet.dart';
import 'package:flick/features/player/widgets/synced_lyrics_view.dart';
import 'package:flick/providers/app_preferences_provider.dart';
import 'package:flick/l10n/english_l10n.dart';

class InlineLyricsPanel extends ConsumerStatefulWidget {
  final PlayerService playerService;
  final LyricsService lyricsService;
  final Song song;
  final Color? albumColor;
  final ValueNotifier<Duration>? positionNotifier;
  final bool active;

  /// Hides the source chip and tightens empty-state spacing when the panel is
  /// sharing the controls pane with playback instead of owning the stage.
  final bool compact;
  final VoidCallback? onClose;

  const InlineLyricsPanel({
    super.key,
    required this.playerService,
    required this.lyricsService,
    required this.song,
    this.albumColor,
    this.positionNotifier,
    this.active = true,
    this.compact = false,
    this.onClose,
  });

  @override
  ConsumerState<InlineLyricsPanel> createState() => _InlineLyricsPanelState();
}

class _InlineLyricsPanelState extends ConsumerState<InlineLyricsPanel> {
  final ScrollController _scrollController = ScrollController();
  final LyricsRomanizationService _romanization = LyricsRomanizationService();
  LyricsData? _lyricsData;
  List<String?> _plainRomanizedLines = const [];
  LyricsData? _plainRomanizationRequestedFor;
  int _plainRomanizationGeneration = 0;
  bool _plainRomanizationRequestInFlight = false;
  bool _isLoading = true;
  bool _hasManualLyricsSelection = false;
  bool _isMetaCollapsed = true;

  @override
  void initState() {
    super.initState();
    _loadLyricsForSong(widget.song);
  }

  @override
  void didUpdateWidget(covariant InlineLyricsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.song.id != widget.song.id) {
      _isMetaCollapsed = true;
      _loadLyricsForSong(widget.song);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadLyricsForSong(Song song) async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _lyricsData = null;
      _plainRomanizedLines = const [];
      _plainRomanizationRequestedFor = null;
      _plainRomanizationRequestInFlight = false;
      _plainRomanizationGeneration++;
    });

    final loaded = await widget.lyricsService.loadLyricsForSong(
      song,
      forceRefresh: true,
    );
    final manualSource = await widget.lyricsService.getManualLyricsPathForSong(
      song,
    );
    if (!mounted) return;
    if (widget.song.id != song.id) return;

    setState(() {
      _lyricsData = loaded;
      _hasManualLyricsSelection =
          manualSource != null && manualSource.isNotEmpty;
      _isLoading = false;
    });
  }

  String? _lyricsSourceLabel(String? source) {
    if (source == null || source.isEmpty) return null;
    final normalized = source.replaceAll('\\', '/');
    return normalized.split('/').last;
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showFlickSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _openLyricsEditor() async {
    final result = await LyricsSyncScreen.open(
      context: context,
      song: widget.song,
      playerService: widget.playerService,
      lyricsService: widget.lyricsService,
      initialLyrics: _lyricsData,
    );
    if (!mounted || result == null) return;
    _showMessage(result.message);
    await _loadLyricsForSong(widget.song);
  }

  Future<void> _importLyricsFile() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['lrc', 'txt', 'xml'],
        withData: true,
      );
      final pickedFile = result?.files.single;
      if (pickedFile == null) return;

      final content = await readTextFromPickedLyricsFile(pickedFile);
      if (content == null || content.trim().isEmpty) {
        _showMessage(l10n.englishForFilipino.couldNotReadTheSelectedLyrics);
        return;
      }

      await widget.lyricsService.importLyricsForSong(
        song: widget.song,
        fileName: pickedFile.name,
        content: content,
      );
      if (!mounted) return;
      await _loadLyricsForSong(widget.song);
      _showMessage(l10n.englishForFilipino.linkedToThisSong(pickedFile.name));
    } catch (_) {
      _showMessage(l10n.englishForFilipino.couldNotUseTheSelectedLyrics);
    }
  }

  Future<void> _resetManualLyricsSource() async {
    await widget.lyricsService.clearManualLyricsPathForSong(widget.song);
    if (!mounted) return;
    await _loadLyricsForSong(widget.song);
    if (!mounted) return;
    _showMessage(l10n.englishForFilipino.switchedBackToTheAutomaticLyrics);
  }

  Future<void> _exportLyricsFile() async {
    final lyrics = _lyricsData;
    if (lyrics == null || lyrics.lines.isEmpty) return;

    final isSynced = lyrics.isSynchronized;
    final raw = lyrics.rawContent.trim();
    final content = isSynced
        ? (raw.isNotEmpty
              ? raw
              : widget.lyricsService.buildLrcContent(
                  lines: lyrics.lines,
                  song: widget.song,
                  length: widget.song.duration,
                ))
        : lyrics.lines.map((line) => line.text).join('\n');
    final title = widget.song.title.trim();
    final stem = (title.isEmpty ? 'lyrics' : title).replaceAll(
      RegExp(r'[\\/:*?"<>|]'),
      '_',
    );

    try {
      final path = await FilePicker.saveFile(
        dialogTitle: l10n.englishForFilipino.saveLyricsFile,
        fileName: '$stem.${isSynced ? 'lrc' : 'txt'}',
        type: FileType.custom,
        allowedExtensions: [isSynced ? 'lrc' : 'txt'],
        bytes: Uint8List.fromList(utf8.encode(content)),
      );
      if (path == null || !mounted) return;
      _showMessage(l10n.englishForFilipino.lyricsExported);
    } catch (_) {
      if (mounted) {
        _showMessage(l10n.englishForFilipino.couldNotSaveTheLyricsFile);
      }
    }
  }

  Future<void> _searchOnlineLyrics() async {
    final result = await OnlineLyricsSearchSheet.show(
      context: context,
      song: widget.song,
      lyricsService: widget.lyricsService,
    );
    if (result != null && mounted) {
      await _loadLyricsForSong(widget.song);
      _showMessage(
        l10n.englishForFilipino.lyricsSavedFromSource(result.displayName),
      );
    }
  }

  Widget _buildActionButtons() {
    Widget action({
      required IconData icon,
      required String label,
      required VoidCallback onPressed,
      bool emphasized = false,
    }) {
      final fillColor = emphasized
          ? Colors.white.withValues(alpha: 0.16)
          : Colors.white.withValues(alpha: 0.08);
      return TextButton.icon(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          backgroundColor: fillColor,
          foregroundColor: Colors.white.withValues(alpha: 0.92),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
            side: BorderSide(
              color: context.flickOutlineColor(
                Colors.white.withValues(alpha: 0.10),
              ),
            ),
          ),
        ),
        icon: Icon(icon, size: 16),
        label: Text(
          label,
          style: const TextStyle(
            fontFamily: 'GoogleSansFlex',
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          action(
            icon: LucideIcons.pencilLine,
            label: _lyricsData == null ? l10n.createLyrics : l10n.editSync,
            onPressed: () => unawaited(_openLyricsEditor()),
            emphasized: true,
          ),
          action(
            icon: LucideIcons.filePlus,
            label: l10n.useExistingFile,
            onPressed: () => unawaited(_importLyricsFile()),
          ),
          action(
            icon: LucideIcons.globe,
            label: l10n.searchOnline,
            onPressed: () => unawaited(_searchOnlineLyrics()),
          ),
          if (_lyricsData != null)
            action(
              icon: LucideIcons.download,
              label: l10n.saveLyricsFile,
              onPressed: () => unawaited(_exportLyricsFile()),
            ),
          if (_hasManualLyricsSelection)
            action(
              icon: LucideIcons.refreshCcw,
              label: l10n.useAutoSource,
              onPressed: () => unawaited(_resetManualLyricsSource()),
            ),
        ],
      ),
    );
  }

  Widget _buildLyricsMeta(LyricsData lyrics) {
    final sourceLabel = _lyricsSourceLabel(lyrics.source);
    final textColor = Colors.white.withValues(alpha: 0.82);

    Widget chip(
      IconData icon,
      String label, {
      bool accent = false,
      bool marqueeLabel = false,
    }) {
      final labelStyle = TextStyle(
        fontFamily: 'GoogleSansFlex',
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: accent ? AppColors.accent : textColor,
      );
      final labelWidget = marqueeLabel
          ? SizedBox(
              width: 132,
              child: FadingMarqueeWidget(
                id: label,
                gap: 20,
                delay: const Duration(milliseconds: 1200),
                pause: const Duration(milliseconds: 800),
                duration: const Duration(seconds: 6),
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: labelStyle,
                ),
              ),
            )
          : Text(label, style: labelStyle);
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: accent
              ? AppColors.accent.withValues(alpha: 0.14)
              : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: context.flickOutlineColor(
              accent
                  ? AppColors.accent.withValues(alpha: 0.3)
                  : Colors.white.withValues(alpha: 0.08),
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: accent ? AppColors.accent : textColor),
            const SizedBox(width: 6),
            labelWidget,
          ],
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: () => setState(() => _isMetaCollapsed = !_isMetaCollapsed),
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: EdgeInsets.fromLTRB(12, widget.compact ? 2 : 0, 12, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                chip(
                  lyrics.isSynchronized
                      ? LucideIcons.clock3
                      : LucideIcons.fileText,
                  lyrics.isSynchronized ? l10n.synced : l10n.plain,
                  accent: lyrics.isSynchronized,
                ),
                const SizedBox(width: 8),
                if (sourceLabel != null && !widget.compact) ...[
                  chip(LucideIcons.badgeInfo, sourceLabel, marqueeLabel: true),
                  const SizedBox(width: 8),
                ],
                AnimatedRotation(
                  turns: _isMetaCollapsed ? 0.0 : 0.5,
                  duration: AppConstants.animationFast,
                  child: Icon(
                    LucideIcons.chevronDown,
                    size: 14,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
        ),
        AnimatedCrossFade(
          duration: AppConstants.animationFast,
          crossFadeState: _isMetaCollapsed
              ? CrossFadeState.showFirst
              : CrossFadeState.showSecond,
          firstChild: const SizedBox(width: double.infinity),
          secondChild: _buildActionButtons(),
        ),
      ],
    );
  }

  void _requestPlainRomanizationIfNeeded(LyricsData lyrics) {
    if (!mounted ||
        _plainRomanizationRequestInFlight ||
        identical(_plainRomanizationRequestedFor, lyrics)) {
      return;
    }
    _plainRomanizationRequestedFor = lyrics;
    _plainRomanizationRequestInFlight = true;
    final generation = ++_plainRomanizationGeneration;
    final texts = [for (final line in lyrics.lines) line.text];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(
        _romanization.romanizeLines(texts).then((values) {
          if (!mounted || generation != _plainRomanizationGeneration) return;
          setState(() {
            _plainRomanizedLines = values;
            _plainRomanizationRequestInFlight = false;
          });
        }),
      );
    });
  }

  Widget _buildPlainLyricsView(LyricsData lyrics) {
    final preferences = ref.watch(appPreferencesProvider);
    final alignment = resolveLyricsAlignment(preferences.lyricsTextAlign);
    final crossAxisAlignment = switch (alignment.textAlign) {
      TextAlign.center => CrossAxisAlignment.center,
      TextAlign.right || TextAlign.end => CrossAxisAlignment.end,
      _ => CrossAxisAlignment.start,
    };
    final originalStyle = TextStyle(
      fontFamily: 'GoogleSansFlex',
      fontSize: 18,
      height: 1.5,
      color: Colors.white.withValues(alpha: 0.92),
    );

    if (!preferences.lyricsRomanizationEnabled) {
      return SingleChildScrollView(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
        child: SizedBox(
          width: double.infinity,
          child: Text(
            lyrics.lines.map((line) => line.text).join('\n'),
            textAlign: alignment.textAlign,
            style: TextStyle(
              fontFamily: 'GoogleSansFlex',
              fontSize: 18,
              height: 1.9,
              color: Colors.white.withValues(alpha: 0.92),
            ),
          ),
        ),
      );
    }

    _requestPlainRomanizationIfNeeded(lyrics);

    return SingleChildScrollView(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: crossAxisAlignment,
          children: [
            for (var i = 0; i < lyrics.lines.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: crossAxisAlignment,
                  children: [
                    Text(
                      lyrics.lines[i].text,
                      textAlign: alignment.textAlign,
                      style: originalStyle,
                    ),
                    if ((i < _plainRomanizedLines.length
                            ? _plainRomanizedLines[i]
                            : _romanization.romanizeLine(lyrics.lines[i].text))
                        case final roman?)
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Text(
                          roman,
                          textAlign: alignment.textAlign,
                          style: TextStyle(
                            fontFamily: 'GoogleSansFlex',
                            fontSize: 13,
                            height: 1.25,
                            color: Colors.white.withValues(alpha: 0.56),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSynchronizedLyricsView(LyricsData lyrics) {
    return Expanded(
      child: SyncedLyricsView(
        playerService: widget.playerService,
        lyricsService: widget.lyricsService,
        lyrics: lyrics,
        albumColor: widget.albumColor,
        positionNotifier: widget.positionNotifier,
        active: widget.active,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final body = _buildBody(context);
    final onClose = widget.onClose;
    if (onClose == null) return body;
    return Stack(
      fit: StackFit.expand,
      children: [
        body,
        Positioned(
          top: 0,
          right: 0,
          child: IconButton(
            tooltip: AppLocalizations.of(context).hideLyrics,
            onPressed: onClose,
            icon: const Icon(Icons.close_rounded, size: 20),
            color: Colors.white.withValues(alpha: 0.72),
            style: IconButton.styleFrom(
              backgroundColor: Colors.black.withValues(alpha: 0.24),
              minimumSize: const Size.square(48),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.accent),
      );
    }

    final lyrics = _lyricsData;
    if (lyrics == null || lyrics.lines.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          primary: false,
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: widget.compact ? 42 : 56,
                height: widget.compact ? 42 : 56,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: context.flickOutlineColor(
                      Colors.white.withValues(alpha: 0.1),
                    ),
                  ),
                ),
                child: Icon(
                  LucideIcons.fileText,
                  size: widget.compact ? 20 : 24,
                  color: Colors.white.withValues(alpha: 0.5),
                ),
              ),
              SizedBox(height: widget.compact ? 10 : 18),
              Text(
                l10n.noLyricsYet,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'GoogleSansFlex',
                  fontSize: widget.compact ? 16 : 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.searchOnlineCreateYourOwnSynced,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'GoogleSansFlex',
                  fontSize: widget.compact ? 12 : 13,
                  height: 1.5,
                  color: Colors.white.withValues(alpha: 0.56),
                ),
              ),
              if (!widget.compact) _buildActionButtons(),
            ],
          ),
        ),
      );
    }

    final hideMeta = widget.onClose != null;
    return Column(
      children: [
        if (!hideMeta) _buildLyricsMeta(lyrics),
        if (lyrics.isSynchronized)
          _buildSynchronizedLyricsView(lyrics)
        else
          Expanded(child: _buildPlainLyricsView(lyrics)),
      ],
    );
  }
}
