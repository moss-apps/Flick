import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/utils/adaptive_layout.dart';
import 'package:flick/core/utils/duration_format.dart';
import 'package:flick/core/utils/responsive.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/features/player/widgets/adaptive_player_layout.dart';
import 'package:flick/features/player/widgets/ambient_background.dart';
import 'package:flick/features/player/widgets/audio_visualizer.dart';
import 'package:flick/features/player/widgets/diffuse_wallpaper_background.dart';
import 'package:flick/features/player/widgets/player_action_button_row.dart';
import 'package:flick/features/player/widgets/player_controls.dart';
import 'package:flick/features/player/widgets/player_layout_sheet.dart';
import 'package:flick/features/player/widgets/player_navigation.dart';
import 'package:flick/features/player/widgets/portrait_aperture_background.dart';
import 'package:flick/features/player/widgets/song_actions_sheet.dart';
import 'package:flick/features/player/widgets/song_stage.dart';
import 'package:flick/features/player/widgets/song_stage_carousel.dart';
import 'package:flick/features/player/widgets/landscape_immersive_background.dart';
import 'package:flick/features/player/widgets/landscape_player_layout.dart';
import 'package:flick/features/player/widgets/lyrics_mode_waveform_strip.dart';
import 'package:flick/features/player/widgets/inline_lyrics_panel.dart';
import 'package:flick/features/player/widgets/album_color_helpers.dart';
import 'package:flick/models/adaptive_rendering_policy.dart';
import 'package:flick/models/album_color_mode.dart';
import 'package:flick/models/audio_engine_type.dart';
import 'package:flick/models/immersive_background_style.dart';
import 'package:flick/models/player_screen_mode.dart';
import 'package:flick/models/player_action_button.dart';
import 'package:flick/models/player_layout_profile.dart';
import 'package:flick/models/song.dart';
import 'package:flick/services/app_preferences_service.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/services/external_playback_service.dart';
import 'package:flick/services/favorites_service.dart';
import 'package:flick/services/lyrics_service.dart';
import 'package:flick/services/player_screen_mode_preference_service.dart';
import 'package:flick/services/uac2_preferences_service.dart';
import 'package:flick/services/visualizer_source.dart';
import 'package:flick/widgets/common/animated_album_art.dart';
import 'package:flick/widgets/common/artwork_image_provider.dart';
import 'package:flick/widgets/common/cached_image_widget.dart';
import 'package:flick/widgets/common/flick_artwork_placeholder.dart';
import 'package:flick/widgets/uac2/iso_volume_popup.dart';
import 'package:flick/widgets/uac2/uac2_error_notification.dart';
import 'package:flick/providers/providers.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flick/core/utils/app_haptics.dart';
import 'package:flick/core/utils/dev_log.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/widgets/common/baybayin_text.dart';

class FullPlayerScreen extends ConsumerStatefulWidget {
  final Object heroTag;
  const FullPlayerScreen({super.key, this.heroTag = 'album_art_hero'});

  @override
  ConsumerState<FullPlayerScreen> createState() => _FullPlayerScreenState();
}

class _FullPlayerScreenState extends ConsumerState<FullPlayerScreen>
    with TickerProviderStateMixin {
  final PlayerService _playerService = PlayerService();
  final ExternalPlaybackService _externalPlaybackService =
      ExternalPlaybackService();
  final FavoritesService _favoritesService = FavoritesService();
  final LyricsService _lyricsService = LyricsService();
  final PlayerScreenModePreferenceService _playerScreenModePreferenceService =
      PlayerScreenModePreferenceService();
  final SongRepository _songRepository = SongRepository();
  late final PlayerNavigation _navigation = PlayerNavigation(
    playerService: _playerService,
    songRepository: _songRepository,
  );

  void _close(BuildContext context) {
    _dismissVolumePopup?.call();
    _dismissVolumePopup = null;
    Navigator.of(context).pop();
  }

  static const String _topBarTextFontFamily = 'GoogleSansFlex';
  static const FontWeight _topBarTextFontWeight = FontWeight.w500;

  late AnimationController _dragController;
  double _dragOffset = 0.0;
  DateTime _lastDragUpdate = DateTime.now();
  static const double _backGestureEdgeWidth = 32.0;
  late Duration _positionThrottleInterval;

  late final ValueNotifier<Duration> _throttledPositionNotifier;
  final ValueNotifier<Duration> _zeroPosition = ValueNotifier(Duration.zero);
  Timer? _positionThrottleTimer;
  String? _cachedTopBarText;
  double? _cachedTopBarFontSize;
  bool _isLyricsMode = false;
  bool _isRotationActive = false;
  bool _isCdMode = false;
  bool _isVisualizationMode = false;
  bool _isImmersiveFullView = false;
  bool _isAdjustingPlayerLayout = false;
  bool _isCarouselDragging = false;
  PlayerScreenMode _playerScreenMode = PlayerScreenMode.immersive;
  int _immersiveAutoFullViewDelaySeconds = 0;
  Timer? _immersiveFullViewTimer;
  final GlobalKey<SongStageCarouselState> _carouselKey = GlobalKey();
  final GlobalKey _playerBodyKey = GlobalKey();
  double? _portraitApertureMetadataTop;
  VoidCallback? _dismissVolumePopup;
  OverlayEntry? _artworkFlightEntry;
  bool _artworkFlightStarting = false;
  bool _artworkNavigationInFlight = false;
  DateTime? _lastArtworkNavigationAt;

  @override
  void initState() {
    super.initState();
    _immersiveAutoFullViewDelaySeconds = ref
        .read(appPreferencesProvider)
        .immersiveAutoFullViewSeconds;
    _dragController = AnimationController(
      vsync: this,
      duration: AppConstants.animationFast,
      lowerBound: 0.0,
      upperBound: 1000.0,
    );
    _dragController.value = 0.0;
    _throttledPositionNotifier = ValueNotifier(
      _playerService.positionNotifier.value,
    );
    _positionThrottleInterval = ref
        .read(adaptiveRenderingPolicyProvider)
        .fullPlayerProgressInterval;
    _startPositionThrottleTimer();
    _playerService.currentSongNotifier.addListener(_handleCurrentSongChanged);
    _playerService.initializedPlaybackModeNotifier.addListener(
      _handleVisualizerAvailabilityChanged,
    );
    _playerService.selectedPlaybackModeNotifier.addListener(
      _handleVisualizerAvailabilityChanged,
    );
    _playerService.bitPerfectProcessingLockedNotifier.addListener(
      _handleVisualizerAvailabilityChanged,
    );
    _playerService.favoriteNotificationToggleNotifier.addListener(
      _handleFavoriteToggledFromNotification,
    );
    _loadPlayerScreenMode();
    _refreshImmersiveFullViewTimer();
  }

  void _startPositionThrottleTimer() {
    _positionThrottleTimer?.cancel();
    _positionThrottleTimer = Timer.periodic(_positionThrottleInterval, (timer) {
      if (mounted) {
        final newPosition = _playerService.positionNotifier.value;
        if (_throttledPositionNotifier.value != newPosition) {
          _throttledPositionNotifier.value = newPosition;
        }
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateTopBarTextMeasurement(_playerService.currentSongNotifier.value);
  }

  @override
  void dispose() {
    _playerService.currentSongNotifier.removeListener(
      _handleCurrentSongChanged,
    );
    _playerService.initializedPlaybackModeNotifier.removeListener(
      _handleVisualizerAvailabilityChanged,
    );
    _playerService.selectedPlaybackModeNotifier.removeListener(
      _handleVisualizerAvailabilityChanged,
    );
    _playerService.bitPerfectProcessingLockedNotifier.removeListener(
      _handleVisualizerAvailabilityChanged,
    );
    _playerService.favoriteNotificationToggleNotifier.removeListener(
      _handleFavoriteToggledFromNotification,
    );
    _positionThrottleTimer?.cancel();
    _immersiveFullViewTimer?.cancel();
    _removeArtworkFlight();
    _dismissVolumePopup?.call();
    _dismissVolumePopup = null;
    _throttledPositionNotifier.dispose();
    _zeroPosition.dispose();
    _dragController.dispose();
    super.dispose();
  }

  void _handleCurrentSongChanged() {
    if (_playerService.currentSongNotifier.value == null) return;
    _removeArtworkFlight();
    if (_isImmersiveFullView) {
      setState(() => _isImmersiveFullView = false);
    }
    _updateTopBarTextMeasurement(_playerService.currentSongNotifier.value);
    _refreshImmersiveFullViewTimer();
    _handleVisualizerAvailabilityChanged();
  }

  void _handleFavoriteToggledFromNotification() {
    if (mounted) setState(() {});
  }

  Future<void> _loadPlayerScreenMode() async {
    final mode = await _playerScreenModePreferenceService.getMode();
    if (!mounted) return;
    if (_playerScreenMode != mode) {
      setState(() {
        _playerScreenMode = mode;
        if (mode != PlayerScreenMode.immersive) _isImmersiveFullView = false;
      });
    }
    _refreshImmersiveFullViewTimer();
  }

  Future<void> _setPlayerScreenMode(PlayerScreenMode mode) async {
    if (_playerScreenMode == mode) return;
    setState(() {
      _playerScreenMode = mode;
      if (mode != PlayerScreenMode.immersive) _isImmersiveFullView = false;
    });
    _refreshImmersiveFullViewTimer();
    await _playerScreenModePreferenceService.setMode(mode);
  }

  bool get _canUseImmersiveFullView =>
      _playerScreenMode == PlayerScreenMode.immersive &&
      !_isLyricsMode &&
      !_isAdjustingPlayerLayout;

  void _setPlayerLayoutAdjusting(bool adjusting) {
    if (_isAdjustingPlayerLayout == adjusting) return;
    _isAdjustingPlayerLayout = adjusting;
    if (adjusting) {
      _immersiveFullViewTimer?.cancel();
    } else {
      _refreshImmersiveFullViewTimer();
    }
  }

  void _refreshImmersiveFullViewTimer() {
    _immersiveFullViewTimer?.cancel();
    if (!_canUseImmersiveFullView ||
        _isImmersiveFullView ||
        _immersiveAutoFullViewDelaySeconds <= 0) {
      return;
    }
    _immersiveFullViewTimer = Timer(
      Duration(seconds: _immersiveAutoFullViewDelaySeconds),
      () {
        if (!mounted || !_canUseImmersiveFullView || _isImmersiveFullView) {
          return;
        }
        setState(() => _isImmersiveFullView = true);
      },
    );
  }

  void _setImmersiveAutoFullViewDelaySeconds(int value) {
    if (_immersiveAutoFullViewDelaySeconds == value) return;
    _immersiveAutoFullViewDelaySeconds = value;
    _refreshImmersiveFullViewTimer();
  }

  // The current stage and both carousel neighbours share the display mode.
  void _setCdMode(bool value) {
    if (_isCdMode == value) return;
    setState(() {
      _isCdMode = value;
      _isRotationActive = false;
    });
  }

  void _setRotationActive(bool enabled) {
    if (!mounted || _isRotationActive == enabled) return;
    setState(() => _isRotationActive = enabled);
  }

  // Keep the deck in place for button skips. Swipes still slide the stage.
  bool get _slideOnSkip =>
      !_isRotationActive &&
      !(_isCdMode &&
          _playerScreenMode == PlayerScreenMode.artworkCard &&
          !_isLyricsMode &&
          !_isVisualizationMode);

  void _setLyricsMode(bool value) {
    final nextVisualizationMode = value ? false : _isVisualizationMode;
    final nextImmersiveFullView = value ? false : _isImmersiveFullView;
    if (_isLyricsMode == value &&
        _isVisualizationMode == nextVisualizationMode &&
        _isImmersiveFullView == nextImmersiveFullView) {
      return;
    }
    setState(() {
      _isLyricsMode = value;
      _isVisualizationMode = nextVisualizationMode;
      _isImmersiveFullView = nextImmersiveFullView;
    });
    _refreshImmersiveFullViewTimer();
  }

  void _setVisualizationMode(bool value) {
    final nextLyricsMode = value ? false : _isLyricsMode;
    if (_isVisualizationMode == value && _isLyricsMode == nextLyricsMode) {
      return;
    }
    setState(() {
      _isVisualizationMode = value;
      _isLyricsMode = nextLyricsMode;
    });
    _refreshImmersiveFullViewTimer();
  }

  Future<void> _handleToggleVisualization(bool value) async {
    if (!value) {
      _setVisualizationMode(false);
      return;
    }
    if (!ref.read(adaptiveRenderingPolicyProvider).visualizerEnabled) {
      _showVisualizerSnack(
        context.l10n.englishForFilipino.visualizerDisabledByBatterySaver,
      );
      return;
    }
    final source = ref.read(visualizerSourceProvider);
    if (source.mode == VisualizerSourceMode.unavailable ||
        source.mode == VisualizerSourceMode.dsdUnavailable) {
      await _showVisualizerUnavailableSheet(source.mode);
      return;
    }
    if (source.needsPermission) {
      final l10n = context.l10n.englishForFilipino;
      final proceed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.visualizerStandardMicTitle),
          content: Text(l10n.visualizerStandardMicBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.continueLabel),
            ),
          ],
        ),
      );
      if (proceed != true || !mounted) return;
    }
    final ready = await source.prepare();
    if (!ready) {
      if (mounted) {
        _showVisualizerSnack(
          context.l10n.englishForFilipino.visualizerPermissionDenied,
        );
      }
      return;
    }
    if (mounted) _setVisualizationMode(true);
  }

  Future<void> _showVisualizerUnavailableSheet(
    VisualizerSourceMode mode,
  ) async {
    final l10n = context.l10n.englishForFilipino;
    final isDsd = mode == VisualizerSourceMode.dsdUnavailable;
    final title = isDsd
        ? l10n.visualizerUnavailableDsdTitle
        : l10n.visualizerUnavailableBitPerfectTitle;
    final body = isDsd
        ? l10n.visualizerUnavailableDsdBody
        : l10n.visualizerUnavailableBitPerfectBody;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(LucideIcons.lock, size: 30, color: AppColors.accent),
                const SizedBox(height: 14),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  body,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 22),
                if (!isDsd) ...[
                  FilledButton(
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      unawaited(_switchToHighQualityForVisualizer());
                    },
                    child: Text(l10n.visualizerSwitchToHighQuality),
                  ),
                  const SizedBox(height: 6),
                ],
                TextButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: Text(
                    isDsd ? l10n.close : l10n.visualizerKeepBitPerfect,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _switchToHighQualityForVisualizer() async {
    final l10n = context.l10n.englishForFilipino;
    final engine = _playerService.currentEngineType;
    final wasUsbBitPerfect =
        engine == AudioEngineType.usbDacExperimental &&
        _playerService.isBitPerfectModeEnabled;
    final wasDapBitPerfect =
        engine == AudioEngineType.dapInternalHighRes &&
        _playerService.isBitPerfectModeEnabled;
    try {
      await _playerService.setAudioEnginePreference(
        AudioEnginePreference.rustOboe,
      );
      if (wasUsbBitPerfect) {
        await ref.read(uac2ServiceProvider).setBitPerfectEnabled(false);
        ref.invalidate(uac2BitPerfectEnabledProvider);
        ref.invalidate(uac2ExclusiveDacModeProvider);
      }
      if (wasDapBitPerfect) {
        await _playerService.setDapBitPerfectEnabled(false);
      }
      ref.invalidate(audioEnginePreferenceProvider);
      if (!mounted) return;
      _showVisualizerSnack(
        '${l10n.restartRequired} ${l10n.yourNewAudioEngineIsReady}',
      );
    } catch (e) {
      devLog('[Visualizer] failed to switch engine: $e');
      if (mounted) {
        _showVisualizerSnack(l10n.visualizerPermissionDenied);
      }
    }
  }

  void _showVisualizerSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _handleVisualizerAvailabilityChanged() {
    if (!mounted || !_isVisualizationMode) return;
    final engine = _playerService.currentEngineType;
    final dsd = _playerService.isCurrentTrackDoP;
    final blocked =
        engine == AudioEngineType.usbDacExperimental ||
        engine == AudioEngineType.dapInternalHighRes ||
        dsd;
    if (!blocked) return;
    setState(() => _isVisualizationMode = false);
    final l10n = context.l10n.englishForFilipino;
    _showVisualizerSnack(
      dsd ? l10n.visualizerPausedDsd : l10n.visualizerPausedBitPerfect,
    );
  }

  bool _usesSideLayout(BuildContext context, [PlayerLayoutProfile? profile]) {
    final size = MediaQuery.sizeOf(context);
    final activeProfile =
        profile ??
        ref
            .read(appPreferencesProvider)
            .playerLayoutProfileFor(
              _playerScreenMode,
              PlayerLayoutOrientation.forSize(size),
            );
    return activeProfile.usesAdaptiveSizing
        ? PlayerLayoutMetrics.useSideLayout(size, MediaQuery.paddingOf(context))
        : AdaptiveLayout.usePlayerSideLayout(size);
  }

  void _handleImmersiveMetadataBoundsChanged(Rect globalBounds) {
    if (!mounted || _isImmersiveFullView) return;
    final bodyObject = _playerBodyKey.currentContext?.findRenderObject();
    if (bodyObject is! RenderBox || !bodyObject.hasSize) return;
    final topLeft = bodyObject.globalToLocal(globalBounds.topLeft);
    final bottomLeft = bodyObject.globalToLocal(globalBounds.bottomLeft);
    final metadataTop = (bottomLeft.dy - topLeft.dy).abs() > 0.5
        ? topLeft.dy
        : null;
    if (metadataTop == _portraitApertureMetadataTop) return;
    if (metadataTop != null &&
        _portraitApertureMetadataTop != null &&
        (metadataTop - _portraitApertureMetadataTop!).abs() < 0.1) {
      return;
    }
    setState(() => _portraitApertureMetadataTop = metadataTop);
  }

  void _handleImmersiveSceneTap(
    Offset globalPosition, {
    required ImmersiveBackgroundStyle backgroundStyle,
    required Color? albumColor,
  }) {
    if (_playerScreenMode != PlayerScreenMode.immersive) return;
    final size = MediaQuery.sizeOf(context);
    final isSideLayout = _usesSideLayout(context);
    if (isSideLayout) {
      // Landscape background taps must not replace the cover. Only the
      // artwork itself expands (see _handleLandscapeArtworkTap); while in the
      // full view a tap anywhere collapses back to the split layout, even
      // when lyrics are open in the info pane.
      if (_isImmersiveFullView) {
        _startLandscapeArtworkFlight(expanding: false);
      }
      return;
    }
    if (_isLyricsMode) return;

    final canFlyAperture =
        backgroundStyle == ImmersiveBackgroundStyle.fluid &&
        !_isVisualizationMode &&
        size.width <= size.height;

    if (_isImmersiveFullView) {
      if (canFlyAperture) {
        _startPortraitArtworkFlight(
          expanding: false,
          backgroundStyle: backgroundStyle,
          albumColor: albumColor,
        );
      } else {
        setState(() => _isImmersiveFullView = false);
        _refreshImmersiveFullViewTimer();
      }
      return;
    }

    final apertureGeometry = PortraitApertureGeometry.resolve(
      size,
      metadataTop: _portraitApertureMetadataTop,
    );
    if (canFlyAperture && apertureGeometry.containsArtwork(globalPosition)) {
      _startPortraitArtworkFlight(
        expanding: true,
        backgroundStyle: backgroundStyle,
        albumColor: albumColor,
      );
      return;
    }

    setState(() => _isImmersiveFullView = true);
    _refreshImmersiveFullViewTimer();
  }

  void _handleLandscapeArtworkTap(
    Song song,
    PlayerPaneSide side,
    Color? albumColor,
  ) {
    if (_playerScreenMode != PlayerScreenMode.immersive ||
        _isImmersiveFullView) {
      return;
    }
    if (!_usesSideLayout(context)) {
      return;
    }
    _startLandscapeArtworkFlight(
      expanding: true,
      side: side,
      song: song,
      albumColor: albumColor,
    );
  }

  Future<void> _startPortraitArtworkFlight({
    required bool expanding,
    required ImmersiveBackgroundStyle backgroundStyle,
    Color? albumColor,
  }) async {
    if (_artworkFlightEntry != null || _artworkFlightStarting) return;
    if (_playerScreenMode != PlayerScreenMode.immersive ||
        backgroundStyle != ImmersiveBackgroundStyle.fluid ||
        _isLyricsMode ||
        _usesSideLayout(context)) {
      return;
    }
    final currentSong = _playerService.currentSongNotifier.value;
    if (currentSong == null) return;

    final initialSize = MediaQuery.sizeOf(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final decodeWidth = math.max(1, (initialSize.width * dpr).round());
    final decodeHeight = math.max(1, (initialSize.height * dpr).round());

    if (expanding) {
      final artPath = currentSong.albumArt;
      if (artPath != null &&
          artPath.isNotEmpty &&
          !artPath.startsWith('http')) {
        _artworkFlightStarting = true;
        try {
          await Future.any<void>([
            precacheImage(
              BoundedArtworkImage(
                path: artPath,
                maxWidth: decodeWidth,
                maxHeight: decodeHeight,
              ),
              context,
              onError: (_, __) {},
            ),
            Future<void>.delayed(const Duration(milliseconds: 120)),
          ]);
        } finally {
          _artworkFlightStarting = false;
        }
        if (!mounted ||
            _artworkFlightEntry != null ||
            _isImmersiveFullView ||
            _playerScreenMode != PlayerScreenMode.immersive ||
            _isLyricsMode ||
            _usesSideLayout(context) ||
            ImmersiveBackgroundStyleX.fromStorageValue(
                  ref.read(appPreferencesProvider).immersiveBackgroundStyle,
                ) !=
                ImmersiveBackgroundStyle.fluid ||
            _playerService.currentSongNotifier.value?.id != currentSong.id) {
          return;
        }
      }
    }

    final size = MediaQuery.sizeOf(context);
    if (size.width > size.height) return;
    final apertureGeometry = PortraitApertureGeometry.resolve(
      size,
      metadataTop: _portraitApertureMetadataTop,
    );
    final apertureRect = apertureGeometry.artworkRect;
    final fullRect = Offset.zero & size;
    final curveDepth = apertureGeometry.curveDepth;
    final backgroundBlend = ref.read(albumColorModeProvider).backgroundBlend;

    if (!expanding) {
      setState(() => _isImmersiveFullView = false);
      _refreshImmersiveFullViewTimer();
    }

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) {
        return PortraitArtworkFlight(
          song: currentSong,
          from: expanding ? apertureRect : fullRect,
          to: expanding ? fullRect : apertureRect,
          curveDepth: curveDepth,
          expanding: expanding,
          albumColor: albumColor,
          backgroundBlend: backgroundBlend,
          decodeWidth: decodeWidth,
          decodeHeight: decodeHeight,
          onCompleted: () {
            if (!mounted) {
              _removeArtworkFlight();
              return;
            }
            if (expanding) {
              setState(() => _isImmersiveFullView = true);
              _refreshImmersiveFullViewTimer();
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && _artworkFlightEntry == entry) {
                  _removeArtworkFlight();
                }
              });
            } else if (_artworkFlightEntry == entry) {
              _removeArtworkFlight();
            }
          },
        );
      },
    );
    _artworkFlightEntry = entry;
    Overlay.of(context, rootOverlay: true).insert(entry);
    if (expanding) {
      _immersiveFullViewTimer?.cancel();
    }
  }

  Rect _landscapeArtworkRect(PlayerPaneSide side) {
    final size = MediaQuery.sizeOf(context);
    final padding =
        MediaQuery.paddingOf(context) + LandscapePlayerLayout.contentPadding;
    final controlsStart = LandscapePlayerLayout.controlsStartFromStageEdge(
      size.width,
      padding: padding,
      stageSide: side,
      lyricsMode: false,
    );
    final width = math.max(
      0.0,
      controlsStart - LandscapeImmersiveBackground.artworkToControlsGap,
    );
    return side == PlayerPaneSide.left
        ? Rect.fromLTWH(0, 0, width, size.height)
        : Rect.fromLTWH(size.width - width, 0, width, size.height);
  }

  Future<void> _startLandscapeArtworkFlight({
    required bool expanding,
    PlayerPaneSide? side,
    Song? song,
    Color? albumColor,
  }) async {
    if (_artworkFlightEntry != null || _artworkFlightStarting) return;
    final currentSong = song ?? _playerService.currentSongNotifier.value;
    if (currentSong == null) return;
    final orientation = PlayerLayoutOrientation.forSize(
      MediaQuery.sizeOf(context),
    );
    final stageSide =
        side ??
        ref
            .read(appPreferencesProvider)
            .playerLayoutProfileFor(_playerScreenMode, orientation)
            .artworkSide;
    final size = MediaQuery.sizeOf(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final decodeWidth = math.max(1, (size.width * dpr).round());
    final decodeHeight = math.max(1, (size.height * dpr).round());

    // Decode the window-sized bitmap once before the flight. This both keeps
    // the cover from re-decoding at every animation frame and warms the exact
    // provider the full view uses, so the hand-off does not flash a placeholder.
    if (expanding) {
      final artPath = currentSong.albumArt;
      if (artPath != null &&
          artPath.isNotEmpty &&
          !artPath.startsWith('http')) {
        _artworkFlightStarting = true;
        try {
          await Future.any<void>([
            precacheImage(
              BoundedArtworkImage(
                path: artPath,
                maxWidth: decodeWidth,
                maxHeight: decodeHeight,
              ),
              context,
              onError: (_, __) {},
            ),
            Future<void>.delayed(const Duration(milliseconds: 120)),
          ]);
        } finally {
          _artworkFlightStarting = false;
        }
        if (!mounted ||
            _artworkFlightEntry != null ||
            _isImmersiveFullView ||
            _playerScreenMode != PlayerScreenMode.immersive ||
            _playerService.currentSongNotifier.value?.id != currentSong.id) {
          return;
        }
      }
    }

    final sideRect = _landscapeArtworkRect(stageSide);
    final fullRect = Offset.zero & size;
    final overlay = Overlay.of(context, rootOverlay: true);
    final backgroundBlend = ref.read(albumColorModeProvider).backgroundBlend;

    if (!expanding) {
      setState(() => _isImmersiveFullView = false);
      _refreshImmersiveFullViewTimer();
    }

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) {
        return LandscapeArtworkFlight(
          song: currentSong,
          stageSide: stageSide,
          from: expanding ? sideRect : fullRect,
          to: expanding ? fullRect : sideRect,
          expanding: expanding,
          albumColor: albumColor,
          backgroundBlend: backgroundBlend,
          decodeWidth: decodeWidth,
          decodeHeight: decodeHeight,
          onCompleted: () {
            if (!mounted) {
              _removeArtworkFlight();
              return;
            }
            if (expanding) {
              setState(() => _isImmersiveFullView = true);
              _refreshImmersiveFullViewTimer();
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && _artworkFlightEntry == entry) {
                  _removeArtworkFlight();
                }
              });
            } else if (_artworkFlightEntry == entry) {
              _removeArtworkFlight();
            }
          },
        );
      },
    );
    _artworkFlightEntry = entry;
    overlay.insert(entry);
    if (expanding) {
      _immersiveFullViewTimer?.cancel();
    }
  }

  void _removeArtworkFlight() {
    final entry = _artworkFlightEntry;
    _artworkFlightEntry = null;
    if (entry != null && entry.mounted) {
      entry.remove();
    }
  }

  Future<void> _animateToNextSong() async {
    _dismissVolumePopup?.call();
    _dismissVolumePopup = null;
    final carousel = _carouselKey.currentState;
    if (carousel != null && _slideOnSkip) {
      await carousel.animateToNext();
    } else {
      await _playerService.next();
    }
  }

  Future<void> _animateToPreviousSong() async {
    _dismissVolumePopup?.call();
    _dismissVolumePopup = null;
    // Button: restart if >3s, else slide to previous track
    if (_playerService.positionNotifier.value.inSeconds > 3) {
      await _playerService.previous(allowRestart: true);
      return;
    }
    final carousel = _carouselKey.currentState;
    if (carousel != null && _slideOnSkip) {
      await carousel.animateToPrevious();
    } else {
      await _playerService.previous(allowRestart: false);
    }
  }

  Future<void> _handleCarouselNext() async {
    _dismissVolumePopup?.call();
    _dismissVolumePopup = null;
    await _playerService.next();
  }

  Future<void> _handleCarouselPrevious() async {
    _dismissVolumePopup?.call();
    _dismissVolumePopup = null;
    // Swipe/slide: always go to previous track, ignoring >3s restart rule
    await _playerService.previous(allowRestart: false);
  }

  Future<void> _handleArtworkDoubleTapPrevious() =>
      _handleArtworkNavigation(isNext: false);

  Future<void> _handleArtworkDoubleTapNext() =>
      _handleArtworkNavigation(isNext: true);

  /// Artwork double-tap navigation matches swipe behavior and ignores the
  /// >3s restart rule. A short cooldown plus the in-flight guard keeps rapid
  /// double taps from skipping several tracks while the carousel settles.
  Future<void> _handleArtworkNavigation({required bool isNext}) async {
    if (_artworkNavigationInFlight) return;
    final now = DateTime.now();
    final last = _lastArtworkNavigationAt;
    if (last != null &&
        now.difference(last) < const Duration(milliseconds: 400)) {
      return;
    }
    final carousel = _carouselKey.currentState;
    if (carousel != null && carousel.isBusy) return;

    _lastArtworkNavigationAt = now;
    _artworkNavigationInFlight = true;
    try {
      _dismissVolumePopup?.call();
      _dismissVolumePopup = null;
      if (carousel != null && _slideOnSkip) {
        if (isNext) {
          await carousel.animateToNext();
        } else {
          await carousel.animateToPrevious();
        }
      } else if (isNext) {
        await _playerService.next();
      } else {
        await _playerService.previous(allowRestart: false);
      }
    } finally {
      _artworkNavigationInFlight = false;
    }
  }

  void _updateTopBarTextMeasurement(Song? song) {
    if (!mounted || song == null) return;
    final text = '${song.title} - ${song.artist}';
    final fontSize = context.responsiveText(
      context.responsive(13.0, 14.0, 15.0),
    );
    if (_cachedTopBarText == text && _cachedTopBarFontSize == fontSize) return;
    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: _topBarTextFontFamily,
          fontFamilyFallback: AppTheme.fontFamilyFallback,
          fontSize: fontSize,
          fontWeight: _topBarTextFontWeight,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    _cachedTopBarText = text;
    _cachedTopBarFontSize = fontSize;
    textPainter.width; // measure kept for future use
  }

  void _showUsbVolumePopup(BuildContext context) {
    _dismissVolumePopup?.call();
    _dismissVolumePopup = showIsoVolumePopup(context);
  }

  // ---------------------------------------------------------------------------
  // Background (static, not sliding)
  // ---------------------------------------------------------------------------

  Widget _buildBackground(
    BuildContext context,
    Song song,
    AlbumColorMode albumColorMode,
    Color? albumColor,
    bool visualizationMode,
    String visStyle,
    String visFreq,
    String visMove,
    bool animatedArtwork,
    ImmersiveBackgroundStyle backgroundStyle,
    bool artworkCardFluidEnabled,
    PlayerPaneSide? immersiveStageSide, {
    required bool hideImmersiveArtwork,
  }) {
    final bgBlend = albumColorMode.backgroundBlend;
    final hasAlbumTint = albumColor != null && bgBlend > 0;
    final scrimColor = hasAlbumTint
        ? Color.lerp(
            Colors.black,
            albumColor,
            (bgBlend * 1.2).clamp(0.0, 0.35),
          )!
        : Colors.black;
    // Keep the background in its own layer. Playback updates repaint the
    // foreground every 250ms; without this boundary they also re-raster the
    // full-screen artwork and shader masks behind it.
    return RepaintBoundary(
      child: Stack(
        children: [
          Positioned.fill(
            child: _buildBaseBackground(
              context,
              song,
              albumColorMode,
              albumColor,
              visualizationMode,
              visStyle,
              visFreq,
              visMove,
              animatedArtwork,
              backgroundStyle,
              artworkCardFluidEnabled,
              immersiveStageSide,
              hideImmersiveArtwork: hideImmersiveArtwork,
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedOpacity(
                duration: AppConstants.animationNormal,
                opacity:
                    (immersiveStageSide != null
                        ? hideImmersiveArtwork
                        : _isLyricsMode)
                    ? 1.0
                    : 0.0,
                child: AnimatedContainer(
                  duration: AppConstants.animationNormal,
                  color: scrimColor.withValues(alpha: 0.45),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArtworkCardBackground(Song song) {
    final hasArtSource = song.albumArt != null || song.filePath != null;
    return hasArtSource
        ? AmbientBackground(song: song)
        : Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF181818), AppColors.background],
              ),
            ),
            child: const Center(
              child: FlickArtworkPlaceholder(size: 96, opacity: 0.22),
            ),
          );
  }

  Widget _buildImmersiveArtLayer(
    Song song,
    Color? albumColor, {
    required bool animatedArtwork,
  }) {
    final placeholder = Container(
      color: AppColors.background,
      child: const Center(
        child: FlickArtworkPlaceholder(size: 96, opacity: 0.35),
      ),
    );
    final hasArtwork = song.albumArt != null || song.filePath != null;
    return animatedArtwork && hasArtwork
        ? AnimatedAlbumArt(
            imagePath: song.albumArt,
            audioSourcePath: song.filePath,
            dominantColor: albumColor,
            placeholder: placeholder,
            errorWidget: placeholder,
            albumName: song.album,
            artistName:
                (song.albumArtist != null &&
                    song.albumArtist!.trim().isNotEmpty)
                ? song.albumArtist
                : song.artist,
            representativeSongTitle: song.title,
            preferVertical: true,
            // In the standard layout the art card carries Motion Art; only the
            // immersive full-bleed view needs a second video layer.
            motionEnabled: _isImmersiveFullView,
          )
        : CachedImageWidget(
            imagePath: song.albumArt,
            audioSourcePath: song.filePath,
            fit: BoxFit.cover,
            placeholder: placeholder,
            errorWidget: placeholder,
          );
  }

  Widget _buildImmersiveArtBackground(
    Song song,
    Color? albumColor,
    double bgBlend, {
    required bool animatedArtwork,
    required bool useBlurGradient,
  }) {
    final hasAlbumTint = albumColor != null && bgBlend > 0;
    final gradientBase = hasAlbumTint
        ? albumSurface(albumColor, bgBlend)
        : const Color(0xFF121212);
    final gradientColors = _isImmersiveFullView
        ? [
            gradientBase.withValues(alpha: 0.3),
            gradientBase.withValues(alpha: 0.25),
            gradientBase.withValues(alpha: 0.2),
            gradientBase.withValues(alpha: 0.15),
            gradientBase.withValues(alpha: 0.08),
            Colors.transparent,
          ]
        : useBlurGradient
        ? [
            gradientBase.withValues(alpha: 0.72),
            gradientBase.withValues(alpha: 0.58),
            gradientBase.withValues(alpha: 0.42),
            gradientBase.withValues(alpha: 0.24),
            gradientBase.withValues(alpha: 0.1),
            Colors.transparent,
          ]
        : [
            gradientBase,
            gradientBase.withValues(alpha: 0.95),
            gradientBase.withValues(alpha: 0.85),
            gradientBase.withValues(alpha: 0.6),
            gradientBase.withValues(alpha: 0.3),
            Colors.transparent,
          ];
    final blurredArt = AmbientBackground(
      song: song,
      imageOpacity: 1.0,
      scrimOpacity: 0.0,
    );
    final artLayer = _buildImmersiveArtLayer(
      song,
      albumColor,
      animatedArtwork: animatedArtwork,
    );
    return Stack(
      children: [
        Positioned.fill(child: artLayer),
        if (useBlurGradient)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedOpacity(
                duration: AppConstants.animationNormal,
                opacity: _isImmersiveFullView ? 0.0 : 1.0,
                child: ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.transparent,
                      Colors.white,
                    ],
                    stops: [0.0, 0.42, 0.82],
                  ).createShader(bounds),
                  blendMode: BlendMode.dstIn,
                  child: blurredArt,
                ),
              ),
            ),
          ),
        Positioned.fill(
          child: AnimatedContainer(
            duration: AppConstants.animationNormal,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: gradientColors,
                stops: const [0.0, 0.2, 0.4, 0.6, 0.8, 1.0],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBaseBackground(
    BuildContext context,
    Song song,
    AlbumColorMode albumColorMode,
    Color? albumColor,
    bool visualizationMode,
    String visStyle,
    String visFreq,
    String visMove,
    bool animatedArtwork,
    ImmersiveBackgroundStyle backgroundStyle,
    bool artworkCardFluidEnabled,
    PlayerPaneSide? immersiveStageSide, {
    required bool hideImmersiveArtwork,
  }) {
    final bgBlend = albumColorMode.backgroundBlend;
    final hasAlbumTint = albumColor != null && bgBlend > 0;
    final useBlurGradient =
        backgroundStyle == ImmersiveBackgroundStyle.blurGradient;
    final landscapePadding =
        MediaQuery.paddingOf(context) + LandscapePlayerLayout.contentPadding;

    if (visualizationMode &&
        _playerScreenMode != PlayerScreenMode.artworkCard) {
      final overlayColor = hasAlbumTint
          ? albumSurface(albumColor, bgBlend * 0.5)
          : const Color(0xFF0A0A0A);
      final Gradient scrim;
      if (immersiveStageSide != null) {
        final windowWidth = MediaQuery.sizeOf(context).width;
        final controlsStart =
            LandscapePlayerLayout.controlsStartFromStageEdge(
              windowWidth,
              padding: landscapePadding,
              stageSide: immersiveStageSide,
              lyricsMode: hideImmersiveArtwork,
            ) /
            windowWidth;
        final stageOnLeft = immersiveStageSide == PlayerPaneSide.left;
        scrim = LinearGradient(
          begin: stageOnLeft ? Alignment.centerLeft : Alignment.centerRight,
          end: stageOnLeft ? Alignment.centerRight : Alignment.centerLeft,
          colors: [
            Colors.transparent,
            Colors.transparent,
            overlayColor.withValues(alpha: 0.35),
            overlayColor.withValues(alpha: 0.75),
          ],
          stops: [
            0.0,
            (controlsStart - 0.14).clamp(0.05, 0.85),
            math.min(0.95, controlsStart + (1 - controlsStart) * 0.45),
            1.0,
          ],
        );
      } else {
        scrim = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            overlayColor.withValues(alpha: 0.7),
            overlayColor.withValues(alpha: 0.35),
            Colors.transparent,
            Colors.transparent,
            overlayColor.withValues(alpha: 0.3),
            overlayColor.withValues(alpha: 0.75),
          ],
          stops: const [0.0, 0.12, 0.28, 0.62, 0.82, 1.0],
        );
      }
      return Stack(
        children: [
          Positioned.fill(
            child: AudioVisualizer(
              playerService: _playerService,
              animationStyle: visStyle,
              frequencyMode: visFreq,
              movementMode: visMove,
              albumColor: albumColor,
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(decoration: BoxDecoration(gradient: scrim)),
          ),
        ],
      );
    }

    if (immersiveStageSide != null) {
      return LandscapeImmersiveBackground(
        song: song,
        stageSide: immersiveStageSide,
        contentPadding: landscapePadding,
        lyricsMode: hideImmersiveArtwork,
        albumColor: albumColor,
        backgroundBlend: bgBlend,
        animatedArtwork: animatedArtwork,
        blurArtwork: useBlurGradient,
        onArtworkTap: () =>
            _handleLandscapeArtworkTap(song, immersiveStageSide, albumColor),
        ambient: backgroundStyle == ImmersiveBackgroundStyle.fluid
            ? const DiffuseWallpaperBackground(fallback: SizedBox.expand())
            : null,
      );
    }

    final windowSize = MediaQuery.sizeOf(context);
    // Fluid uses the curved portrait cut; Color and Blur fall through to
    // their original full-bleed artwork and gradient.
    if (_playerScreenMode == PlayerScreenMode.immersive &&
        backgroundStyle == ImmersiveBackgroundStyle.fluid &&
        !_isImmersiveFullView &&
        !_isLyricsMode &&
        windowSize.width <= windowSize.height) {
      return PortraitApertureBackground(
        song: song,
        albumColor: albumColor,
        backgroundBlend: bgBlend,
        animatedArtwork: animatedArtwork,
        metadataTop: _portraitApertureMetadataTop,
      );
    }

    if (_playerScreenMode == PlayerScreenMode.artworkCard) {
      final background = _buildArtworkCardBackground(song);
      return Stack(
        children: [
          Positioned.fill(
            child: artworkCardFluidEnabled
                ? DiffuseWallpaperBackground(fallback: background)
                : background,
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    (hasAlbumTint
                            ? albumSurface(albumColor, bgBlend)
                            : const Color(0xFF080808))
                        .withValues(alpha: 0.5),
                    (hasAlbumTint
                            ? albumSurface(albumColor, bgBlend * 0.6)
                            : const Color(0xFF0E0E0E))
                        .withValues(alpha: 0.32),
                    (hasAlbumTint
                            ? albumSurface(albumColor, bgBlend)
                            : const Color(0xFF0A0A0A))
                        .withValues(alpha: 0.94),
                  ],
                  stops: const [0.0, 0.5, 1.0],
                ),
              ),
            ),
          ),
        ],
      );
    }

    return _buildImmersiveArtBackground(
      song,
      albumColor,
      bgBlend,
      animatedArtwork: animatedArtwork,
      useBlurGradient: useBlurGradient,
    );
  }

  // ---------------------------------------------------------------------------
  // Top chrome (pinned)
  // ---------------------------------------------------------------------------

  Widget _buildTopChrome(
    BuildContext context,
    Song song,
    Color? albumColor,
    AlbumColorMode albumColorMode,
    AppPreferences appPrefs, {
    bool compact = false,
    PlayerLayoutProfile? layoutProfile,
  }) {
    final adaptive = layoutProfile?.usesAdaptiveSizing ?? false;
    final fitChip = compact || adaptive;
    final gap = compact ? 8.0 : context.responsive(8.0, 10.0, 12.0);
    final leftAction =
        layoutProfile?.leftAction ??
        PlayerActionButtonX.fromStorageValue(appPrefs.leftActionButton);
    final rightAction =
        layoutProfile?.rightAction ??
        PlayerActionButtonX.fromStorageValue(appPrefs.rightActionButton);
    final leftTopAction =
        layoutProfile?.leftTopAction ??
        PlayerActionButtonX.fromStorageValue(appPrefs.leftTopActionButton);
    final rightTopAction =
        layoutProfile?.rightTopAction ??
        PlayerActionButtonX.fromStorageValue(appPrefs.rightTopActionButton);
    final hideQueueBadge =
        leftAction == PlayerActionButton.queue ||
        rightAction == PlayerActionButton.queue ||
        leftTopAction == PlayerActionButton.queue ||
        rightTopAction == PlayerActionButton.queue;
    return Padding(
      padding: adaptive
          ? PlayerLayoutMetrics.chromePadding(compact: compact)
          : compact
          ? EdgeInsets.zero
          : EdgeInsets.symmetric(
              horizontal: context.responsive(8.0, 12.0, 16.0),
              vertical: context.responsive(4.0, 6.0, 8.0),
            ),
      child: Row(
        children: [
          _buildChromeButton(
            context,
            icon: LucideIcons.chevronDown,
            albumColor: albumColor,
            albumColorMode: albumColorMode,
            compact: compact,
            minimumTouchTarget: adaptive,
            tooltip: l10n.close,
            onTap: () => _close(context),
          ),
          SizedBox(width: gap),
          Expanded(
            child: GestureDetector(
              behavior: compact ? HitTestBehavior.opaque : null,
              onTap: song.isFromLocker
                  ? null
                  : () => _navigation.openQueue(context),
              onHorizontalDragEnd: song.isFromLocker
                  ? null
                  : (details) async {
                      if (details.primaryVelocity != null &&
                          details.primaryVelocity! < -400) {
                        await _navigation.queueSong(context, song);
                      }
                    },
              child: ValueListenableBuilder<List<Song>>(
                valueListenable: _playerService.upNextNotifier,
                builder: (context, upNext, _) {
                  final hasQueue = upNext.isNotEmpty;
                  final fromLocker = song.isFromLocker;
                  final showQueueBadge = !fromLocker && !hideQueueBadge;
                  final nowPlaying = BaybayinText(
                    label: BaybayinLabel.playing,
                    fallback: context.l10n.isFilipino
                        ? context.l10n.playingLabel
                        : l10n.nowPlaying,
                    maxLines: fitChip ? 1 : null,
                    overflow: fitChip ? TextOverflow.ellipsis : null,
                    style: TextStyle(
                      fontFamily: 'GoogleSansFlex',
                      fontSize: compact
                          ? 12
                          : context.responsive(12.0, 13.0, 14.0),
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.9),
                      letterSpacing: compact ? 0.4 : 0.8,
                    ),
                  );
                  final nowPlayingContent = fromLocker && !compact && !adaptive
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            nowPlaying,
                            SizedBox(height: context.responsive(2.0, 3.0, 4.0)),
                            Text(
                              l10n.openedFromLocker,
                              style: TextStyle(
                                fontFamily: 'GoogleSansFlex',
                                fontSize: context.responsive(10.0, 10.5, 11.0),
                                color: Colors.white.withValues(alpha: 0.7),
                              ),
                            ),
                          ],
                        )
                      : nowPlaying;
                  final badge = showQueueBadge
                      ? _buildQueueSummaryBadge(
                          context,
                          count: upNext.length,
                          highlighted: hasQueue,
                          compact: compact,
                          fitToWidth: fitChip,
                        )
                      : null;
                  final chip = AnimatedContainer(
                    duration: AppConstants.animationFast,
                    padding: compact
                        ? const EdgeInsets.symmetric(horizontal: 8, vertical: 4)
                        : EdgeInsets.fromLTRB(
                            context.responsive(12.0, 14.0, 16.0),
                            context.responsive(6.0, 7.0, 8.0),
                            showQueueBadge
                                ? context.responsive(10.0, 11.0, 12.0)
                                : context.responsive(12.0, 14.0, 16.0),
                            context.responsive(6.0, 7.0, 8.0),
                          ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF121212).withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: hasQueue
                            ? Colors.white.withValues(alpha: 0.18)
                            : Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (fitChip)
                          Flexible(flex: 3, child: nowPlayingContent)
                        else
                          nowPlayingContent,
                        if (badge != null) ...[
                          SizedBox(width: compact ? 6 : gap),
                          if (fitChip)
                            Flexible(flex: 2, child: badge)
                          else
                            badge,
                        ],
                      ],
                    ),
                  );
                  return Align(alignment: Alignment.center, child: chip);
                },
              ),
            ),
          ),
          SizedBox(width: gap),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (song.isFromLocker) ...[
                _buildReturnToLockerButton(
                  context,
                  compact: compact || adaptive,
                ),
                SizedBox(width: gap),
              ],
              _buildChromeButton(
                context,
                icon: Icons.more_vert,
                albumColor: albumColor,
                albumColorMode: albumColorMode,
                compact: compact,
                minimumTouchTarget: adaptive,
                tooltip: l10n.moreActions,
                onTap: () => SongActionsSheet.show(
                  context,
                  playerService: _playerService,
                  song: song,
                  isVisualizationMode: _isVisualizationMode,
                  onShowLyrics: () => _setLyricsMode(true),
                  onToggleVisualization: _handleToggleVisualization,
                  onShowPlayerLayout: (ctx) => PlayerLayoutSheet.show(
                    ctx,
                    playerService: _playerService,
                    currentMode: _playerScreenMode,
                    onModeChanged: _setPlayerScreenMode,
                    song: _playerService.currentSongNotifier.value,
                    onAdjustmentActiveChanged: _setPlayerLayoutAdjusting,
                  ),
                  navigation: _navigation,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReturnToLockerButton(
    BuildContext context, {
    required bool compact,
  }) {
    void returnToLocker() {
      unawaited(
        _externalPlaybackService.returnToLocker().then((returned) {
          if (!returned && context.mounted) Navigator.of(context).pop();
        }),
      );
    }

    if (compact) {
      return _buildChromeButton(
        context,
        icon: LucideIcons.undo2,
        compact: true,
        tooltip: l10n.backToLocker,
        onTap: returnToLocker,
      );
    }
    return GestureDetector(
      onTap: returnToLocker,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: context.responsive(12.0, 14.0, 16.0),
          vertical: context.responsive(10.0, 11.0, 12.0),
        ),
        decoration: BoxDecoration(
          color: const Color(0xFF121212).withValues(alpha: 0.76),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: context.flickOutlineColor(
              Colors.white.withValues(alpha: 0.1),
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              LucideIcons.undo2,
              size: context.responsive(14.0, 15.0, 16.0),
              color: Colors.white.withValues(alpha: 0.9),
            ),
            SizedBox(width: context.responsive(6.0, 7.0, 8.0)),
            Text(
              l10n.backToLocker,
              style: TextStyle(
                fontFamily: 'GoogleSansFlex',
                fontSize: context.responsive(11.0, 12.0, 13.0),
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.92),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQueueSummaryBadge(
    BuildContext context, {
    required int count,
    required bool highlighted,
    required bool compact,
    required bool fitToWidth,
  }) {
    final label = count > 0
        ? l10n.englishForFilipino.queue2(count)
        : l10n.englishForFilipino.queue;
    final text = Text(
      compact ? '$count' : label,
      maxLines: fitToWidth ? 1 : null,
      overflow: fitToWidth ? TextOverflow.ellipsis : null,
      style: TextStyle(
        fontFamily: 'GoogleSansFlex',
        fontSize: compact ? 10 : context.responsive(10.0, 11.0, 12.0),
        fontWeight: FontWeight.w600,
        color: Colors.white.withValues(alpha: highlighted ? 0.96 : 0.8),
      ),
    );
    final badge = AnimatedContainer(
      duration: AppConstants.animationFast,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 5 : context.responsive(8.0, 9.0, 10.0),
        vertical: compact ? 2 : context.responsive(3.0, 4.0, 5.0),
      ),
      decoration: BoxDecoration(
        color: highlighted
            ? Colors.white.withValues(alpha: 0.16)
            : Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: highlighted
              ? Colors.white.withValues(alpha: 0.24)
              : Colors.white.withValues(alpha: 0.1),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            LucideIcons.listMusic,
            size: compact ? 12 : context.responsive(12.0, 13.0, 14.0),
            color: Colors.white.withValues(alpha: highlighted ? 0.96 : 0.7),
          ),
          if (!compact || count > 0) ...[
            SizedBox(width: compact ? 4 : context.responsive(4.0, 5.0, 6.0)),
            if (fitToWidth) Flexible(child: text) else text,
          ],
        ],
      ),
    );
    return compact
        ? Semantics(label: label, excludeSemantics: true, child: badge)
        : badge;
  }

  Widget _buildChromeButton(
    BuildContext context, {
    required IconData icon,
    required VoidCallback onTap,
    Color? albumColor,
    AlbumColorMode? albumColorMode,
    bool compact = false,
    bool minimumTouchTarget = false,
    String? tooltip,
  }) {
    final surfaceColor = (albumColor != null && albumColorMode != null)
        ? albumSurface(albumColor, albumColorMode.surfaceBlend)
        : const Color(0xFF121212);
    return Container(
      width: compact || minimumTouchTarget ? 48 : null,
      height: compact || minimumTouchTarget ? 48 : null,
      decoration: BoxDecoration(
        color: surfaceColor.withValues(alpha: 0.7),
        shape: BoxShape.circle,
      ),
      child: IconButton(
        tooltip: tooltip,
        onPressed: AppHaptics.wrap(onTap),
        padding: compact
            ? EdgeInsets.zero
            : EdgeInsets.all(context.responsive(8.0, 10.0, 12.0)),
        constraints: const BoxConstraints(),
        icon: Icon(
          icon,
          color: Colors.white,
          size: compact ? 20 : context.responsive(20.0, 22.0, 24.0),
        ),
      ),
    );
  }

  /// Pinned waveform — stays fixed while carousel slides art+identity.
  /// Lazy-loads for current song only; peek stages no longer build waveforms.
  /// Always builds LyricsModeWaveformStrip so the WaveformLayer inside keeps
  /// its state (no re-appear animation / peaks reload) when lyrics toggle.
  Widget _buildPinnedWaveform(
    BuildContext context,
    Song song,
    PlayerScreenMode mode, {
    double? horizontalPadding,
    PlayerLayoutProfile? layoutProfile,
    bool compactArrow = false,
  }) {
    final isImmersive = mode == PlayerScreenMode.immersive;
    return LyricsModeWaveformStrip(
      playerService: _playerService,
      positionNotifier: _throttledPositionNotifier,
      currentSong: song,
      formatDuration: formatDuration,
      progressWidthScale: layoutProfile?.progressWidthScale ?? 1.0,
      timeTextScale: layoutProfile?.timeTextScale ?? 1.0,
      timeMode: layoutProfile?.timeMode ?? PlayerTimeMode.elapsedTotal,
      durationFormatMode: layoutProfile?.durationFormat,
      horizontalPadding:
          horizontalPadding ??
          (isImmersive
              ? context.responsive(18.0, 24.0, 30.0)
              : context.responsive(16.0, 20.0, 24.0)),
      onSwipeUp: () => _setLyricsMode(false),
      showTimeLabels: false,
      showArrow: _isLyricsMode && isImmersive,
      compactArrow: compactArrow,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(appPreferencesProvider, (previous, next) {
      _setImmersiveAutoFullViewDelaySeconds(next.immersiveAutoFullViewSeconds);
    });
    ref.listen<AdaptiveRenderingPolicy>(adaptiveRenderingPolicyProvider, (
      previous,
      next,
    ) {
      if (!next.visualizerEnabled && _isVisualizationMode) {
        setState(() => _isVisualizationMode = false);
      }
      final nextInterval = next.fullPlayerProgressInterval;
      if (nextInterval == _positionThrottleInterval) return;
      _positionThrottleInterval = nextInterval;
      _startPositionThrottleTimer();
    });

    final appPrefs = ref.watch(appPreferencesProvider);
    final renderingPolicy = ref.watch(adaptiveRenderingPolicyProvider);
    final visStyle = appPrefs.visualizerAnimationStyle;
    final visFreq = appPrefs.visualizerFrequencyMode;
    final visMove = appPrefs.visualizerMovementMode;
    final immersiveBackgroundStyle = ImmersiveBackgroundStyleX.fromStorageValue(
      appPrefs.immersiveBackgroundStyle,
    );

    final colorMode = ref.watch(albumColorModeProvider);
    final dominantColor = ref.watch(albumDominantColorSyncProvider);
    final Color? albumColor =
        (colorMode != AlbumColorMode.off && dominantColor != null)
        ? dominantColor
        : null;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (ref.read(tutorialProvider).active) {
          ref.read(tutorialProvider.notifier).skip();
          return;
        }
        _close(context);
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: ValueListenableBuilder<Song?>(
          valueListenable: _playerService.currentSongNotifier,
          builder: (context, song, _) {
            if (song == null) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (context.mounted) Navigator.of(context).pop();
              });
              return const SizedBox.shrink();
            }

            final showImmersiveFullView =
                _isImmersiveFullView &&
                _playerScreenMode == PlayerScreenMode.immersive;
            final showVisualizerOnly =
                _isVisualizationMode &&
                appPrefs.visualizerEnabled &&
                renderingPolicy.visualizerEnabled &&
                showImmersiveFullView;

            // Outer vertical-dismiss gesture (kept). Horizontal is now inside carousel.
            return GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTapUp: (details) => _handleImmersiveSceneTap(
                details.globalPosition,
                backgroundStyle: immersiveBackgroundStyle,
                albumColor: albumColor,
              ),
              onVerticalDragStart: (details) {
                if (_isRotationActive || _isCarouselDragging) return;
                final screenHeight = MediaQuery.sizeOf(context).height;
                if (details.globalPosition.dy >=
                    screenHeight - _backGestureEdgeWidth) {
                  _dragOffset = 0.0;
                  return;
                }
                _dragController.stop();
              },
              onVerticalDragUpdate: (details) {
                if (_isRotationActive || _isCarouselDragging) return;
                if (details.delta.dy > 0) {
                  final now = DateTime.now();
                  if (now.difference(_lastDragUpdate).inMilliseconds < 16) {
                    return;
                  }
                  _lastDragUpdate = now;
                  _dragOffset = (_dragOffset + details.delta.dy).clamp(
                    0.0,
                    1000.0,
                  );
                  _dragController.value = _dragOffset;
                }
              },
              onVerticalDragEnd: (details) {
                if (_isRotationActive || _isCarouselDragging) return;
                if (_dragOffset > 100 || details.primaryVelocity! > 500) {
                  _close(context);
                  return;
                }
                _dragOffset = 0.0;
                _dragController.animateTo(0.0);
              },
              child: AnimatedBuilder(
                animation: _dragController,
                builder: (context, child) {
                  final offset = _dragController.value * 0.5;
                  return Transform.translate(
                    offset: Offset(0, offset),
                    child: child!,
                  );
                },
                child: SizedBox.expand(
                  key: _playerBodyKey,
                  child: _buildPlayerBody(
                    context,
                    song,
                    appPrefs,
                    colorMode,
                    albumColor,
                    visStyle,
                    visFreq,
                    visMove,
                    showImmersiveFullView,
                    showVisualizerOnly,
                    immersiveBackgroundStyle,
                    appPrefs.artworkCardFluidEnabled,
                    renderingPolicy.visualizerEnabled,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildPlayerBody(
    BuildContext context,
    Song song,
    AppPreferences appPrefs,
    AlbumColorMode colorMode,
    Color? albumColor,
    String visStyle,
    String visFreq,
    String visMove,
    bool showImmersiveFullView,
    bool showVisualizerOnly,
    ImmersiveBackgroundStyle backgroundStyle,
    bool artworkCardFluidEnabled,
    bool visualizerAllowed,
  ) {
    final size = MediaQuery.sizeOf(context);
    final profile = appPrefs.playerLayoutProfileFor(
      _playerScreenMode,
      PlayerLayoutOrientation.forSize(size),
    );
    final isSideLayout = _usesSideLayout(context, profile);
    final stageSide = profile.artworkSide;
    final lyricsOnStage =
        _isLyricsMode &&
        profile.lyricsPlacement == PlayerLyricsPlacement.albumArt;
    // Extra footer spacing shares the space left after the chrome, timeline
    // and transport. Keep it from displacing them in short windows.
    final footerSpacing =
        profile.progressTopSpacing +
        profile.timeTopSpacing +
        profile.controlsTopSpacing +
        profile.bottomSpacing;
    final safeHeight = size.height - MediaQuery.paddingOf(context).vertical;
    final footerSpacingBudget = math.max(
      0.0,
      safeHeight - (isSideLayout ? 220 : 320),
    );
    final footerSpacingScale = footerSpacing > footerSpacingBudget
        ? footerSpacingBudget / footerSpacing
        : 1.0;
    final visualizationMode =
        _isVisualizationMode && appPrefs.visualizerEnabled && visualizerAllowed;
    final visualizerMode = ref.watch(
      visualizerSourceProvider.select((source) => source.mode),
    );
    final portraitApertureActive =
        _playerScreenMode == PlayerScreenMode.immersive &&
        backgroundStyle == ImmersiveBackgroundStyle.fluid &&
        !showImmersiveFullView &&
        !showVisualizerOnly &&
        !_isLyricsMode &&
        !visualizationMode &&
        !isSideLayout &&
        size.width <= size.height;

    // Shared action-row builder for stages and the pinned overlay. The
    // landscape pane passes `compact: true` for a single short row.
    Widget buildActionRow(
      Song s,
      bool lm,
      PlayerScreenMode mode, {
      bool compact = false,
    }) {
      return PlayerActionButtonRow(
        compact: compact,
        layoutProfile: profile,
        song: s,
        lyricsMode: lm,
        isVisualizationMode: _isVisualizationMode,
        playerScreenMode: mode,
        albumColor: albumColor,
        albumColorMode: colorMode,
        leftTopAction: PlayerActionButtonX.fromStorageValue(
          appPrefs.leftTopActionButton,
        ),
        leftAction: PlayerActionButtonX.fromStorageValue(
          appPrefs.leftActionButton,
        ),
        rightTopAction: PlayerActionButtonX.fromStorageValue(
          appPrefs.rightTopActionButton,
        ),
        rightAction: PlayerActionButtonX.fromStorageValue(
          appPrefs.rightActionButton,
        ),
        playerService: _playerService,
        favoritesService: _favoritesService,
        onToggleLyrics: () => _setLyricsMode(!lm),
        onToggleVisualization: _handleToggleVisualization,
        visualizerUnavailable:
            visualizerMode == VisualizerSourceMode.unavailable ||
            visualizerMode == VisualizerSourceMode.dsdUnavailable,
        onOpenQueue: (ctx) => _navigation.openQueue(ctx),
        onShowUsbVolumePopup: (ctx) => _showUsbVolumePopup(ctx),
      );
    }

    Widget fileInfoBuilder(Song s, bool lm, PlayerScreenMode mode) =>
        buildActionRow(s, lm, mode);

    Widget buildStackedStage({bool fullView = false}) {
      return ValueListenableBuilder<List<Song>>(
        valueListenable: _playerService.upNextNotifier,
        builder: (context, upNext, _) => ValueListenableBuilder<int>(
          valueListenable: _playerService.currentIndexNotifier,
          builder: (context, index, _) {
            final previous = _playerService.peekPrevious;
            final next = _playerService.peekNext;
            final nextArt = next?.albumArt;
            if (!fullView && nextArt != null && nextArt.isNotEmpty) {
              final media = MediaQuery.sizeOf(context);
              final dpr = MediaQuery.devicePixelRatioOf(context);
              // Avoid decoding full-resolution originals for the peek.
              final target = (media.longestSide * dpr * 1.12).round().clamp(
                256,
                4096,
              );
              precacheImage(
                BoundedArtworkImage(
                  path: nextArt,
                  maxWidth: target,
                  maxHeight: target,
                ),
                context,
                onError: (_, __) {},
              );
            }
            return SongStageCarousel(
              key: _carouselKey,
              currentSong: song,
              prevSong: previous,
              nextSong: next,
              enabled: !_isRotationActive,
              onDragStateChanged: (dragging) => _isCarouselDragging = dragging,
              onNext: _handleCarouselNext,
              onPrevious: _handleCarouselPrevious,
              stageBuilder: (s) {
                final isCurrent = s.id == song.id;
                return SongStage(
                  song: s,
                  lyricsMode: _isLyricsMode,
                  visualizationMode: visualizationMode,
                  immersiveFullView: fullView,
                  playerScreenMode: _playerScreenMode,
                  albumColorMode: colorMode,
                  albumColor: albumColor,
                  playerService: _playerService,
                  lyricsService: _lyricsService,
                  positionNotifier: isCurrent
                      ? _throttledPositionNotifier
                      : _zeroPosition,
                  formatDuration: formatDuration,
                  onNavigateToArtistDetail: (s) =>
                      _navigation.openArtistFromSong(context, s),
                  onNavigateToAlbumDetail: (s) =>
                      _navigation.openAlbumFromSong(context, s),
                  buildFileInfoRow: fileInfoBuilder,
                  fileInfoRowVisible: fullView,
                  visualizerAnimationStyle: visStyle,
                  visualizerFrequencyMode: visFreq,
                  visualizerMovementMode: visMove,
                  layoutProfile: profile,
                  onRotationEnabledChanged: _setRotationActive,
                  cdMode: _isCdMode,
                  onCdChanged: _setCdMode,
                  onArtworkDoubleTapPrevious: _handleArtworkDoubleTapPrevious,
                  onArtworkDoubleTapNext: _handleArtworkDoubleTapNext,
                  onToggleLyrics: () => _setLyricsMode(!_isLyricsMode),
                  onArtworkLongPress: fullView
                      ? null
                      : () => _setLyricsMode(true),
                  showWaveform: false,
                  motionArtEnabled: !fullView || isCurrent,
                  active: isCurrent,
                  onImmersiveMetadataBoundsChanged:
                      portraitApertureActive && isCurrent && !fullView
                      ? _handleImmersiveMetadataBoundsChanged
                      : null,
                );
              },
            );
          },
        ),
      );
    }

    // Overlay shows over the stage's reserved invisible row slot.
    final showPinnedActionRow = _playerScreenMode == PlayerScreenMode.immersive
        ? (profile.showFileInfo && !_isLyricsMode)
        : profile.showFileInfo;
    // Match the stage's own row padding so the overlay lines up exactly.
    final pinnedActionRowPadding =
        _playerScreenMode == PlayerScreenMode.immersive
        ? context.responsive(12.0, 16.0, 20.0)
        : (MediaQuery.sizeOf(context).width < 360
              ? 16.0
              : context.responsive(20.0, 28.0, 36.0));

    // Background is always behind
    final background = _buildBackground(
      context,
      song,
      colorMode,
      albumColor,
      visualizationMode,
      visStyle,
      visFreq,
      visMove,
      appPrefs.animatedAlbumArt && appPrefs.animationsEnabled,
      backgroundStyle,
      artworkCardFluidEnabled,
      isSideLayout &&
              _playerScreenMode == PlayerScreenMode.immersive &&
              !showImmersiveFullView &&
              !showVisualizerOnly
          ? stageSide
          : null,
      hideImmersiveArtwork: lyricsOnStage,
    );

    if (showVisualizerOnly) {
      // Full-bleed visualizer, tap to exit full-view
      return Stack(
        children: [
          Positioned.fill(child: background),
          // keep top chrome hidden in full-view; still allow tap to exit
        ],
      );
    }

    if (showImmersiveFullView) {
      // Minimal bottom card — no top chrome, no pinned controls
      final stage = buildStackedStage(fullView: true);
      return Stack(
        children: [
          Positioned.fill(child: background),
          SafeArea(
            child: profile.usesAdaptiveSizing
                ? LayoutBuilder(
                    builder: (context, constraints) => PlayerLayoutMetrics(
                      size: Size(
                        math.min(
                          AdaptiveStackedPlayer.maxWidth,
                          constraints.maxWidth,
                        ),
                        constraints.maxHeight,
                      ),
                      child: stage,
                    ),
                  )
                : stage,
          ),
        ],
      );
    }

    if (isSideLayout) {
      return Stack(
        children: [
          Positioned.fill(child: background),
          SafeArea(
            child: _buildLandscapeLayout(
              context,
              song,
              appPrefs,
              colorMode,
              albumColor,
              visStyle,
              visFreq,
              visMove,
              visualizationMode,
              profile,
              stageSide,
              footerSpacingScale,
              (s) => buildActionRow(
                s,
                _isLyricsMode,
                _playerScreenMode,
                compact: true,
              ),
            ),
          ),
        ],
      );
    }

    if (profile.usesAdaptiveSizing) {
      return Stack(
        fit: StackFit.expand,
        children: [
          background,
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = PlayerLayoutMetrics.compactChrome(
                  constraints.biggest,
                  MediaQuery.textScalerOf(context),
                );
                return AdaptiveStackedPlayer(
                  header: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Uac2ErrorNotification(),
                      _buildTopChrome(
                        context,
                        song,
                        albumColor,
                        colorMode,
                        appPrefs,
                        compact: compact,
                        layoutProfile: profile,
                      ),
                    ],
                  ),
                  stage: buildStackedStage(),
                  minimumStageHeight: AdaptiveStackedPlayer.stageMinimum(
                    lyrics: _isLyricsMode,
                    artwork: _playerScreenMode == PlayerScreenMode.artworkCard,
                  ),
                  actions: showPinnedActionRow
                      ? AdaptivePlayerActions(
                          profile: profile,
                          child: buildActionRow(
                            song,
                            _isLyricsMode,
                            _playerScreenMode,
                          ),
                        )
                      : null,
                  playback: _buildAdaptivePlayback(
                    context,
                    song,
                    colorMode,
                    albumColor,
                    profile,
                    compact: compact,
                  ),
                );
              },
            ),
          ),
        ],
      );
    }

    // Default: pinned top chrome + sliding stage + pinned controls
    return Stack(
      children: [
        Positioned.fill(child: background),
        SafeArea(
          child: Column(
            children: [
              const Uac2ErrorNotification(),
              _buildTopChrome(
                context,
                song,
                albumColor,
                colorMode,
                appPrefs,
                layoutProfile: profile,
              ),
              SizedBox(height: context.responsive(8.0, 10.0, 12.0)),
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(child: buildStackedStage()),
                    if (showPinnedActionRow)
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: pinnedActionRowPadding,
                          ),
                          child: fileInfoBuilder(
                            song,
                            _isLyricsMode,
                            _playerScreenMode,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // Pinned waveform — not sliding, lazy-loads current song only.
              // Mirrors the gap SongStage previously had before its waveform.
              Builder(
                builder: (context) {
                  final isImmersive =
                      _playerScreenMode == PlayerScreenMode.immersive;
                  double topGap;
                  if (_isLyricsMode && isImmersive) {
                    topGap = context.responsive(10.0, 12.0, 14.0);
                  } else if (isImmersive) {
                    topGap = context.responsive(12.0, 14.0, 16.0);
                  } else {
                    // artworkCard gap before waveform (playbackSpacing).
                    // On short screens keep the quick actions close to the
                    // progress bar instead of burning vertical space.
                    final screenHeight = MediaQuery.sizeOf(context).height;
                    if (profile.showFileInfo) {
                      topGap = screenHeight < 760
                          ? 0.0
                          : context.responsive(14.0, 16.0, 18.0);
                    } else {
                      topGap = context.responsive(8.0, 10.0, 12.0);
                    }
                  }
                  topGap += profile.progressTopSpacing * footerSpacingScale;
                  final timeLabelsPadding = isImmersive
                      ? context.responsive(18.0, 24.0, 30.0)
                      : context.responsive(16.0, 20.0, 24.0);
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeInOut,
                        height: topGap,
                      ),
                      _buildPinnedWaveform(
                        context,
                        song,
                        _playerScreenMode,
                        layoutProfile: profile,
                      ),
                      // Unified default: when lyrics are on, keep single time
                      // labels under waveform for BOTH immersive and artworkCard.
                      // This replaces the duplicated labels previously inside
                      // PlayerControls and (for immersive) inside the strip.
                      // AnimatedSize so the waveform lowers/raises smoothly.
                      AnimatedSize(
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeInOut,
                        alignment: Alignment.topCenter,
                        child: _isLyricsMode
                            ? Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    height:
                                        context.responsive(8.0, 10.0, 12.0) +
                                        profile.timeTopSpacing *
                                            footerSpacingScale,
                                  ),
                                  Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: timeLabelsPadding,
                                    ),
                                    child: ValueListenableBuilder<Duration>(
                                      valueListenable:
                                          _throttledPositionNotifier,
                                      builder: (context, position, _) {
                                        return ValueListenableBuilder<Duration>(
                                          valueListenable:
                                              _playerService.durationNotifier,
                                          builder:
                                              (context, engineDuration, _) {
                                                final duration =
                                                    engineDuration
                                                            .inMilliseconds >
                                                        0
                                                    ? engineDuration
                                                    : (song.duration);
                                                return PlaybackTimeLabels(
                                                  position: position,
                                                  duration: duration,
                                                  formatDuration:
                                                      formatDuration,
                                                  horizontalPadding:
                                                      timeLabelsPadding,
                                                  textScale:
                                                      profile.timeTextScale,
                                                  timeMode: profile.timeMode,
                                                  durationFormatMode:
                                                      profile.durationFormat,
                                                  widthFactor: profile
                                                      .progressWidthScale,
                                                );
                                              },
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  );
                },
              ),
              // Gap between pinned waveform/time-labels and controls.
              // When lyrics are open we keep only the one under the waveform,
              // so tighten the gap and hide the duplicate inside PlayerControls.
              AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeInOut,
                height:
                    (_isLyricsMode
                        ? context.responsive(10.0, 12.0, 14.0)
                        : context.responsive(14.0, 16.0, 18.0)) +
                    (profile.controlsTopSpacing +
                            (_isLyricsMode ? 0 : profile.timeTopSpacing)) *
                        footerSpacingScale,
              ),
              // Pinned controls — do not slide. Deduplicate time labels:
              // immersive lyrics keeps strip's labels, artworkCard lyrics keeps
              // the pinned labels just above (under waveform). Hide duplicate
              // inside PlayerControls when lyrics are open.
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: _playerScreenMode == PlayerScreenMode.immersive
                      ? context.responsive(18.0, 24.0, 30.0)
                      : context.responsive(16.0, 20.0, 24.0),
                ),
                child: PlayerControls(
                  playerService: _playerService,
                  formatDuration: formatDuration,
                  currentSong: song,
                  positionNotifier: _throttledPositionNotifier,
                  onPrevious: _animateToPreviousSong,
                  onNext: _animateToNextSong,
                  timelineHorizontalPadding:
                      _playerScreenMode == PlayerScreenMode.immersive
                      ? context.responsive(18.0, 24.0, 30.0)
                      : context.responsive(16.0, 20.0, 24.0),
                  albumColorMode: colorMode,
                  albumColor: albumColor,
                  showTimeLabels: !_isLyricsMode,
                  layoutProfile: profile,
                ),
              ),
              // Original bottom spacing: immersive 24-40, artworkCard directorySpacing 24-40
              SizedBox(
                height:
                    context.responsive(24.0, 32.0, 40.0) +
                    profile.bottomSpacing * footerSpacingScale,
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Playback footer for the side layout.
  ///
  /// Short side panes keep the seek strip above the elapsed/duration labels
  /// and spread the transport across the pane. Taller panes keep the full
  /// stacked arrangement with the labels inside [PlayerControls].
  Widget _buildPlaybackTime(
    Song song,
    PlayerLayoutProfile profile, {
    required double horizontalPadding,
  }) {
    return ValueListenableBuilder<Duration>(
      valueListenable: _throttledPositionNotifier,
      builder: (context, position, _) => ValueListenableBuilder<Duration>(
        valueListenable: _playerService.durationNotifier,
        builder: (context, engineDuration, _) => PlaybackTimeLabels(
          position: position,
          duration: engineDuration.inMilliseconds > 0
              ? engineDuration
              : song.duration,
          formatDuration: formatDuration,
          horizontalPadding: horizontalPadding,
          textScale: profile.timeTextScale,
          timeMode: profile.timeMode,
          durationFormatMode: profile.durationFormat,
          widthFactor: profile.progressWidthScale,
        ),
      ),
    );
  }

  Widget _buildAdaptivePlayback(
    BuildContext context,
    Song song,
    AlbumColorMode colorMode,
    Color? albumColor,
    PlayerLayoutProfile profile, {
    required bool compact,
    bool sidePane = false,
    bool hideWaveform = false,
  }) {
    return AdaptivePlayerPlayback(
      profile: profile,
      waveform: hideWaveform
          ? null
          : _buildPinnedWaveform(
              context,
              song,
              _playerScreenMode,
              horizontalPadding: 0,
              layoutProfile: profile,
              compactArrow: compact || sidePane,
            ),
      timeLabels: _buildPlaybackTime(song, profile, horizontalPadding: 0),
      transport: PlayerControls(
        playerService: _playerService,
        formatDuration: formatDuration,
        currentSong: song,
        positionNotifier: _throttledPositionNotifier,
        onPrevious: _animateToPreviousSong,
        onNext: _animateToNextSong,
        albumColorMode: colorMode,
        albumColor: albumColor,
        showTimeLabels: false,
        compact: compact,
        spreadButtons: sidePane && compact,
        layoutProfile: profile,
      ),
    );
  }

  Widget _buildLandscapePlayback(
    BuildContext context,
    Song song,
    AlbumColorMode colorMode,
    Color? albumColor, {
    required bool sideCompact,
    required bool compactControls,
    PlayerLayoutProfile? layoutProfile,
    bool hideWaveform = false,
  }) {
    final profile = layoutProfile ?? const PlayerLayoutProfile();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!hideWaveform)
          _buildPinnedWaveform(
            context,
            song,
            _playerScreenMode,
            horizontalPadding: sideCompact ? 0 : 4,
            layoutProfile: profile,
            compactArrow: true,
          ),
        if (sideCompact) ...[
          SizedBox(height: 2 + profile.timeTopSpacing),
          _buildPlaybackTime(song, profile, horizontalPadding: 4),
        ] else if (_isLyricsMode) ...[
          SizedBox(height: 6 + profile.timeTopSpacing),
          _buildPlaybackTime(song, profile, horizontalPadding: 4),
        ],
        SizedBox(
          height:
              4 +
              profile.controlsTopSpacing +
              (!sideCompact && !_isLyricsMode ? profile.timeTopSpacing : 0),
        ),
        PlayerControls(
          playerService: _playerService,
          formatDuration: formatDuration,
          currentSong: song,
          positionNotifier: _throttledPositionNotifier,
          onPrevious: _animateToPreviousSong,
          onNext: _animateToNextSong,
          timelineHorizontalPadding: 4,
          albumColorMode: colorMode,
          albumColor: albumColor,
          showTimeLabels: !sideCompact && !_isLyricsMode,
          compact: compactControls,
          spreadButtons: sideCompact,
          layoutProfile: profile,
        ),
      ],
    );
  }

  /// Side-by-side artwork or lyrics and pinned playback.
  Widget _buildLandscapeLayout(
    BuildContext context,
    Song song,
    AppPreferences appPrefs,
    AlbumColorMode colorMode,
    Color? albumColor,
    String visStyle,
    String visFreq,
    String visMove,
    bool visualizationMode,
    PlayerLayoutProfile profile,
    PlayerPaneSide stageSide,
    double footerSpacingScale,
    Widget Function(Song song) actionRowBuilder,
  ) {
    final isArtwork = _playerScreenMode == PlayerScreenMode.artworkCard;
    final showActions = profile.showFileInfo;
    final adaptive = profile.usesAdaptiveSizing;
    final lyricsOnStage =
        _isLyricsMode &&
        profile.lyricsPlacement == PlayerLyricsPlacement.albumArt;
    final lyricsInControls =
        _isLyricsMode &&
        profile.lyricsPlacement == PlayerLyricsPlacement.songInfo;

    final stagePane = lyricsOnStage
        ? Padding(
            padding: stageSide == PlayerPaneSide.left
                ? const EdgeInsets.fromLTRB(8, 0, 4, 0)
                : const EdgeInsets.fromLTRB(4, 0, 8, 0),
            child: InlineLyricsPanel(
              song: song,
              playerService: _playerService,
              lyricsService: _lyricsService,
              albumColor: albumColor,
              positionNotifier: _throttledPositionNotifier,
              active: true,
            ),
          )
        : ValueListenableBuilder<List<Song>>(
            valueListenable: _playerService.upNextNotifier,
            builder: (context, upNext, _) {
              return ValueListenableBuilder<int>(
                valueListenable: _playerService.currentIndexNotifier,
                builder: (context, idx, _) {
                  final prev = _playerService.peekPrevious;
                  final next = _playerService.peekNext;
                  return SongStageCarousel(
                    key: _carouselKey,
                    currentSong: song,
                    prevSong: prev,
                    nextSong: next,
                    enabled: !_isRotationActive,
                    gestureKey:
                        !isArtwork && !lyricsOnStage && !visualizationMode
                        ? LandscapeImmersiveBackground.artworkTapKey
                        : null,
                    onTap: !isArtwork && !lyricsOnStage && !visualizationMode
                        ? () => _handleLandscapeArtworkTap(
                            song,
                            stageSide,
                            albumColor,
                          )
                        : null,
                    onDragStateChanged: (v) => _isCarouselDragging = v,
                    onNext: _handleCarouselNext,
                    onPrevious: _handleCarouselPrevious,
                    stageBuilder: (s) {
                      final isCurrent = s.id == song.id;
                      return SongStage(
                        song: s,
                        pane: isArtwork
                            ? SongStagePane.artworkOnly
                            : SongStagePane.backdropOnly,
                        lyricsMode: lyricsOnStage,
                        visualizationMode: visualizationMode,
                        immersiveFullView: false,
                        playerScreenMode: _playerScreenMode,
                        albumColorMode: colorMode,
                        albumColor: albumColor,
                        playerService: _playerService,
                        lyricsService: _lyricsService,
                        positionNotifier: isCurrent
                            ? _throttledPositionNotifier
                            : _zeroPosition,
                        formatDuration: formatDuration,
                        onNavigateToArtistDetail: (s) =>
                            _navigation.openArtistFromSong(context, s),
                        onNavigateToAlbumDetail: (s) =>
                            _navigation.openAlbumFromSong(context, s),
                        buildFileInfoRow: (s, _, _) => actionRowBuilder(s),
                        fileInfoRowVisible: false,
                        visualizerAnimationStyle: visStyle,
                        visualizerFrequencyMode: visFreq,
                        visualizerMovementMode: visMove,
                        artworkCardArtworkScale:
                            appPrefs.artworkCardArtworkScale,
                        artworkCardTextScale: appPrefs.artworkCardTextScale,
                        artworkCardVerticalOffset:
                            appPrefs.artworkCardVerticalOffset,
                        artworkCardArtworkOffset:
                            appPrefs.artworkCardArtworkOffset,
                        artworkCardShowTitle: appPrefs.artworkCardShowTitle,
                        artworkCardShowArtist: appPrefs.artworkCardShowArtist,
                        artworkCardShowAlbum: appPrefs.artworkCardShowAlbum,
                        artworkCardShowFileInfo:
                            appPrefs.artworkCardShowFileInfo,
                        artworkCardShowFrame: appPrefs.artworkCardShowFrame,
                        immersiveTextScale: appPrefs.immersiveTextScale,
                        immersiveVerticalOffset:
                            appPrefs.immersiveVerticalOffset,
                        immersiveFullViewScale: appPrefs.immersiveFullViewScale,
                        immersiveShowTitle: appPrefs.immersiveShowTitle,
                        immersiveShowArtist: appPrefs.immersiveShowArtist,
                        immersiveShowFileInfo: appPrefs.immersiveShowFileInfo,
                        layoutProfile: profile,
                        onRotationEnabledChanged: _setRotationActive,
                        cdMode: _isCdMode,
                        onCdChanged: _setCdMode,
                        onArtworkDoubleTapPrevious:
                            _handleArtworkDoubleTapPrevious,
                        onArtworkDoubleTapNext: _handleArtworkDoubleTapNext,
                        onToggleLyrics: () => _setLyricsMode(!_isLyricsMode),
                        onArtworkLongPress: () => _setLyricsMode(true),
                        showWaveform: false,
                        motionArtEnabled: isCurrent,
                        active: isCurrent,
                      );
                    },
                  );
                },
              );
            },
          );

    final detailsPane = isArtwork
        ? SongStagePane.artworkCardDetails
        : SongStagePane.immersiveIdentity;

    return Padding(
      padding: LandscapePlayerLayout.contentPadding,
      child: Column(
        children: [
          const Uac2ErrorNotification(),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Keep the header with the controls when the body is short.
                final sideCompact =
                    constraints.maxHeight < AdaptiveLayout.shortHeight;
                final compactControls =
                    sideCompact ||
                    (!isArtwork && MediaQuery.sizeOf(context).height < 500);
                final compactChrome =
                    sideCompact ||
                    (adaptive &&
                        PlayerLayoutMetrics.compactChrome(
                          constraints.biggest,
                          MediaQuery.textScalerOf(context),
                        ));
                final topChrome = _buildTopChrome(
                  context,
                  song,
                  albumColor,
                  colorMode,
                  appPrefs,
                  compact: compactChrome,
                  layoutProfile: profile,
                );
                final layout = LandscapePlayerLayout(
                  stage: stagePane,
                  stageSide: stageSide,
                  artworkCard: isArtwork,
                  lyricsMode: lyricsOnStage,
                  adaptive: adaptive,
                  compactHeader: sideCompact ? topChrome : null,
                  contentOffset: isArtwork || adaptive
                      ? profile.textVerticalOffset
                      : 0.0,
                  actionsTopSpacing: profile.actionsTopSpacing,
                  playbackTopSpacing: lyricsInControls
                      ? 0
                      : profile.progressTopSpacing * footerSpacingScale,
                  bottomSpacing: profile.bottomSpacing * footerSpacingScale,
                  identity: lyricsInControls
                      ? const SizedBox.shrink()
                      : SongStage(
                          song: song,
                          pane: detailsPane,
                          lyricsMode: lyricsOnStage,
                          visualizationMode: visualizationMode,
                          immersiveFullView: false,
                          playerScreenMode: _playerScreenMode,
                          albumColorMode: colorMode,
                          albumColor: albumColor,
                          playerService: _playerService,
                          lyricsService: _lyricsService,
                          positionNotifier: _throttledPositionNotifier,
                          formatDuration: formatDuration,
                          onNavigateToArtistDetail: (s) =>
                              _navigation.openArtistFromSong(context, s),
                          onNavigateToAlbumDetail: (s) =>
                              _navigation.openAlbumFromSong(context, s),
                          buildFileInfoRow: (s, _, _) => actionRowBuilder(s),
                          fileInfoRowVisible: false,
                          visualizerAnimationStyle: visStyle,
                          visualizerFrequencyMode: visFreq,
                          visualizerMovementMode: visMove,
                          artworkCardArtworkScale:
                              appPrefs.artworkCardArtworkScale,
                          artworkCardTextScale: appPrefs.artworkCardTextScale,
                          artworkCardVerticalOffset:
                              appPrefs.artworkCardVerticalOffset,
                          artworkCardArtworkOffset:
                              appPrefs.artworkCardArtworkOffset,
                          artworkCardShowTitle: appPrefs.artworkCardShowTitle,
                          artworkCardShowArtist: appPrefs.artworkCardShowArtist,
                          artworkCardShowAlbum: appPrefs.artworkCardShowAlbum,
                          artworkCardShowFileInfo:
                              appPrefs.artworkCardShowFileInfo,
                          artworkCardShowFrame: appPrefs.artworkCardShowFrame,
                          immersiveTextScale: appPrefs.immersiveTextScale,
                          immersiveVerticalOffset:
                              appPrefs.immersiveVerticalOffset,
                          immersiveFullViewScale:
                              appPrefs.immersiveFullViewScale,
                          immersiveShowTitle: appPrefs.immersiveShowTitle,
                          immersiveShowArtist: appPrefs.immersiveShowArtist,
                          immersiveShowFileInfo: appPrefs.immersiveShowFileInfo,
                          layoutProfile: adaptive || footerSpacingScale == 1.0
                              ? profile
                              : profile.copyWith(
                                  timeTopSpacing:
                                      profile.timeTopSpacing *
                                      footerSpacingScale,
                                  controlsTopSpacing:
                                      profile.controlsTopSpacing *
                                      footerSpacingScale,
                                ),
                          onRotationEnabledChanged: _setRotationActive,
                          cdMode: _isCdMode,
                          onCdChanged: _setCdMode,
                          onArtworkDoubleTapPrevious:
                              _handleArtworkDoubleTapPrevious,
                          onArtworkDoubleTapNext: _handleArtworkDoubleTapNext,
                          onToggleLyrics: () => _setLyricsMode(!_isLyricsMode),
                          onArtworkLongPress: () => _setLyricsMode(true),
                          showWaveform: false,
                          motionArtEnabled: true,
                          active: true,
                        ),
                  paneLyrics: lyricsInControls
                      ? InlineLyricsPanel(
                          song: song,
                          playerService: _playerService,
                          lyricsService: _lyricsService,
                          albumColor: albumColor,
                          positionNotifier: _throttledPositionNotifier,
                          active: true,
                          compact: true,
                          onClose: () => _setLyricsMode(false),
                        )
                      : null,
                  actions: showActions && !lyricsInControls
                      ? (adaptive
                            ? AdaptivePlayerActions(
                                profile: profile,
                                child: actionRowBuilder(song),
                              )
                            : actionRowBuilder(song))
                      : null,
                  playback: adaptive
                      ? _buildAdaptivePlayback(
                          context,
                          song,
                          colorMode,
                          albumColor,
                          profile,
                          compact: sideCompact,
                          sidePane: true,
                          hideWaveform: lyricsInControls,
                        )
                      : _buildLandscapePlayback(
                          context,
                          song,
                          colorMode,
                          albumColor,
                          sideCompact: sideCompact,
                          compactControls: compactControls,
                          layoutProfile: profile,
                          hideWaveform: lyricsInControls,
                        ),
                );
                return Column(
                  children: [
                    if (!sideCompact) ...[topChrome, const SizedBox(height: 4)],
                    Expanded(child: layout),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
