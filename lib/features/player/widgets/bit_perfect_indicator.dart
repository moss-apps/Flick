import 'package:flutter/material.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/utils/responsive.dart';
import 'package:flick/models/album_color_mode.dart';
import 'package:flick/models/audio_output_diagnostics.dart';
import 'package:flick/models/audio_path_summary.dart';
import 'package:flick/models/song.dart';
import 'package:flick/providers/providers.dart';
import 'package:flick/services/app_preferences_service.dart';
import 'package:flick/services/audio/audio_path_summary_resolver.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/services/uac2_service.dart';
import 'package:flick/features/player/widgets/audio_path_summary_card.dart';
import 'package:flick/features/player/widgets/audio_visualizer.dart';
import 'package:flick/features/player/widgets/audio_signal_report.dart';
import 'package:flick/features/player/widgets/experimental_dsd.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flick/widgets/common/glass_bottom_sheet.dart';
import 'package:flick/l10n/english_l10n.dart';

/// Compact playback-status capsule for the player file-info row.
///
/// Shows the active audio path's operational status — never the file format
/// or an HQ/SD quality grade. Tapping opens a detailed bottom sheet with
/// diagnostics.
class BitPerfectIndicator extends ConsumerWidget {
  final Song song;
  final PlayerService playerService;
  final VoidCallback? onTap;
  final double badgeScale;

  /// Optional font size override used by the action row so every badge shares
  /// one size and height. Defaults to the responsive player badge size.
  final double? fontSize;

  const BitPerfectIndicator({
    super.key,
    required this.song,
    required this.playerService,
    this.onTap,
    this.badgeScale = 1.0,
    this.fontSize,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final diagnostics = ref.watch(audioOutputDiagnosticsProvider);
    final replaceAlbumWithBitPerfectCapsule = ref.watch(
      appPreferencesProvider.select(
        (prefs) => prefs.replaceAlbumWithBitPerfectCapsule,
      ),
    );

    final badge = _resolveBadgeDetails(
      song: song,
      diagnostics: diagnostics,
      replaceAlbumWithBitPerfectCapsule: replaceAlbumWithBitPerfectCapsule,
    );
    if (badge == null) return const SizedBox.shrink();

    final state = _stateForBadge(badge.info, checksPassed: badge.checksPassed);
    final effectiveFontSize =
        fontSize ?? context.responsive(9.0, 10.0, 11.0) * badgeScale;
    final textStyle = _badgeTextStyle(effectiveFontSize, state.textColor);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: context.responsive(5.0, 6.0, 7.0) * badgeScale,
          vertical: 2 * badgeScale,
        ),
        decoration: BoxDecoration(
          color: state.bgColor,
          borderRadius: BorderRadius.circular(999),
          border: state.borderColor != null
              ? Border.all(color: state.borderColor!, width: 1)
              : null,
          boxShadow: state.glowColor != null
              ? [
                  BoxShadow(
                    color: state.glowColor!,
                    blurRadius: 6,
                    spreadRadius: -2,
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (state.icon != null) ...[
              Icon(
                state.icon!,
                size: effectiveFontSize,
                color: state.textColor,
              ),
              SizedBox(width: context.responsive(2.5, 3.0, 3.5) * badgeScale),
            ],
            Flexible(
              child: Text(
                badge.info.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textStyle,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static TextStyle _badgeTextStyle(double fontSize, Color color) => TextStyle(
    fontFamily: 'GoogleSansFlex',
    fontSize: fontSize,
    fontWeight: FontWeight.w600,
    color: color,
  );

  static bool isVerified(AudioOutputDiagnostics? diagnostics) =>
      diagnostics?.capabilityFlags.supportsVerifiedBitPerfect == true &&
      diagnostics?.resamplerActive != true &&
      diagnostics?.passthroughAllowed == true &&
      diagnostics?.dspActive != true &&
      diagnostics?.volumeOnlySelected != true;

  static bool isDirectUsb(AudioOutputDiagnostics? diagnostics) =>
      diagnostics?.pathManagement == AudioPathManagement.directUsbExperimental;

  /// Whether the separate bit-perfect capsule already conveys this badge.
  static bool isSupersededByCapsule({
    required Song song,
    required AudioOutputDiagnostics? diagnostics,
    required bool replaceAlbumWithBitPerfectCapsule,
  }) {
    if (!replaceAlbumWithBitPerfectCapsule || diagnostics == null) {
      return false;
    }
    final summary = AudioPathSummaryResolver.resolve(
      song: song,
      diagnostics: diagnostics,
    );
    return _resolveStatus(summary) == _PlaybackStatus.bitPerfect;
  }

  /// Resolves the badge label and kind shown for the current diagnostics.
  ///
  /// When the bit-perfect capsule already communicates verified bit-perfect
  /// playback, the right-hand badge instead shows the truthful output route.
  /// Returns null when there is nothing honest to show.
  static PlaybackBadge? resolveBadge({
    required Song song,
    required AudioOutputDiagnostics? diagnostics,
    required bool replaceAlbumWithBitPerfectCapsule,
  }) {
    return _resolveBadgeDetails(
      song: song,
      diagnostics: diagnostics,
      replaceAlbumWithBitPerfectCapsule: replaceAlbumWithBitPerfectCapsule,
    )?.info;
  }

  static _ResolvedBadge? _resolveBadgeDetails({
    required Song song,
    required AudioOutputDiagnostics? diagnostics,
    required bool replaceAlbumWithBitPerfectCapsule,
  }) {
    if (diagnostics == null) return null;
    final summary = AudioPathSummaryResolver.resolve(
      song: song,
      diagnostics: diagnostics,
    );
    final status = _resolveStatus(summary);
    if (replaceAlbumWithBitPerfectCapsule &&
        status == _PlaybackStatus.bitPerfect) {
      final route = _resolveRouteLabel(diagnostics, summary);
      if (route == null) return null;
      return _ResolvedBadge(
        info: PlaybackBadge(
          kind: PlaybackBadgeKind.route,
          label: route,
          directUsbRoute: isDirectUsb(diagnostics),
        ),
        checksPassed: summary.checksPassed,
      );
    }
    return _ResolvedBadge(
      info: PlaybackBadge(
        kind: _kindForStatus(status),
        label: _labelForStatus(status),
      ),
      checksPassed: summary.checksPassed,
    );
  }

  static String? _resolveRouteLabel(
    AudioOutputDiagnostics diagnostics,
    AudioPathSummary summary,
  ) {
    if (isDirectUsb(diagnostics)) return l10n.directUsb;
    final route = summary.outputRouteLabel?.trim();
    if (route != null && route.isNotEmpty) return route;
    final device = summary.outputDeviceLabel?.trim();
    if (device != null && device.isNotEmpty) return device;
    return null;
  }

  /// Intrinsic width of the capsule at the same style/size as [build], used
  /// by the action row to choose between inline and stacked arrangements.
  static double measureWidth(
    BuildContext context, {
    required PlaybackBadge badge,
    required double badgeScale,
    double? fontSize,
  }) {
    final effectiveFontSize =
        fontSize ?? context.responsive(9.0, 10.0, 11.0) * badgeScale;
    final painter = TextPainter(
      text: TextSpan(
        text: badge.label,
        style: _badgeTextStyle(effectiveFontSize, Colors.white),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final textWidth = painter.width;
    painter.dispose();
    final horizontalPadding = context.responsive(5.0, 6.0, 7.0) * badgeScale;
    final iconGap = context.responsive(2.5, 3.0, 3.5) * badgeScale;
    // Horizontal padding, 1dp border on both sides, icon, gap, label.
    return horizontalPadding * 2 + 2 + effectiveFontSize + iconGap + textWidth;
  }

  static PlaybackBadgeKind _kindForStatus(_PlaybackStatus status) {
    switch (status) {
      case _PlaybackStatus.bitPerfect:
        return PlaybackBadgeKind.bitPerfect;
      case _PlaybackStatus.nativeDsd:
        return PlaybackBadgeKind.nativeDsd;
      case _PlaybackStatus.dop:
        return PlaybackBadgeKind.dop;
      case _PlaybackStatus.processed:
        return PlaybackBadgeKind.processed;
      case _PlaybackStatus.standard:
        return PlaybackBadgeKind.standard;
    }
  }

  static _PlaybackStatus _resolveStatus(AudioPathSummary summary) {
    final processing = summary.processing;
    if (processing == AudioPathProcessingState.dsdNative) {
      return _PlaybackStatus.nativeDsd;
    }
    if (processing == AudioPathProcessingState.dsdDop) {
      return _PlaybackStatus.dop;
    }
    if (processing == AudioPathProcessingState.resampling ||
        processing == AudioPathProcessingState.dsdToPcm) {
      return _PlaybackStatus.processed;
    }
    if (summary.checksPassed) {
      return _PlaybackStatus.bitPerfect;
    }
    return _PlaybackStatus.standard;
  }

  static String _labelForStatus(_PlaybackStatus status) {
    switch (status) {
      case _PlaybackStatus.bitPerfect:
        return l10n.bitPerfectBadge;
      case _PlaybackStatus.nativeDsd:
        return l10n.nativeDsd;
      case _PlaybackStatus.dop:
        return l10n.dop;
      case _PlaybackStatus.processed:
        return l10n.processedBadge;
      case _PlaybackStatus.standard:
        return l10n.standard;
    }
  }

  static _IndicatorState _stateForBadge(
    PlaybackBadge badge, {
    required bool checksPassed,
  }) {
    switch (badge.kind) {
      case PlaybackBadgeKind.bitPerfect:
        return _IndicatorState.verified();
      case PlaybackBadgeKind.nativeDsd:
        return checksPassed
            ? _IndicatorState.verified()
            : _IndicatorState.nativeDsd();
      case PlaybackBadgeKind.dop:
        return _IndicatorState.dop();
      case PlaybackBadgeKind.processed:
        return _IndicatorState.processed();
      case PlaybackBadgeKind.standard:
        return _IndicatorState.standard();
      case PlaybackBadgeKind.route:
        return _IndicatorState.route(directUsb: badge.directUsbRoute);
    }
  }

  /// Opens a sleek bottom sheet with full audio diagnostics.
  static void showInfoSheet(
    BuildContext context, {
    required Song song,
    required AudioOutputDiagnostics? diagnostics,
    required Uac2DeviceStatus? deviceStatus,
    required PlayerService playerService,
  }) {
    final isVerified = BitPerfectIndicator.isVerified(diagnostics);

    showModalBottomSheet(
      useRootNavigator: true,
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => _AudioInfoBottomSheet(
        song: song,
        diagnostics: diagnostics,
        deviceStatus: deviceStatus,
        playerService: playerService,
        isVerified: isVerified,
      ),
    );
  }
}

enum _PlaybackStatus { bitPerfect, nativeDsd, dop, processed, standard }

/// Public presentation of the compact playback badge.
enum PlaybackBadgeKind {
  bitPerfect,
  nativeDsd,
  dop,
  processed,
  standard,
  route,
}

class PlaybackBadge {
  final PlaybackBadgeKind kind;
  final String label;
  final bool directUsbRoute;

  const PlaybackBadge({
    required this.kind,
    required this.label,
    this.directUsbRoute = false,
  });
}

class _ResolvedBadge {
  final PlaybackBadge info;
  final bool checksPassed;

  const _ResolvedBadge({required this.info, required this.checksPassed});
}

class _IndicatorState {
  final Color bgColor;
  final Color textColor;
  final Color? borderColor;
  final Color? glowColor;
  final IconData? icon;

  const _IndicatorState({
    required this.bgColor,
    required this.textColor,
    this.borderColor,
    this.glowColor,
    this.icon,
  });

  factory _IndicatorState.verified() => _IndicatorState(
    bgColor: Colors.green.withValues(alpha: 0.2),
    textColor: Colors.green.shade400,
    borderColor: Colors.green.withValues(alpha: 0.48),
    glowColor: Colors.green.withValues(alpha: 0.1),
    icon: Icons.check_rounded,
  );

  factory _IndicatorState.nativeDsd() => _IndicatorState(
    bgColor: Colors.teal.withValues(alpha: 0.18),
    textColor: Colors.teal.shade300,
    borderColor: Colors.teal.withValues(alpha: 0.4),
    icon: LucideIcons.audioWaveform,
  );

  factory _IndicatorState.dop() => _IndicatorState(
    bgColor: Colors.cyan.withValues(alpha: 0.16),
    textColor: Colors.cyan.shade300,
    borderColor: Colors.cyan.withValues(alpha: 0.38),
    icon: Icons.swap_horiz_rounded,
  );

  factory _IndicatorState.processed() => _IndicatorState(
    bgColor: Colors.amber.withValues(alpha: 0.18),
    textColor: Colors.amber.shade400,
    borderColor: Colors.amber.withValues(alpha: 0.4),
    glowColor: Colors.amber.withValues(alpha: 0.08),
    icon: LucideIcons.audioWaveform,
  );

  factory _IndicatorState.standard() => _IndicatorState(
    bgColor: Colors.white.withValues(alpha: 0.14),
    textColor: Colors.white.withValues(alpha: 0.82),
    borderColor: Colors.white.withValues(alpha: 0.22),
    icon: Icons.music_note_rounded,
  );

  factory _IndicatorState.route({required bool directUsb}) => _IndicatorState(
    bgColor: Colors.white.withValues(alpha: 0.14),
    textColor: Colors.white.withValues(alpha: 0.86),
    borderColor: Colors.white.withValues(alpha: 0.24),
    icon: directUsb ? Icons.usb_rounded : Icons.alt_route_rounded,
  );
}

class _AudioInfoBottomSheet extends ConsumerStatefulWidget {
  final Song song;
  final AudioOutputDiagnostics? diagnostics;
  final Uac2DeviceStatus? deviceStatus;
  final PlayerService playerService;
  final bool isVerified;

  const _AudioInfoBottomSheet({
    required this.song,
    required this.diagnostics,
    required this.deviceStatus,
    required this.playerService,
    required this.isVerified,
  });

  @override
  ConsumerState<_AudioInfoBottomSheet> createState() =>
      _AudioInfoBottomSheetState();
}

class _AudioInfoBottomSheetState extends ConsumerState<_AudioInfoBottomSheet> {
  late final PageController _pageController;
  int _currentPage = 0;
  bool _isExpanded = false;

  static const double _collapsedHeight = 100.0;

  bool get _showPageView => widget.isVerified;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _pageController.addListener(() {
      final page = _pageController.page?.round() ?? 0;
      if (page != _currentPage) {
        setState(() => _currentPage = page);
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _toggleExpanded() {
    setState(() => _isExpanded = !_isExpanded);
  }

  // ---- Build ----

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(appPreferencesProvider);
    final colorMode = ref.watch(albumColorModeProvider);
    final dominantColor = ref.watch(albumDominantColorSyncProvider);
    final Color? albumColor =
        (colorMode != AlbumColorMode.off && dominantColor != null)
        ? dominantColor
        : null;

    return AppBottomSheetSurface(
      scrollable: true,
      padding: EdgeInsets.zero,
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle (always visible).
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: _buildDragHandle(),
            ),
            // Header crossfade: full header in collapsed, compact bar in expanded.
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 350),
              sizeCurve: Curves.easeInOutCubic,
              firstCurve: Curves.easeInOutCubic,
              secondCurve: Curves.easeInOutCubic,
              crossFadeState: _isExpanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              firstChild: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Consumer(
                  builder: (context, ref, _) {
                    final diagnostics =
                        ref.watch(audioOutputDiagnosticsProvider) ??
                        widget.diagnostics;
                    return _buildHeader(context, diagnostics);
                  },
                ),
              ),
              secondChild: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                child: Consumer(
                  builder: (context, ref, _) {
                    final diagnostics =
                        ref.watch(audioOutputDiagnosticsProvider) ??
                        widget.diagnostics;
                    return _buildExpandedTopBar(context, diagnostics);
                  },
                ),
              ),
            ),
            // Plain-language summary is available for every route, even when
            // diagnostics are missing or the path is not bit-perfect.
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Consumer(
                builder: (context, summaryRef, _) {
                  final diagnostics =
                      summaryRef.watch(audioOutputDiagnosticsProvider) ??
                      widget.diagnostics;
                  final summary = AudioPathSummaryResolver.resolve(
                    song: widget.song,
                    diagnostics: diagnostics,
                  );
                  return AudioPathSummaryCard(summary: summary);
                },
              ),
            ),
            // Info rows: collapse to 0 height when expanded.
            if (widget.song.isExperimentalDsd)
              _buildExperimentalDsdNotice(context),
            AnimatedSize(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeInOutCubic,
              alignment: Alignment.topCenter,
              child: _isExpanded
                  ? const SizedBox(width: double.infinity, height: 0)
                  : Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                      // Diagnostics change a few times a second. Keep those
                      // rebuilds inside the rows so the page view, visualizer
                      // and open/close animations are not rebuilt with them.
                      child: Consumer(
                        builder: (context, rowsRef, _) =>
                            _buildInfoRows(context, rowsRef),
                      ),
                    ),
            ),
            // Page view: animated height + decoration.
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeInOutCubic,
                height: _isExpanded ? 480 : _collapsedHeight,
                decoration: BoxDecoration(
                  color: AppColors.glassBackground,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: context.flickOutlineColor(AppColors.glassBorder),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: _buildPageView(
                        context,
                        albumColor: albumColor,
                        prefs: prefs,
                        expanded: _isExpanded,
                      ),
                    ),
                    Positioned(
                      top: 6,
                      left: 6,
                      child: _buildPageLabelBadge(context),
                    ),
                    if (_showPageView)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          onTap: _toggleExpanded,
                          child: Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: AppColors.background.withValues(
                                alpha: 0.5,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 250),
                              transitionBuilder: (child, anim) =>
                                  FadeTransition(
                                    opacity: anim,
                                    child: ScaleTransition(
                                      scale: anim,
                                      child: child,
                                    ),
                                  ),
                              child: Icon(
                                _isExpanded
                                    ? Icons.close_fullscreen_rounded
                                    : Icons.open_in_full_rounded,
                                key: ValueKey(_isExpanded),
                                size: 14,
                                color: context.adaptiveTextSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            // Page dots: only when bit-perfect AND collapsed.
            AnimatedSize(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeInOutCubic,
              child: _showPageView && !_isExpanded
                  ? Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 8),
                      child: _buildPageDots(context),
                    )
                  : const SizedBox(width: double.infinity, height: 0),
            ),
            // Bottom padding.
            AnimatedSize(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeInOutCubic,
              child: SizedBox(height: _isExpanded ? 16 : 24),
            ),
          ],
        ),
      ),
    );
  }

  /// Compact top bar shown when expanded: drag-handle region + live path chip.
  Widget _buildExpandedTopBar(
    BuildContext context,
    AudioOutputDiagnostics? diagnostics,
  ) {
    final isVerified = BitPerfectIndicator.isVerified(diagnostics);
    final isDirectUsb = BitPerfectIndicator.isDirectUsb(diagnostics);
    final MaterialColor? chipColor = isVerified
        ? Colors.green
        : isDirectUsb
        ? Colors.blue
        : null;
    final label = isVerified
        ? l10n.bitPerfect2
        : isDirectUsb
        ? l10n.directUsb
        : null;
    final icon = isVerified
        ? Icons.check_rounded
        : isDirectUsb
        ? LucideIcons.audioWaveform
        : null;

    return SizedBox(
      height: 36,
      child: Row(
        children: [
          const Spacer(),
          if (chipColor != null && label != null && icon != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: chipColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: chipColor.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 12, color: chipColor.shade400),
                  const SizedBox(width: 4),
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'GoogleSansFlex',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: chipColor.shade400,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ---- Shared widgets ----

  Widget _buildDragHandle() {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: AppColors.textTertiary,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    AudioOutputDiagnostics? diagnostics,
  ) {
    final isVerified = BitPerfectIndicator.isVerified(diagnostics);
    final isDirectUsb = BitPerfectIndicator.isDirectUsb(diagnostics);
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isVerified
                ? Colors.green.withValues(alpha: 0.15)
                : isDirectUsb
                ? Colors.blue.withValues(alpha: 0.15)
                : AppColors.glassBackgroundStrong,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            isVerified ? Icons.check_rounded : LucideIcons.audioWaveform,
            size: 20,
            color: isVerified
                ? Colors.green.shade400
                : isDirectUsb
                ? Colors.blue.shade400
                : context.adaptiveTextPrimary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.audioSignalPath,
                style: TextStyle(
                  fontFamily: 'GoogleSansFlex',
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: context.adaptiveTextPrimary,
                ),
              ),
              if (isVerified)
                Text(
                  l10n.bitPerfectVerified,
                  style: TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontSize: 12,
                    color: Colors.green.shade400,
                    fontWeight: FontWeight.w500,
                  ),
                )
              else if (isDirectUsb)
                Text(
                  l10n.directUsbExperimental,
                  style: TextStyle(
                    fontFamily: 'GoogleSansFlex',
                    fontSize: 12,
                    color: Colors.blue.shade400,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildExperimentalDsdNotice(BuildContext context) {
    final tier = widget.song.experimentalDsdTier;
    if (tier == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: GestureDetector(
        onTap: () => showExperimentalDsdDialog(
          context,
          rateLabel: tier,
          confirmPlayback: false,
        ),
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: Colors.amber.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.science_rounded,
                size: 16,
                color: Colors.amber.shade300,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.experimentalDsdTitle(tier),
                      style: TextStyle(
                        fontFamily: 'GoogleSansFlex',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.amber.shade300,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.experimentalDsdSignalPathHint,
                      style: TextStyle(
                        fontFamily: 'GoogleSansFlex',
                        fontSize: 11,
                        height: 1.35,
                        color: context.adaptiveTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRows(BuildContext context, WidgetRef ref) {
    final rows = <Widget>[];
    final d = ref.watch(audioOutputDiagnosticsProvider) ?? widget.diagnostics;

    rows.add(
      _buildRow(
        context,
        label: l10n.format,
        value: widget.song.isDsd
            ? '${widget.song.fileType.toUpperCase()} (${widget.song.dsdRateLabel})'
            : widget.song.fileType.toUpperCase(),
      ),
    );

    if (widget.song.resolution != null && !widget.song.isDsd) {
      rows.add(
        _buildRow(
          context,
          label: l10n.resolution,
          value: widget.song.resolution!,
        ),
      );
    }

    if (widget.song.sampleRate != null) {
      rows.add(
        _buildRow(
          context,
          label: l10n.sourceRate,
          value: _formatHz(widget.song.sampleRate!),
        ),
      );
    }

    final outRate = d?.reportedOutputSampleRate;
    if (outRate != null) {
      final summary = AudioPathSummaryResolver.resolve(
        song: widget.song,
        diagnostics: d,
      );
      final displayRate = summary.displayOutputSampleRate ?? outRate;
      final matches = summary.outputRateMatchesSource;
      rows.add(
        _buildRow(
          context,
          label: l10n.outputRate,
          value: _formatHz(displayRate),
          trailing: matches
              ? Icon(
                  Icons.check_circle_rounded,
                  size: 14,
                  color: Colors.green.shade400,
                )
              : Icon(
                  Icons.warning_amber_rounded,
                  size: 14,
                  color: Colors.amber.shade400,
                ),
        ),
      );
    } else {
      // Android shared playback can expose the source/requested rate without
      // reporting the actual output rate. A match here does not verify output.
      final requestedRate = d?.requestedOutputSampleRate;
      rows.add(
        _buildRow(
          context,
          label: requestedRate == null
              ? l10n.outputRate
              : l10n.requestedOutputRate,
          value: requestedRate == null
              ? l10n.unknown
              : _formatHz(requestedRate),
        ),
      );
    }

    final bitDepth =
        widget.deviceStatus?.currentFormat?.bitDepth ?? widget.song.bitDepth;
    if (bitDepth != null) {
      rows.add(
        _buildRow(context, label: l10n.bitDepth, value: '$bitDepth-bit'),
      );
    }

    final channels = widget.deviceStatus?.currentFormat?.channels;
    if (channels != null) {
      rows.add(
        _buildRow(
          context,
          label: l10n.channels,
          value: channels == 1
              ? l10n.mono
              : channels == 2
              ? l10n.stereo
              : l10n.ch(channels),
        ),
      );
    }

    final backendDesc = d?.backendDescription;
    if (backendDesc != null && backendDesc.isNotEmpty) {
      rows.add(_buildRow(context, label: l10n.engine, value: backendDesc));
    }

    final strategy = d?.outputStrategyLabel;
    if (strategy != null && strategy.isNotEmpty) {
      rows.add(_buildRow(context, label: l10n.strategy, value: strategy));
    }

    final deviceLabel =
        widget.deviceStatus?.device.productName ??
        d?.outputDeviceLabel ??
        d?.detectedDapBrand;
    if (deviceLabel != null && deviceLabel.isNotEmpty) {
      rows.add(_buildRow(context, label: l10n.device, value: deviceLabel));
    }

    final volumeTier = ref.watch(volumeTierProvider);
    rows.add(
      _buildRow(
        context,
        label: l10n.volume,
        value: _formatVolumeTier(volumeTier),
      ),
    );
    if (d?.hardwareVolumeError != null) {
      rows.add(
        _buildRow(
          context,
          label: l10n.hardwareUsbDac,
          value: l10n.usbHardwareVolumeError(d!.hardwareVolumeError!),
        ),
      );
    }

    final routeLabel = d?.routeLabel;
    if (routeLabel != null && routeLabel.isNotEmpty) {
      rows.add(
        _buildRow(
          context,
          label: l10n.route,
          value: routeLabel,
          trailing: BitPerfectIndicator.isDirectUsb(d)
              ? _buildTinyBadge(l10n.direct, Colors.blue)
              : (d?.isMixerManaged ?? false)
              ? _buildTinyBadge(l10n.mixer, Colors.grey)
              : null,
        ),
      );
    }

    if (d != null) {
      rows.add(
        _buildRow(
          context,
          label: l10n.resampler,
          value: d.resamplerActive ? l10n.active : l10n.inactive,
          trailing: d.resamplerActive
              ? Icon(
                  Icons.warning_amber_rounded,
                  size: 14,
                  color: Colors.amber.shade400,
                )
              : Icon(
                  Icons.check_circle_rounded,
                  size: 14,
                  color: Colors.green.shade400,
                ),
        ),
      );
    }

    if (d != null) {
      // A multichannel DSD source on a stereo DAC is deliberately folded down
      // to PCM. That is an expected limitation, not a broken passthrough, so
      // show an informational marker instead of the red blocked icon.
      final isMultichannelDsdFoldDown = d.dsdTransport == 'usb-pcm-folddown';
      final volumeOnly = d.volumeOnlySelected;
      rows.add(
        _buildRow(
          context,
          label: l10n.passthrough,
          value: d.passthroughAllowed
              ? l10n.allowed
              : volumeOnly
              ? l10n.passthroughDisabledBySelectedMode
              : l10n.blocked,
          trailing: d.passthroughAllowed
              ? Icon(
                  Icons.check_circle_rounded,
                  size: 14,
                  color: Colors.green.shade400,
                )
              : isMultichannelDsdFoldDown || volumeOnly
              ? Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: Colors.amber.shade400,
                )
              : Icon(Icons.block_rounded, size: 14, color: Colors.red.shade400),
        ),
      );
    }

    if (d?.directUsbRegistered == true) {
      final usbParts = <String>[
        if (d!.usbInterfaceClaimed) l10n.interfaceClaimed,
        if (d.usbStreamStable) l10n.streamStable,
      ];
      if (usbParts.isNotEmpty) {
        rows.add(_buildRow(context, label: 'USB', value: usbParts.join(' · ')));
      }
    }

    if (BitPerfectIndicator.isDirectUsb(d)) {
      final fillMs = d?.urbTransport?.bufferFillMs;
      final reportedFillMs = fillMs != null && fillMs >= 0 ? fillMs : null;
      rows.add(
        _buildRow(
          context,
          label: l10n.usbBufferDelay,
          value: reportedFillMs == null
              ? l10n.signalNotReported
              : l10n.usbBufferDelayEstimate(reportedFillMs),
        ),
      );
      rows.add(_buildInfoNote(context, l10n.usbBufferDelayNote));
    }

    final verification = d?.verificationReason;
    final fallback = d?.fallbackReason;
    final dsdFallback = d?.dsdFallbackReason;
    if (dsdFallback != null && dsdFallback.isNotEmpty) {
      rows.add(
        _buildRow(
          context,
          label: l10n.fallback,
          value: _dsdFallbackReasonText(dsdFallback),
        ),
      );
    }
    if (verification != null && verification.isNotEmpty) {
      // `verificationReason` also carries expected limitations (for example a
      // multichannel DSD fold-down) or an unverified carrier. Only call it
      // "Verified" when the overall path is actually verified; otherwise the
      // checks are incomplete, not a fallback route.
      final isBitPerfect =
          d?.capabilityFlags.supportsVerifiedBitPerfect == true &&
          d?.passthroughAllowed == true &&
          d?.dspActive != true &&
          d?.volumeOnlySelected != true &&
          d?.resamplerActive != true;
      final verificationLabel = isBitPerfect
          ? l10n.verified
          : d?.volumeOnlySelected == true
          ? l10n.audioPathChecksBitPerfectOff
          : l10n.audioPathChecksIncomplete;
      rows.add(
        _buildRow(
          context,
          label: verificationLabel,
          value: verification,
          trailing: isBitPerfect
              ? null
              : Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: Colors.amber.shade400,
                ),
        ),
      );
    } else if ((dsdFallback == null || dsdFallback.isEmpty) &&
        fallback != null &&
        fallback.isNotEmpty) {
      rows.add(_buildRow(context, label: l10n.fallback, value: fallback));
    }

    final verificationStage = d?.verificationStage;
    if (verificationStage != null) {
      rows.add(
        _buildRow(
          context,
          label: l10n.verificationStage,
          value: _verificationStageLabel(verificationStage),
        ),
      );
    }

    final verificationScope = d?.verificationScope;
    if (verificationScope != null &&
        verificationScope != BitPerfectEvidenceScope.unavailable) {
      rows.add(
        _buildRow(
          context,
          label: l10n.evidenceScope,
          value:
              verificationScope ==
                  BitPerfectEvidenceScope.directUsbConfigurationAndHealth
              ? l10n.configurationPlusHealth
              : l10n.configurationOnly,
        ),
      );
      final sourceToWireIdentity = d?.sourceToWireIdentity;
      rows.add(
        _buildRow(
          context,
          label: l10n.sourceToWireIdentity,
          value:
              sourceToWireIdentity == null ||
                  sourceToWireIdentity == 'not_measured'
              ? l10n.notMeasured
              : sourceToWireIdentity,
        ),
      );
    }

    final actualDsdMode = d?.dsdEffectiveMode;
    if (actualDsdMode != null || widget.song.isDsd) {
      // Device-status format follows the DSD preference, not what the engine
      // actually negotiated. Only runtime diagnostics may claim a delivery
      // mode; without them the delivered mode is unknown.
      final String dsdLabel = switch (actualDsdMode) {
        'native' => l10n.nativeDsd,
        'dop' => l10n.dop,
        'pcm' => l10n.pcmConversion,
        _ => l10n.unknown,
      };
      rows.add(_buildRow(context, label: l10n.dsdMode, value: dsdLabel));
    }

    if (widget.song.filePath != null) {
      rows.add(
        _buildRow(
          context,
          label: l10n.source,
          value: _truncatePath(widget.song.filePath!),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: rows,
    );
  }

  String _dsdFallbackReasonText(String reason) {
    switch (reason) {
      case 'dop_verification_failed':
        return l10n.dsdFallbackDopVerificationFailed;
      case 'dop_unavailable':
        return l10n.dsdFallbackDopUnavailable;
      case 'native_unavailable':
        return l10n.dsdFallbackNativeUnavailable;
      case 'multichannel_folddown':
        return l10n.dsdFallbackMultichannelFolddown;
      default:
        return reason;
    }
  }

  String _verificationStageLabel(BitPerfectVerificationStage stage) {
    switch (stage) {
      case BitPerfectVerificationStage.idle:
        return l10n.verificationStageIdle;
      case BitPerfectVerificationStage.notEligible:
        return l10n.verificationStageNotEligible;
      case BitPerfectVerificationStage.configured:
        return l10n.verificationStageConfigured;
      case BitPerfectVerificationStage.formatClockLocked:
        return l10n.verificationStageFormatClockLocked;
      case BitPerfectVerificationStage.payloadHealthy:
        return l10n.verificationStagePayloadHealthy;
      case BitPerfectVerificationStage.transportContinuous:
        return l10n.verificationStageTransportContinuous;
    }
  }

  Widget _buildRow(
    BuildContext context, {
    required String label,
    required String value,
    Widget? trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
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
          if (trailing != null) ...[const SizedBox(width: 4), trailing],
        ],
      ),
    );
  }

  Widget _buildInfoNote(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 108, bottom: 4),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'GoogleSansFlex',
          fontSize: 11,
          height: 1.35,
          color: context.adaptiveTextSecondary,
        ),
      ),
    );
  }

  Widget _buildTinyBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'GoogleSansFlex',
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  // ---- PageView area ----

  Widget _buildPageLabelBadge(BuildContext context) {
    final label = _showPageView ? _pageLabel(_currentPage) : l10n.visualizer;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'GoogleSansFlex',
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: context.adaptiveTextSecondary,
        ),
      ),
    );
  }

  Widget _buildPageDots(BuildContext context) {
    const pageCount = 4;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(pageCount, (i) {
        final active = i == _currentPage;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: active ? 16 : 6,
          height: 6,
          decoration: BoxDecoration(
            color: active
                ? Colors.green.shade400
                : AppColors.textTertiary.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(3),
          ),
        );
      }),
    );
  }

  Widget _buildPageView(
    BuildContext context, {
    required Color? albumColor,
    required AppPreferences prefs,
    required bool expanded,
  }) {
    if (!_showPageView) {
      return AudioVisualizer(
        playerService: widget.playerService,
        animationStyle: prefs.visualizerAnimationStyle,
        frequencyMode: prefs.visualizerFrequencyMode,
        movementMode: prefs.visualizerMovementMode,
        albumColor: albumColor,
        enabled: prefs.visualizerEnabled,
      );
    }

    return PageView(
      controller: _pageController,
      children: [
        // The spectrum page keeps its state while the user reads reports, but
        // it must not keep painting at display rate offscreen.
        TickerMode(
          enabled: _currentPage == 0,
          child: AudioVisualizer(
            playerService: widget.playerService,
            animationStyle: prefs.visualizerAnimationStyle,
            frequencyMode: prefs.visualizerFrequencyMode,
            movementMode: prefs.visualizerMovementMode,
            albumColor: albumColor,
            enabled: prefs.visualizerEnabled,
          ),
        ),
        for (final page in AudioSignalReportPage.values)
          AudioSignalReport(
            song: widget.song,
            diagnostics: widget.diagnostics,
            page: page,
            expanded: expanded,
          ),
      ],
    );
  }

  String _pageLabel(int page) {
    switch (page) {
      case 0:
        return l10n.visualizer;
      case 1:
        return l10n.source;
      case 2:
        return l10n.urbTransfer;
      case 3:
        return l10n.recorded;
      default:
        return '';
    }
  }

  // ---- Helpers ----

  static String _formatHz(int rate) {
    if (rate >= 1000000) {
      return l10n.mhz((rate / 1000000).toStringAsFixed(2));
    } else if (rate >= 1000) {
      return l10n.khz2((rate / 1000).toStringAsFixed(1));
    }
    return l10n.hz(rate);
  }

  static String _formatVolumeTier(VolumeTier tier) {
    switch (tier) {
      case VolumeTier.system:
        return l10n.systemAndroidMixer;
      case VolumeTier.hardware:
        return l10n.hardwareUsbDac;
      case VolumeTier.software:
        return l10n.softwareAppControlled;
      case VolumeTier.unavailable:
        return l10n.unavailable2;
    }
  }

  static String _truncatePath(String path, {int max = 48}) {
    if (path.length <= max) return path;
    return '...${path.substring(path.length - max + 3)}';
  }
}
