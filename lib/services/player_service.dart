import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:math' as math;
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart' as just_audio;
import 'package:flick/models/advance_list_order.dart';
import 'package:flick/models/audio_engine_type.dart';
import 'package:flick/models/audio_output_diagnostics.dart';
import 'package:flick/models/playback_context.dart';
import 'package:flick/models/playback_state.dart';
import 'package:flick/models/shuffle_mode.dart';
import 'package:flick/models/song.dart';
import 'package:flick/models/volume_safety_notice.dart';
import 'package:flick/src/rust/api/audio_api.dart' as rust_audio;
import 'package:flick/services/car/car_models.dart';
import 'package:flick/services/notification_service.dart';
import 'package:flick/services/floating_player_service.dart';
import 'package:flick/services/android_audio_device_service.dart';
import 'package:flick/services/app_router_service.dart';
import 'package:flick/services/tv_listening_service.dart';
import 'package:flick/services/bluetooth_service.dart';
import 'package:flick/services/audio_engine_manager.dart';
import 'package:flick/services/audio_session_manager.dart';
import 'package:flick/services/song_engine_routing.dart';
import 'package:flick/services/local_playback_source_resolver.dart';
import 'package:flick/services/playback_source.dart';
import 'package:flick/services/equalizer_service.dart';
import 'package:flick/services/android_audio_processing_service.dart';
import 'package:flick/services/last_played_service.dart';
import 'package:flick/services/favorites_service.dart';
import 'package:flick/services/replaygain_service.dart';
import 'package:flick/data/repositories/recently_played_repository.dart';
import 'package:flick/data/repositories/song_repository.dart';
import 'package:flick/services/playlist_service.dart';
import 'package:flick/services/replay_play_tracker.dart';
import 'package:flick/services/milestone_service.dart';
import 'package:flick/services/android_audio_engine.dart';
import 'package:flick/services/rust_audio_engine.dart';
import 'package:flick/services/rust_audio_service.dart';
import 'package:flick/src/rust/audio/source.dart' show SourceIdentity;
import 'package:flick/services/app_preferences_service.dart';
import 'package:flick/services/uac2_preferences_service.dart';
import 'package:flick/services/color_extraction_service.dart';
import 'package:flick/services/album_color_mode_preference_service.dart';
import 'package:flick/models/album_color_mode.dart';
import 'package:flick/services/uac2_service.dart';
import 'package:flick/services/usb_dac_volume_restore.dart';
import 'package:flick/services/alac_converter_service.dart';
import 'package:flick/services/playback_staging.dart';
import 'package:flick/services/authenticated_http_audio_source.dart';
import 'package:flick/services/network_cache_service.dart';
import 'package:flick/services/remote_source_service.dart';
import 'package:flick/services/sources/network_source_service.dart';
import 'package:flick/services/sources/smb_failure.dart';
import 'package:flick/services/wav_stream_audio_source.dart';
import 'package:flick/services/casting/casting_service.dart';
import 'package:flick/core/utils/app_log.dart';
import 'package:flick/core/utils/dev_log.dart';
import 'package:flick/core/utils/latest_value_writer.dart';
import 'package:flick/core/utils/volume_curve.dart';

/// Coalesce progress updates without indefinitely postponing diagnostics.
@visibleForTesting
Timer coalescePlaybackDiagnosticsRefresh({
  required Timer? pending,
  required Duration interval,
  required VoidCallback refresh,
}) {
  if (pending != null && pending.isActive) return pending;
  return Timer(interval, refresh);
}

/// Volume Control State Machine:
///
/// Tier evaluation: [determineVolumeTier] — for the direct USB / DAP
/// bit-perfect paths it trusts `Uac2DeviceStatus.volumeMode` (computed
/// natively from `nativeHasRustDirectUsbHardwareVolume()`), the single
/// authoritative source. [PlayerService] feeds it a lie-detector flag
/// (`hwVolumeFailed`) when a DAC that claimed hardware volume rejects
/// writes / fails the GET_CUR health check.
///
/// Reconciliation: [PlayerService._reconcileVolumeForTier]
enum VolumeTier { hardware, software, system, unavailable }

typedef _VolumeRoute = ({
  bool casting,
  AudioEngineType engine,
  VolumeTier tier,
  Uac2DeviceInfo? device,
  int? usbConnection,
  int? hardwareGeneration,
});

@visibleForTesting
Duration resolveRelativeSeekTarget({
  required Duration position,
  required Duration delta,
  required Duration duration,
}) {
  final maxMs = duration > Duration.zero ? duration.inMilliseconds : 0x7FFFFFFF;
  return Duration(
    milliseconds: (position + delta).inMilliseconds.clamp(0, maxMs),
  );
}

typedef _DacVolumeKeyChange = ({int revision, bool relative});

typedef _HardwareVolumeRequest = ({
  double volume,
  _VolumeRoute route,
  bool sliderCurve,
  _DacVolumeKeyChange? keyChange,
});

typedef _DacVolumeKeyRemainder = ({
  double requested,
  double verified,
  int volumeRevision,
  _VolumeRoute route,
});

/// One slider gesture, bound to the output that was active when it started.
class VolumeSliderAdjustment {
  const VolumeSliderAdjustment({
    required this.live,
    required this.isCurrent,
    required this.apply,
  });

  final bool live;
  final bool Function() isCurrent;
  final Future<void> Function(double volume) apply;
}

/// Pure tier decision for [PlayerService._determineCurrentTier].
///
/// - Without direct-USB hardware authority, outside the bit-perfect volume
///   path: Rust → software, else system.
/// - Wire DSD (DoP or USB native): only DAC hardware volume, or the opt-in
///   PCM-decimation switch, can change level. Software gain corrupts the data.
/// - A trusted DAC Feature Unit is the hardware authority on direct USB even
///   when the PCM bit-perfect toggle is off. The USB engine still runs the DSP
///   path, but keeping the engine at unity avoids stacking software gain on
///   top of the DAC's own attenuation.
/// - Otherwise engine gain only works on the DSP path; bit-perfect
///   passthrough must never be scaled → unavailable.
VolumeTier determineVolumeTier({
  required bool isBitPerfectVolumePath,
  required Uac2VolumeMode? volumeMode,
  required bool hwVolumeFailed,
  required bool isDoP,
  required bool autoSwitchDsdForVolume,
  required bool isPassthrough,
  required bool usingRustBackend,
  bool isDirectUsbPath = false,
}) {
  final hwTrusted = volumeMode == Uac2VolumeMode.hardware && !hwVolumeFailed;
  // Wire DSD is protected even when the user's PCM bit-perfect toggle is off.
  // `isDoP` also covers USB native DSD: neither may enter the gain path.
  if (isDoP) {
    if (hwTrusted) return VolumeTier.hardware;
    return autoSwitchDsdForVolume
        ? VolumeTier.software
        : VolumeTier.unavailable;
  }
  if (hwTrusted && (isBitPerfectVolumePath || isDirectUsbPath)) {
    return VolumeTier.hardware;
  }
  if (!isBitPerfectVolumePath) {
    return usingRustBackend ? VolumeTier.software : VolumeTier.system;
  }
  return isPassthrough ? VolumeTier.unavailable : VolumeTier.software;
}

/// Volume-key steps across the full DAC range, independently of mute.
const int dacVolumeKeySteps = 16;

/// Whether the phone's volume keys (and the media session's remote volume)
/// drive the DAC's own volume. Only on direct USB, with the DAC hardware
/// volume as the authority; a cast target keeps its remote volume.
bool shouldRouteVolumeKeysToDac({
  required VolumeTier tier,
  required bool isDirectUsbPath,
  required bool isCasting,
}) => tier == VolumeTier.hardware && isDirectUsbPath && !isCasting;

/// One volume-key step from [current]. The DAC quantizes the resulting level
/// to a supported hardware setting.
double stepDacVolume(
  double current,
  int direction, {
  int steps = dacVolumeKeySteps,
}) {
  if (!current.isFinite) return current;
  return (current + direction.sign / steps).clamp(0.0, 1.0).toDouble();
}

/// A change the user should see right now, e.g. after a volume key. Equality
/// is by identity so a press at the end of the range still re-shows it.
@immutable
class VolumeKeyFeedback {
  const VolumeKeyFeedback(this.level, {this.muted = false});

  final double level;
  final bool muted;
}

/// Loop mode for playback
enum LoopMode {
  off,
  one,
  all,
  advanceAlbum,
  advanceArtist,
  advanceFolder,
  advancePlaylist,
  stopAfterCurrent;

  bool get isAdvanceMode => switch (this) {
    LoopMode.advanceAlbum ||
    LoopMode.advanceArtist ||
    LoopMode.advanceFolder ||
    LoopMode.advancePlaylist => true,
    _ => false,
  };

  /// Repeat state as the media session and the car show it: `off`, `all` or
  /// `one`. Advance modes keep going, so they read as `all`; stop-after-current
  /// ends playback, so it reads as `off`.
  String get sessionRepeat => switch (this) {
    LoopMode.one => 'one',
    LoopMode.off || LoopMode.stopAfterCurrent => 'off',
    _ => 'all',
  };

  String get label => switch (this) {
    LoopMode.off => 'Off',
    LoopMode.one => 'Repeat One',
    LoopMode.all => 'Repeat All',
    LoopMode.advanceAlbum => 'Advance Album',
    LoopMode.advanceArtist => 'Advance Artist',
    LoopMode.advanceFolder => 'Advance Folder',
    LoopMode.advancePlaylist => 'Advance Playlist',
    LoopMode.stopAfterCurrent => 'Stop After Current',
  };

  String get description => switch (this) {
    LoopMode.off => 'Play list once, stop at end',
    LoopMode.one => 'Repeat current track',
    LoopMode.all => 'Repeat entire list',
    LoopMode.advanceAlbum => 'Play next album when done',
    LoopMode.advanceArtist => 'Play next artist when done',
    LoopMode.advanceFolder => 'Play next folder when done',
    LoopMode.advancePlaylist => 'Play next playlist when done',
    LoopMode.stopAfterCurrent => 'Stop after current song finishes',
  };
}

@visibleForTesting
List<Song> buildShufflePlaybackOrder({
  required List<Song> songs,
  required Song? current,
  math.Random? random,
}) {
  final reordered = List<Song>.from(songs);
  if (reordered.length < 2) return reordered;

  if (current == null) {
    reordered.shuffle(random);
    return reordered;
  }

  final currentIndex = reordered.indexWhere((song) => song.id == current.id);
  if (currentIndex == -1) {
    reordered.shuffle(random);
    return reordered;
  }

  final currentSong = reordered.removeAt(currentIndex);
  reordered.shuffle(random);
  return <Song>[currentSong, ...reordered];
}

@visibleForTesting
List<Song> restorePlaybackOrder({
  required List<Song> originalPlaylist,
  required Song? current,
  required int insertionIndex,
}) {
  final restored = List<Song>.from(originalPlaylist);
  if (current == null) {
    return restored;
  }

  final alreadyPresent = restored.any((song) => song.id == current.id);
  if (!alreadyPresent) {
    restored.insert(insertionIndex.clamp(0, restored.length), current);
  }
  return restored;
}

/// Suppression policy for Apple Music motion art while bit-perfect output is
/// active: a second output stream can preempt native DIRECT/ALSA streams, so
/// motion art is only allowed when the user opts in or the engine is not
/// bit-perfect.
@visibleForTesting
bool shouldSuppressMotionArt({
  required bool bitPerfectEnabled,
  required AudioEngineType engine,
  required bool allowDuringBitPerfect,
}) {
  if (!bitPerfectEnabled || allowDuringBitPerfect) return false;
  return engine == AudioEngineType.usbDacExperimental ||
      engine == AudioEngineType.dapInternalHighRes;
}

/// The Rust engine and its direct backends emit these markers when the output
/// stream is no longer producing usable audio. Keep the list in sync with
/// `audio_output_lost_message` in `engine.rs` and the direct-backend errors.
@visibleForTesting
bool isDeadRustEngineError(String message) {
  final normalized = message.toLowerCase();
  return normalized.contains('disconnected channel') ||
      normalized.contains('audio engine thread crashed') ||
      normalized.contains('audio engine output lost') ||
      normalized.contains('managed output callback failure') ||
      normalized.contains('output silenced');
}

const Duration deadRustEngineRecoveryWindow = Duration(minutes: 2);
const int deadRustEngineRecoveryLimit = 2;

/// True when [recoveryTimestamps] (including the current failure) holds
/// [deadRustEngineRecoveryLimit] failures inside [deadRustEngineRecoveryWindow].
/// Respawning cannot fix a deterministic HAL failure, so the caller should
/// fall back to the plain Android engine instead of looping.
@visibleForTesting
bool shouldForceRustEngineFallback({
  required List<DateTime> recoveryTimestamps,
  required DateTime now,
}) {
  final cutoff = now.subtract(deadRustEngineRecoveryWindow);
  final recent = recoveryTimestamps.where(
    (timestamp) => timestamp.isAfter(cutoff),
  );
  return recent.length >= deadRustEngineRecoveryLimit;
}

/// True when a Rust-only container (DSF/DFF/WavPack) lost its engine and
/// cannot fall back to the system decoder: ExoPlayer rejects these sources, so
/// switching to NORMAL_ANDROID would fail to decode and bounce straight back
/// to the dead Rust engine. Stopping cleanly keeps the failure actionable.
@visibleForTesting
bool shouldStopForRustOnlyContainer({
  required bool revived,
  required bool requiresRustDecoder,
}) {
  return !revived && requiresRustDecoder;
}

@visibleForTesting
String canonicalPlaybackFileType({required String fileType, String? filePath}) {
  final pathExtension = extractPlaybackPathExtension(filePath);
  final candidates = <String>[
    if (pathExtension.isNotEmpty) pathExtension,
    if (fileType.trim().isNotEmpty) fileType,
  ];

  for (final candidate in candidates) {
    final normalized = _normalizePlaybackFileTypeCandidate(candidate);
    if (normalized.isNotEmpty) {
      return normalized;
    }
  }

  return '';
}

/// Prefer a readable source header to PCM library metadata. Missing FLAC
/// metadata is not a reason to request a guessed 16-bit transport.
/// Errors that mean this track's DSD/PCM transport cannot be carried by the
/// attached DAC. They are per-track refusals, not a reason to abandon Direct
/// USB for the whole session.
@visibleForTesting
bool isDirectUsbTrackFormatRefusal(String message) {
  return message.contains('No isochronous OUT endpoint can carry') ||
      message.contains('Android USB direct requires ') ||
      message.contains('Android USB direct does not support') ||
      message.contains('USB DSD output refused') ||
      message.contains('USB DSD output unavailable') ||
      message.contains('USB DSD refused') ||
      message.contains('DSD wire channel mismatch') ||
      message.contains('requires PCM transport') ||
      message.contains('requires explicit feedback endpoint') ||
      message.contains('requires at least');
}

@visibleForTesting
Future<Uac2AudioFormat?> resolveDirectUsbTrackFormat(
  Song song, {
  required Uac2AudioFormat? metadataFormat,
  required Future<rust_audio.AudioProbeFormat?> Function() probe,
}) async {
  if (song.isDsd) return metadataFormat;
  final isFlac =
      canonicalPlaybackFileType(
        fileType: song.fileType,
        filePath: song.filePath,
      ) ==
      'flac';
  final needsVerifiedFormat =
      isFlac && ((song.sampleRate ?? 0) <= 0 || (song.bitDepth ?? 0) <= 0);
  rust_audio.AudioProbeFormat? source;
  try {
    source = await probe();
  } catch (error) {
    devLog('[Engine] Direct USB source format probe failed: $error');
  }
  final depth =
      source?.bitsPerSample ?? (isFlac ? null : metadataFormat?.bitDepth);
  if (source != null &&
      source.sampleRate > 0 &&
      source.channels > 0 &&
      depth != null &&
      depth > 0) {
    return Uac2AudioFormat(
      sampleRate: source.sampleRate,
      bitDepth: depth,
      channels: source.channels,
    );
  }
  return needsVerifiedFormat ? null : metadataFormat;
}

@visibleForTesting
String extractPlaybackPathExtension(String? path) {
  if (path == null || path.isEmpty) return '';

  final withoutQuery = path.split('?').first.split('#').first;
  final dotIndex = withoutQuery.lastIndexOf('.');
  if (dotIndex < 0 || dotIndex >= withoutQuery.length - 1) return '';
  return withoutQuery.substring(dotIndex + 1).toLowerCase();
}

String _normalizePlaybackFileTypeCandidate(String rawValue) {
  var token = rawValue.trim().toLowerCase();
  if (token.isEmpty) return '';

  final separatorIndex = token.indexOf(';');
  if (separatorIndex >= 0) {
    token = token.substring(0, separatorIndex);
  }

  final slashIndex = token.lastIndexOf('/');
  if (slashIndex >= 0 && slashIndex < token.length - 1) {
    token = token.substring(slashIndex + 1);
  }

  token = token.replaceFirst(RegExp(r'^\.+'), '');
  token = token.trim();

  switch (token) {
    case 'aif':
    case 'aiff':
    case 'x-aiff':
      return 'aiff';
    case 'alac':
    case 'm4a':
    case 'mp4':
    case 'x-m4a':
      return 'm4a';
    case 'ogg':
    case 'oga':
    case 'vorbis':
      return 'ogg';
    case 'ogx':
      return 'ogx';
    case 'opus':
      return 'opus';
    case 'wave':
      return 'wav';
    default:
      return token;
  }
}

@visibleForTesting
bool shouldOptimisticallySyncSkipForLoopMode(LoopMode loopMode) {
  return loopMode != LoopMode.one;
}

@visibleForTesting
bool shouldHandleManualCompletion({
  required bool usingRustBackend,
  required LoopMode loopMode,
}) {
  if (usingRustBackend) {
    return true;
  }

  return loopMode == LoopMode.off ||
      loopMode.isAdvanceMode ||
      loopMode == LoopMode.stopAfterCurrent;
}

const Duration _audioPathTransitionLogWindow = Duration(minutes: 1);
const int _audioPathTransitionLogMaxPerWindow = 30;

/// Identifies the active audio path for field diagnostics. Written to the
/// shareable app log on every change, regardless of Developer Mode.
@visibleForTesting
Map<String, String> audioPathTransitionFields(
  AudioOutputDiagnostics diagnostics,
) {
  return {
    'engine':
        (diagnostics.initializedMode ?? diagnostics.selectedMode).logLabel,
    'path': diagnostics.pathManagement.name,
    'strategy': diagnostics.outputStrategyLabel,
    'bitPerfect': diagnostics.capabilityFlags.supportsVerifiedBitPerfect
        ? 'on'
        : 'off',
    'resampler': diagnostics.resamplerActive ? 'on' : 'off',
    'requested': diagnostics.requestedOutputSampleRate?.toString() ?? 'none',
    'reported': diagnostics.reportedOutputSampleRate?.toString() ?? 'none',
    'fallback': diagnostics.fallbackReason ?? 'none',
    'verification': diagnostics.verificationReason ?? 'none',
    // Record changes in verification, not every counter tick. A timeout can
    // invalidate verification without a reported frame deficit.
    'transportLoss': (diagnostics.urbTransport?.lostFrames ?? 0) > 0
        ? 'detected'
        : diagnostics.urbTransport?.transportInterrupted == true
        ? 'unverified'
        : 'none',
  };
}

@visibleForTesting
List<String> audioPathTransitionChanges(
  Map<String, String>? previous,
  Map<String, String> current,
) {
  if (previous == null) return const [];
  final changes = <String>[];
  for (final entry in current.entries) {
    final oldValue = previous[entry.key];
    if (oldValue != entry.value) {
      changes.add('${entry.key}: ${oldValue ?? 'none'} -> ${entry.value}');
    }
  }
  return changes;
}

/// Rate limit so a flapping path cannot flush the log ring.
@visibleForTesting
bool shouldLogAudioPathTransition({
  required int logsInWindow,
  required Duration windowAge,
}) {
  return windowAge >= _audioPathTransitionLogWindow ||
      logsInWindow < _audioPathTransitionLogMaxPerWindow;
}

/// Progress-only notification refresh cadence. Track/play/pause/seek/artwork
/// changes still update the notification immediately. Screen-off/background
/// playback uses a slower cadence so the background progress poll is not
/// echoed to the notification service every 2 seconds.
@visibleForTesting
Duration notificationProgressIntervalForVisibility(
  bool appVisible, {
  bool batterySaverActive = false,
}) => appVisible && !batterySaverActive
    ? const Duration(seconds: 2)
    : const Duration(seconds: 5);

@visibleForTesting
bool shouldSyncNotificationForRepeatOneLoop({
  required LoopMode loopMode,
  required bool sameTrack,
  required Duration previousPosition,
  required Duration currentPosition,
  required Duration trackDuration,
}) {
  if (loopMode != LoopMode.one ||
      !sameTrack ||
      trackDuration <= Duration.zero) {
    return false;
  }

  return currentPosition < previousPosition &&
      previousPosition >= trackDuration - const Duration(seconds: 3) &&
      currentPosition <= const Duration(milliseconds: 1500);
}

@visibleForTesting
bool shouldTrackReplayFromPlaybackState({
  required bool usingRustBackend,
  required Duration? previousPosition,
  required Duration currentPosition,
}) {
  if (usingRustBackend) {
    return false;
  }

  return previousPosition == null || previousPosition != currentPosition;
}

/// Singleton service to manage global audio playback state.
///
/// Uses just_audio for playback with gapless playback support.
class PlayerService {
  static final PlayerService _instance = PlayerService._internal();

  factory PlayerService() {
    return _instance;
  }

  /// Optional app-shell hook that confirms playback of an experimental DSD
  /// resolution (DSD1024/DSD2048). Returns false to cancel. Null when no UI is
  /// attached, so tests, Android Auto, and headless paths keep playing.
  static Future<bool> Function(Song song)? experimentalDsdPlaybackGuard;

  /// Optional app-shell hook invoked when an experimental DSD track starts
  /// without a confirmation prompt (autoplay, queue advance). Must not block
  /// playback; the shell shows a non-modal notice instead.
  static void Function(Song song)? experimentalDsdAutoPlayNotice;

  @visibleForTesting
  static void resetExperimentalDsdHooks() {
    experimentalDsdPlaybackGuard = null;
    experimentalDsdAutoPlayNotice = null;
  }

  PlayerService._internal({LocalPlaybackSourceResolver? playbackSourceResolver})
    : _uac2Service = Uac2Service.instance,
      _appRouterService = AppRouterService.instance,
      _rustAudioService = RustAudioService(),
      _playbackSourceResolver =
          playbackSourceResolver ?? LocalPlaybackSourceResolver.instance,
      _audioSessionActivationOverride = null,
      _interruptionResumerOverride = null,
      _testDirectUsb = false {
    _playbackManager = AudioEngineManager();
    _sessionManager = AudioSessionManager(
      onSwitchEngine: _handleEngineSwitch,
      isPlaybackActive: () => isPlayingNotifier.value,
    );
    _bindPlaybackState();
    _init();
    _watchUsbIdleRelease();
    _appRouterService.blocksPlayback.addListener(_onAppRouterOwnershipChanged);
  }

  /// Exercise route handoffs after launch without starting native engines.
  @visibleForTesting
  PlayerService.forTesting({
    required AudioSessionManager sessionManager,
    required Uac2Service uac2Service,
    RustAudioService? rustAudioService,
    AndroidAudioEngine? androidAudioEngine,
    AudioEngineManager? playbackManager,
    AppRouterService? appRouterService,
    Future<bool> Function(bool active)? audioSessionActivation,
    Future<void> Function()? interruptionResumer,
    bool directUsb = false,
    LocalPlaybackSourceResolver? playbackSourceResolver,
  }) : _uac2Service = uac2Service,
       _appRouterService = appRouterService ?? AppRouterService.instance,
       _rustAudioService = rustAudioService ?? RustAudioService(),
       // Unit tests use synthetic song paths. Keep them independent of the
       // host filesystem unless a test explicitly injects a resolver.
       _playbackSourceResolver =
           playbackSourceResolver ??
           LocalPlaybackSourceResolver(
             probe: (_) async => LocalPlaybackSourceStatus.readable,
             isAndroid: false,
           ),
       _audioSessionActivationOverride = audioSessionActivation,
       _interruptionResumerOverride = interruptionResumer,
       _testDirectUsb = directUsb {
    _sessionManager = sessionManager;
    _playbackManager = playbackManager ?? AudioEngineManager();
    _audioInitialized = true;
    _androidEngine = androidAudioEngine;
    _watchUsbIdleRelease();
    _appRouterService.blocksPlayback.addListener(_onAppRouterOwnershipChanged);
  }

  just_audio.AudioPlayer? _justAudioPlayer;
  AndroidAudioEngine? _androidEngine;
  // Cached crossfade curve index (0..3) for synchronous reads inside the
  // just_audio engine's config provider; refreshed from prefs on load/change.
  int _crossfadeCurveIndex = 0;

  /// Rust source of the outgoing track whose end-of-track handoff was already
  /// applied to the playlist UI when its crossfade started. The engine's later
  /// TrackEnded event for the same source must not advance the index again; it
  /// only queues the following successor.
  SourceIdentity? _crossfadeUiHandoffFrom;

  final NotificationService _notificationService = NotificationService();
  final FloatingPlayerService _floatingPlayerService = FloatingPlayerService();
  bool _floatingPlayerActive = false;
  bool _appInForeground = true;
  bool _batterySaverActive = false;
  final LastPlayedService _lastPlayedService = LastPlayedService();
  final FavoritesService _favoritesService = FavoritesService();
  final Uac2PreferencesService _preferencesService = Uac2PreferencesService();
  final AppPreferencesService _appPreferencesService = AppPreferencesService();
  final SongRepository _songRepository = SongRepository();
  final PlaylistService _playlistService = PlaylistService();
  final RustAudioService _rustAudioService;
  final LocalPlaybackSourceResolver _playbackSourceResolver;
  final Future<bool> Function(bool active)? _audioSessionActivationOverride;
  final Future<void> Function()? _interruptionResumerOverride;
  final bool _testDirectUsb;
  final Uac2Service _uac2Service;
  final AppRouterService _appRouterService;
  final CastingService _castingService = CastingService.instance;
  bool get isCasting => _castingService.isActive;
  final ColorExtractionService _colorExtractionService =
      ColorExtractionService();
  final AlbumColorModePreferenceService _albumColorModePreferenceService =
      AlbumColorModePreferenceService();
  bool _priorityAnchorActive = false;
  bool _priorityAnchorEnabled = true;
  bool _motionArtDuringBitPerfect = false;
  bool _midStreamUsbFallbackActive = false;
  bool _deadRustEngineRecoveryActive = false;
  final List<DateTime> _deadRustEngineRecoveryTimestamps = <DateTime>[];
  late final AudioSessionManager _sessionManager;
  late final AudioEngineManager _playbackManager;
  RustAudioEngine? _rustEngine;
  StreamSubscription<PlaybackState>? _playbackStateSubscription;
  PlaybackState? _lastPlaybackState;
  Timer? _playbackDiagnosticsDebounceTimer;
  static const Duration _playbackDiagnosticsDebounce = Duration(
    milliseconds: 300,
  );
  Timer? _queueDebounceTimer;
  static const Duration _queueDebounce = Duration(milliseconds: 150);
  final RecentlyPlayedRepository _recentlyPlayedRepository =
      RecentlyPlayedRepository();
  final ReplayPlayTracker _replayPlayTracker = ReplayPlayTracker();
  final Map<String, String> _stagedPlaybackPathCache = {};
  final Map<String, String> _convertedPlaybackPathCache = {};
  final Set<String> _unsupportedWavConversionSources = <String>{};
  final ValueNotifier<bool> usingRustBackendNotifier = ValueNotifier(false);
  final ValueNotifier<AudioOutputDiagnostics?> audioOutputDiagnosticsNotifier =
      ValueNotifier(null);
  int _audioOutputDiagnosticsGeneration = 0;
  Map<String, String>? _lastAudioPathTransition;
  DateTime? _audioPathTransitionWindowStart;
  int _audioPathTransitionLogsInWindow = 0;
  final ValueNotifier<bool> bitPerfectProcessingLockedNotifier = ValueNotifier(
    false,
  );

  /// True while motion art must not start ExoPlayer: on direct/exclusive
  /// bit-perfect paths a second audio client can preempt the native stream.
  final ValueNotifier<bool> motionArtSuppressedNotifier = ValueNotifier(false);
  final ValueNotifier<bool> gaplessPlaybackEnabledNotifier = ValueNotifier(
    true,
  );
  final ValueNotifier<bool> duckOnInterruptionNotifier = ValueNotifier(true);
  final ValueNotifier<MilestoneType?> pendingMilestoneNotifier = ValueNotifier(
    null,
  );
  // Carries the day streak recorded on launch, or null when no popup is
  // pending. MainShell listens and shows the StreakPopup. Cleared on show.
  final ValueNotifier<int?> streakPopupNotifier = ValueNotifier(null);
  final MilestoneService _milestoneService = MilestoneService();
  bool get _usingRustBackend => usingRustBackendNotifier.value;
  set _usingRustBackend(bool value) => usingRustBackendNotifier.value = value;
  bool _rustBackendAvailable = false;
  VoidCallback? _bitPerfectLockedListener;
  bool _rustListenersAttached = false;
  bool _audioSessionConfigured = false;
  bool _wasPlayingBeforeAudioInterruption = false;
  int _audioInterruptionGeneration = 0;
  bool _isDucked = false;
  VoidCallback? _rustStateListener;
  VoidCallback? _rustPositionListener;
  VoidCallback? _rustDurationListener;
  StreamSubscription<AudioInterruptionEvent>? _audioFocusSubscription;
  StreamSubscription<Map<Object?, Object?>>? _bluetoothDeviceEventSubscription;
  StreamSubscription<String?>? _usbDacDetachSubscription;
  StreamSubscription<void>? _usbDacAttachSubscription;
  Future<void>? _usbAttachEngage;
  int _usbConnectionGeneration = 0;
  _UsbReconnectIntent? _usbReconnectIntent;
  _UsbReconnectIntent? _lastActiveUsbPlayback;
  _UsbReconnectAttempt? _activeUsbReconnect;
  DirectUsbOutputFormatPlan? _lastDirectUsbOutputPlan;
  bool _usbReconnectBlocked = false;
  int _usbPlaybackIntentRevision = 0;
  DateTime? _bluetoothDisconnectedAt;
  static const Duration _bluetoothReconnectWindow = Duration(seconds: 30);
  bool _audioInitialized = false;
  Future<void>? _audioInitInFlight;
  Future<void>? _appLaunchPreparationInFlight;
  Future<void> _playRequestQueue = Future<void>.value();
  Future<bool>? _rustInitInFlight;
  Future<void>? _rustCapabilityRefreshInFlight;
  Future<void>? _rustEnginePreparationInFlight;
  bool _suppressSequenceStateUpdates = false;
  String? _autoSyncGuardSongId;
  String? _restoredSongId;
  Duration _restoredPosition = Duration.zero;
  final ValueNotifier<double> currentVolumeNotifier = ValueNotifier(1.0);
  double get _currentVolume => currentVolumeNotifier.value;
  set _currentVolume(double value) => currentVolumeNotifier.value = value;
  final UsbDacVolumeRestore _usbDacVolumeRestore = UsbDacVolumeRestore();
  Uac2DeviceInfo? _usbHardwareVolumeReadyFor;
  bool _usbSoftwareVolumeUsed = false;
  int _usbHardwareVolumeRevision = 0;
  // Unlike the pause future, this survives a failed stop so older volume work
  // cannot release a newer safety block after the future has been discarded.
  int _usbVolumeSafetyGeneration = 0;
  Future<bool>? _usbVolumeSafetyPause;
  final ValueNotifier<bool> usbVolumeSafetyBlockedNotifier = ValueNotifier(
    false,
  );
  String? _physicalOutputGuardKey;
  bool _physicalOutputGuardApplied = false;
  AudioEngineType? _physicalOutputGuardMode;
  int _physicalOutputGuardGeneration = 0;
  Future<void>? _physicalOutputGuardInFlight;
  int _physicalOutputGuardInFlightGeneration = 0;
  bool _physicalOutputVolumeSafetyBlocked = false;
  bool _physicalOutputSoftwareVolumeActive = false;
  bool _physicalOutputStartupPending = false;

  final ValueNotifier<VolumeSafetyNotice?> volumeSafetyNoticeNotifier =
      ValueNotifier(null);
  final Set<String> _volumeSafetyNoticesShown = <String>{};

  /// Default volume for bit-perfect mode (25 %, safety level).
  /// Mapped to ~0.01 linear gain by Rust's volume_to_gain curve.
  static const double _bitPerfectDefaultVolume = 0.25;

  /// One-shot ceiling for every newly connected headphone/DAC on the normal
  /// (non-direct-USB) paths.
  static const double _physicalOutputSafetyVolume = _bitPerfectDefaultVolume;

  double get currentVolume => _currentVolume;

  /// Extended-volume boost (up to 200 %) toggle. Only the software (Rust)
  /// and system (ExoPlayer + LoudnessEnhancer) tiers may exceed 1.0.
  bool _extendedVolumeEnabled = false;
  int _currentBoostMb = 0;

  /// Effective ReplayGain for the current track ('off' | 'track' | 'album').
  /// Pushed to the Rust engine per-source; folded into the just_audio volume
  /// on the system tier.
  ReplayGainAppliedState _replayGainState = ReplayGainAppliedState.neutral;

  final ValueNotifier<bool> extendedVolumeEnabledNotifier = ValueNotifier<bool>(
    false,
  );

  /// Lie-detector: set when a DAC that claimed hardware volume rejects
  /// writes or fails the GET_CUR health check.
  bool _hwVolumeFailed = false;
  int? _hardwareVolumeGeneration;

  /// The hardware generation whose active stream has already been checked
  /// against [_usbHardwareVolumeVerifiedLevel]. A generation bump while the
  /// stream is inactive (normal teardown/rebuild) stays pending until that
  /// same generation actually starts.
  int? _usbHardwareVolumeCheckedGeneration;

  /// Last DAC level this app wrote and verified. A hardware-generation change
  /// during normal teardown/rebuild is only unsafe when the new stream is
  /// active above this level (or its readback is unknown).
  double? _usbHardwareVolumeVerifiedLevel;
  String? _activeUsbDsdMode;
  String? _activeUsbDsdSongId;
  bool _switchingDsdForVolume = false;
  final ValueNotifier<VolumeTier> volumeTierNotifier = ValueNotifier(
    VolumeTier.system,
  );

  /// Shown by the app-level volume indicator after a phone volume key moves
  /// the DAC; there is no system panel to do it while the DAC owns the keys.
  final ValueNotifier<VolumeKeyFeedback?> volumeKeyFeedbackNotifier =
      ValueNotifier(null);

  // Timer to periodically save position
  Timer? _positionSaveTimer;

  // Periodic health-check for hardware volume verification
  Timer? _hwVolumeHealthTimer;

  /// How long a direct USB session stays paused before its isochronous stream
  /// is closed. The DAC stays claimed by the native idle lock throughout.
  @visibleForTesting
  static const Duration usbIdleReleaseDelay = Duration(seconds: 30);
  Timer? _usbIdleReleaseTimer;
  _UsbIdlePause? _usbIdlePause;
  _UsbIdlePause? _releasedUsbOutput;
  bool _closingIdleUsbOutput = false;
  bool _resumingIdleUsbOutput = false;

  bool get _usbIdleReleased =>
      _usingRustBackend && _rustEngine?.isOutputReleased == true;
  bool get _usbIdleSuspended => _closingIdleUsbOutput || _usbIdleReleased;

  // State Notifiers
  final ValueNotifier<Song?> currentSongNotifier = _MutableValueNotifier(null);
  final ValueNotifier<bool> isPlayingNotifier = ValueNotifier(false);
  final ValueNotifier<int> trackCompletionNotifier = ValueNotifier(0);
  final ValueNotifier<int> trackRestartNotifier = ValueNotifier(0);
  final ValueNotifier<Duration> positionNotifier = ValueNotifier(Duration.zero);
  final ValueNotifier<Duration> durationNotifier = ValueNotifier(Duration.zero);
  String? _relativeSeekSongId;
  Duration? _relativeSeekTarget;
  final ValueNotifier<Duration> bufferedPositionNotifier = ValueNotifier(
    Duration.zero,
  );

  /// True while a network-sourced song is being resolved for playback (HTTP
  /// stream attach or cache download). UI surfaces a loading indicator so the
  /// user sees that their tap was registered during the network round-trip.
  final ValueNotifier<bool> isNetworkLoadingNotifier = ValueNotifier(false);
  final ValueNotifier<String?> networkPlaybackErrorNotifier = ValueNotifier(
    null,
  );
  final ValueNotifier<PlaybackSourceAccessException?>
  playbackSourceErrorNotifier = ValueNotifier(null);
  // ponytail: monotonically increasing token; only the most-recent network
  // play request is allowed to clear the loading flag. Upgrade path: a per-
  // song Set<int> if multiple concurrent network loads ever need tracking.
  int _networkLoadingGen = 0;

  // ponytail: guards the engine's position write during interactive seek
  // (CD rotation). Local drag writes to positionNotifier stick; engine ticks
  // get re-enabled on endInteractiveSeek(). Upgrade path: per-source locks if
  // multiple interactive sources ever contend.
  bool _suppressPositionUpdatesFromEngine = false;
  void beginInteractiveSeek() => _suppressPositionUpdatesFromEngine = true;
  void endInteractiveSeek() => _suppressPositionUpdatesFromEngine = false;

  // Playback Mode State
  final ValueNotifier<ShuffleMode> shuffleModeNotifier = ValueNotifier(
    ShuffleMode.off,
  );
  ValueNotifier<bool> get isShuffleNotifier => _isShuffleCompat;
  late final ValueNotifier<bool> _isShuffleCompat = _ShuffleBoolNotifier(
    shuffleModeNotifier,
  );
  final ValueNotifier<LoopMode> loopModeNotifier = ValueNotifier(LoopMode.all);

  // A-B Repeat
  final ValueNotifier<Duration?> abRepeatANotifier = ValueNotifier(null);
  final ValueNotifier<Duration?> abRepeatBNotifier = ValueNotifier(null);

  // Playback Context
  PlaybackContext _playbackContext = PlaybackContext.unknown;
  PlaybackContext get playbackContext => _playbackContext;
  final ValueNotifier<PlaybackContext> playbackContextNotifier = ValueNotifier(
    PlaybackContext.unknown,
  );

  // Advance List Order
  AdvanceListOrder _advanceListOrder = AdvanceListOrder.alphabetical;
  AdvanceListOrder get advanceListOrder => _advanceListOrder;

  // Wrap-around queue: tapping a song mid-list queues preceding songs at the end.
  final ValueNotifier<bool> wrapAroundQueueNotifier = ValueNotifier(true);
  bool get wrapAroundQueue => wrapAroundQueueNotifier.value;

  final ValueNotifier<bool> autoplayOnQueueEndNotifier = ValueNotifier(true);

  // Category shuffle tracking
  final Set<String> _playedCategoryIds = {};

  // Playback Speed
  final ValueNotifier<double> playbackSpeedNotifier = ValueNotifier(1.0);
  final ValueNotifier<double> pitchSemitonesNotifier = ValueNotifier(0.0);

  // Queue State
  final ValueNotifier<List<Song>> queueNotifier = ValueNotifier(const []);
  final ValueNotifier<List<Song>> upNextNotifier = ValueNotifier(const []);
  final ValueNotifier<int> currentIndexNotifier = ValueNotifier(-1);
  int _nextQueueEntryId = 0;

  // Sleep Timer
  final ValueNotifier<Duration?> sleepTimerRemainingNotifier = ValueNotifier(
    null,
  );
  Timer? _sleepTimer;
  Timer? _sleepTimerCountdown;

  // Playlist Management
  final List<Song> _playlist = [];
  final List<Song> _originalPlaylist = []; // For shuffle restore
  final List<int?> _playlistQueueEntryIds = [];
  final List<_QueueEntry> _queuedEntries = [];
  final _carQueueIds = CarQueueIds();
  int _currentIndex = -1;
  bool _isRebuildingPlaylist =
      false; // Flag to prevent unwanted updates during rebuild
  // ignore: deprecated_member_use
  just_audio.ConcatenatingAudioSource? _audioSourceSequence;

  // Track previous position to detect repeat wrap-around for notification progress
  Duration _lastPosition = Duration.zero;

  // Track last notification update time to throttle updates
  DateTime _lastNotificationUpdate = DateTime.now();

  // Cache album color for notifications to avoid re-extracting on every update
  String? _lastNotificationColorSongId;
  int? _lastNotificationColor;

  final ValueNotifier<int> favoriteNotificationToggleNotifier = ValueNotifier(
    0,
  );

  final ValueNotifier<bool> playbackDesyncedNotifier = ValueNotifier(false);
  Song? _engineCurrentTrack;
  Timer? _desyncDetectionTimer;
  static const Duration _desyncThreshold = Duration(seconds: 3);

  List<Song> get queue =>
      List.unmodifiable(_queuedEntries.map((entry) => entry.song));
  int get currentIndex => _currentIndex;
  bool get isUsingRustBackend => usingRustBackendNotifier.value;
  List<Song> get upNext {
    if (_playlist.isEmpty) return const [];
    final startIndex = (_currentIndex + 1).clamp(0, _playlist.length);
    return List.unmodifiable(_playlist.sublist(startIndex));
  }

  /// For each entry of [upNext]: whether the user queued it (as opposed to it
  /// being the rest of the playing list). [upNext] holds queued songs at its
  /// head, so this is how the two are told apart.
  List<bool> get upNextIsQueued {
    if (_playlist.isEmpty) return const [];
    final startIndex = (_currentIndex + 1).clamp(0, _playlist.length);
    return List.unmodifiable([
      for (var i = startIndex; i < _playlist.length; i++)
        i < _playlistQueueEntryIds.length && _playlistQueueEntryIds[i] != null,
    ]);
  }

  /// [upNext] split into the user's queue and the rest of the list, as the car
  /// and the media session show it.
  CarUpcoming get upcoming => CarUpcoming.split(
    upNext: upNext,
    queued: upNextIsQueued,
    manualQueue: queue,
  );

  Map<String, Object?> carQueue(int limit) => carQueueMap(
    current: currentSongNotifier.value,
    upcoming: upcoming,
    limit: limit,
    ids: _carQueueIds,
    context: playbackContextNotifier.value,
    shuffle: isShuffleNotifier.value,
    loop: loopModeNotifier.value.sessionRepeat,
  );

  void _init() {
    // Initialize notification service with callbacks
    _notificationService.init(
      onTogglePlayPause: togglePlayPause,
      onPlay: resume,
      onPause: pause,
      onNext: next,
      onPrevious: previous,
      onStop: _stopPlayback,
      onSeek: seek,
      onToggleShuffle: toggleShuffle,
      onToggleLoop: toggleLoopMode,
      onToggleFavorite: _toggleFavoriteFromNotification,
      onDisconnectCast: () => unawaited(_castingService.disconnect()),
      onSetCastVolume: (volume) {
        final route = _captureVolumeRoute();
        if (route.casting) unawaited(_setVolumeOnRoute(volume, route));
      },
      onSetDacVolume: (volume, generation) =>
          setDacVolumeFromSession(volume, generation: generation),
      onAdjustDacVolume: (direction, generation, showFeedback) =>
          stepDacVolumeFromKey(
            direction,
            generation: generation,
            showFeedback: showFeedback,
          ),
    );
    _castingService.remoteVolumeNotifier.addListener(_onRemoteVolumeChanged);
    volumeTierNotifier.addListener(_syncDacVolumeKeys);
    currentVolumeNotifier.addListener(_syncDacVolumeKeys);
    _castingService.isActiveNotifier.addListener(_syncDacVolumeKeys);
    _sessionManager.initializedModeNotifier.addListener(_syncDacVolumeKeys);
    _sessionManager.selectedModeNotifier.addListener(() {
      unawaited(
        _refreshAudioOutputDiagnostics(
          reason: 'selected playback mode changed',
        ),
      );
    });
    _sessionManager.initializedModeNotifier.addListener(() {
      unawaited(
        _refreshAudioOutputDiagnostics(
          reason: 'initialized playback mode changed',
        ),
      );
    });
    AndroidAudioDeviceService.instance.deviceInfoNotifier.addListener(() {
      final info = AndroidAudioDeviceService.instance.deviceInfoNotifier.value;
      unawaited(_refreshAudioOutputDiagnostics(reason: 'audio route changed'));
      unawaited(_maybeApplyPhysicalOutputGuard(info));
    });
    _uac2Service.bitPerfectEnabledNotifier.addListener(
      _onBitPerfectPreferenceNotifierChanged,
    );
    _uac2Service.dapBitPerfectEnabledNotifier.addListener(
      _onBitPerfectPreferenceNotifierChanged,
    );
    _uac2Service.volumeOnlyEnabledNotifier.addListener(
      _onBitPerfectPreferenceNotifierChanged,
    );
    selectedPlaybackModeNotifier.addListener(_updateBitPerfectProcessingLocked);
    initializedPlaybackModeNotifier.addListener(
      _updateBitPerfectProcessingLocked,
    );
    _uac2Service.bitPerfectEnabledNotifier.addListener(
      _updateBitPerfectProcessingLocked,
    );
    _uac2Service.dapBitPerfectEnabledNotifier.addListener(
      _updateBitPerfectProcessingLocked,
    );
    _uac2Service.volumeOnlyEnabledNotifier.addListener(
      _updateBitPerfectProcessingLocked,
    );
    Uac2PreferencesService.tuning432HzNotifier.addListener(
      _on432HzTuningChanged,
    );
    _bitPerfectLockedListener = () {
      unawaited(reapplyEqualizer());
    };
    bitPerfectProcessingLockedNotifier.addListener(_bitPerfectLockedListener!);
    _updateBitPerfectProcessingLocked();
    _uac2Service.addStatusListener(_mirrorUsbVolumeFromUac2Status);
    _removeUsbVolumeStatusListener = () =>
        _uac2Service.removeStatusListener(_mirrorUsbVolumeFromUac2Status);
    _syncDacVolumeKeys(force: true);
    _notifyQueueChanged();
    unawaited(_loadGaplessPlaybackPreference());
    unawaited(_loadDuckOnInterruptionPreference());
    unawaited(_loadCrossfadePreferences());
    unawaited(_loadFloatingPlayerPreference());
    unawaited(_loadPriorityAnchorPreference());
    unawaited(_loadMotionArtPreference());
    _initBluetoothReconnectHandling();
    _initUsbDacDisconnectHandling();
    _initUsbDacAttachHandling();
    unawaited(_applyBluetoothCodecPrefs());
  }

  void _initBluetoothReconnectHandling() {
    _bluetoothDeviceEventSubscription = BluetoothService.instance.deviceEvents
        .listen((event) {
          final type = event['event'] as String?;
          if (type == 'disconnected') {
            if (isPlayingNotifier.value) {
              _bluetoothDisconnectedAt = DateTime.now();
            }
          } else if (type == 'connected') {
            unawaited(_applyBluetoothCodecPrefs());
            unawaited(_maybePauseOnBluetoothConnect());
          }
        });
  }

  void _initUsbDacDisconnectHandling() {
    _usbDacDetachSubscription = _uac2Service.deviceDetachedEvents.listen((
      name,
    ) {
      unawaited(_handleUsbDacDetached(name));
    });
  }

  void _cancelUsbReconnect() {
    _usbReconnectIntent = null;
    _lastActiveUsbPlayback = null;
    _usbReconnectBlocked = true;
    _usbPlaybackIntentRevision++;
    _cancelUsbIdleReleaseTimer();
    if (_activeUsbReconnect != null || _resumingIdleUsbOutput) {
      // Keep the native guard armed, but stop an in-flight file/HTTP probe
      // from handing audio to the engine after the user cancels the resume.
      unawaited(_uac2Service.setAndroidUsbReconnectTarget(null, cancel: true));
    }
  }

  _UsbReconnectIntent? _rememberDirectUsbPlayback() {
    if (_usbReconnectBlocked) return null;
    _captureActiveDirectUsbPlayback();
    final previous = _lastActiveUsbPlayback;
    if (_usbReconnectIntent == null &&
        _sessionManager.initializedMode == AudioEngineType.usbDacExperimental &&
        previous != null &&
        previous.songId == currentSongNotifier.value?.id) {
      _usbReconnectIntent = previous;
    }
    return _usbReconnectIntent;
  }

  void _captureActiveDirectUsbPlayback() {
    if (_usbReconnectBlocked ||
        !isPlayingNotifier.value ||
        _sessionManager.initializedMode != AudioEngineType.usbDacExperimental) {
      return;
    }
    final song = currentSongNotifier.value;
    final status = _uac2Service.currentDeviceStatus;
    if (song != null && status?.directUsbRegistered == true) {
      _lastActiveUsbPlayback = _UsbReconnectIntent(
        songId: song.id,
        device: status!.device,
        position: positionNotifier.value,
      );
    }
  }

  Future<void> _handleUsbDacDetached(String? name) {
    final status = _uac2Service.currentDeviceStatus;
    final activeName =
        _activeUsbReconnect?.device.deviceName ??
        (status?.directUsbRegistered == true
            ? status!.device.deviceName
            : null);
    final expectedName = activeName ?? _usbReconnectIntent?.device.deviceName;
    if (name != null &&
        expectedName != null &&
        name != expectedName &&
        // A candidate can detach while its USB permission prompt is open.
        _usbAttachEngage == null &&
        !_midStreamUsbFallbackActive) {
      return Future<void>.value();
    }
    final wasDirect =
        _sessionManager.initializedMode == AudioEngineType.usbDacExperimental;
    final intent = _rememberDirectUsbPlayback();
    final generation = ++_usbConnectionGeneration;
    _cancelUsbIdleReleaseTimer();
    _detachedDacVolumeGeneration = status?.hardwareVolumeGeneration;
    _syncDacVolumeKeys();
    if (_activeUsbReconnect != null || _resumingIdleUsbOutput) {
      unawaited(_uac2Service.setAndroidUsbReconnectTarget(null, cancel: true));
    }
    _usbAttachEngage = null;
    _usbDacVolumeRestore.reset();
    _usbHardwareVolumeReadyFor = null;
    _usbHardwareVolumeVerifiedLevel = null;
    _hardwareVolumeGeneration = null;
    _usbHardwareVolumeCheckedGeneration = null;
    _usbSoftwareVolumeUsed = false;
    usbVolumeSafetyBlockedNotifier.value = false;
    return _enqueuePlaybackRequest(() async {
      final pauseOnDisconnect = await _appPreferencesService
          .getPauseOnUsbDacDisconnect();
      if (wasDirect || pauseOnDisconnect) {
        await _pauseInternal(preserveUsbResumeIntent: true);
      }
      if (!wasDirect && intent == null) return;
      if (_sessionManager.initializedMode ==
          AudioEngineType.usbDacExperimental) {
        await _tearDownDirectUsbForRecovery(reason: 'USB DAC detached');
      }
      // Continuing on Android is only allowed for a real removal and an
      // explicit opt-out of Pause on detach, never for a failed reconnect.
      if (!pauseOnDisconnect &&
          intent != null &&
          _usbReconnectIsCurrent(intent, generation) &&
          (await _uac2Service.listDevices(refresh: true)).isEmpty &&
          _usbReconnectIsCurrent(intent, generation)) {
        await _resumeInternal(
          requestedMode: AudioEngineType.normalAndroid,
          retainedPosition: intent.position,
          canStart: () => _usbReconnectIsCurrent(intent, generation),
        );
      }
    });
  }

  void _initUsbDacAttachHandling() {
    _usbDacAttachSubscription = _uac2Service.deviceAttachedEvents.listen((_) {
      unawaited(_handleUsbDacAttached());
    });
  }

  Future<void> _handleUsbDacAttached() {
    // Permission grants can repeat the attach event. Share the queued handoff
    // instead of starting a second engine switch alongside the first one.
    final pending = _usbAttachEngage;
    if (pending != null) return pending;
    final generation = _usbConnectionGeneration;
    final engage = _enqueuePlaybackRequest(() async {
      if (generation != _usbConnectionGeneration) return;
      final pauseOnConnect = await _appPreferencesService
          .getPauseOnUsbDacConnect();
      if (generation != _usbConnectionGeneration) return;
      if (pauseOnConnect) {
        await _pauseInternal();
        return;
      }
      final intent = _usbReconnectIntent;
      if (intent != null) await _tryResumeDirectUsb(intent, generation);
    });
    _usbAttachEngage = engage;
    unawaited(
      engage.whenComplete(() {
        if (identical(_usbAttachEngage, engage)) _usbAttachEngage = null;
      }),
    );
    return engage;
  }

  bool _usbReconnectIsCurrent(_UsbReconnectIntent intent, int generation) =>
      identical(_usbReconnectIntent, intent) &&
      generation == _usbConnectionGeneration &&
      currentSongNotifier.value?.id == intent.songId;

  Future<void> _tearDownDirectUsbForRecovery({required String reason}) async {
    // Dispose the engine first so Android does not release its interfaces
    // while Rust is still draining transfers.
    await _sessionManager.switchMode(
      AudioEngineType.normalAndroid,
      reason: reason,
    );
    await _uac2Service.releaseAndroidDirectUsbRuntime();
  }

  /// Only a direct stream on the previously playing DAC can satisfy a
  /// queued reconnect. No engine retry here may start a managed route.
  Future<bool> _tryResumeDirectUsb(
    _UsbReconnectIntent intent,
    int generation,
  ) async {
    // Both Direct USB modes (DSP and bit-perfect) can resume the same DAC.
    bool isCurrent() => _usbReconnectIsCurrent(intent, generation);
    if (!isCurrent()) return false;
    var triedToPrepare = false;
    var started = false;
    try {
      final old = intent.device;
      final key =
          '${old.vendorId}:${old.productId}:${old.serial ?? old.deviceName}';
      if (await _preferencesService.getAudioEnginePreference() !=
              AudioEnginePreference.isochronousUsb ||
          !await _preferencesService.getAutoEngageUsbDacEnabled() ||
          (await _preferencesService.getDeclinedUsbDevices()).contains(key) ||
          !isCurrent()) {
        return false;
      }
      final device = await _uac2Service.findAndroidUsbReconnectDevice(
        old,
        isCurrent: isCurrent,
      );
      if (device == null ||
          !Uac2Service.sameUsbReconnectDevice(old, device) ||
          !isCurrent()) {
        return false;
      }
      final reconnect = (device: device, isCurrent: isCurrent);
      _activeUsbReconnect = reconnect;
      triedToPrepare = true;
      started = await _resumeInternal(
        reconnect: reconnect,
        retainedPosition: intent.position,
      );
      if (!started) return false;
      if (identical(_usbReconnectIntent, intent)) _usbReconnectIntent = null;
      _debugLog('[USB] Direct playback recovered on the same DAC');
      return true;
    } catch (error) {
      _debugLog('[USB] Direct reconnect held playback: $error');
      return false;
    } finally {
      _activeUsbReconnect = null;
      if (triedToPrepare && !started) {
        // A failed attempt can have claimed the DAC before engine startup.
        // Do not leave that claim around, or replay on an Android fallback.
        if (_usbReconnectIsCurrent(intent, generation)) {
          _usbReconnectIntent = null;
        }
        await _pauseInternal(preserveUsbResumeIntent: true);
        await _tearDownDirectUsbForRecovery(
          reason: 'direct USB reconnect failed',
        );
      }
    }
  }

  @visibleForTesting
  Future<void> handleUsbDacAttachedForTesting() => _handleUsbDacAttached();

  @visibleForTesting
  Future<void> handleUsbDacDetachedForTesting([String? name]) =>
      _handleUsbDacDetached(name);

  /// Push the user's codec preference to the active A2DP device when codec
  /// control is enabled. Best-effort: the hidden API no-ops on apps not
  /// signed with the platform key, so the post-set verify loop in
  /// [BluetoothService.setCodecConfig] logs the real outcome.
  Future<void> _applyBluetoothCodecPrefs() async {
    final enabled = await _appPreferencesService.getBtEnableCodecControl();
    if (!enabled) return;
    final codecType = await _appPreferencesService.getBtPreferredCodec();
    if (codecType < 0) return; // automatic; nothing to force
    final devices = await BluetoothService.instance.getConnectedDevices();
    final preferred = await _appPreferencesService
        .getPreferredBluetoothDevice();
    final target = devices.isEmpty
        ? null
        : (preferred.isNotEmpty
                  ? devices.where((d) => d.address == preferred).firstOrNull
                  : null) ??
              devices.where((d) => d.isA2dp).firstOrNull ??
              devices.first;
    if (target == null) return;
    final sampleRate = await _appPreferencesService.getBtSampleRate();
    final bits = codecType == BluetoothCodecType.ldac
        ? await _appPreferencesService.getBtLdacBitsPerSample()
        : 0;
    final ldacBitrate = codecType == BluetoothCodecType.ldac
        ? BtLdacBitrate.fromName(
            await _appPreferencesService.getBtLdacBitrate(),
          ).kbps
        : 0;
    _debugLog(
      '[Bluetooth] Applying codec ${BluetoothCodecType.label(codecType)} '
      '(sr=$sampleRate bits=$bits ldacKbps=$ldacBitrate) to ${target.name}',
    );
    await BluetoothService.instance.setCodecConfig(
      address: target.address,
      codecType: codecType,
      sampleRate: sampleRate,
      bitsPerSample: bits,
      ldacBitrate: ldacBitrate,
    );
  }

  Future<void> _maybeResumeOnBluetoothReconnect() async {
    final disconnectTime = _bluetoothDisconnectedAt;
    if (disconnectTime == null) return;
    _bluetoothDisconnectedAt = null;
    final resumeEnabled = await _appPreferencesService
        .getResumeOnBluetoothReconnect();
    if (!resumeEnabled) return;
    if (DateTime.now().difference(disconnectTime) > _bluetoothReconnectWindow) {
      return;
    }
    if (currentSongNotifier.value == null || isPlayingNotifier.value) return;
    _debugLog(
      '[Bluetooth] Reconnected within ${_bluetoothReconnectWindow.inSeconds}s; '
      'resuming playback',
    );
    unawaited(resume());
  }

  // On Bluetooth connect: pause if opted in (overrides resume-on-reconnect);
  // otherwise fall back to the resume-on-reconnect behaviour.
  Future<void> _maybePauseOnBluetoothConnect() async {
    final pauseOnConnect = await _appPreferencesService
        .getPauseOnBluetoothConnect();
    if (pauseOnConnect && isPlayingNotifier.value) {
      _bluetoothDisconnectedAt = null;
      _debugLog('[Bluetooth] Connected; pausing due to pause-on-connect pref');
      pause();
      return;
    }
    _maybeResumeOnBluetoothReconnect();
  }

  Future<void> _loadCrossfadePreferences() async {
    final enabled = await _appPreferencesService.getCrossfadeEnabled();
    final duration = await _appPreferencesService.getCrossfadeDurationSecs();
    _crossfadeCurveIndex = await _appPreferencesService
        .getCrossfadeCurveIndex();
    _rustAudioService.crossfadeEnabledNotifier.value = enabled;
    _rustAudioService.crossfadeDurationNotifier.value = duration;
  }

  /// When the DAC/route reports a new volume level, keep [_currentVolume]
  /// aligned and propagate to the Rust engine.
  ///
  /// - **Hardware mode** (bit-perfect + DAC knob): mirrors the DAC level so
  ///   reconciliation keeps the engine pinned at 1.0.
  /// - **Software mode** (no hardware volume on DAC): the UAC2 status volume
  ///   comes from Android's STREAM_MUSIC level, which is unrelated to the
  ///   isochronous USB path.  We must NOT overwrite [_currentVolume] from it.
  ///   Instead, we only re-push the existing [_currentVolume] to the engine
  ///   to keep it in sync after status refreshes.
  void _mirrorUsbVolumeFromUac2Status(Uac2DeviceStatus? status) {
    _syncDacVolumeKeys();
    if (_usbIdleSuspended) return;
    _syncUsbIdleReleaseTimer();
    if (status == null) {
      _hwVolumeFailed = false;
      _hardwareVolumeGeneration = null;
      _usbHardwareVolumeCheckedGeneration = null;
      _usbHardwareVolumeVerifiedLevel = null;
      _usbDacVolumeRestore.reset();
      _usbHardwareVolumeReadyFor = null;
      _usbSoftwareVolumeUsed = false;
      usbVolumeSafetyBlockedNotifier.value = false;
      _activeUsbDsdMode = null;
      _activeUsbDsdSongId = null;
      unawaited(_reconcileVolumeForTier(_determineCurrentTier()));
      return;
    }
    if (!_isDirectUsbPath) return;
    if (status.volumeMode == Uac2VolumeMode.hardware &&
        isHardwareVolumeAuthority &&
        _sameUsbVolumeDevice(_usbHardwareVolumeReadyFor, status.device)) {
      final v = status.volume;
      if (v != null && v.isFinite) {
        _currentVolume = v.clamp(0.0, 1.0);
      }
    }
    // Missing native controls still require a policy update: passthrough is
    // fixed, while a DSP path may use the engine's own software gain.
    unawaited(_reconcileVolumeForTier(_determineCurrentTier()));
  }

  void _onBitPerfectPreferenceNotifierChanged() {
    unawaited(_handleBitPerfectPreferenceChanged());
  }

  Future<void> _handleBitPerfectPreferenceChanged() async {
    await _waitForPhysicalOutputVolumeGuard();
    // When USB DAC bit-perfect is turned off, also turn off DAP bit-perfect
    // so the DAC receives non-bit-perfect data.
    if (!_uac2Service.isBitPerfectEnabledSync &&
        _uac2Service.isDapBitPerfectEnabledSync) {
      await setDapBitPerfectEnabled(false);
      return; // setDapBitPerfectEnabled will re-trigger this listener
    }

    // When both bit-perfect options are off on a DAP, force the engine
    // to Rust via Oboe so volume and DSP work correctly on the shared path.
    if (Platform.isAndroid &&
        audioOutputDiagnosticsNotifier.value?.detectedDap == true &&
        !_uac2Service.isBitPerfectEnabledSync &&
        !_uac2Service.isDapBitPerfectEnabledSync) {
      final pref = await _preferencesService.getAudioEnginePreference();
      if (pref == AudioEnginePreference.exoPlayer) {
        await _preferencesService.setAudioEnginePreference(
          AudioEnginePreference.rustOboe,
        );
      }
    }

    if (_usingRustBackend && _rustAudioService.isInitialized) {
      await _applyProcessingPreferenceSafely();
    } else {
      final player = _justAudioPlayer;
      if (player != null) {
        await _setAndroidPlayerVolume(_currentVolume);
        await player.setSpeed(playbackSpeedNotifier.value);
      }
    }

    await syncAudioRouteSelection(reason: 'bit-perfect preference changed');
    await reapplyEqualizer();
    await _refreshAudioOutputDiagnostics(
      reason: 'bit-perfect preference changed',
    );
  }

  Future<void> _loadGaplessPlaybackPreference() async {
    final enabled = await _preferencesService.getGaplessPlaybackEnabled();
    gaplessPlaybackEnabledNotifier.value = enabled;
  }

  Future<void> _loadDuckOnInterruptionPreference() async {
    final enabled = await _preferencesService.getDuckOnInterruption();
    duckOnInterruptionNotifier.value = enabled;
  }

  Future<void> setGaplessPlaybackEnabled(bool enabled) async {
    gaplessPlaybackEnabledNotifier.value = enabled;
    await _preferencesService.setGaplessPlaybackEnabled(enabled);
  }

  Future<void> setDuckOnInterruption(bool enabled) async {
    duckOnInterruptionNotifier.value = enabled;
    await _preferencesService.setDuckOnInterruption(enabled);
    if (Platform.isAndroid && _audioSessionConfigured) {
      await _applyAndroidAudioSessionConfig();
    }
  }

  /// Push the current crossfade preferences to the Rust engine.
  ///
  /// Called by the settings UI after persisting the new values. The actual
  /// engine command is routed through [_applyRustPlaybackProcessingPolicy],
  /// which suppresses crossfade in bit-perfect mode and under 432 Hz tuning.
  Future<void> applyCrossfadeSettings({
    required bool enabled,
    required double durationSecs,
  }) async {
    final wasEnabled = _rustAudioService.crossfadeEnabledNotifier.value;
    _rustAudioService.crossfadeEnabledNotifier.value = enabled;
    _rustAudioService.crossfadeDurationNotifier.value = durationSecs;
    _crossfadeCurveIndex = await _appPreferencesService
        .getCrossfadeCurveIndex();

    if (_usingRustBackend) {
      if (!await _applyProcessingPreferenceSafely()) return;
      // Only (re)queue the next track when crossfade transitions to on.
      // Re-queueing on every duration-slider drag spawns redundant decoders
      // and can race the engine's source provider.
      if (!wasEnabled &&
          enabled &&
          _isCrossfadeActive &&
          currentSongNotifier.value != null &&
          isPlayingNotifier.value) {
        try {
          await _queueNextTrackForGapless();
        } catch (e) {
          _debugLog('[crossfade] re-queue on enable failed: $e');
        }
      }
      return;
    }

    // A Rust output failure can select the Standard engine for the rest of the
    // session. Turning crossfade off is an explicit opportunity to retry the
    // preferred Rust/Oboe route, without retrying unrelated USB/BT fallbacks.
    if (wasEnabled &&
        !enabled &&
        _sessionManager.fallbackRequestedMode == AudioEngineType.rustOboe) {
      await _restoreRustOboeAfterCrossfadeDisabled();
      return;
    }

    // just_audio (standard) engine: crossfade runs in-engine, but a track loaded
    // while crossfade was off used a ConcatenatingAudioSource (hard cut). On the
    // on-transition, reload the current track as a single source at the same
    // position so the engine can intercept the tail and crossfade.
    if (currentEngineType == AudioEngineType.normalAndroid &&
        !wasEnabled &&
        enabled &&
        currentSongNotifier.value != null &&
        isPlayingNotifier.value) {
      final song = currentSongNotifier.value!;
      final position = positionNotifier.value;
      try {
        await _runWithSuppressedSequenceStateUpdates(() async {
          await _playbackManager.load(song);
          if (position > Duration.zero) {
            await _playbackManager.seek(position);
          }
          await _playbackManager.play();
        });
      } catch (e) {
        _debugLog('[crossfade] reload on enable failed: $e');
      }
    }
  }

  Future<void> _restoreRustOboeAfterCrossfadeDisabled() {
    return _enqueuePlaybackRequest(() async {
      if (_usingRustBackend ||
          _sessionManager.fallbackRequestedMode != AudioEngineType.rustOboe ||
          _sessionManager.selectedMode != AudioEngineType.normalAndroid) {
        return;
      }

      // Re-resolve the actual route: Bluetooth without the Rust output mode,
      // bit-perfect, or a user selection of Standard must not be overridden.
      final preferred = await _sessionManager.resolvePreferredMode(
        refresh: true,
      );
      if (preferred != AudioEngineType.rustOboe) return;
      await _sessionManager.syncRouteSelection(
        reason: 'crossfade disabled after Rust engine fallback',
      );
      if (_sessionManager.selectedMode != AudioEngineType.rustOboe) return;

      final song = currentSongNotifier.value;
      if (song == null || !isPlayingNotifier.value) return;
      final position = positionNotifier.value;
      _debugLog(
        '[Engine] Retrying preferred Rust/Oboe engine after crossfade disabled',
      );
      try {
        await _resumeInternal();
        _deadRustEngineRecoveryTimestamps.clear();
      } catch (e) {
        _debugLog('[Engine] Rust/Oboe restore failed: $e');
        await _sessionManager.recordFallback(
          requestedMode: AudioEngineType.rustOboe,
          fallbackMode: AudioEngineType.normalAndroid,
          reason: 'Rust/Oboe retry after crossfade disabled failed: $e',
        );
        await _sessionManager.switchMode(
          AudioEngineType.normalAndroid,
          initializeNewEngine: true,
          reason: 'Rust/Oboe retry failed',
        );
        await _prepareImmediatePlaybackAsset(song);
        await _runWithSuppressedSequenceStateUpdates(() async {
          await _playbackManager.playTrack(song, initialPosition: position);
        });
        await _refreshAudioOutputDiagnostics(
          reason: 'Rust/Oboe restore failed; Standard engine resumed',
          activeSong: song,
        );
      }
    });
  }

  /// Push the current crossfeed preference to the Rust engine.
  ///
  /// BS2B crossfeed is purely a Rust-engine DSP effect — just_audio has no
  /// equivalent. The preference is persisted first by the settings UI; the
  /// engine command is routed through [_applyRustPlaybackProcessingPolicy],
  /// which suppresses it in bit-perfect mode and under 432 Hz tuning.
  Future<void> applyCrossfeedSettings() async {
    if (_usingRustBackend) {
      await _applyProcessingPreferenceSafely();
    }
  }

  Future<void> _loadFloatingPlayerPreference() async {
    final enabled = await _appPreferencesService.getFloatingPlayerEnabled();
    if (enabled) {
      await _activateFloatingPlayer();
    }
  }

  /// Activates the floating overlay. Returns `true` if the overlay could be
  /// shown (Android + overlay permission granted), `false` if permission is
  /// still required — in which case [requestFloatingPlayerPermission] should
  /// be called first.
  Future<bool> setFloatingPlayerEnabled(bool enabled) async {
    if (enabled) {
      return _activateFloatingPlayer();
    }
    await _deactivateFloatingPlayer();
    return true;
  }

  Future<bool> requestFloatingPlayerPermission() async {
    return _floatingPlayerService.requestPermission();
  }

  Future<bool> canShowFloatingPlayer() async {
    if (!Platform.isAndroid) return false;
    return _floatingPlayerService.canDrawOverlays();
  }

  Future<bool> _activateFloatingPlayer() async {
    if (!Platform.isAndroid) return false;
    final canDraw = await _floatingPlayerService.canDrawOverlays();
    if (!canDraw) return false;
    _floatingPlayerActive = true;
    await _showFloatingPlayerOverlay();
    return true;
  }

  Future<void> _deactivateFloatingPlayer() async {
    _floatingPlayerActive = false;
    await _floatingPlayerService.hide();
  }

  Future<void> _showFloatingPlayerOverlay() async {
    if (!Platform.isAndroid) return;
    if (!_floatingPlayerActive) return;
    if (_appInForeground) return;
    final song = currentSongNotifier.value;
    if (song == null) return;
    await _floatingPlayerService.show(
      song: song,
      isPlaying: isPlayingNotifier.value,
      duration: durationNotifier.value,
      position: positionNotifier.value,
    );
  }

  /// Updates the notification progress cadence for adaptive battery saver.
  /// Audio engine timers and audio output are not affected.
  void setBatterySaverActive(bool value) {
    _batterySaverActive = value;
  }

  Future<void> onAppPaused() async {
    if (!Platform.isAndroid) return;
    _appInForeground = false;
    _rustAudioService.setAppVisible(false);
    final enabled = await _appPreferencesService.getFloatingPlayerEnabled();
    if (!enabled) return;
    await _activateFloatingPlayer();
  }

  Future<void> onAppResumed() async {
    _appInForeground = true;
    _rustAudioService.setAppVisible(true);
    if (_floatingPlayerActive) {
      await _deactivateFloatingPlayer();
    }
    await _appRouterService.refresh();
    if (_reservedAudioOutput == null) {
      unawaited(_restoreBitPerfectEngineAfterForeground());
    }
  }

  /// One UI suspends userspace USB transfers while the app is backgrounded,
  /// which makes direct USB fake-fail ("USB DAC disconnected") and fall back
  /// to ExoPlayer. Re-attach the bit-perfect engine once we're back.
  Future<void> _restoreBitPerfectEngineAfterForeground() async {
    if (!Platform.isAndroid ||
        !isPlayingNotifier.value ||
        currentEngineType != AudioEngineType.normalAndroid) {
      return;
    }
    try {
      await _sessionManager.syncRouteSelection(reason: 'app resumed');
      if (_sessionManager.selectedMode != AudioEngineType.usbDacExperimental ||
          currentEngineType == AudioEngineType.usbDacExperimental) {
        return;
      }
      if (currentSongNotifier.value == null) return;
      _debugLog(
        '[Engine] Foreground: restoring ${AudioEngineType.usbDacExperimental.logLabel}',
      );
      await _enqueuePlaybackRequest(() async {
        if (!isPlayingNotifier.value ||
            currentEngineType == AudioEngineType.usbDacExperimental) {
          return;
        }
        try {
          await _resumeInternal();
        } catch (e) {
          final recovered = await _handleDirectUsbStartupRefusal(
            e,
            song: currentSongNotifier.value,
            initialPosition: positionNotifier.value,
          );
          if (!recovered) rethrow;
        }
      });
    } catch (e) {
      _debugLog('[Engine] Foreground bit-perfect restore failed: $e');
    }
  }

  bool get _isGaplessActive =>
      _usingRustBackend &&
      gaplessPlaybackEnabledNotifier.value &&
      !isBitPerfectProcessingLocked &&
      loopModeNotifier.value != LoopMode.one;

  bool get _isCrossfadeActive =>
      _usingRustBackend &&
      _rustAudioService.crossfadeEnabledNotifier.value &&
      !isBitPerfectProcessingLocked &&
      loopModeNotifier.value != LoopMode.one;

  bool get _shouldQueueNextTrack =>
      _usingRustBackend &&
      !_usbIdleSuspended &&
      !isBitPerfectProcessingLocked &&
      (_isGaplessActive || _isCrossfadeActive);

  void _notifyQueueChanged() {
    _carQueueIds.invalidate();
    queueNotifier.value = List.unmodifiable(
      _queuedEntries.map((entry) => entry.song),
    );
  }

  void _notifyUpNextChanged() {
    _carQueueIds.invalidate();
    upNextNotifier.value = upNext;
  }

  void _debounceQueueChanged() {
    _queueDebounceTimer?.cancel();
    _queueDebounceTimer = Timer(_queueDebounce, () {
      _notifyQueueChanged();
      if (_playlist.isNotEmpty && !_usingRustBackend) {
        unawaited(_rebuildPlaylist());
      }
    });
  }

  void _setCurrentIndex(int newIndex) {
    if (_currentIndex == newIndex) return;
    _currentIndex = newIndex;
    currentIndexNotifier.value = newIndex;
    _prefetchedNextSongId = null;
    _notifyUpNextChanged();
  }

  void _replacePlaybackContext(List<Song> songs) {
    _audioSourceSequence = null;
    _playlist
      ..clear()
      ..addAll(songs);
    _originalPlaylist
      ..clear()
      ..addAll(songs);
    _playlistQueueEntryIds
      ..clear()
      ..addAll(List<int?>.filled(songs.length, null));
    _queuedEntries.clear();
    _notifyQueueChanged();
    _notifyUpNextChanged();
  }

  List<String> _playlistNonQueueIds() {
    final ids = <String>[];
    for (var i = 0; i < _playlist.length; i++) {
      if (_playlistQueueEntryIds[i] == null) {
        ids.add(_playlist[i].id);
      }
    }
    return ids;
  }

  void syncAlbumArtPaths({
    required Iterable<String> filePaths,
    required String? albumArtPath,
    Set<String?>? previousPaths,
  }) {
    final targetPaths = filePaths.where((path) => path.isNotEmpty).toSet();
    if (targetPaths.isEmpty) {
      return;
    }

    Song syncSong(Song song) {
      final path = song.filePath;
      if (path == null || !targetPaths.contains(path)) {
        return song;
      }
      if (song.albumArt == albumArtPath ||
          (previousPaths != null && !previousPaths.contains(song.albumArt))) {
        return song;
      }
      return _copySongWithAlbumArt(song, albumArtPath);
    }

    _syncArtwork(syncSong);
  }

  /// Refresh only paths that changed during the cache namespace migration.
  void syncMigratedAlbumArtPaths(Map<String, String> replacements) {
    if (replacements.isEmpty) return;
    _syncArtwork((song) {
      final path = replacements[song.albumArt];
      return path == null ? song : _copySongWithAlbumArt(song, path);
    });
  }

  void _syncArtwork(Song Function(Song) syncSong) {
    var queueChanged = false;

    for (var i = 0; i < _playlist.length; i++) {
      final updated = syncSong(_playlist[i]);
      if (!identical(updated, _playlist[i])) {
        _playlist[i] = updated;
      }
    }

    for (var i = 0; i < _originalPlaylist.length; i++) {
      final updated = syncSong(_originalPlaylist[i]);
      if (!identical(updated, _originalPlaylist[i])) {
        _originalPlaylist[i] = updated;
      }
    }

    for (var i = 0; i < _queuedEntries.length; i++) {
      final entry = _queuedEntries[i];
      final updatedSong = syncSong(entry.song);
      if (!identical(updatedSong, entry.song)) {
        _queuedEntries[i] = _QueueEntry(id: entry.id, song: updatedSong);
        queueChanged = true;
      }
    }

    var currentSongUpdated = false;
    final currentSong = currentSongNotifier.value;
    if (currentSong != null) {
      final updatedCurrentSong = syncSong(currentSong);
      if (!identical(updatedCurrentSong, currentSong)) {
        currentSongNotifier.value = updatedCurrentSong;
        currentSongUpdated = true;
      }
    }

    if (queueChanged) {
      _notifyQueueChanged();
    }

    if (currentSongUpdated) {
      _updateNotificationState();
    }
  }

  Song _copySongWithAlbumArt(Song song, String? albumArtPath) {
    return Song(
      id: song.id,
      title: song.title,
      artist: song.artist,
      nativeArtists: song.nativeArtists,
      albumArt: albumArtPath,
      duration: song.duration,
      fileType: song.fileType,
      resolution: song.resolution,
      sampleRate: song.sampleRate,
      bitDepth: song.bitDepth,
      replaygainTrackGain: song.replaygainTrackGain,
      replaygainTrackPeak: song.replaygainTrackPeak,
      replaygainAlbumGain: song.replaygainAlbumGain,
      replaygainAlbumPeak: song.replaygainAlbumPeak,
      startOffsetMs: song.startOffsetMs,
      endOffsetMs: song.endOffsetMs,
      ripper: song.ripper,
      readMode: song.readMode,
      accurateRip: song.accurateRip,
      testCrc: song.testCrc,
      copyCrc: song.copyCrc,
      album: song.album,
      albumArtist: song.albumArtist,
      trackNumber: song.trackNumber,
      discNumber: song.discNumber,
      year: song.year,
      genre: song.genre,
      filePath: song.filePath,
      folderUri: song.folderUri,
      relativeFolderPath: song.relativeFolderPath,
      dateAdded: song.dateAdded,
      isExternal: song.isExternal,
      sourcePackage: song.sourcePackage,
      sourceType: song.sourceType,
      remoteId: song.remoteId,
      remoteServerId: song.remoteServerId,
    );
  }

  /// Immediately reflects edited metadata in the in-memory playback state so
  /// the UI (mini/full player, notification, queue) updates without waiting
  /// for a DB watch tick or a track change.
  ///
  /// Fields with `null` mean “unchanged” (mirrors `SongRepository.updateSongMetadata`
  /// and `MetadataEditorService` semantics). Only `filePath`-matched songs are patched.
  void syncSongMetadata({
    required String filePath,
    String? title,
    String? artist,
    String? album,
    String? albumArtist,
    String? genre,
    int? year,
    int? trackNumber,
    int? discNumber,
  }) {
    if (filePath.isEmpty) return;
    final hasChange =
        title != null ||
        artist != null ||
        album != null ||
        albumArtist != null ||
        genre != null ||
        year != null ||
        trackNumber != null ||
        discNumber != null;
    if (!hasChange) return;

    Song syncSong(Song song) {
      if (song.filePath != filePath) return song;
      // Detect if anything would actually change.
      final nextTitle = title ?? song.title;
      final nextArtist = artist ?? song.artist;
      final nextAlbum = album ?? song.album;
      final nextAlbumArtist = albumArtist ?? song.albumArtist;
      final nextGenre = genre ?? song.genre;
      final nextYear = year ?? song.year;
      final nextTrack = trackNumber ?? song.trackNumber;
      final nextDisc = discNumber ?? song.discNumber;
      if (nextTitle == song.title &&
          nextArtist == song.artist &&
          nextAlbum == song.album &&
          nextAlbumArtist == song.albumArtist &&
          nextGenre == song.genre &&
          nextYear == song.year &&
          nextTrack == song.trackNumber &&
          nextDisc == song.discNumber) {
        return song;
      }
      return Song(
        id: song.id,
        title: nextTitle,
        artist: nextArtist,
        nativeArtists: nextArtist == song.artist
            ? song.nativeArtists
            : const [],
        albumArt: song.albumArt,
        duration: song.duration,
        fileType: song.fileType,
        resolution: song.resolution,
        sampleRate: song.sampleRate,
        bitDepth: song.bitDepth,
        replaygainTrackGain: song.replaygainTrackGain,
        replaygainTrackPeak: song.replaygainTrackPeak,
        replaygainAlbumGain: song.replaygainAlbumGain,
        replaygainAlbumPeak: song.replaygainAlbumPeak,
        startOffsetMs: song.startOffsetMs,
        endOffsetMs: song.endOffsetMs,
        ripper: song.ripper,
        readMode: song.readMode,
        accurateRip: song.accurateRip,
        testCrc: song.testCrc,
        copyCrc: song.copyCrc,
        album: nextAlbum,
        albumArtist: nextAlbumArtist,
        trackNumber: nextTrack,
        discNumber: nextDisc,
        year: nextYear,
        genre: nextGenre,
        filePath: song.filePath,
        folderUri: song.folderUri,
        relativeFolderPath: song.relativeFolderPath,
        dateAdded: song.dateAdded,
        isExternal: song.isExternal,
        sourcePackage: song.sourcePackage,
        sourceType: song.sourceType,
        remoteId: song.remoteId,
        remoteServerId: song.remoteServerId,
      );
    }

    var queueChanged = false;

    for (var i = 0; i < _playlist.length; i++) {
      final updated = syncSong(_playlist[i]);
      if (!identical(updated, _playlist[i])) {
        _playlist[i] = updated;
      }
    }

    for (var i = 0; i < _originalPlaylist.length; i++) {
      final updated = syncSong(_originalPlaylist[i]);
      if (!identical(updated, _originalPlaylist[i])) {
        _originalPlaylist[i] = updated;
      }
    }

    for (var i = 0; i < _queuedEntries.length; i++) {
      final entry = _queuedEntries[i];
      final updatedSong = syncSong(entry.song);
      if (!identical(updatedSong, entry.song)) {
        _queuedEntries[i] = _QueueEntry(id: entry.id, song: updatedSong);
        queueChanged = true;
      }
    }

    var currentSongUpdated = false;
    final currentSong = currentSongNotifier.value;
    if (currentSong != null) {
      final updatedCurrentSong = syncSong(currentSong);
      if (!identical(updatedCurrentSong, currentSong)) {
        currentSongNotifier.value = updatedCurrentSong;
        currentSongUpdated = true;
      }
    }

    if (queueChanged) {
      _notifyQueueChanged();
    }
    _notifyUpNextChanged();

    if (currentSongUpdated) {
      _updateNotificationState();
    }
  }

  void _insertQueuedEntriesAfterCurrent() {
    if (_queuedEntries.isEmpty || _playlist.isEmpty) return;
    final insertIndex = (_currentIndex + 1).clamp(0, _playlist.length);
    for (var i = 0; i < _queuedEntries.length; i++) {
      final entry = _queuedEntries[i];
      _playlist.insert(insertIndex + i, entry.song);
      _playlistQueueEntryIds.insert(insertIndex + i, entry.id);
    }
    _notifyUpNextChanged();
  }

  void _consumeQueueEntryAt(int playlistIndex) {
    if (playlistIndex < 0 || playlistIndex >= _playlistQueueEntryIds.length) {
      return;
    }
    final queueEntryId = _playlistQueueEntryIds[playlistIndex];
    if (queueEntryId == null) return;
    _playlistQueueEntryIds[playlistIndex] = null;
    _queuedEntries.removeWhere((entry) => entry.id == queueEntryId);
    _notifyQueueChanged();
    _notifyUpNextChanged();
  }

  int _findPlaylistIndexForQueueEntry(int queueEntryId) {
    return _playlistQueueEntryIds.indexOf(queueEntryId);
  }

  Future<void> _removeQueueEntryById(int queueEntryId) async {
    final playlistIndex = _findPlaylistIndexForQueueEntry(queueEntryId);
    _queuedEntries.removeWhere((entry) => entry.id == queueEntryId);
    if (playlistIndex != -1) {
      _playlist.removeAt(playlistIndex);
      _playlistQueueEntryIds.removeAt(playlistIndex);
      if (playlistIndex < _currentIndex) {
        _setCurrentIndex(_currentIndex - 1);
      }
      _removeFromAudioSequence(playlistIndex);
    }
    _notifyQueueChanged();
    _notifyUpNextChanged();
    if (_usingRustBackend || _audioSourceSequence == null) {
      _debounceQueueChanged();
    }
  }

  /// Android: current audio session ID from just_audio (for Equalizer attachment).
  /// Null when not set or on non-Android platforms.
  int? get androidAudioSessionId => _justAudioPlayer?.androidAudioSessionId;
  Stream<PlaybackState> get playbackStateStream =>
      _playbackManager.playbackState;
  PlaybackState? get latestPlaybackState => _playbackManager.latestState;
  ValueNotifier<AudioEngineType> get selectedPlaybackModeNotifier =>
      _sessionManager.selectedModeNotifier;
  ValueNotifier<AudioEngineType?> get initializedPlaybackModeNotifier =>
      _sessionManager.initializedModeNotifier;
  AudioEngineType get currentEngineType =>
      _sessionManager.initializedMode ?? _sessionManager.selectedMode;
  bool get isBitPerfectModeEnabled =>
      _isBitPerfectModeEnabledFor(currentEngineType);

  bool _isBitPerfectModeEnabledFor(AudioEngineType mode) =>
      (mode == AudioEngineType.usbDacExperimental &&
          _uac2Service.isBitPerfectEnabledSync) ||
      (mode == AudioEngineType.dapInternalHighRes &&
          _uac2Service.isDapBitPerfectEnabledSync);
  bool _isVolumeOnlyModeEnabledFor(AudioEngineType mode) =>
      mode == AudioEngineType.usbDacExperimental &&
      !_isBitPerfectModeEnabledFor(mode) &&
      _uac2Service.isVolumeOnlyEnabledSync;
  bool get isBitPerfectProcessingLocked =>
      bitPerfectProcessingLockedNotifier.value;
  bool get isCurrentTrackDoP =>
      (Uac2PreferencesService.dsdOutputModeSync == DsdOutputMode.forceDop ||
          Uac2PreferencesService.dsdOutputModeSync == DsdOutputMode.native ||
          Uac2PreferencesService.dsdOutputModeSync == DsdOutputMode.auto) &&
      currentSongNotifier.value?.isDsd == true;

  void _updateBitPerfectProcessingLocked() {
    final mode = currentEngineType;
    final locked =
        _isBitPerfectModeEnabledFor(mode) ||
        _isVolumeOnlyModeEnabledFor(mode) ||
        Uac2PreferencesService.is432HzTuningEnabledSync;
    if (bitPerfectProcessingLockedNotifier.value != locked) {
      bitPerfectProcessingLockedNotifier.value = locked;
    }
    _updateMotionArtSuppression();
  }

  /// Motion art opens a second ExoPlayer/output stream. On direct bit-perfect
  /// paths (native DIRECT AudioTrack / ALSA direct) that can preempt the
  /// native stream, so suppress it unless the user explicitly opted in.
  void _updateMotionArtSuppression() {
    final suppressed =
        _appRouterService.blocksLocalPlayback ||
        shouldSuppressMotionArt(
          bitPerfectEnabled: isBitPerfectModeEnabled,
          engine: currentEngineType,
          allowDuringBitPerfect: _motionArtDuringBitPerfect,
        );
    if (motionArtSuppressedNotifier.value != suppressed) {
      motionArtSuppressedNotifier.value = suppressed;
    }
  }

  /// Listener for 432 Hz tuning changes. Crossfade is suppressed under tuning
  /// (the mix bypasses speed resampling), so re-applying the processing policy
  /// pushes the new crossfade state to the Rust engine immediately.
  void _on432HzTuningChanged() {
    _updateBitPerfectProcessingLocked();
    if (_usingRustBackend) {
      unawaited(_applyProcessingPreferenceSafely());
    }
  }

  Future<bool> _applyProcessingPreferenceSafely() async {
    try {
      await _applyRustPlaybackProcessingPolicy(currentEngineType);
      return true;
    } on UsbDacVolumeRestoreError catch (error) {
      // A preference listener must not turn a deliberate playback refusal into
      // an unhandled asynchronous error. The slider notice supplies recovery.
      _debugLog(
        '[VolFlow] Processing preference held for volume safety: $error',
      );
      return false;
    }
  }

  void _debugLog(String message) {
    devLog(message);
  }

  /// Initialize the audio engine.
  /// Sets up just_audio with gapless playback support.
  Future<void> initAudio() async {
    if (_audioInitialized) return;
    final inFlight = _audioInitInFlight;
    if (inFlight != null) {
      await inFlight;
      return;
    }

    final future = _initializeAudio();
    _audioInitInFlight = future;
    await future;
  }

  Future<void> prepareForAppLaunch() async {
    final inFlight = _appLaunchPreparationInFlight;
    if (inFlight != null) {
      await inFlight;
      return;
    }

    final future = _prepareForAppLaunchInternal();

    _appLaunchPreparationInFlight = future;
    try {
      await future;
    } finally {
      _appLaunchPreparationInFlight = null;
    }
  }

  Future<void> _prepareForAppLaunchInternal() async {
    await initAudio();
    if (_reservedAudioOutput != null) return;
    if (Platform.isAndroid && !_sessionManager.selectedMode.usesRustBackend) {
      await _ensureAndroidPlayer();
    }
    await reapplyEqualizer();
  }

  Future<void> setHiFiModeEnabled(bool enabled) async {
    await initAudio();
    await _sessionManager.setHiFiModeEnabled(enabled);
  }

  Future<void> setDapBitPerfectEnabled(bool enabled) async {
    await _preferencesService.setDapBitPerfectEnabled(enabled);
    _uac2Service.dapBitPerfectEnabledNotifier.value = enabled;
    rust_audio.audioSetDapBitPerfectEnabled(enabled: enabled);
    await _sessionManager.syncRouteSelection(
      reason: enabled
          ? 'Bit-perfect (DAP Internal) enabled'
          : 'Bit-perfect (DAP Internal) disabled',
    );
  }

  Future<void> setAudioEnginePreference(
    AudioEnginePreference preference,
  ) async {
    if (preference != AudioEnginePreference.isochronousUsb) {
      _cancelUsbReconnect();
    }
    await _preferencesService.setAudioEnginePreference(preference);
    await initAudio();
    await _sessionManager.syncRouteSelection(
      reason: 'audio engine preference changed',
    );
    if (Platform.isAndroid &&
        preference != AudioEnginePreference.isochronousUsb &&
        _uac2Service.currentDeviceStatus?.directUsbRegistered == true) {
      await _enqueuePlaybackRequest(() async {
        final nextMode = _sessionManager.selectedMode;
        if (nextMode == AudioEngineType.usbDacExperimental ||
            (_isDirectUsbPath && isPlayingNotifier.value)) {
          return;
        }
        if (_sessionManager.initializedMode ==
            AudioEngineType.usbDacExperimental) {
          await _sessionManager.switchMode(
            nextMode,
            reason: 'leaving direct USB',
          );
        }
        await _uac2Service.releaseAndroidDirectUsbRuntime();
      });
    }
  }

  String _usbDacPromptKey(Uac2DeviceInfo device) =>
      '${device.vendorId}:${device.productId}:${device.serial ?? device.deviceName}';

  Future<void> _rememberUsbDacOutputMode(UsbDacOutputMode mode) async {
    final device = _uac2Service.currentDeviceStatus?.device;
    if (device != null) {
      await _preferencesService.setUsbDacOutputMode(
        _usbDacPromptKey(device),
        mode,
      );
    } else {
      // Global changes made with no DAC attached must not be overridden by a
      // stale remembered mode the next time a device is plugged in.
      await _preferencesService.clearUsbDacOutputModes();
    }
  }

  /// Clear the remembered Direct USB mode for the active DAC (or all DACs when
  /// none is attached) when the user selects a non-Direct-USB engine.
  Future<void> clearRememberedUsbDacOutputMode() async {
    final device = _uac2Service.currentDeviceStatus?.device;
    if (device != null) {
      await _preferencesService.clearUsbDacOutputMode(_usbDacPromptKey(device));
    } else {
      await _preferencesService.clearUsbDacOutputModes();
    }
  }

  /// Apply a selected USB DAC output mode from the connection prompt/settings.
  Future<bool> applyUsbDacOutputMode(UsbDacOutputMode mode) async {
    await _rememberUsbDacOutputMode(mode);
    switch (mode) {
      case UsbDacOutputMode.androidShared:
        await _uac2Service.setBitPerfectEnabled(false);
        await _uac2Service.setVolumeOnlyEnabled(false);
        await setAudioEnginePreference(AudioEnginePreference.exoPlayer);
        return true;
      case UsbDacOutputMode.directUsbDsp:
        await setAudioEnginePreference(AudioEnginePreference.isochronousUsb);
        final applied = await _uac2Service.setBitPerfectEnabled(false);
        await _uac2Service.setVolumeOnlyEnabled(false);
        return applied;
      case UsbDacOutputMode.directUsbVolumeOnly:
        await setAudioEnginePreference(AudioEnginePreference.isochronousUsb);
        final applied = await _uac2Service.setBitPerfectEnabled(false);
        await _uac2Service.setVolumeOnlyEnabled(true);
        return applied;
      case UsbDacOutputMode.directUsbBitPerfect:
        return enableUsbDacBitPerfect();
    }
  }

  /// Apply USB bit-perfect without taking the DAC from a playing managed engine.
  Future<bool> enableUsbDacBitPerfect() async {
    await _rememberUsbDacOutputMode(UsbDacOutputMode.directUsbBitPerfect);
    await setAudioEnginePreference(AudioEnginePreference.isochronousUsb);
    await _uac2Service.setVolumeOnlyEnabled(false);
    var applied = false;
    await _enqueuePlaybackRequest(() async {
      final deferActivation =
          isPlayingNotifier.value &&
          currentEngineType != AudioEngineType.usbDacExperimental;
      applied = await _uac2Service.setBitPerfectEnabled(
        true,
        deferDeviceActivation: deferActivation,
      );
      if (!applied || deferActivation) return;
      try {
        await _restoreUsbDacVolumeBeforePlayback(
          AudioEngineType.usbDacExperimental,
        );
      } catch (error) {
        applied = false;
        _debugLog('[USB] DAC handoff failed: $error');
      }
    });
    return applied;
  }

  /// Re-resolves the desired engine/route. The newly selected engine attaches
  /// on the next playback request.
  Future<void> syncAudioRouteSelection({required String reason}) {
    return _sessionManager.syncRouteSelection(reason: reason);
  }

  /// Re-arms the direct USB engine after a startup fallback and, when a track
  /// is playing, re-attaches playback to the exclusive path.
  Future<bool> retryDirectUsbForCurrentDevice() async {
    if (!Platform.isAndroid) return false;
    await _sessionManager.retryExperimentalUsbForCurrentDevice();
    if (_sessionManager.selectedMode != AudioEngineType.usbDacExperimental) {
      return false;
    }
    final song = currentSongNotifier.value;
    if (song == null || !isPlayingNotifier.value) {
      await initAudio();
      return true;
    }
    await _enqueuePlaybackRequest(() async {
      try {
        await _resumeInternal();
      } catch (e) {
        await _handleDirectUsbStartupRefusal(
          e,
          song: song,
          initialPosition: positionNotifier.value,
        );
      }
    });
    return _sessionManager.selectedMode == AudioEngineType.usbDacExperimental;
  }

  Future<bool> isHiFiModeEnabled() async {
    await initAudio();
    return _sessionManager.isHiFiModeEnabled();
  }

  Future<bool> isDapBitPerfectEnabled() async {
    return _preferencesService.getDapBitPerfectEnabled();
  }

  Future<void> _initializeAudio() async {
    _debugLog('[Engine] Initializing audio manager');

    try {
      await _appRouterService.initialize();
      await Future.wait<void>([
        _preferencesService.initializeDeveloperModeCache(),
        _preferencesService.initializeKillIsochronousUsbOnQuitCache(),
        _preferencesService.initialize432HzTuningCache(),
        _preferencesService.initializeBtFlagsCache(),
        _preferencesService.getDsdOutputMode(),
        _sessionManager.initialize(),
        _uac2Service.isBitPerfectEnabled(),
        _uac2Service.isVolumeOnlyEnabled(),
      ]);
      final dapBitPerfect = await _preferencesService.getDapBitPerfectEnabled();
      _uac2Service.dapBitPerfectEnabledNotifier.value = dapBitPerfect;
      rust_audio.audioSetDapBitPerfectEnabled(enabled: dapBitPerfect);
      rust_audio.audioSet432HzTuningEnabled(
        enabled: Uac2PreferencesService.is432HzTuningEnabledSync,
      );

      _extendedVolumeEnabled = await _appPreferencesService
          .getExtendedVolumeEnabled();
      extendedVolumeEnabledNotifier.value = _extendedVolumeEnabled;

      final engineType = _sessionManager.selectedMode;
      if (engineType == AudioEngineType.usbDacExperimental) {
        // Show the level that native will restore before playback. The
        // selected DAC's remembered value wins; otherwise use the safe 40 %
        // first-use default.
        final selectedDevice = await _preferencesService.loadSelectedDevice();
        _currentVolume = selectedDevice != null
            ? (await _preferencesService.getUsbVolumeSettingsForDevice(
                selectedDevice,
              )).software
            : Uac2PreferencesService.defaultUsbDacVolume;
      } else if (engineType == AudioEngineType.dapInternalHighRes) {
        final savedVolume = await _preferencesService.getUsbSoftwareVolume();
        final hasSavedVolume = await _preferencesService.hasUsbSoftwareVolume();
        final bitPerfectOn =
            _uac2Service.isBitPerfectEnabledSync ||
            _uac2Service.isDapBitPerfectEnabledSync;
        if (bitPerfectOn && !hasSavedVolume) {
          // Bit-perfect safety default: 25 % when the user has never set
          // a DAP software volume, so the DAC doesn't receive a 100 % signal.
          _currentVolume = _bitPerfectDefaultVolume;
        } else if (savedVolume != 1.0) {
          _currentVolume = savedVolume;
        }
      }

      _playbackManager.publishIdleState(_sessionManager.selectedMode);
      _physicalOutputStartupPending = true;
      _audioInitialized = true;
      await _refreshAudioOutputDiagnostics(reason: 'audio initialized');
      if (Platform.isAndroid && _reservedAudioOutput == null) {
        final info = await AndroidAudioDeviceService.instance.refresh();
        await _maybeApplyPhysicalOutputGuard(info, force: true, startup: true);
      }
    } finally {
      _physicalOutputStartupPending = false;
      _audioInitInFlight = null;
    }
  }

  Future<void> _deactivateAndroidAudioSession() async {
    if (_audioSessionActivationOverride == null &&
        (!Platform.isAndroid || !_audioSessionConfigured)) {
      return;
    }

    // Any in-flight interruption state is irrelevant once we release focus.
    _wasPlayingBeforeAudioInterruption = false;
    // Restore the actual gain too, otherwise a manual pause during ducking
    // can leave the next resume stuck at notification volume.
    if (_isDucked) await _setDucked(false);

    try {
      await _setAudioSessionActive(false);
    } catch (e) {
      _debugLog('[AudioFocus] Failed to deactivate Android audio session: $e');
    }
  }

  Future<bool> _setAudioSessionActive(bool active) async {
    final override = _audioSessionActivationOverride;
    if (override != null) return override(active);
    final session = await AudioSession.instance;
    return session.setActive(active);
  }

  Future<bool> _activateAudioSessionForRustEngine() async {
    if (!Platform.isAndroid && _audioSessionActivationOverride == null) {
      return true;
    }
    if (_audioSessionActivationOverride == null) {
      await _configureAndroidAudioSession();
    }
    try {
      final granted = await _setAudioSessionActive(true);
      _debugLog('[AudioFocus] Rust engine focus request granted=$granted');
      return granted;
    } catch (e) {
      _debugLog(
        '[AudioFocus] Failed to activate audio session for Rust engine: $e',
      );
      return false;
    }
  }

  Future<void> _releaseAndroidManagedAudioResources({
    required String reason,
  }) async {
    if (!Platform.isAndroid) {
      return;
    }

    _debugLog('[Engine] Releasing Android-managed audio resources ($reason)');
    await _disposeAndroidEngine();
    await _deactivateAndroidAudioSession();
  }

  Future<void> _configureAndroidAudioSession() async {
    if (!Platform.isAndroid || _audioSessionConfigured) {
      return;
    }

    try {
      final session = await AudioSession.instance;
      await _applyAndroidAudioSessionConfig();
      _audioFocusSubscription ??= session.interruptionEventStream.listen((
        event,
      ) {
        _onAudioInterruptionEvent(event);
      });
      _audioSessionConfigured = true;
    } catch (e) {
      _debugLog('[AudioFocus] Failed to configure Android audio session: $e');
    }
  }

  Future<void> _applyAndroidAudioSessionConfig() async {
    final session = await AudioSession.instance;
    // When ducking is enabled we keep the stream alive at reduced gain for
    // transient losses (notifications) instead of pausing. Users who prefer
    // a hard pause get androidWillPauseWhenDucked: true.
    await session.configure(
      const AudioSessionConfiguration.music().copyWith(
        androidWillPauseWhenDucked: !duckOnInterruptionNotifier.value,
      ),
    );
  }

  void _onAudioInterruptionEvent(AudioInterruptionEvent event) {
    _debugLog(
      '[AudioFocus] Interruption event: begin=${event.begin}, '
      'type=${event.type}, wasPlaying=$_wasPlayingBeforeAudioInterruption, '
      'playing=${isPlayingNotifier.value}',
    );

    if (event.begin) {
      _audioInterruptionGeneration++;
      if (event.type == AudioInterruptionType.duck &&
          duckOnInterruptionNotifier.value) {
        // Transient loss (notification sound): dip volume, keep playing.
        if (isPlayingNotifier.value) {
          unawaited(
            _enqueuePlaybackRequest(() async {
              if (isPlayingNotifier.value) await _setDucked(true);
            }),
          );
        }
        return;
      }
      if (isPlayingNotifier.value) {
        _wasPlayingBeforeAudioInterruption = true;
        unawaited(
          _enqueuePlaybackRequest(
            () => _pauseInternal(releaseAudioFocus: false),
          ),
        );
      }
      return;
    }

    // Interruption ended. Only resume if we were actually playing when it
    // started; otherwise a manual pause during the interruption would cause
    // an unwanted auto-resume.
    if (event.type == AudioInterruptionType.unknown) {
      _wasPlayingBeforeAudioInterruption = false;
      return;
    }
    final generation = _audioInterruptionGeneration;
    unawaited(
      _enqueuePlaybackRequest(() async {
        if (generation != _audioInterruptionGeneration) return;
        if (event.type == AudioInterruptionType.duck && _isDucked) {
          await _setDucked(false);
          return;
        }
        // Check at execution time, not when scheduling: a manual pause or a new
        // interruption may have cancelled this pending auto-resume.
        if (!_wasPlayingBeforeAudioInterruption) return;
        _wasPlayingBeforeAudioInterruption = false;
        await _resumeAfterAudioInterruption();
      }),
    );
  }

  @visibleForTesting
  Future<void> handleAudioInterruptionForTesting(AudioInterruptionEvent event) {
    _onAudioInterruptionEvent(event);
    return _playRequestQueue;
  }

  /// Duck gain relative to the user's volume. 0.2 ≈ -14 dB, enough for
  /// notification sounds to sit on top without killing the music.
  static const double _duckVolumeScale = 0.2;

  Future<void> _setDucked(bool ducked) async {
    await _waitForPhysicalOutputVolumeGuard();
    if (_isDucked == ducked) return;
    _isDucked = ducked;
    try {
      if (_usingRustBackend && _rustAudioService.isInitialized) {
        await _reconcileVolumeForTier(_determineCurrentTier());
      } else {
        final volume = _currentVolume * (ducked ? _duckVolumeScale : 1.0);
        await _setAndroidPlayerVolume(volume);
      }
    } catch (e) {
      _debugLog('[AudioFocus] Failed to ${ducked ? 'apply' : 'lift'} duck: $e');
    }
  }

  Future<void> _resumeAfterAudioInterruption() async {
    final override = _interruptionResumerOverride;
    if (override != null) return override();
    // RustAudioEngine.play reacquires managed focus; just_audio and direct USB
    // retain their own focus ownership.
    try {
      await _resumeInternal();
    } catch (e, stackTrace) {
      final recovered = await _handleDirectUsbStartupRefusal(
        e,
        song: currentSongNotifier.value,
        initialPosition: positionNotifier.value,
      );
      if (recovered) {
        return;
      }
      _debugLog('[AudioFocus] Auto-resume after interruption failed: $e');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<just_audio.AudioPlayer> _ensureAndroidPlayer() async {
    final existing = _justAudioPlayer;
    if (existing != null) {
      return existing;
    }

    await _configureAndroidAudioSession();
    final player = just_audio.AudioPlayer();
    _justAudioPlayer = player;
    int? lastEqSessionId;
    player.androidAudioSessionIdStream.listen((sessionId) {
      if (sessionId == null || sessionId == lastEqSessionId) return;
      if (!identical(_justAudioPlayer, player)) return;
      lastEqSessionId = sessionId;
      unawaited(reapplyEqualizer());
    });
    await player.setVolume(_currentVolume);
    await player.setSpeed(playbackSpeedNotifier.value);
    await _updateLoopMode();
    return player;
  }

  Future<void> _setAndroidPlayerVolume(double volume) async {
    final engine = _androidEngine;
    if (engine != null) {
      // The engine owns both crossfade slots and their shared ramp gain.
      await engine.setVolume(volume);
    } else {
      await _justAudioPlayer?.setVolume(volume);
    }
  }

  Future<void> _configureAndroidPlayer(just_audio.AudioPlayer player) async {
    if (_justAudioPlayer != player) {
      _justAudioPlayer = player;
    }

    if (Platform.isAndroid && _audioSessionConfigured) {
      try {
        final session = await AudioSession.instance;
        await session.setActive(true);
      } catch (e) {
        _debugLog('[AudioFocus] Failed to activate Android audio session: $e');
      }
    }

    await player.setVolume(_currentVolume);
    await player.setSpeed(playbackSpeedNotifier.value);
    await _updateLoopMode();
  }

  AndroidAudioEngine _createAndroidEngine() {
    final engine = AndroidAudioEngine(
      playerProvider: _ensureAndroidPlayer,
      sourcesBuilder: _buildAudioSources,
      sourceBuilder: _buildAudioSourceForSong,
      playlistProvider: () => List<Song>.unmodifiable(_playlist),
      configurePlayer: _configureAndroidPlayer,
      onActivePlayerChanged: (player) => _justAudioPlayer = player,
      disposeEngine: _disposeAndroidEngine,
      shouldSuppressTrackSync: () =>
          _suppressSequenceStateUpdates || _isRebuildingPlaylist,
      shouldIgnoreTrack: (track) => track.filePath == null,
      shouldFastStartCurrentTrackOnly: () =>
          loopModeNotifier.value != LoopMode.all,
      crossfadeConfigProvider: () {
        final curves = AndroidCrossfadeCurve.values;
        final curve = curves[_crossfadeCurveIndex.clamp(0, curves.length - 1)];
        return AndroidCrossfadeConfig(
          enabled:
              _rustAudioService.crossfadeEnabledNotifier.value &&
              !isBitPerfectProcessingLocked,
          durationSecs: _rustAudioService.crossfadeDurationNotifier.value,
          curve: curve,
        );
      },
      onNextSong: _resolveAndroidCrossfadeNext,
      onTrackAdvanced: _onAndroidTrackAdvanced,
      onTrackError: _onAndroidTrackError,
    );
    engine.onTrackEnded = () {
      if (_usingRustBackend) return;
      unawaited(_onSongFinished());
    };
    engine.onTrackRepeated = () {
      if (_usingRustBackend) return;
      trackCompletionNotifier.value++;
      trackRestartNotifier.value++;
    };
    _androidEngine = engine;
    return engine;
  }

  Future<bool> _ensureRustBackendAvailable() async {
    if (_rustBackendAvailable && _rustAudioService.isInitialized) {
      return true;
    }
    if (_rustBackendAvailable && !_rustAudioService.isInitialized) {
      _debugLog(
        '[Engine] Rust backend flag was stale; reinitializing Rust audio manager',
      );
      _rustBackendAvailable = false;
    }
    if (_rustInitInFlight != null) {
      return _rustInitInFlight!;
    }

    final completer = Completer<bool>();
    _rustInitInFlight = completer.future;

    try {
      _rustBackendAvailable = await _rustAudioService.init();
      return _rustBackendAvailable;
    } catch (e) {
      _rustBackendAvailable = false;
      _debugLog('Rust audio backend unavailable: $e');
      return false;
    } finally {
      completer.complete(_rustBackendAvailable);
      _rustInitInFlight = null;
    }
  }

  Future<void> _refreshRustCapabilityInfo() async {
    if (!Platform.isAndroid) return;

    final inFlight = _rustCapabilityRefreshInFlight;
    if (inFlight != null) {
      await inFlight;
      return;
    }

    final future = () async {
      final rustAvailable = await _ensureRustBackendAvailable();
      if (!rustAvailable) return;

      final capabilityInfo = await _uac2Service.getAndroidAudioCapabilityInfo();
      await _applyRustCapabilityInfo(capabilityInfo);
    }();

    _rustCapabilityRefreshInFlight = future;
    try {
      await future;
    } finally {
      if (identical(_rustCapabilityRefreshInFlight, future)) {
        _rustCapabilityRefreshInFlight = null;
      }
    }
  }

  Future<void> _applyRustCapabilityInfo(
    rust_audio.AudioCapabilityInfo capabilityInfo, {
    int? prewarmSampleRate,
  }) async {
    await _rustAudioService.setCapabilityInfo(
      rust_audio.AudioCapabilityInfo(
        capabilities: capabilityInfo.capabilities,
        routeType: capabilityInfo.routeType,
        routeLabel: capabilityInfo.routeLabel,
        maxSampleRate: prewarmSampleRate,
      ),
    );
  }

  Uac2AudioFormat? _deriveUac2FormatFromSong(Song? song) {
    if (song == null) return null;

    if (song.isDsd) {
      final dsdMode = Uac2PreferencesService.dsdOutputModeSync;
      final rawRate = song.sampleRate;
      if (rawRate == null) {
        // A prewarm hint without a probed DSD rate would be a guess; let the
        // engine negotiate from the actual decoded source instead.
        return null;
      }
      if (dsdMode == DsdOutputMode.native || dsdMode == DsdOutputMode.auto) {
        return Uac2AudioFormat(
          sampleRate: rawRate ~/ 8,
          bitDepth: 8,
          channels: 2,
          isDop: false,
          isNativeDsd: true,
        );
      }
      if (dsdMode == DsdOutputMode.forceDop) {
        final dopRate = Song.dsdToDopRate(rawRate);
        if (dopRate == null) return null;
        return Uac2AudioFormat(
          sampleRate: dopRate,
          bitDepth: 24,
          channels: 2,
          isDop: true,
        );
      } else {
        final pcmRate = Song.dsdToPcmRate(rawRate);
        if (pcmRate == null) return null;
        return Uac2AudioFormat(sampleRate: pcmRate, bitDepth: 32, channels: 2);
      }
    }

    final structuredSampleRate = song.sampleRate;
    final structuredBitDepth = song.bitDepth;
    if (structuredSampleRate != null || structuredBitDepth != null) {
      return Uac2AudioFormat(
        sampleRate: structuredSampleRate ?? 44100,
        bitDepth: structuredBitDepth ?? 16,
        channels: 2,
      );
    }

    final resolution = song.resolution ?? '';
    final bitDepthMatch = RegExp(
      r'(\d+)-bit',
      caseSensitive: false,
    ).firstMatch(resolution);
    final sampleRateMatch = RegExp(
      r'(\d+(?:\.\d+)?)\s*kHz',
      caseSensitive: false,
    ).firstMatch(resolution);

    final bitDepth = int.tryParse(bitDepthMatch?.group(1) ?? '');
    final sampleRateKhz = double.tryParse(sampleRateMatch?.group(1) ?? '');
    final sampleRate = sampleRateKhz != null
        ? (sampleRateKhz * 1000).round()
        : null;

    if (bitDepth == null && sampleRate == null) return null;

    return Uac2AudioFormat(
      sampleRate: sampleRate ?? 44100,
      bitDepth: bitDepth ?? 16,
      channels: 2,
    );
  }

  /// Source-format metadata independent of the preferred USB transport. DSD
  /// keeps its raw bit rate and one-bit sample depth; DoP/decimation are output
  /// choices, not source properties.
  Uac2AudioFormat? _deriveSourceFormatFromSong(Song? song) {
    if (song == null) return null;

    if (song.isDsd) {
      final rawRate = song.sampleRate;
      if (rawRate == null) return null;
      return Uac2AudioFormat(
        sampleRate: rawRate,
        bitDepth: song.bitDepth ?? 1,
        channels: 2,
      );
    }

    final structuredSampleRate = song.sampleRate;
    final structuredBitDepth = song.bitDepth;
    if (structuredSampleRate != null || structuredBitDepth != null) {
      return Uac2AudioFormat(
        sampleRate: structuredSampleRate ?? 44100,
        bitDepth: structuredBitDepth ?? 16,
        channels: 2,
      );
    }

    final resolution = song.resolution ?? '';
    final bitDepthMatch = RegExp(
      r'(\d+)-bit',
      caseSensitive: false,
    ).firstMatch(resolution);
    final sampleRateMatch = RegExp(
      r'(\d+(?:\.\d+)?)\s*kHz',
      caseSensitive: false,
    ).firstMatch(resolution);

    final bitDepth = int.tryParse(bitDepthMatch?.group(1) ?? '');
    final sampleRateKhz = double.tryParse(sampleRateMatch?.group(1) ?? '');
    final sampleRate = sampleRateKhz != null
        ? (sampleRateKhz * 1000).round()
        : null;

    if (bitDepth == null && sampleRate == null) return null;

    return Uac2AudioFormat(
      sampleRate: sampleRate ?? 44100,
      bitDepth: bitDepth ?? 16,
      channels: 2,
    );
  }

  bool _sameUac2Format(Uac2AudioFormat? a, Uac2AudioFormat? b) {
    if (a == null || b == null) {
      return false;
    }

    return a.sampleRate == b.sampleRate &&
        a.bitDepth == b.bitDepth &&
        a.channels == b.channels &&
        a.isDop == b.isDop &&
        a.isNativeDsd == b.isNativeDsd;
  }

  bool get _isDirectUsbPath =>
      (Platform.isAndroid || _testDirectUsb) &&
      currentEngineType == AudioEngineType.usbDacExperimental;

  // ponytail: any Rust/bit-perfect path can be system-invisible to OEM
  // battery AI (Xiaomi/Tecno/Infinix), not just direct USB. Reuses the
  // existing usesRustBackend helper which excludes normalAndroid.
  // Excluded on DAP_INTERNAL_HIGH_RES: the anchor's Java AudioTrack gets
  // HiBy-forced onto the sole DIRECT slot, killing our native stream.
  bool get _isAnchorEligiblePath =>
      Platform.isAndroid &&
      currentEngineType.usesRustBackend &&
      currentEngineType != AudioEngineType.dapInternalHighRes;

  void _updatePriorityAnchor() {
    final shouldAnchor =
        _isAnchorEligiblePath &&
        _priorityAnchorEnabled &&
        isPlayingNotifier.value;
    if (shouldAnchor && !_priorityAnchorActive) {
      _uac2Service.startPriorityAnchor();
      _priorityAnchorActive = true;
    } else if (!shouldAnchor && _priorityAnchorActive) {
      _uac2Service.stopPriorityAnchor();
      _priorityAnchorActive = false;
    }
  }

  Future<void> _loadPriorityAnchorPreference() async {
    _priorityAnchorEnabled = await _appPreferencesService
        .getPriorityAnchorEnabled();
    _updatePriorityAnchor();
  }

  Future<void> setPriorityAnchorEnabled(bool value) async {
    _priorityAnchorEnabled = value;
    _updatePriorityAnchor();
  }

  Future<void> _loadMotionArtPreference() async {
    _motionArtDuringBitPerfect = await _appPreferencesService
        .getMotionArtDuringBitPerfect();
    _updateMotionArtSuppression();
  }

  Future<void> setMotionArtDuringBitPerfect(bool value) async {
    _motionArtDuringBitPerfect = value;
    _updateMotionArtSuppression();
  }

  Future<void> _onHwVolumeResult(bool success) async {
    if (_isDirectUsbPath) {
      if (!success) {
        // Keep hardware controls available for an explicit retry, but never
        // reinterpret a failed DAC percentage as a software gain.
        await _blockUsbVolumeForSafety();
        return;
      }
      _usbHardwareVolumeReadyFor = _uac2Service.currentDeviceStatus?.device;
      _usbHardwareVolumeVerifiedLevel = _currentVolume;
      _usbHardwareVolumeRevision++;
      _usbSoftwareVolumeUsed = false;
      _physicalOutputSoftwareVolumeActive = false;
      usbVolumeSafetyBlockedNotifier.value = false;
      _usbVolumeSafetyPause = null;
      _usbDacVolumeRestore.reset();
    }
    _hwVolumeFailed = !success;
    await _reconcileVolumeForTier(_determineCurrentTier());
  }

  Future<int?> _blockUsbVolumeForSafety({String? reason}) async {
    final generation = ++_usbVolumeSafetyGeneration;
    if (reason != null && !usbVolumeSafetyBlockedNotifier.value) {
      _debugLog('[VolFlow] Holding direct USB playback: $reason');
    }
    usbVolumeSafetyBlockedNotifier.value = true;
    volumeKeyFeedbackNotifier.value = null;
    _usbHardwareVolumeReadyFor = null;
    _usbHardwareVolumeVerifiedLevel = null;
    _wasPlayingBeforeAudioInterruption = false;
    _stopHwVolumeHealthTimer();
    volumeTierNotifier.value = _determineCurrentTier();
    final pause = _usbVolumeSafetyPause ??= _pauseUsbForVolumeSafety();
    final safe = await pause;
    if (!safe && identical(_usbVolumeSafetyPause, pause)) {
      // A transient engine rebuild can fail pause/stop while leaving the block
      // in place. Keep the block (and the stop-before-gain rule), but let the
      // next explicit playback retry against the current transport instead of
      // replaying this permanently failed future.
      _usbVolumeSafetyPause = null;
    }
    return safe ? generation : null;
  }

  Future<int?> _confirmUsbVolumeSafety({bool requirePause = false}) async {
    final generation = _usbVolumeSafetyGeneration;
    final pause = _usbVolumeSafetyPause;
    if (pause != null) return (await pause) ? generation : null;
    if (requirePause || usbVolumeSafetyBlockedNotifier.value) {
      // A failed stop leaves the block in place but drops its future. Retry
      // explicitly instead of treating a missing future as a successful stop.
      return _blockUsbVolumeForSafety();
    }
    return generation;
  }

  Future<bool> _pauseUsbForVolumeSafety() async {
    // A released stream is already silent; there is no transport to pause.
    if (_usbIdleSuspended ||
        !_usingRustBackend ||
        !_rustAudioService.isInitialized) {
      return true;
    }
    // Pause the transport, not PCM gain: this also protects raw DSD/DoP.
    try {
      await _rustAudioService.pause();
      return true;
    } catch (error) {
      _debugLog('[VolFlow] Safety pause failed; stopping transport: $error');
      try {
        await _rustAudioService.stop();
        return true;
      } catch (stopError) {
        _debugLog(
          '[VolFlow] Safety stop failed; volume remains blocked: $stopError',
        );
        return false;
      }
    }
  }

  /// A dragged slider asks for DAC levels faster than a SET_CUR and its
  /// readback complete. One write is in flight; the newest request replaces any
  /// queued one. Every write still runs the full [_setHardwareVolume] gating.
  late final _hardwareVolumeWriter = LatestValueWriter<_HardwareVolumeRequest>(
    _setHardwareVolume,
  );

  Future<void> _setHardwareVolume(_HardwareVolumeRequest request) async {
    final (:volume, :route, :sliderCurve, :keyChange) = request;
    bool routeStillAcceptsWrite() =>
        !_usbIdleSuspended &&
        _isCurrentVolumeRoute(route) &&
        (keyChange == null ||
            route.hardwareGeneration == _dacVolumeKeyGeneration);
    if (!routeStillAcceptsWrite()) return;
    final directUsb = _isDirectUsbPath;
    final device = route.device;
    final generation = _usbDacVolumeRestore.connectionGeneration;
    bool currentRoute() =>
        generation == _usbDacVolumeRestore.connectionGeneration &&
        routeStillAcceptsWrite();
    // Do not write DAC gain during a safety pause or a change of authority.
    final safetyGeneration = directUsb
        ? await _confirmUsbVolumeSafety(
            requirePause: !_sameUsbVolumeDevice(
              _usbHardwareVolumeReadyFor,
              device,
            ),
          )
        : null;
    bool currentSafety() =>
        currentRoute() &&
        (!directUsb || safetyGeneration == _usbVolumeSafetyGeneration);
    if (!currentSafety()) return;
    final previousLevel = _uac2Service.currentDeviceStatus?.volume;
    final success = await _uac2Service.setVolume(
      volume,
      hardwareSliderCurve: sliderCurve,
      expectedHardwareGeneration: route.hardwareGeneration,
    );
    if (!currentSafety()) return;
    final verifiedLevel = _uac2Service.currentDeviceStatus?.volume;
    if (success) {
      _currentVolume = verifiedLevel ?? _currentVolume;
    } else if (!directUsb && !_isPassthroughActive && _usingRustBackend) {
      await _rustAudioService.setVolume(volume);
      _rememberSoftwareVolume(volume);
    }
    if (!currentSafety()) return;
    await _onHwVolumeResult(success);
    if (success &&
        keyChange?.relative == true &&
        keyChange?.revision == _dacVolumeKeyRevision &&
        routeStillAcceptsWrite() &&
        verifiedLevel != null &&
        verifiedLevel == previousLevel) {
      // A device with coarse steps may confirm the old level. Keep the
      // fractional press so the next press can reach the next supported step.
      _dacVolumeKeyRemainder = (
        requested: volume,
        verified: verifiedLevel,
        volumeRevision: _usbHardwareVolumeRevision,
        route: route,
      );
    }
  }

  @visibleForTesting
  Future<void> reconcileVolumeForTesting() =>
      _reconcileVolumeForTier(_determineCurrentTier());

  @visibleForTesting
  Future<void> setDuckedForTesting(bool ducked) => _setDucked(ducked);

  @visibleForTesting
  Future<void> restoreUsbVolumeForTesting() => _restoreUsbVolumeForResume(
    currentEngineType,
    song: currentSongNotifier.value,
  );

  @visibleForTesting
  Future<void> refreshAudioOutputDiagnosticsForTesting({Song? song}) async {
    final debugState = await _uac2Service.getAndroidPlaybackDebugState();
    await _refreshAudioOutputDiagnostics(
      reason: 'test',
      activeSong: song ?? currentSongNotifier.value,
      debugStateOverride: debugState,
    );
  }

  /// True when the Rust pipeline runs its pure passthrough callback, which
  /// ignores engine volume entirely (bit-perfect guarantee). EQ/tuning,
  /// crossfade and pitch force the DSP path, where engine gain works.
  bool get _isPassthroughActive {
    if (_usbDsdWireActive) return true;
    final passthrough =
        audioOutputDiagnosticsNotifier.value?.passthroughAllowed ?? false;
    if (!passthrough) return false;
    if (Uac2PreferencesService.is432HzTuningEnabledSync) return false;
    if ((playbackSpeedNotifier.value - 1.0).abs() > 0.001) return false;
    return true;
  }

  /// Bit-perfect volume path: direct USB DAC or DAP internal hi-res engine.
  bool get _isBitPerfectVolumePath =>
      isBitPerfectModeEnabled &&
      !(_isDirectUsbPath && _currentUsbDsdMode == 'pcm') &&
      (currentEngineType == AudioEngineType.usbDacExperimental ||
          currentEngineType == AudioEngineType.dapInternalHighRes);

  String? get _currentUsbDsdMode =>
      _activeUsbDsdSongId == currentSongNotifier.value?.id
      ? _activeUsbDsdMode
      : null;

  bool get _usbDsdWireActive =>
      _isDirectUsbPath &&
      (_currentUsbDsdMode == 'dop' ||
          _currentUsbDsdMode == 'native' ||
          (_currentUsbDsdMode == null &&
              currentSongNotifier.value?.isDsd == true &&
              Uac2PreferencesService.dsdOutputModeSync !=
                  DsdOutputMode.forcePcm));

  /// Whether the user can change volume right now. False in bit-perfect
  /// passthrough when the DAC has no hardware (UAC2 Feature Unit) volume —
  /// engine gain would corrupt the stream, so the slider must disable.
  bool get isVolumeAvailable =>
      (!_usbIdleSuspended || _castingService.isActive) &&
      _determineCurrentTier() != VolumeTier.unavailable;

  /// True when the DAC hardware (Feature Unit) volume is the active volume
  /// authority; the UI should display the DAC level only then. Otherwise the
  /// bar shows [currentVolume], which is what [setVolume] actually writes.
  bool get isHardwareVolumeAuthority =>
      !_castingService.isActive &&
      _determineCurrentTier() == VolumeTier.hardware;

  double get hardwareVolumeSliderValue {
    final status = _uac2Service.currentDeviceStatus;
    return hardwareVolumeToSlider(
      status?.volume ?? _currentVolume,
      floor: status?.hardwareVolumeSliderFloor ?? 0.0,
    );
  }

  /// Maximum volume the user may select right now. Extended boost (2.0) is
  /// only available on the software and system tiers when the toggle is on;
  /// hardware, passthrough, DoP and casting paths stay clamped at 1.0.
  double get maxVolume {
    if (!_extendedVolumeEnabled || _castingService.isActive) return 1.0;
    final tier = _determineCurrentTier();
    return (tier == VolumeTier.software || tier == VolumeTier.system)
        ? 2.0
        : 1.0;
  }

  /// Toggle extended volume at runtime. Disabling clamps the current volume
  /// back to 1.0 and releases any active LoudnessEnhancer boost.
  Future<void> setExtendedVolumeEnabled(bool enabled) async {
    if (_extendedVolumeEnabled == enabled) return;
    _extendedVolumeEnabled = enabled;
    extendedVolumeEnabledNotifier.value = enabled;
    if (!enabled && _currentVolume > 1.0) {
      await setVolume(1.0);
    } else {
      await _reconcileSystemVolumeBoost(
        _determineCurrentTier() == VolumeTier.system
            ? math.min(_currentVolume, 1.0) * _replayGainState.linear
            : 0.0,
      );
    }
  }

  /// Apply or release the LoudnessEnhancer boost on the just_audio session.
  /// [effectiveVolume] is the volume to realise on the system tier (already
  /// folded with the ReplayGain factor); pass 0.0 to release (e.g. when on
  /// another tier or casting). Boost is used whenever the effective volume
  /// exceeds 1.0 — from the extended-volume toggle or from ReplayGain gain.
  Future<void> _reconcileSystemVolumeBoost(double effectiveVolume) async {
    if (!Platform.isAndroid) {
      if (_currentBoostMb != 0) _currentBoostMb = 0;
      return;
    }
    final desiredMb = effectiveVolume > 1.0
        ? AndroidJustAudioProcessingService.volumeToBoostMb(effectiveVolume)
        : 0;
    if (desiredMb == _currentBoostMb) return;
    _currentBoostMb = desiredMb;
    try {
      await androidJustAudioProcessingService.setVolumeBoost(
        gainMb: desiredMb,
        audioSessionId: androidAudioSessionId,
      );
    } catch (e) {
      _debugLog('[VolFlow] LoudnessEnhancer boost failed: $e');
    }
  }

  String? _usbDsdModeForSong(Song song) =>
      _activeUsbDsdSongId == song.id ? _activeUsbDsdMode : null;

  bool _usbDsdWireForSong(Song song, {AudioEngineType? playbackMode}) {
    if (!(Platform.isAndroid || _testDirectUsb) ||
        (playbackMode ?? currentEngineType) !=
            AudioEngineType.usbDacExperimental) {
      return false;
    }
    final mode = _usbDsdModeForSong(song);
    return mode == 'dop' ||
        mode == 'native' ||
        (mode == null &&
            song.isDsd &&
            Uac2PreferencesService.dsdOutputModeSync != DsdOutputMode.forcePcm);
  }

  VolumeTier _determineCurrentTier({
    Song? song,
    AudioEngineType? playbackMode,
  }) {
    // The DAC's hardware control leaves with a released stream; keep the tier
    // it had instead of reading that as lost volume authority.
    if (_usbIdleSuspended &&
        (playbackMode == null || playbackMode == currentEngineType)) {
      return volumeTierNotifier.value;
    }
    final mode = playbackMode ?? currentEngineType;
    if (mode == AudioEngineType.usbDacExperimental &&
        usbVolumeSafetyBlockedNotifier.value &&
        _uac2Service.currentDeviceStatus?.volumeMode !=
            Uac2VolumeMode.hardware) {
      return VolumeTier.unavailable;
    }
    // Keep the established live-engine calculation for current playback.
    if (playbackMode == null || playbackMode == currentEngineType) {
      return determineVolumeTier(
        isBitPerfectVolumePath: song == null || !_isDirectUsbPath
            ? _isBitPerfectVolumePath
            : isBitPerfectModeEnabled &&
                  _usbDsdModeForSong(song) != 'pcm' &&
                  !(song.isDsd &&
                      Uac2PreferencesService.dsdOutputModeSync ==
                          DsdOutputMode.forcePcm),
        volumeMode: _uac2Service.currentDeviceStatus?.volumeMode,
        hwVolumeFailed: _hwVolumeFailed,
        isDoP: song == null ? _usbDsdWireActive : _usbDsdWireForSong(song),
        autoSwitchDsdForVolume:
            Uac2PreferencesService.autoSwitchDsdForVolumeSync,
        isPassthrough: _isPassthroughActive,
        usingRustBackend: _usingRustBackend,
        isDirectUsbPath: _isDirectUsbPath,
      );
    }

    // During preparation initializedMode can still be the outgoing Standard or
    // High Quality engine. Volume authority belongs to the incoming engine.
    final targetSong = song ?? currentSongNotifier.value;
    final directUsb =
        (Platform.isAndroid || _testDirectUsb) &&
        playbackMode == AudioEngineType.usbDacExperimental;
    final convertedUsbDsd =
        directUsb &&
        targetSong != null &&
        (_usbDsdModeForSong(targetSong) == 'pcm' ||
            (targetSong.isDsd &&
                Uac2PreferencesService.dsdOutputModeSync ==
                    DsdOutputMode.forcePcm));
    final bitPerfectPath =
        _isBitPerfectModeEnabledFor(playbackMode) && !convertedUsbDsd;
    return determineVolumeTier(
      isBitPerfectVolumePath: bitPerfectPath,
      volumeMode: _uac2Service.currentDeviceStatus?.volumeMode,
      hwVolumeFailed: _hwVolumeFailed,
      isDoP:
          targetSong != null &&
          _usbDsdWireForSong(targetSong, playbackMode: playbackMode),
      autoSwitchDsdForVolume: Uac2PreferencesService.autoSwitchDsdForVolumeSync,
      // The policy below explicitly enables passthrough for the target mode;
      // outgoing-engine diagnostics cannot describe that prepared pipeline.
      isPassthrough: bitPerfectPath,
      usingRustBackend: playbackMode.usesRustBackend,
      isDirectUsbPath: directUsb,
    );
  }

  Future<void> _reconcileVolumeForTier(
    VolumeTier requestedTier, {
    bool? usbDsdWireActive,
    AudioEngineType? playbackMode,
    bool? passthroughActive,
  }) async {
    if (_reservedAudioOutput != null) return;
    await _waitForPhysicalOutputVolumeGuard();
    if (_reservedAudioOutput != null) return;
    if (_physicalOutputVolumeSafetyBlocked || _usbIdleSuspended) return;
    // Route callbacks can wait behind the output guard. Take their authority
    // from the current route, since a callback queued before the DAC was
    // ready may now be running after hardware volume has been verified.
    final tier = playbackMode == null ? _determineCurrentTier() : requestedTier;
    volumeTierNotifier.value = tier;
    _syncDacVolumeKeys();
    final directUsb =
        (Platform.isAndroid || _testDirectUsb) &&
        (playbackMode ?? currentEngineType) ==
            AudioEngineType.usbDacExperimental;
    if (directUsb) {
      if (usbVolumeSafetyBlockedNotifier.value) return;
      final ready = _usbHardwareVolumeReadyFor;
      if (ready != null &&
          (tier != VolumeTier.hardware ||
              !_sameUsbVolumeDevice(
                ready,
                _uac2Service.currentDeviceStatus?.device,
              ))) {
        await _blockUsbVolumeForSafety(
          reason:
              'DAC volume authority lost (tier=${tier.name}, '
              'expected=${ready.deviceName}, '
              'reported=${_uac2Service.currentDeviceStatus?.device.deviceName})',
        );
        return;
      }
      if (tier == VolumeTier.hardware && ready == null) {
        if (_usbSoftwareVolumeUsed) {
          await _blockUsbVolumeForSafety(
            reason: 'handoff to DAC hardware volume',
          );
        }
        // The pre-playback restore (or an explicit, verified slider write)
        // must complete before releasing any existing engine attenuation.
        return;
      }
      if (tier == VolumeTier.software && currentSongNotifier.value != null) {
        _usbSoftwareVolumeUsed = true;
      }
    }
    if (tier == VolumeTier.hardware && !usbVolumeSafetyBlockedNotifier.value) {
      _startHwVolumeHealthTimer();
    } else {
      _stopHwVolumeHealthTimer();
    }
    if (!_rustAudioService.isInitialized) return;
    if (_switchingDsdForVolume) return;
    if (usbDsdWireActive ?? _usbDsdWireActive) {
      // The software tier here means opt-in conversion is available, not
      // permission to scale the still-active DSD stream.
      await _rustAudioService.setVolume(1.0);
      return;
    }
    final base = tier == VolumeTier.hardware || tier == VolumeTier.unavailable
        ? 1.0
        : _currentVolume;
    // Reconciliation runs on diagnostics, knob updates and slider changes as
    // well as focus events, so all of them must retain the temporary duck.
    final duck =
        _isDucked &&
        !(passthroughActive ?? _isPassthroughActive) &&
        tier != VolumeTier.unavailable;
    await _rustAudioService.setVolume(
      duck ? attenuateSoftwareVolume(base, _duckVolumeScale) : base,
    );
  }

  bool _sameUsbVolumeDevice(Uac2DeviceInfo? a, Uac2DeviceInfo? b) {
    if (a == b) return true;
    if (a == null || b == null) return false;
    // Compare the USB connection independently of AudioManager's display
    // metadata. The restore generation still invalidates every detach.
    return (a.deviceName?.isNotEmpty ?? false) &&
        a.deviceName == b.deviceName &&
        a.vendorId == b.vendorId &&
        a.productId == b.productId &&
        a.serial == b.serial;
  }

  /// Apply the remembered level for the connected DAC once per connection.
  ///
  /// Native consumes a queued hardware restore while creating the Rust USB
  /// backend. This method is the Dart-side counterpart: it refreshes the route
  /// so the hardware/software tier is accurate, stages software volume, and
  /// falls back to a verified SET_CUR if native did not apply it.
  Future<void> _restoreUsbDacVolumeBeforePlayback(
    AudioEngineType playbackMode, {
    Song? song,
    bool announce = true,
  }) async {
    // Only the Android USB engine reaches this path. Staging its remembered
    // volume must not depend on a native engine having been initialized.
    if (playbackMode != AudioEngineType.usbDacExperimental) {
      return;
    }
    // A guarded idle resume verifies the physical level without restoring it.
    if (_usbIdleSuspended) return;
    final previousVolume = _currentVolume;
    final generation = _usbDacVolumeRestore.connectionGeneration;
    await _uac2Service.refreshAndroidRouteStatus(
      isPlaying: isPlayingNotifier.value,
      hasActiveSong: currentSongNotifier.value != null,
    );
    // Publishing the refreshed route can start a safety pause when volume
    // authority moves to the DAC. Join that pause before taking a safety
    // generation for the restore. Changes after that still invalidate it.
    var safetyGeneration = await _confirmUsbVolumeSafety();
    void ensureSafetyCurrent() {
      if (safetyGeneration == null) {
        throw UsbDacVolumeRestoreError('could not stop the transport safely');
      }
      if (safetyGeneration != _usbVolumeSafetyGeneration) {
        throw _UsbVolumeSafetyStateChanged();
      }
    }

    if (generation != _usbDacVolumeRestore.connectionGeneration) {
      throw UsbDacVolumeRestoreError('route changed');
    }
    ensureSafetyCurrent();
    final status = _uac2Service.currentDeviceStatus;
    if (status == null) {
      throw UsbDacVolumeRestoreError('no route');
    }
    final device = status.device;
    final tier = _determineCurrentTier(song: song, playbackMode: playbackMode);
    // Include the tier so switching between software and hardware authority
    // (PCM to DSD, or toggling bit-perfect) restores again, while a physical
    // knob change later in the same tier is left alone.
    final key =
        '${Uac2PreferencesService.usbDeviceVolumeKey(device)}|${tier.name}';
    await _usbDacVolumeRestore.runOnce(key, (ensureCurrent) async {
      void ensureRestoreCurrent() {
        ensureCurrent();
        ensureSafetyCurrent();
      }

      final settings = await _preferencesService.getUsbVolumeSettingsForDevice(
        device,
      );
      ensureRestoreCurrent();
      final currentStatus = _uac2Service.currentDeviceStatus;
      if (currentStatus == null ||
          !_sameUsbVolumeDevice(currentStatus.device, device)) {
        throw UsbDacVolumeRestoreError('route changed');
      }
      if (currentStatus.volumeMode != status.volumeMode) {
        await _blockUsbVolumeForSafety();
        throw UsbDacVolumeRestoreError('DAC volume authority changed');
      }
      if (tier == VolumeTier.hardware && !currentStatus.volumeControlWritable) {
        await _blockUsbVolumeForSafety();
        throw UsbDacVolumeRestoreError('DAC volume is not writable');
      }
      final hardwareAuthority =
          tier == VolumeTier.hardware &&
          currentStatus.volumeMode == Uac2VolumeMode.hardware &&
          currentStatus.volumeControlWritable;
      if (!hardwareAuthority) {
        if (usbVolumeSafetyBlockedNotifier.value) {
          throw UsbDacVolumeRestoreError('DAC hardware volume is unavailable');
        }
        // A normal-route connection guard (or existing USB software gain)
        // remains authoritative across a permission/engine handoff. Restoring
        // a remembered higher software level must not undo that attenuation.
        final preserveSoftwareVolume =
            _usbSoftwareVolumeUsed ||
            _physicalOutputSoftwareVolumeActive ||
            _currentVolume == 0.0;
        _currentVolume = preserveSoftwareVolume
            ? math.min(_currentVolume, settings.software)
            : settings.software;
        if (announce) {
          _queueVolumeSafetyNotice(
            deviceKey:
                'usb:${Uac2PreferencesService.usbDeviceVolumeKey(device)}',
            deviceLabel: device.productName,
            previousVolume: previousVolume,
            targetVolume: _currentVolume,
            usesSoftwareCurve: true,
          );
        }
        return;
      }

      final authorityHandoff =
          _usbSoftwareVolumeUsed ||
          _physicalOutputSoftwareVolumeActive ||
          (!_sameUsbVolumeDevice(_usbHardwareVolumeReadyFor, device) &&
              isPlayingNotifier.value);
      final preserveSoftwareMute =
          _currentVolume == 0.0 &&
          (_usbSoftwareVolumeUsed ||
              _physicalOutputSoftwareVolumeActive ||
              !_sameUsbVolumeDevice(_usbHardwareVolumeReadyFor, device));
      final useLowDefault =
          settings.hardware == null ||
          authorityHandoff ||
          usbVolumeSafetyBlockedNotifier.value;
      if (authorityHandoff || preserveSoftwareMute) {
        // An authority change must not remove software attenuation live. A
        // low, verified restore replaces the old mandatory slider gesture.
        safetyGeneration = await _confirmUsbVolumeSafety(requirePause: true);
        ensureRestoreCurrent();
      }
      // Only exact mute transfers between software and hardware authority;
      // the same nonzero percentage need not mean the same acoustic level.
      var targetVolume = _currentVolume == 0.0
          ? 0.0
          : settings.hardware ?? Uac2PreferencesService.defaultUsbDacVolume;
      if (useLowDefault) {
        targetVolume = math.min(
          targetVolume,
          Uac2PreferencesService.defaultUsbDacVolume,
        );
      }
      // A pause can wait on the transport. Recheck the route and read its
      // latest level afterwards, before issuing any hardware write.
      final beforeWrite = _uac2Service.currentDeviceStatus;
      if (beforeWrite == null ||
          !_sameUsbVolumeDevice(beforeWrite.device, device)) {
        throw UsbDacVolumeRestoreError.routeChanged();
      }
      if (beforeWrite.volumeMode != Uac2VolumeMode.hardware ||
          !beforeWrite.volumeControlWritable) {
        await _blockUsbVolumeForSafety();
        throw UsbDacVolumeRestoreError('DAC volume authority changed');
      }
      final actual = beforeWrite.volume;
      if (actual != null && actual.isFinite && actual >= 0.0 && actual <= 1.0) {
        // Never raise an already-lower DAC level merely to apply a default.
        targetVolume = math.min(targetVolume, actual);
      }
      var wroteVolume = false;
      if (useLowDefault ||
          actual == null ||
          !actual.isFinite ||
          actual < 0.0 ||
          actual > 1.0 ||
          (actual - targetVolume).abs() > 1e-6) {
        final restored = await _uac2Service.setVolume(
          targetVolume,
          persist: false,
        );
        ensureRestoreCurrent();
        if (!restored) {
          await _blockUsbVolumeForSafety(reason: 'DAC volume write failed');
          // A real write/readback failure stays stopped, but the next Play
          // retries the low restore instead of requiring a slider gesture.
          throw UsbDacVolumeRestoreError();
        }
        wroteVolume = true;
      }
      final appliedStatus = _uac2Service.currentDeviceStatus;
      if (appliedStatus == null ||
          !_sameUsbVolumeDevice(appliedStatus.device, device)) {
        throw UsbDacVolumeRestoreError('route changed');
      }
      if (appliedStatus.volumeMode != Uac2VolumeMode.hardware ||
          !appliedStatus.volumeControlWritable) {
        await _blockUsbVolumeForSafety();
        throw UsbDacVolumeRestoreError('DAC volume authority changed');
      }
      final appliedVolume = appliedStatus.volume;
      if (appliedVolume == null ||
          !appliedVolume.isFinite ||
          appliedVolume < 0.0 ||
          appliedVolume > 1.0) {
        await _blockUsbVolumeForSafety();
        throw UsbDacVolumeRestoreError('DAC volume readback is unavailable');
      }
      // Normalized hardware 0% is only the bottom of the DAC's attenuation
      // range, not necessarily silence. Preserve an app mute using a verified
      // hardware mute, or keep the transport paused (also safe for DSD/DoP).
      if (preserveSoftwareMute && appliedStatus.muted != true) {
        final muted = await _uac2Service.setMute(true);
        ensureRestoreCurrent();
        final mutedStatus = _uac2Service.currentDeviceStatus;
        if (!muted ||
            !_sameUsbVolumeDevice(mutedStatus?.device, device) ||
            mutedStatus?.volumeMode != Uac2VolumeMode.hardware ||
            mutedStatus?.muted != true) {
          await _blockUsbVolumeForSafety();
          throw UsbDacVolumeRestoreError('could not preserve the app mute');
        }
      }
      await _preferencesService.setUsbVolumeForDevice(
        device,
        appliedVolume,
        authority: UsbVolumeAuthority.hardware,
      );
      ensureRestoreCurrent();
      final finalStatus = _uac2Service.currentDeviceStatus;
      if (!_sameUsbVolumeDevice(finalStatus?.device, device)) {
        throw UsbDacVolumeRestoreError('route changed');
      }
      if (finalStatus?.volumeMode != Uac2VolumeMode.hardware ||
          finalStatus?.volumeControlWritable != true) {
        await _blockUsbVolumeForSafety();
        throw UsbDacVolumeRestoreError('DAC volume authority changed');
      }
      if (preserveSoftwareMute && finalStatus?.muted != true) {
        await _blockUsbVolumeForSafety();
        throw UsbDacVolumeRestoreError('DAC mute changed during handoff');
      }
      _debugLog(
        '[VolFlow] Hardware restore verified: $appliedVolume, '
        'lowDefault=$useLowDefault',
      );
      _usbHardwareVolumeReadyFor = device;
      _usbHardwareVolumeVerifiedLevel = appliedVolume;
      _usbHardwareVolumeRevision++;
      _usbSoftwareVolumeUsed = false;
      _physicalOutputSoftwareVolumeActive = false;
      _hwVolumeFailed = false;
      _usbVolumeSafetyPause = null;
      usbVolumeSafetyBlockedNotifier.value = false;
      _currentVolume = appliedVolume;
      if (announce && wroteVolume) {
        _queueVolumeSafetyNotice(
          deviceKey: 'usb:${Uac2PreferencesService.usbDeviceVolumeKey(device)}',
          deviceLabel: device.productName,
          previousVolume: previousVolume,
          targetVolume: appliedVolume,
          usesSoftwareCurve: false,
        );
      }
    }, force: usbVolumeSafetyBlockedNotifier.value);
    // runOnce can return a cached result or join another restore. Neither
    // permits playback if a newer safety block is still in effect.
    if (usbVolumeSafetyBlockedNotifier.value) {
      throw _UsbVolumeSafetyStateChanged();
    }
  }

  Future<void> _restoreUsbVolumeForResume(
    AudioEngineType playbackMode, {
    Song? song,
  }) async {
    await _restoreUsbDacVolumeBeforePlayback(playbackMode, song: song);
    if (playbackMode != AudioEngineType.usbDacExperimental) return;
    // A matching prepared engine skips the full processing policy. Release its
    // previous software attenuation only after the DAC restore has succeeded.
    await _reconcileVolumeForTier(
      _determineCurrentTier(song: song, playbackMode: playbackMode),
      playbackMode: playbackMode,
      usbDsdWireActive:
          song != null && _usbDsdWireForSong(song, playbackMode: playbackMode),
    );
    if (usbVolumeSafetyBlockedNotifier.value) {
      throw UsbDacVolumeRestoreError('DAC volume authority changed');
    }
  }

  @visibleForTesting
  Future<void> handlePlaybackDeviceInfoForTesting(
    AndroidPlaybackDeviceInfo info, {
    bool force = false,
    bool startup = false,
  }) => _maybeApplyPhysicalOutputGuard(info, force: force, startup: startup);

  /// Stable identity used to show at most one hearing-safety notice per
  /// physical output per app session. USB routes key off the DAC itself so a
  /// plain-Android attach and the direct-USB handoff share one notice.
  String? _volumeSafetyDeviceKeyForOutput(AndroidPlaybackDeviceInfo info) {
    final usb =
        info.hasUsbDac ||
        info.hasAttachedUac2Device ||
        info.physicalOutputType == 'usb' ||
        info.isUsbRoute;
    if (usb) {
      final device = _uac2Service.currentDeviceStatus?.device;
      if (device != null) {
        return 'usb:${Uac2PreferencesService.usbDeviceVolumeKey(device)}';
      }
    }
    return info.physicalOutputKey;
  }

  void _queueVolumeSafetyNotice({
    required String deviceKey,
    required String? deviceLabel,
    required double previousVolume,
    required double targetVolume,
    required bool usesSoftwareCurve,
  }) {
    if (deviceKey.isEmpty) return;
    // Only a real drop caused by the guard is worth interrupting the user.
    if (targetVolume >= previousVolume - 1e-6) return;
    if (!_volumeSafetyNoticesShown.add(deviceKey)) return;
    volumeSafetyNoticeNotifier.value = VolumeSafetyNotice(
      deviceKey: deviceKey,
      deviceLabel: deviceLabel,
      previousVolume: previousVolume,
      targetVolume: targetVolume,
      usesSoftwareCurve: usesSoftwareCurve,
    );
  }

  /// Apply the low-volume ceiling once per physical connection. [force] is for
  /// the initial launch probe. Only a successful application consumes the guard;
  /// Play/resume and duplicate callbacks wait for the same in-flight write.
  Future<void> _maybeApplyPhysicalOutputGuard(
    AndroidPlaybackDeviceInfo info, {
    bool force = false,
    bool startup = false,
  }) async {
    final isStartup = startup || _physicalOutputStartupPending;
    if (_reservedAudioOutput != null) return;
    if (!info.hasPhysicalOutput) {
      // AndroidAudioDeviceService emits the [unknown] placeholder when a
      // platform refresh fails. Keep the key so that transient failure cannot
      // re-lower a volume the user raised on the same connection.
      if (!identical(info, AndroidPlaybackDeviceInfo.unknown)) {
        _physicalOutputGuardKey = null;
        _physicalOutputGuardGeneration++;
        _physicalOutputGuardApplied = false;
        _physicalOutputSoftwareVolumeActive = false;
        _physicalOutputVolumeSafetyBlocked = false;
      }
      return;
    }
    final key = info.physicalOutputKey;
    if (key == null) return;
    if (key != _physicalOutputGuardKey) {
      _physicalOutputGuardKey = key;
      _physicalOutputGuardGeneration++;
      _physicalOutputGuardApplied = false;
      _physicalOutputSoftwareVolumeActive = false;
    }
    final inFlight = _physicalOutputGuardInFlight;
    if (inFlight != null) {
      final inFlightGeneration = _physicalOutputGuardInFlightGeneration;
      await inFlight;
      // A replacement output must wait for the previous device's write, then
      // apply its own guard rather than accepting the stale completion.
      if (inFlightGeneration != _physicalOutputGuardGeneration &&
          key == _physicalOutputGuardKey) {
        await _maybeApplyPhysicalOutputGuard(
          info,
          force: force,
          startup: startup,
        );
      }
      return;
    }
    if (!force &&
        _physicalOutputGuardApplied &&
        _physicalOutputGuardMode == currentEngineType) {
      return;
    }
    final future = _runPhysicalOutputGuard(
      _physicalOutputGuardGeneration,
      announce: !force && !isStartup,
      startup: isStartup,
      deviceKey: _volumeSafetyDeviceKeyForOutput(info),
      deviceLabel: info.physicalOutputLabel ?? info.routeLabel,
    );
    _physicalOutputGuardInFlight = future;
    _physicalOutputGuardInFlightGeneration = _physicalOutputGuardGeneration;
    try {
      await future;
    } finally {
      if (identical(_physicalOutputGuardInFlight, future)) {
        _physicalOutputGuardInFlight = null;
      }
    }
  }

  Future<void> _runPhysicalOutputGuard(
    int generation, {
    bool announce = false,
    bool startup = false,
    String? deviceKey,
    String? deviceLabel,
  }) async {
    final mode = currentEngineType;
    try {
      final applied = await _applyPhysicalOutputSafetyVolume(
        generation: generation,
        announce: announce,
        startup: startup,
        deviceKey: deviceKey,
        deviceLabel: deviceLabel,
      );
      if (generation != _physicalOutputGuardGeneration) return;
      _physicalOutputGuardApplied = applied;
      _physicalOutputGuardMode = mode;
      if (applied) _physicalOutputVolumeSafetyBlocked = false;
    } catch (error) {
      if (generation != _physicalOutputGuardGeneration) return;
      _physicalOutputGuardApplied = false;
      _physicalOutputVolumeSafetyBlocked = true;
      _debugLog('[VolFlow] Physical output volume guard failed: $error');
      // Do not keep playing at the previous gain, or queue behind the Play
      // request that is waiting for this guard. Stop the live transport now.
      _wasPlayingBeforeAudioInterruption = false;
      try {
        if (_usingRustBackend) {
          await _rustAudioService.pause();
        } else if (_androidEngine != null) {
          await _androidEngine!.pause();
        } else {
          await _justAudioPlayer?.pause();
        }
      } catch (pauseError) {
        _debugLog('[VolFlow] Physical output safety pause failed: $pauseError');
        try {
          if (_usingRustBackend) {
            await _rustAudioService.stop();
          } else if (_androidEngine != null) {
            await _androidEngine!.stop();
          } else {
            await _justAudioPlayer?.stop();
          }
        } catch (stopError) {
          _debugLog('[VolFlow] Physical output safety stop failed: $stopError');
        }
      }
      isPlayingNotifier.value = false;
      _updatePriorityAnchor();
    }
  }

  @visibleForTesting
  Future<void> ensurePhysicalOutputVolumeForTesting(
    AndroidPlaybackDeviceInfo info,
  ) => _ensurePhysicalOutputVolumeBeforePlayback(info: info);

  Future<void> _waitForPhysicalOutputVolumeGuard() async {
    while (_physicalOutputGuardInFlight != null) {
      await _physicalOutputGuardInFlight;
    }
  }

  Future<void> _ensurePhysicalOutputVolumeBeforePlayback({
    AndroidPlaybackDeviceInfo? info,
  }) async {
    await _maybeApplyPhysicalOutputGuard(
      info ?? AndroidAudioDeviceService.instance.deviceInfoNotifier.value,
    );
    if (_physicalOutputVolumeSafetyBlocked) {
      throw StateError('Could not apply the physical output safety volume');
    }
  }

  Future<bool> _applyPhysicalOutputSafetyVolume({
    int? generation,
    bool announce = false,
    bool startup = false,
    String? deviceKey,
    String? deviceLabel,
  }) async {
    if (!_audioInitialized || _castingService.isActive) return false;
    if (_isDirectUsbPath) {
      // Direct USB has its own verified hardware-volume restore; a software
      // ceiling would double-attenuate or silently corrupt the stream.
      await _restoreUsbDacVolumeBeforePlayback(
        currentEngineType,
        announce: announce && deviceKey != null,
      );
      return true;
    }

    if (startup && !_isDirectUsbPath) {
      final reduceOnStartup = await _appPreferencesService
          .getReduceVolumeOnStartup();
      if (!reduceOnStartup) {
        _debugLog('[VolFlow] Physical output startup guard skipped by setting');
        return true;
      }
    }

    final tier = _determineCurrentTier();
    if (tier == VolumeTier.unavailable || _isPassthroughActive) {
      _debugLog(
        '[VolFlow] Physical output guard skipped: bit-perfect volume unavailable',
      );
      return false;
    }
    if (tier == VolumeTier.hardware) {
      // The direct USB path was handled above. Other hardware authorities
      // (DAP internal hi-res) keep their existing restore path.
      _debugLog(
        '[VolFlow] Physical output guard skipped: hardware volume authority',
      );
      return false;
    }

    final previousVolume = _currentVolume;
    final target = math.min(previousVolume, _physicalOutputSafetyVolume);
    // If this physical output later becomes a direct-USB session, the restore
    // must treat the app attenuation as an authority handoff and use the low
    // verified hardware default instead of a remembered higher DAC level.
    volumeTierNotifier.value = tier;
    switch (tier) {
      case VolumeTier.software:
        if (_usingRustBackend && _rustAudioService.isInitialized) {
          await _rustAudioService.setVolume(
            _isDucked
                ? attenuateSoftwareVolume(target, _duckVolumeScale)
                : target,
          );
        }
        await _reconcileSystemVolumeBoost(0.0);
        break;
      case VolumeTier.system:
        final effective = math.min(target, 1.0) * _replayGainState.linear;
        await _setAndroidPlayerVolume(
          math.min(effective, 1.0) * (_isDucked ? _duckVolumeScale : 1.0),
        );
        await _reconcileSystemVolumeBoost(effective);
        break;
      case VolumeTier.hardware:
      case VolumeTier.unavailable:
        break;
    }
    if (generation != null && generation != _physicalOutputGuardGeneration) {
      return false;
    }
    _currentVolume = target;
    _usbSoftwareVolumeUsed = true;
    _physicalOutputSoftwareVolumeActive = true;
    // Deliberately do not persist this safety level: it belongs to this
    // physical connection only, and the user may raise it immediately.
    _debugLog('[VolFlow] Physical output safety volume applied: $target');
    if (announce && deviceKey != null) {
      _queueVolumeSafetyNotice(
        deviceKey: deviceKey,
        deviceLabel: deviceLabel,
        previousVolume: previousVolume,
        targetVolume: target,
        usesSoftwareCurve: tier == VolumeTier.software,
      );
    }
    return true;
  }

  /// Prefer [primary], then the current-song notifier, then the last engine
  /// playback snapshot so USB focus stays latched when Rust is ahead of or
  /// behind the notifier during gapless / crossfade / buffering.
  Song? _songForUac2Sync(Song? primary) =>
      primary ??
      currentSongNotifier.value ??
      _playbackManager.latestState?.currentTrack;

  Future<void> _syncUac2PlaybackStatus(
    Song? song, {
    required bool isPlaying,
  }) async {
    final resolved = _songForUac2Sync(song);
    // Rust state can flicker (idle between gapless segments, short internal
    // restarts) while the UI session is still "playing". Releasing direct USB
    // audio focus in that window races libusb teardown and surfaces as EIO.
    final directUsb = currentEngineType == AudioEngineType.usbDacExperimental;
    final effectiveIsPlaying =
        isPlaying || (directUsb && isPlayingNotifier.value && resolved != null);
    await _uac2Service.syncPlaybackStatus(
      song: resolved,
      isPlaying: effectiveIsPlaying,
      formatOverride: _deriveUac2FormatFromSong(resolved),
      playbackMode: currentEngineType,
    );
    await _refreshAudioOutputDiagnostics(
      reason: 'UAC2 status sync',
      activeSong: resolved,
    );
  }

  Future<void> _refreshAudioOutputDiagnostics({
    required String reason,
    Song? activeSong,
    Map<String, dynamic>? debugStateOverride,
  }) async {
    final generation = ++_audioOutputDiagnosticsGeneration;
    if (_appRouterService.blocksLocalPlayback) {
      audioOutputDiagnosticsNotifier.value = null;
      return;
    }
    final usbIdle = _usbIdleSuspended;
    final mode = currentEngineType;
    final activeEngineType = _playbackManager.activeEngineType ?? mode;
    final usesRustDiagnostics = activeEngineType.usesRustBackend;
    final song = activeSong ?? currentSongNotifier.value;
    final sourceFormat = _deriveSourceFormatFromSong(song);
    final deviceInfo = Platform.isAndroid
        ? AndroidAudioDeviceService.instance.deviceInfoNotifier.value
        : AndroidPlaybackDeviceInfo.unknown;
    final debugState =
        debugStateOverride ??
        (Platform.isAndroid
            ? await _uac2Service.getAndroidPlaybackDebugState()
            : null);
    final rustAudioState = _mapValue(debugState?['rustAudioState']);
    // No live stream can be verified while the idle output is released,
    // including during a provisional reopen that has not accepted audio.
    final engineState = usbIdle ? null : _mapValue(rustAudioState?['engine']);
    final directUsbState = _mapValue(rustAudioState?['direct_usb']);
    final dsdCallbackState = _mapValue(rustAudioState?['dsd_callback']);
    final managedOutputState = _mapValue(rustAudioState?['managed_output']);
    final pcmCallbackState = _mapValue(managedOutputState?['pcm_callback']);
    final deviceProfile = _mapValue(rustAudioState?['device_profile']);
    final detectedDap = _isDetectedDapProfile(deviceProfile);
    final detectedDapBrand = _detectedDapBrand(deviceProfile);

    final outputSignature = _stringValue(
      engineState?['output_signature'] ?? engineState?['outputSignature'],
    );
    final engineConfiguredSampleRate = _intValue(
      engineState?['sample_rate'] ?? engineState?['sampleRate'],
    );
    final outputStrategy = usbIdle
        ? 'usb_idle'
        : _stringValue(
                engineState?['output_strategy'] ??
                    engineState?['outputStrategy'],
              ) ??
              (outputSignature?.startsWith('android-uac2:') == true
                  ? 'usb_direct'
                  : outputSignature?.startsWith(
                          'android-shared:usb-dsd-native:',
                        ) ==
                        true
                  ? 'usb_dsd_native'
                  : 'resampled_fallback');
    final engineRequestedSampleRate = _intValue(
      engineState?['requested_sample_rate'] ??
          engineState?['requestedSampleRate'],
    );
    final engineActualSampleRate = _intValue(
      engineState?['actual_sample_rate'] ?? engineState?['actualSampleRate'],
    );
    final engineResamplerActive =
        engineState?['resampler_active'] == true ||
        engineState?['resamplerActive'] == true;
    final enginePassthroughAllowed =
        engineState?['passthrough_allowed'] == true ||
        engineState?['passthroughAllowed'] == true;
    final directUsbActive =
        usesRustDiagnostics &&
        (engineState?['direct_usb_active'] == true ||
            engineState?['directUsbActive'] == true);
    final activeSourcePath = _stringValue(engineState?['active_source_path']);
    final activeSourcePlaybackId = _intValue(
      engineState?['active_source_playback_id'],
    );
    final activeSourceOriginalSampleRate = _intValue(
      engineState?['active_source_original_sample_rate'],
    );
    final activeSourceOutputSampleRate = _intValue(
      engineState?['active_source_output_sample_rate'],
    );
    final activeSourceHasMetadata =
        activeSourcePath != null && activeSourceOriginalSampleRate != null;
    final activeSourceBits = _intValue(
      engineState?['active_source_bits_per_sample'],
    );
    final activeSourceChannels = _intValue(
      engineState?['active_source_channels'],
    );
    final activeSourceSourceChannels = _intValue(
      engineState?['active_source_source_channels'],
    );
    final activeSourceResampled =
        engineState?['active_source_resampled'] == true;
    final activeSourceRemixed = engineState?['active_source_remixed'] == true;
    final activeSourceDsdMode = _stringValue(
      engineState?['active_source_dsd_mode'],
    );
    final engineDsdEffectiveMode = _stringValue(
      engineState?['dsd_effective_mode'] ?? engineState?['dsdEffectiveMode'],
    );
    final dsdEffectiveMode = activeSourceHasMetadata
        ? activeSourceDsdMode
        : engineDsdEffectiveMode;
    final dsdTransport = _stringValue(
      engineState?['dsd_transport'] ?? engineState?['dsdTransport'],
    );
    final dsdRequestedMode = _stringValue(
      engineState?['dsd_requested_mode'] ?? engineState?['dsdRequestedMode'],
    );
    final dsdFallbackReason = _stringValue(
      engineState?['dsd_fallback_reason'] ?? engineState?['dsdFallbackReason'],
    );
    final activeAudioApi = _stringValue(
      engineState?['active_audio_api'] ?? engineState?['activeAudioApi'],
    );
    final sourceSampleRate = activeSourceHasMetadata
        ? activeSourceOriginalSampleRate
        : sourceFormat?.sampleRate;
    final sourceBitDepth = activeSourceHasMetadata
        ? activeSourceBits ?? sourceFormat?.bitDepth
        : sourceFormat?.bitDepth;
    final sourceChannels = activeSourceHasMetadata
        ? activeSourceSourceChannels ??
              activeSourceChannels ??
              sourceFormat?.channels
        : sourceFormat?.channels;
    final engineVerificationReason = _stringValue(
      engineState?['verification_reason'] ?? engineState?['verificationReason'],
    );
    final directUsbConfiguredSampleRate = _intValue(
      directUsbState?['playback_format_sample_rate'] ??
          directUsbState?['playbackFormatSampleRate'],
    );
    final directUsbRequestedSampleRate = _intValue(
      directUsbState?['requested_playback_sample_rate'] ??
          directUsbState?['requestedPlaybackSampleRate'],
    );
    final directUsbRequestedBitDepth = _intValue(
      directUsbState?['requested_playback_bit_depth'] ??
          directUsbState?['requestedPlaybackBitDepth'],
    );
    final directUsbRequestedChannels = _intValue(
      directUsbState?['requested_playback_channels'] ??
          directUsbState?['requestedPlaybackChannels'],
    );
    final directUsbConfiguredBitDepth = _intValue(
      directUsbState?['playback_format_bit_depth'] ??
          directUsbState?['playbackFormatBitDepth'],
    );
    final directUsbConfiguredChannels = _intValue(
      directUsbState?['playback_format_channels'] ??
          directUsbState?['playbackFormatChannels'],
    );
    final directUsbPinned =
        directUsbState?['requested_playback_format_pinned'] == true ||
        directUsbState?['requestedPlaybackFormatPinned'] == true;
    final directUsbResamplingActive = _boolValue(
      directUsbState?['resampling_active'] ??
          directUsbState?['resamplingActive'],
    );
    final directUsbDspActive = _boolValue(
      rustAudioState?['direct_usb_pcm_dsp_active'],
    );
    final directUsbClockReportedSampleRate = _intValue(
      directUsbState?['clock_reported_sample_rate'] ??
          directUsbState?['clockReportedSampleRate'],
    );
    final directUsbClockControlSucceeded =
        directUsbState?['clock_control_succeeded'] == true ||
        directUsbState?['clockControlSucceeded'] == true;
    final directUsbClockVerificationPassed =
        directUsbState?['clock_verification_passed'] == true ||
        directUsbState?['clockVerificationPassed'] == true;
    final directUsbDacClockPolicy = _stringValue(
      directUsbState?['dac_clock_policy'] ?? directUsbState?['dacClockPolicy'],
    );
    final directUsbBitPerfectVerified =
        directUsbState?['bit_perfect_verified'] == true ||
        directUsbState?['bitPerfectVerified'] == true;
    final directUsbBitPerfectReason = _stringValue(
      directUsbState?['bit_perfect_reason'] ??
          directUsbState?['bitPerfectReason'],
    );
    final directUsbVerificationStage = BitPerfectVerificationStage.fromWire(
      _stringValue(
        directUsbState?['verification_stage'] ??
            directUsbState?['verificationStage'],
      ),
    );
    final directUsbVerificationReasons = _stringListValue(
      directUsbState?['verification_reasons'] ??
          directUsbState?['verificationReasons'],
    );
    final directUsbSelectedPcmMode = _stringValue(
      directUsbState?['selected_pcm_mode'] ??
          directUsbState?['selectedPcmMode'],
    );
    final directUsbEffectivePcmPath = _stringValue(
      directUsbState?['effective_pcm_path'] ??
          directUsbState?['effectivePcmPath'],
    );
    final directUsbRawBlockers =
        directUsbState?['verification_blockers'] ??
        directUsbState?['verificationBlockers'];
    final directUsbProcessingBlockers = directUsbRawBlockers is List
        ? directUsbRawBlockers
              .map(
                (entry) => entry is Map
                    ? _stringValue(entry['message'] ?? entry['code'])
                    : _stringValue(entry),
              )
              .whereType<String>()
              .toList(growable: false)
        : const <String>[];
    final directUsbSourceToWireIdentity = _stringValue(
      directUsbState?['source_to_wire_identity'] ??
          directUsbState?['sourceToWireIdentity'],
    );
    final lostFrames = _intValue(
      directUsbState?['lost_frames'] ?? directUsbState?['lostFrames'],
    );
    final dataUrbTimeouts = _intValue(
      directUsbState?['data_urb_timeouts'] ??
          directUsbState?['dataUrbTimeouts'],
    );
    final transportUnverified =
        directUsbState?['transport_unverified'] == true ||
        directUsbState?['transportUnverified'] == true;
    final directUsbTransportInterrupted =
        directUsbActive &&
        (transportUnverified ||
            (lostFrames ?? 0) > 0 ||
            (dataUrbTimeouts ?? 0) > 0);
    final directUsbEngineStateReason = _stringValue(
      directUsbState?['engine_state_reason'] ??
          directUsbState?['engineStateReason'],
    );
    final directUsbRefusalReason = _stringValue(
      directUsbState?['direct_mode_refusal_reason'] ??
          directUsbState?['directModeRefusalReason'],
    );
    final directUsbLastError = _stringValue(
      directUsbState?['last_error'] ?? directUsbState?['lastError'],
    );
    final directUsbRegistered =
        debugState?['directUsbRegistered'] == true ||
        directUsbState?['registered'] == true;
    final usbInterfaceClaimed =
        directUsbState?['idle_lock_held'] == true ||
        directUsbState?['stream_active'] == true;
    final usbStreamStable =
        !usbIdle &&
        !directUsbTransportInterrupted &&
        (directUsbState?['usb_stream_stable'] == true ||
            directUsbState?['usbStreamStable'] == true);
    final audioFocusHeld = debugState?['audioFocusHeld'] == true;

    final androidManagedUsbRoute =
        deviceInfo.hasUsbDac ||
        deviceInfo.hasAttachedUac2Device ||
        deviceInfo.looksLikeUsbAudioRoute;

    final pathManagement = directUsbActive || usbIdle
        ? AudioPathManagement.directUsbExperimental
        : !Platform.isAndroid || !usesRustDiagnostics
        ? AudioPathManagement.androidManagedShared
        : outputSignature?.startsWith('android-alsa:') == true
        ? AudioPathManagement.alsaDirectDap
        : outputSignature?.startsWith('android-direct:') == true
        ? AudioPathManagement.managedDirectExclusive
        : AudioPathManagement.androidManagedLowLatency;

    final isMixerManaged =
        pathManagement != AudioPathManagement.directUsbExperimental &&
        pathManagement != AudioPathManagement.alsaDirectDap &&
        pathManagement != AudioPathManagement.managedDirectExclusive;
    final isDirectUsbPath =
        pathManagement == AudioPathManagement.directUsbExperimental;
    final usbFormatPlan = isDirectUsbPath
        ? (_uac2Service.lastOutputFormatPlan ?? _lastDirectUsbOutputPlan)
        : null;
    final usbBitPerfectSelected =
        isDirectUsbPath && _uac2Service.isBitPerfectEnabledSync;
    final requestedOutputSampleRate =
        usbFormatPlan?.requestedFormat.sampleRate ??
        (isDirectUsbPath ? directUsbRequestedSampleRate : null) ??
        (!usesRustDiagnostics ? sourceSampleRate : null) ??
        engineRequestedSampleRate ??
        (isDirectUsbPath
            ? directUsbConfiguredSampleRate
            : engineConfiguredSampleRate ?? sourceSampleRate);
    final reportedOutputSampleRate = !usesRustDiagnostics
        ? null
        : directUsbActive
        ? (directUsbClockVerificationPassed &&
                  (directUsbClockReportedSampleRate ?? 0) > 0
              ? directUsbClockReportedSampleRate
              : null)
        : engineActualSampleRate ?? engineConfiguredSampleRate;
    // Only an effective raw mode is DSD passthrough. A stale strategy label
    // (or the user's preference) must never make PCM/decimated output look raw.
    final rawDsdOutput =
        dsdEffectiveMode == 'native' || dsdEffectiveMode == 'dop';
    final dsdConvertedToPcm = dsdEffectiveMode == 'pcm';
    final hasDsdSource =
        dsdEffectiveMode != null ||
        (activeSourceHasMetadata
            ? activeSourceDsdMode != null
            : song?.isDsd == true);
    final dsdIsProcessed = hasDsdSource && !rawDsdOutput;
    final trackRateDiffersFromOutput =
        !hasDsdSource &&
        sourceSampleRate != null &&
        reportedOutputSampleRate != null &&
        sourceSampleRate != reportedOutputSampleRate;
    final sourceNeedsProcessing =
        activeSourceResampled || activeSourceRemixed || dsdIsProcessed;
    final resamplerActive = isDirectUsbPath
        ? !usbIdle &&
              (directUsbResamplingActive == true ||
                  trackRateDiffersFromOutput ||
                  sourceNeedsProcessing)
        : usesRustDiagnostics &&
              (engineResamplerActive ||
                  trackRateDiffersFromOutput ||
                  sourceNeedsProcessing ||
                  (requestedOutputSampleRate != null &&
                      reportedOutputSampleRate != null &&
                      requestedOutputSampleRate != reportedOutputSampleRate));
    final directUsbVolumeOnlySelected =
        isDirectUsbPath &&
        !usbBitPerfectSelected &&
        (directUsbSelectedPcmMode == 'volume_only' ||
            _uac2Service.isVolumeOnlyEnabledSync);
    final dspActive =
        directUsbActive &&
        !rawDsdOutput &&
        !directUsbVolumeOnlySelected &&
        (directUsbDspActive ??
            (directUsbSelectedPcmMode == 'dsp' ||
                (!usbBitPerfectSelected && !directUsbBitPerfectVerified)));
    // Passthrough is only truthful when no conversion step is active. The
    // engine-side flag describes its own requested/opened rates and cannot see
    // a decoder resample performed before the engine boundary.
    final passthroughAllowed =
        usesRustDiagnostics &&
        enginePassthroughAllowed &&
        !resamplerActive &&
        !dspActive &&
        !dsdIsProcessed;
    // These checks describe the active configuration, clock and framing.
    // They are not an independent byte-for-byte comparison against the source.
    final effectiveBitPerfect =
        !usbIdle &&
        (directUsbActive
            ? (directUsbBitPerfectVerified &&
                  passthroughAllowed &&
                  directUsbClockVerificationPassed &&
                  usbStreamStable &&
                  !resamplerActive)
            : (usesRustDiagnostics && passthroughAllowed && !resamplerActive));
    final managedFormatStrategy = dsdEffectiveMode == 'native'
        ? 'Native DSD'
        : dsdEffectiveMode == 'dop'
        ? 'DoP carrier'
        : dsdConvertedToPcm
        ? 'DSD to PCM'
        : outputSignature?.startsWith('android-direct:') == true
        ? 'AudioTrack DIRECT (exclusive)'
        : outputSignature?.startsWith('android-alsa:') == true
        ? 'ALSA direct'
        : switch (outputStrategy) {
            'dap_native' => 'DAP native',
            'mixer_bit_perfect' => 'Android bit-perfect',
            'mixer_matched' => 'Android matched',
            'resampled_fallback' => 'Android resampled',
            _ => 'Android shared',
          };
    final outputFormatStrategy = dsdConvertedToPcm
        ? 'DSD to PCM'
        : !isDirectUsbPath
        ? managedFormatStrategy
        : usbBitPerfectSelected
        ? 'Bit-perfect'
        : directUsbVolumeOnlySelected
        ? 'Volume only'
        : switch (usbFormatPlan?.strategy) {
            DirectUsbOutputStrategy.matchSource => 'Match source',
            DirectUsbOutputStrategy.highestQuality => 'Highest quality',
            DirectUsbOutputStrategy.compatibility => 'Compatibility',
            DirectUsbOutputStrategy.custom => 'Custom',
            null => 'Match source',
          };
    final outputFormatPinned = isDirectUsbPath && directUsbPinned;
    final formatFallbackReasons = [?usbFormatPlan?.fallbackReason];
    if (directUsbActive && !rawDsdOutput) {
      final fixed = usbFormatPlan?.fixedSampleRate == true;
      final expected = fixed ? usbFormatPlan!.outputFormat : null;
      final expectedRate = expected?.sampleRate ?? directUsbRequestedSampleRate;
      final expectedDepth = expected?.bitDepth ?? directUsbRequestedBitDepth;
      final expectedChannels = expected?.channels ?? directUsbRequestedChannels;
      final actualRate =
          reportedOutputSampleRate ?? directUsbConfiguredSampleRate;
      if (fixed && !directUsbPinned) {
        formatFallbackReasons.add('The fixed PCM format is not active');
      }
      if ((actualRate != null &&
              expectedRate != null &&
              actualRate != expectedRate) ||
          (directUsbConfiguredBitDepth != null &&
              expectedDepth != null &&
              directUsbConfiguredBitDepth != expectedDepth) ||
          (directUsbConfiguredChannels != null &&
              expectedChannels != null &&
              directUsbConfiguredChannels != expectedChannels)) {
        formatFallbackReasons.add(
          'USB negotiated PCM differs from the selected format',
        );
      }
    }
    final formatFallbackReason = formatFallbackReasons.isEmpty
        ? null
        : formatFallbackReasons.join('; ');
    final baseVerificationReason = usbIdle
        ? 'USB stream released while paused'
        : directUsbTransportInterrupted
        ? directUsbLastError ?? 'USB transport interrupted or unverified'
        : (!usesRustDiagnostics ? null : engineVerificationReason) ??
              (pathManagement == AudioPathManagement.directUsbExperimental
                  ? directUsbBitPerfectReason ??
                        directUsbRefusalReason ??
                        directUsbLastError ??
                        directUsbEngineStateReason ??
                        (!directUsbClockVerificationPassed
                            ? 'Direct USB verification failed'
                            : null)
                  : null);
    final verificationReason = dsdConvertedToPcm
        ? (baseVerificationReason == null ||
                  !baseVerificationReason.toLowerCase().contains('dsd')
              ? '${baseVerificationReason ?? 'DSD output'}; DSD to PCM conversion is not bit-perfect'
              : baseVerificationReason)
        : dsdIsProcessed
        ? '${baseVerificationReason ?? 'DSD output'}; DSD delivery is not confirmed as native or DoP'
        : baseVerificationReason;
    final outputStrategyLabel = !usesRustDiagnostics
        ? 'Android shared'
        : dsdConvertedToPcm
        ? 'DSD to PCM'
        : switch (outputStrategy) {
            'dap_native' => 'DAP native',
            'dsd_native' => 'DSD native',
            'dsd_dop' => 'DSD DoP',
            'mixer_bit_perfect' => 'Mixer bit-perfect',
            'mixer_matched' => 'Mixer matched',
            'usb_direct' => 'USB direct',
            'usb_idle' => 'USB idle',
            'usb_dsd_native' => 'USB DSD native',
            'resampled_fallback' => 'Resampled fallback',
            _ => 'Adaptive',
          };
    final dsdTransportLabel = dsdTransport == null
        ? null
        : dsdTransport == 'usb-dop-24-bit' || dsdTransport == 'usb-dop-32-bit'
        ? 'USB DoP ($dsdTransport)'
        : dsdTransport;
    final backendDescription = !usesRustDiagnostics
        ? 'Standard (just_audio)'
        : dsdConvertedToPcm
        ? 'Rust engine via DSD-to-PCM conversion${dsdTransportLabel == null ? '' : ' ($dsdTransportLabel)'}'
        : switch (outputStrategy) {
            'usb_dsd_native' => 'Rust engine via USB direct native DSD',
            'usb_direct' => 'Rust engine via libusb direct USB',
            'usb_idle' => 'USB DAC claimed, stream closed',
            'dsd_native' when effectiveBitPerfect =>
              'Rust engine via ${dsdTransportLabel ?? 'ENCODING_DSD AudioTrack'} (native DSD, verified)',
            'dsd_native' =>
              'Rust engine via ${dsdTransportLabel ?? 'native DSD backend'}',
            'dsd_dop' when directUsbActive =>
              'Rust engine via libusb direct USB DoP',
            'dsd_dop' when effectiveBitPerfect =>
              'Rust engine via DoP over PCM carrier (verified)',
            'dsd_dop' => 'Rust engine via DoP over PCM carrier',
            'dap_native' when effectiveBitPerfect =>
              outputSignature?.startsWith('android-direct:') == true
                  ? 'Rust engine via AudioTrack DIRECT PCM (mixer bypass, verified)'
                  : outputSignature?.startsWith('android-alsa:') == true
                  ? 'Rust engine via ALSA direct DAP path (verified)'
                  : 'Rust engine via native DAP HAL path (verified)',
            'dap_native' =>
              outputSignature?.startsWith('android-direct:') == true
                  ? 'Rust engine via AudioTrack DIRECT PCM (mixer bypass)'
                  : outputSignature?.startsWith('android-alsa:') == true
                  ? 'Rust engine via ALSA direct DAP path'
                  : 'Rust engine via native DAP HAL path',
            'mixer_bit_perfect' =>
              'Rust engine via Android mixer bit-perfect path',
            'mixer_matched' =>
              'Rust engine via Oboe/AAudio (matched-rate Android-managed)',
            'resampled_fallback' =>
              'Rust engine via Oboe/AAudio with adaptive resampler fallback',
            _ => 'Rust adaptive playback engine',
          };

    final capabilityStateLabel = !usesRustDiagnostics
        ? (androidManagedUsbRoute
              ? 'Android shared (USB route)'
              : 'Android shared')
        : dsdConvertedToPcm
        ? 'DSD to PCM conversion (processed)'
        : switch (outputStrategy) {
            'usb_idle' => 'USB paused (stream closed)',
            'usb_dsd_native' when effectiveBitPerfect =>
              'USB DSD native (clock/framing checked)',
            'usb_dsd_native' => 'USB DSD native',
            'usb_direct' when dsdTransport == 'usb-pcm-folddown' =>
              'USB direct (stereo fold-down)',
            'usb_direct' when effectiveBitPerfect =>
              'USB direct (clock/payload checked)',
            'usb_direct' => 'USB direct',
            'dsd_native' when effectiveBitPerfect => 'Verified DSD native',
            'dsd_native' => 'DSD native',
            'dsd_dop' when directUsbActive && effectiveBitPerfect =>
              'USB DoP (clock/framing checked)',
            'dsd_dop' when directUsbActive => 'USB DoP (checks pending)',
            'dsd_dop' when effectiveBitPerfect => 'Verified DSD DoP',
            'dsd_dop' => 'DSD DoP',
            'dap_native' when effectiveBitPerfect => 'Verified DAP native',
            'dap_native' => 'DAP native',
            'mixer_bit_perfect' when effectiveBitPerfect => 'Mixer bit-perfect',
            'mixer_matched' => 'Android matched',
            'resampled_fallback' when androidManagedUsbRoute =>
              'Android (resampled)',
            'resampled_fallback' => 'Android adaptive',
            _ => 'Adaptive output',
          };

    final effectiveDirectUsbDacClockPolicy =
        pathManagement == AudioPathManagement.directUsbExperimental
        ? directUsbDacClockPolicy
        : null;
    final effectiveClockOk =
        !usbIdle &&
        (pathManagement == AudioPathManagement.directUsbExperimental
            ? directUsbClockControlSucceeded
            : usesRustDiagnostics && engineActualSampleRate != null);
    final effectiveRateVerified =
        !usbIdle &&
        (pathManagement == AudioPathManagement.directUsbExperimental
            ? directUsbClockVerificationPassed
            : usesRustDiagnostics &&
                  engineRequestedSampleRate != null &&
                  engineRequestedSampleRate == engineActualSampleRate &&
                  !resamplerActive);

    final capabilityFlags = AudioCapabilityFlags(
      supportsExclusiveUsbOwnership:
          usesRustDiagnostics &&
          pathManagement == AudioPathManagement.directUsbExperimental &&
          directUsbRegistered &&
          usbInterfaceClaimed,
      supportsDirectSampleRateSwitching:
          usesRustDiagnostics &&
          pathManagement == AudioPathManagement.directUsbExperimental &&
          directUsbClockVerificationPassed,
      supportsVerifiedBitPerfect:
          usesRustDiagnostics &&
          effectiveBitPerfect &&
          (pathManagement == AudioPathManagement.directUsbExperimental ||
              outputStrategy == 'mixer_bit_perfect' ||
              outputStrategy == 'dap_native' ||
              outputStrategy == 'dsd_native' ||
              outputStrategy == 'dsd_dop' ||
              outputStrategy == 'usb_dsd_native'),
      supportsAndroidManagedHighResOnly:
          activeEngineType == AudioEngineType.dapInternalHighRes,
      supportsInternalDapPathOnly:
          activeEngineType == AudioEngineType.dapInternalHighRes &&
          !deviceInfo.hasUsbDac,
    );

    final activeAltSetting = _intValue(
      directUsbState?['active_alt_setting'] ??
          directUsbState?['activeAltSetting'],
    );
    final activeEndpointAddress = _intValue(
      directUsbState?['active_endpoint_address'] ??
          directUsbState?['activeEndpointAddress'],
    );
    final transportFormat = _stringValue(
      directUsbState?['transport_format'] ?? directUsbState?['transportFormat'],
    );
    final transportSubslot = _intValue(
      directUsbState?['transport_subslot_size'] ??
          directUsbState?['transportSubslotSize'],
    );
    final transportBitResolution = _intValue(
      directUsbState?['transport_bit_resolution'] ??
          directUsbState?['transportBitResolution'],
    );
    final activeSyncType = _stringValue(
      directUsbState?['active_sync_type'] ?? directUsbState?['activeSyncType'],
    );
    final activeUsageType = _stringValue(
      directUsbState?['active_usage_type'] ??
          directUsbState?['activeUsageType'],
    );
    final activeRefresh = _intValue(
      directUsbState?['active_refresh'] ?? directUsbState?['activeRefresh'],
    );
    final activeServiceIntervalUs = _intValue(
      directUsbState?['active_service_interval_us'] ??
          directUsbState?['activeServiceIntervalUs'],
    );
    final activeMaxPacketBytes = _intValue(
      directUsbState?['active_max_packet_bytes'] ??
          directUsbState?['activeMaxPacketBytes'],
    );
    final bufferFillMs = _intValue(
      directUsbState?['buffer_fill_ms'] ?? directUsbState?['bufferFillMs'],
    );
    final bufferCapacityMs = _intValue(
      directUsbState?['buffer_capacity_ms'] ??
          directUsbState?['bufferCapacityMs'],
    );
    final bufferTargetMs = _intValue(
      directUsbState?['buffer_target_ms'] ?? directUsbState?['bufferTargetMs'],
    );
    final framesPerPacket = _intValue(
      directUsbState?['frames_per_packet'] ??
          directUsbState?['framesPerPacket'],
    );
    final underrunCount = _intValue(
      directUsbState?['underrun_count'] ?? directUsbState?['underrunCount'],
    );
    final producerFrames = _intValue(
      directUsbState?['producer_frames'] ?? directUsbState?['producerFrames'],
    );
    final consumerFrames = _intValue(
      directUsbState?['consumer_frames'] ?? directUsbState?['consumerFrames'],
    );
    final driftMsFromTarget = _intValue(
      directUsbState?['drift_ms_from_target'] ??
          directUsbState?['driftMsFromTarget'],
    );
    final urbTransport =
        !usbIdle &&
            usesRustDiagnostics &&
            pathManagement == AudioPathManagement.directUsbExperimental
        ? UrbTransportInfo(
            activeAltSetting: activeAltSetting,
            activeEndpointAddress: activeEndpointAddress,
            activeSyncType: activeSyncType,
            activeUsageType: activeUsageType,
            activeRefresh: activeRefresh,
            activeServiceIntervalUs: activeServiceIntervalUs,
            activeMaxPacketBytes: activeMaxPacketBytes,
            transportFormat: transportFormat,
            transportSubslot: transportSubslot,
            transportBitResolution: transportBitResolution,
            bufferFillMs: bufferFillMs,
            bufferCapacityMs: bufferCapacityMs,
            bufferTargetMs: bufferTargetMs,
            framesPerPacket: framesPerPacket,
            underrunCount: underrunCount,
            producerFrames: producerFrames,
            consumerFrames: consumerFrames,
            lostFrames: lostFrames,
            dataUrbTimeouts: dataUrbTimeouts,
            transportUnverified: transportUnverified,
            driftMsFromTarget: driftMsFromTarget,
          )
        : null;

    if (generation != _audioOutputDiagnosticsGeneration ||
        _appRouterService.blocksLocalPlayback) {
      return;
    }

    if (!usbIdle) {
      _activeUsbDsdMode = directUsbActive ? dsdEffectiveMode : null;
      _activeUsbDsdSongId = directUsbActive ? song?.id : null;
    }
    final hardwareGeneration = _intValue(
      directUsbState?['hardware_volume_generation'],
    );
    if (hardwareGeneration != _hardwareVolumeGeneration) {
      _hardwareVolumeGeneration = hardwareGeneration;
      _hwVolumeFailed = false;
    }
    if (!_usbIdleSuspended &&
        _isDirectUsbPath &&
        _usbHardwareVolumeReadyFor != null &&
        hardwareGeneration != null &&
        hardwareGeneration != _usbHardwareVolumeCheckedGeneration) {
      // A generation bump also happens during normal teardown/reconfigure.
      // Leave an inactive generation pending: when the same generation starts,
      // its actual readback must still be checked against the verified level.
      final streamActive =
          _boolValue(
            directUsbState?['stream_active'] ?? directUsbState?['streamActive'],
          ) ==
          true;
      if (streamActive) {
        _usbHardwareVolumeCheckedGeneration = hardwareGeneration;
        final hardwareMuted =
            _boolValue(
              directUsbState?['hardware_mute_active'] ??
                  directUsbState?['hardwareMuteActive'],
            ) ==
            true;
        final hardwareLevel = _doubleValue(
          directUsbState?['hardware_volume_normalized'] ??
              directUsbState?['hardwareVolumeNormalized'],
        );
        final verifiedLevel = _usbHardwareVolumeVerifiedLevel;
        final unsafe =
            !hardwareMuted &&
            (hardwareLevel == null ||
                !hardwareLevel.isFinite ||
                verifiedLevel == null ||
                hardwareLevel > verifiedLevel + 1e-6);
        if (unsafe) {
          await _blockUsbVolumeForSafety(
            reason:
                'new USB stream volume ${hardwareLevel ?? 'unknown'}, '
                'verified level $verifiedLevel',
          );
        }
      }
    }

    audioOutputDiagnosticsNotifier.value = AudioOutputDiagnostics(
      selectedMode: _sessionManager.selectedMode,
      initializedMode: _sessionManager.initializedMode,
      detectedDap: detectedDap,
      detectedDapBrand: detectedDapBrand,
      pathManagement: pathManagement,
      outputStrategyLabel: outputStrategyLabel,
      capabilityStateLabel: capabilityStateLabel,
      backendDescription: backendDescription,
      routeType: deviceInfo.routeType ?? 'unknown',
      routeLabel: deviceInfo.routeSummary,
      outputDeviceLabel:
          _stringValue(
            directUsbState?['product_name'] ?? directUsbState?['productName'],
          ) ??
          _uac2Service.currentDeviceStatus?.device.productName ??
          deviceInfo.routeSummary,
      isMixerManaged: isMixerManaged,
      audioFocusHeld: audioFocusHeld,
      directUsbRegistered: usesRustDiagnostics && directUsbRegistered,
      usbInterfaceClaimed: usesRustDiagnostics && usbInterfaceClaimed,
      usbStreamStable: usesRustDiagnostics && usbStreamStable,
      trackSampleRate: sourceSampleRate,
      requestedOutputSampleRate: requestedOutputSampleRate,
      reportedOutputSampleRate: reportedOutputSampleRate,
      resamplerActive: resamplerActive,
      passthroughAllowed: passthroughAllowed,
      activeOutputSignature: usesRustDiagnostics ? outputSignature : null,
      verificationReason: verificationReason,
      fallbackReason: _sessionManager.fallbackReason,
      capabilityFlags: capabilityFlags,
      urbTransport: urbTransport,
      dsdEffectiveMode: dsdEffectiveMode,
      dsdTransport: dsdTransport,
      dsdRequestedMode: dsdRequestedMode,
      dsdFallbackReason: dsdFallbackReason,
      hardwareVolumeError: usesRustDiagnostics && directUsbRegistered
          ? _stringValue(directUsbState?['hardware_volume_error'])
          : null,
      verificationStage:
          usesRustDiagnostics &&
              pathManagement == AudioPathManagement.directUsbExperimental
          ? directUsbVerificationStage
          : null,
      verificationReasons:
          usesRustDiagnostics &&
              pathManagement == AudioPathManagement.directUsbExperimental
          ? directUsbVerificationReasons
          : const [],
      sourceToWireIdentity: usesRustDiagnostics
          ? directUsbSourceToWireIdentity ?? 'not_measured'
          : null,
      sourceBitDepth: sourceBitDepth,
      sourceChannels: sourceChannels,
      requestedOutputBitDepth: isDirectUsbPath
          ? (usbFormatPlan?.requestedFormat.bitDepth ??
                directUsbRequestedBitDepth)
          : null,
      requestedOutputChannels: isDirectUsbPath
          ? (usbFormatPlan?.requestedFormat.channels ??
                directUsbRequestedChannels)
          : null,
      negotiatedOutputSampleRate: isDirectUsbPath
          ? (directUsbConfiguredSampleRate ??
                usbFormatPlan?.outputFormat.sampleRate ??
                reportedOutputSampleRate)
          : reportedOutputSampleRate,
      negotiatedOutputBitDepth: isDirectUsbPath
          ? (directUsbConfiguredBitDepth ??
                usbFormatPlan?.outputFormat.bitDepth ??
                _uac2Service.currentDeviceStatus?.currentFormat?.bitDepth)
          : null,
      negotiatedOutputChannels: isDirectUsbPath
          ? (directUsbConfiguredChannels ??
                usbFormatPlan?.outputFormat.channels ??
                _uac2Service.currentDeviceStatus?.currentFormat?.channels)
          : null,
      outputFormatStrategy: outputFormatStrategy,
      formatFallbackReason: formatFallbackReason,
      outputFormatPinned: outputFormatPinned,
      dspActive: dspActive,
      directUsbSelectedMode: directUsbSelectedPcmMode,
      effectivePcmPath: directUsbEffectivePcmPath,
      processingBlockers: directUsbProcessingBlockers,
    );
    unawaited(_reconcileVolumeForTier(_determineCurrentTier()));

    // `reported` is the app-side stream rate. Bluetooth links usually resample
    // before the codec, so a 176400 report does not prove the transport
    // carries 176.4 kHz; flag when the stream rate differs from what A2DP/SBC
    // links typically carry.
    final btTransportHint = !deviceInfo.isBluetoothRoute
        ? null
        : reportedOutputSampleRate == null
        ? 'unknown'
        : reportedOutputSampleRate == 44100 || reportedOutputSampleRate == 48000
        ? 'app-stream-may-match-link'
        : 'app-stream-resampled-by-bt-mixer';
    final pcmSkippedStages = pcmCallbackState == null
        ? -1
        : (_intValue(pcmCallbackState['skipped_pitch']) ?? 0) +
              (_intValue(pcmCallbackState['skipped_eq']) ?? 0) +
              (_intValue(pcmCallbackState['skipped_crossfeed']) ?? 0) +
              (_intValue(pcmCallbackState['skipped_fx']) ?? 0) +
              (_intValue(pcmCallbackState['skipped_convolver']) ?? 0) +
              (_intValue(pcmCallbackState['skipped_dynamics']) ?? 0);

    _debugLog(
      '[Diagnostics] $reason: mode=${mode.logLabel}, '
      'selected=${_sessionManager.selectedMode.logLabel}, '
      'path=$pathManagement, strategy=$outputStrategyLabel, '
      'route=${deviceInfo.routeSummary}, '
      'backend="$backendDescription", requested=$requestedOutputSampleRate, '
      'reported=$reportedOutputSampleRate, focus=$audioFocusHeld, '
      'usbRegistered=$directUsbRegistered, usbClaimed=$usbInterfaceClaimed, '
      'usbStreamStable=$usbStreamStable, '
      'mixerManaged=$isMixerManaged, signature=${outputSignature ?? 'none'}, '
      'alt=${activeAltSetting ?? -1}, endpoint=${activeEndpointAddress ?? -1}, '
      'sync=${activeSyncType ?? 'none'}, usage=${activeUsageType ?? 'none'}, '
      'refresh=${activeRefresh ?? -1}, '
      'clockOk=$effectiveClockOk, rateVerified=$effectiveRateVerified, '
      'dacPolicy=${effectiveDirectUsbDacClockPolicy ?? 'none'}, '
      'bitPerfectConfigured=$effectiveBitPerfect, byteIdentityVerified=false, '
      'bitPerfectStage=${directUsbVerificationStage?.wireValue ?? 'none'}, '
      'bitPerfectScope=${audioOutputDiagnosticsNotifier.value?.verificationScope.name ?? 'unavailable'}, '
      'sourceToWireIdentity=${directUsbSourceToWireIdentity ?? 'not_measured'}, '
      'bitPerfectReason=${directUsbBitPerfectReason ?? 'none'}, '
      'serviceUs=${activeServiceIntervalUs ?? -1}, maxPacket=${activeMaxPacketBytes ?? -1}, '
      'bufferMs=${bufferFillMs ?? -1}/${bufferTargetMs ?? -1}/${bufferCapacityMs ?? -1}, '
      'framesPerPacket=${framesPerPacket ?? -1}, underruns=${underrunCount ?? -1}, '
      'dsdStarvedSamples=${_intValue(dsdCallbackState?['starved_samples']) ?? -1}, '
      'dsdLockMisses=${_intValue(dsdCallbackState?['lock_misses']) ?? -1}, '
      'callbackFramesMax=${_intValue(managedOutputState?['burst_frames_max']) ?? -1}, '
      'callbackChunks=${_intValue(managedOutputState?['burst_chunked_count']) ?? -1}, '
      'callbackScratchFrames=${_intValue(managedOutputState?['scratch_frames']) ?? -1}, '
      'callbackCount=${_intValue(managedOutputState?['callback_count']) ?? -1}, '
      'callbackFramesTotal=${_intValue(managedOutputState?['callback_frames_total']) ?? -1}, '
      'callbackDurationUsMax=${_intValue(managedOutputState?['callback_duration_us_max']) ?? -1}, '
      'callbackOverruns=${_intValue(managedOutputState?['callback_overruns']) ?? -1}, '
      'xrunSupported=${managedOutputState?['xrun_count_supported'] ?? 'unknown'}, '
      'xrunCount=${_intValue(managedOutputState?['xrun_count']) ?? -1}, '
      'framesPerBurst=${_intValue(managedOutputState?['frames_per_burst']) ?? -1}, '
      'bufferFrames=${_intValue(managedOutputState?['buffer_size_frames']) ?? -1}/'
      '${_intValue(managedOutputState?['buffer_capacity_frames']) ?? -1}, '
      'pcmSourceLockMisses=${_intValue(pcmCallbackState?['source_lock_misses']) ?? -1}, '
      'pcmCrossfadeLockMisses=${_intValue(pcmCallbackState?['crossfader_lock_misses']) ?? -1}, '
      'pcmMixLockMisses=${_intValue(pcmCallbackState?['mix_buffer_lock_misses']) ?? -1}, '
      'pcmSpeedLockMisses=${_intValue(pcmCallbackState?['speed_lock_misses']) ?? -1}, '
      'pcmStarvedSamples=${_intValue(pcmCallbackState?['starved_samples']) ?? -1}, '
      'pcmSkippedDspStages=$pcmSkippedStages, '
      'pcmPeak=${pcmCallbackState?['peak'] ?? -1}, '
      'pcmClippedSamples=${_intValue(pcmCallbackState?['clipped_samples']) ?? -1}, '
      'pcmNonFiniteSamples=${_intValue(pcmCallbackState?['non_finite_samples']) ?? -1}, '
      'producerFrames=${producerFrames ?? -1}, consumerFrames=${consumerFrames ?? -1}, '
      'lostFrames=${lostFrames ?? -1}, dataUrbTimeouts=${dataUrbTimeouts ?? -1}, '
      'transportUnverified=$transportUnverified, '
      'driftMs=${driftMsFromTarget ?? -999}, '
      'resampler=$resamplerActive, passthrough=$passthroughAllowed, '
      'formatStrategy=$outputFormatStrategy, pinned=$outputFormatPinned, '
      'audioApi=${activeAudioApi ?? 'none'}, '
      'playbackId=${activeSourcePlaybackId ?? -1}, '
      'activeSourceOutputRate=${activeSourceOutputSampleRate ?? -1}, '
      'sourceResampled=$activeSourceResampled, sourceRemixed=$activeSourceRemixed, '
      'dsdConvertedToPcm=$dsdConvertedToPcm, '
      'sourceRate=${sourceSampleRate ?? -1}, sourceDepth=${sourceBitDepth ?? -1}, '
      'requestedDepth=${usbFormatPlan?.requestedFormat.bitDepth ?? directUsbRequestedBitDepth}, '
      'nativeRequestedRate=$directUsbRequestedSampleRate, nativeRequestedDepth=$directUsbRequestedBitDepth, '
      'negotiatedRate=${directUsbConfiguredSampleRate ?? reportedOutputSampleRate}, '
      'negotiatedDepth=$directUsbConfiguredBitDepth, dsp=$dspActive, '
      'formatFallback=${formatFallbackReason ?? 'none'}, '
      'transport=${transportFormat ?? 'none'}/${transportBitResolution ?? -1}/'
      '${transportSubslot ?? -1}, refusal=${directUsbRefusalReason ?? 'none'}, '
      'verifyReason=${verificationReason ?? 'none'}, '
      'lastError=${directUsbLastError ?? 'none'}, '
      'fallback=${_sessionManager.fallbackReason ?? 'none'}, '
      'dsdMode=${dsdEffectiveMode ?? 'none'}, '
      'dsdRequested=${dsdRequestedMode ?? 'none'}, '
      'dsdTransport=${dsdTransport ?? 'none'}, '
      'dsdFallback=${dsdFallbackReason ?? 'none'}, '
      'btTransportHint=${btTransportHint ?? 'n/a'}, '
      'volumeMode=${_uac2Service.currentDeviceStatus?.volumeMode.name ?? 'unknown'}, '
      'hardwareVolume=${directUsbState?['hardware_volume_normalized'] ?? 'unknown'}, '
      'volumeError=${directUsbState?['hardware_volume_error'] ?? 'none'}',
    );

    _logAudioPathTransition(reason);
  }

  void _logAudioPathTransition(String trigger) {
    final diagnostics = audioOutputDiagnosticsNotifier.value;
    if (diagnostics == null) return;

    final current = audioPathTransitionFields(diagnostics);
    final changes = audioPathTransitionChanges(
      _lastAudioPathTransition,
      current,
    );
    _lastAudioPathTransition = current;
    if (changes.isEmpty) return;

    final now = DateTime.now();
    final windowStart = _audioPathTransitionWindowStart;
    final windowAge = windowStart == null
        ? const Duration(days: 1)
        : now.difference(windowStart);
    if (!shouldLogAudioPathTransition(
      logsInWindow: _audioPathTransitionLogsInWindow,
      windowAge: windowAge,
    )) {
      return;
    }
    if (windowAge >= _audioPathTransitionLogWindow) {
      _audioPathTransitionWindowStart = now;
      _audioPathTransitionLogsInWindow = 0;
    }
    _audioPathTransitionLogsInWindow++;
    AppLog.instance.add('[AudioPath] $trigger: ${changes.join('; ')}');
  }

  Map<String, dynamic>? _mapValue(dynamic value) {
    if (value is Map<String, dynamic>) {
      return value;
    }
    if (value is Map) {
      return value.map((key, value) => MapEntry(key.toString(), value));
    }
    return null;
  }

  String? _stringValue(dynamic value) {
    return value is String && value.isNotEmpty ? value : null;
  }

  List<String> _stringListValue(dynamic value) {
    if (value is! List) return const [];
    return List.unmodifiable(
      value.whereType<String>().where((entry) => entry.isNotEmpty),
    );
  }

  int? _intValue(dynamic value) {
    return value is num ? value.toInt() : null;
  }

  double? _doubleValue(dynamic value) {
    return value is num ? value.toDouble() : null;
  }

  bool? _boolValue(dynamic value) {
    return value is bool ? value : null;
  }

  bool _isDetectedDapProfile(Map<String, dynamic>? profile) {
    final kind = _mapValue(profile?['kind']);
    return kind?['Dap'] is String;
  }

  String? _detectedDapBrand(Map<String, dynamic>? profile) {
    final kind = _mapValue(profile?['kind']);
    return _stringValue(kind?['Dap']);
  }

  void _startReplayTracking(
    Song song, {
    Duration initialPosition = Duration.zero,
  }) {
    _replayPlayTracker.startTrack(song.id, initialPosition: initialPosition);
  }

  bool _shouldPersistSong(Song? song) {
    return song != null && !song.isExternal;
  }

  bool _allowsFavoriteActions(Song? song) {
    return song != null && !song.isExternal;
  }

  void _clearReplayTracking() {
    _replayPlayTracker.clear();
  }

  Future<void> _trackMilestones(Song song) async {
    await _milestoneService.addListenSeconds(song.duration.inSeconds);
    final milestone = await _milestoneService.checkMilestones();
    if (milestone != null) {
      await _milestoneService.markMilestoneShown(milestone);
      pendingMilestoneNotifier.value = milestone;
    }
  }

  /// Records that the user was active today (advancing the day-streak) and
  /// checks for any milestone unlocked purely by opening the app — e.g. a
  /// streak tier. Called once at startup after the milestone notifier is
  /// wired so the celebration dialog can still fire.
  Future<void> recordActivityDayAndCheckMilestones() async {
    try {
      if (!await _appPreferencesService.getStreaksEnabled()) return;
      final streak = await _milestoneService.recordActivityDay();
      final milestone = await _milestoneService.checkMilestones();
      if (milestone != null) {
        await _milestoneService.markMilestoneShown(milestone);
        pendingMilestoneNotifier.value = milestone;
      }
      // Defer the streak popup when a milestone unlocks so the celebration
      // dialog owns the moment; it will fire on the next launch.
      final snoozed = await _milestoneService.isStreakPopupSnoozed();
      if (milestone == null &&
          !snoozed &&
          streak >= 1 &&
          streakPopupNotifier.value == null) {
        streakPopupNotifier.value = streak;
      }
    } catch (error) {
      // Startup bookkeeping is cosmetic and fire-and-forget: a storage
      // hiccup (or the database closing during shutdown) must not surface
      // as an uncaught async error.
      devLog('[Milestones] Startup streak check failed: $error');
    }
  }

  void _trackReplayProgress(Duration position) {
    final song = currentSongNotifier.value;
    if (song == null) {
      _clearReplayTracking();
      return;
    }

    if (!isPlayingNotifier.value) {
      _replayPlayTracker.syncPosition(songId: song.id, position: position);
      return;
    }

    final counted = _replayPlayTracker.onPositionChanged(
      songId: song.id,
      position: position,
    );
    if (counted && _shouldPersistSong(song)) {
      unawaited(_recentlyPlayedRepository.recordPlay(song.id));
      unawaited(_trackMilestones(song));
    }
  }

  @visibleForTesting
  void syncRustPlaybackStateForTesting() => _handleRustPlaybackStateChanged();

  void _handleRustPlaybackStateChanged() {
    if (_appRouterService.blocksLocalPlayback) return;
    if (!_usingRustBackend || _usbIdleSuspended) return;

    final rustState = _rustAudioService.stateNotifier.value;
    // The inactive state notification can arrive before the USB error.
    // Preserve the last playing DAC and position, not an old UI state.
    _captureActiveDirectUsbPlayback();
    // Treat buffering like playback for Android direct USB: releasing audio
    // focus while the Rust isochronous pump is still starting starves the
    // stream and surfaces as libusb I/O errors.
    final pipelineActive =
        rustState == RustPlaybackState.playing ||
        rustState == RustPlaybackState.crossfading ||
        rustState == RustPlaybackState.buffering;

    // The direct-USB engine reports through rustAudioService, and its
    // playbackState stream does not always flip the UI. Without this the
    // track plays while the UI still says paused, so the next press looks
    // like "resume" and the user has to press play twice.
    if (rustState != RustPlaybackState.idle &&
        isPlayingNotifier.value != pipelineActive) {
      if (!pipelineActive && _isDirectUsbPath) {
        _debugLog('[USB] Native playback became ${rustState.name}');
      }
      isPlayingNotifier.value = pipelineActive;
    }
    if (pipelineActive) _captureActiveDirectUsbPlayback();
    _syncUsbIdleReleaseTimer();

    unawaited(
      _syncUac2PlaybackStatus(
        currentSongNotifier.value,
        isPlaying: pipelineActive,
      ),
    );
  }

  @visibleForTesting
  Future<void> handleDirectUsbRuntimeFailureForTesting(String message) =>
      _handleDirectUsbRuntimeFailure(message);

  Future<void> _handleDirectUsbRuntimeFailure(String message) {
    if (_reservedAudioOutput != null) return Future.value();
    _midStreamUsbFallbackActive = true;
    final failedEngine = _rustEngine;
    final normalized = message.toLowerCase();
    final connectionLost =
        normalized.contains('usb dac disconnected') ||
        normalized.contains('code -4');
    if (!connectionLost) _cancelUsbReconnect();
    final intent = connectionLost ? _rememberDirectUsbPlayback() : null;
    final generation = _usbConnectionGeneration;
    return _enqueuePlaybackRequest(() async {
      try {
        if (_reservedAudioOutput != null ||
            generation != _usbConnectionGeneration ||
            _sessionManager.initializedMode !=
                AudioEngineType.usbDacExperimental ||
            !identical(failedEngine, _rustEngine)) {
          return;
        }
        await _pauseInternal(preserveUsbResumeIntent: true);
        await _tearDownDirectUsbForRecovery(
          reason: 'direct USB transport lost',
        );
        if (intent != null &&
            !await _appPreferencesService.getPauseOnUsbDacConnect() &&
            await _tryResumeDirectUsb(intent, generation)) {
          return;
        }
        _debugLog(
          '[USB] Direct playback paused after transport loss: $message',
        );
      } finally {
        _midStreamUsbFallbackActive = false;
      }
    });
  }

  void _setupRustAudioListeners() {
    if (_rustListenersAttached) return;
    _rustListenersAttached = true;

    _rustStateListener = _handleRustPlaybackStateChanged;
    _rustAudioService.stateNotifier.addListener(_rustStateListener!);

    _rustPositionListener = () {
      if (!_usingRustBackend) return;

      final pos = _rustAudioService.positionNotifier.value;
      _trackReplayProgress(pos);

      final now = DateTime.now();
      if (currentSongNotifier.value != null &&
          isPlayingNotifier.value &&
          now.difference(_lastNotificationUpdate) >=
              notificationProgressIntervalForVisibility(
                _appInForeground,
                batterySaverActive: _batterySaverActive,
              )) {
        _lastNotificationUpdate = now;
        _updateNotificationState();
      }
    };
    _rustAudioService.positionNotifier.addListener(_rustPositionListener!);

    _rustDurationListener = () {
      if (!_usingRustBackend) return;
    };
    _rustAudioService.durationNotifier.addListener(_rustDurationListener!);

    _rustAudioService.onTrackEnded = (source, nextPlaybackId) =>
        unawaited(handleRustTrackEnded(source, nextPlaybackId));
    _rustAudioService.onCrossfadeStarted = (from, to) {
      _debugLog('[crossfade] ENGINE TRIGGERED: ${from.path} -> ${to.path}');
      if (_usingRustBackend) unawaited(handleRustCrossfadeStarted(from, to));
    };
    _rustAudioService.onError = (message) {
      if (_appRouterService.blocksLocalPlayback) return;
      _debugLog('[PlayerService] Rust backend error: $message');
      // The in-flight direct-only attempt owns its startup failure. Do not
      // let the generic error listener queue a second recovery or fallback.
      if (_activeUsbReconnect != null ||
          _usbIdleSuspended ||
          _resumingIdleUsbOutput) {
        return;
      }
      if (Platform.isAndroid &&
          !_midStreamUsbFallbackActive &&
          currentEngineType == AudioEngineType.usbDacExperimental &&
          isDirectUsbTrackFormatRefusal(message)) {
        _debugLog(
          '[USB] Direct USB refused track format: $message; keeping Direct '
          'USB selected for compatible tracks',
        );
        unawaited(
          _refreshAudioOutputDiagnostics(
            reason: 'direct USB track format refused',
            activeSong: currentSongNotifier.value,
          ),
        );
        return;
      }
      if (Platform.isAndroid &&
          !_midStreamUsbFallbackActive &&
          currentEngineType == AudioEngineType.usbDacExperimental &&
          _isDirectUsbStartupRefusal(message)) {
        unawaited(_handleDirectUsbRuntimeFailure(message));
        return;
      }
      if (isDeadRustEngineError(message)) {
        final song = currentSongNotifier.value;
        final position = _lastPlaybackState?.position ?? Duration.zero;
        unawaited(() async {
          final revived = await _handleDeadRustEngineFailure(
            StateError(message),
            song: song,
            initialPosition: position,
          );
          if (!revived) {
            await _refreshAudioOutputDiagnostics(
              reason: 'Rust engine thread crash',
            );
          }
        }());
        return;
      }
      unawaited(_refreshAudioOutputDiagnostics(reason: 'Rust backend error'));
    };
  }

  void _bindPlaybackState() {
    _playbackDiagnosticsDebounceTimer?.cancel();
    _playbackDiagnosticsDebounceTimer = null;
    _playbackStateSubscription?.cancel();
    _playbackStateSubscription = _playbackManager.playbackState.listen((state) {
      if (_appRouterService.blocksLocalPlayback) return;
      _captureActiveDirectUsbPlayback();
      final previous = _lastPlaybackState;
      _lastPlaybackState = state;

      // When the engine attaches or reinitialises it briefly emits a null-track
      // transitional state before the real track loads. If the playlist is still
      // populated (songs are queued) we preserve the last known song in the
      // notifier so the mini-player and ambient background never flash to black.
      // We only truly clear the song notifier when the playlist itself is empty
      // (i.e. the user explicitly stopped all playback).
      final incomingTrack =
          state.currentTrack ??
          (_playlist.isNotEmpty ? currentSongNotifier.value : null);
      if (currentSongNotifier.value != incomingTrack) {
        currentSongNotifier.value = incomingTrack;
      }
      if (isPlayingNotifier.value != state.isPlaying) {
        isPlayingNotifier.value = state.isPlaying;
      }
      _syncPositionSaveTimerWithPlayback(
        isPlaying: state.isPlaying,
        wasPlaying: previous?.isPlaying ?? false,
      );
      if (!_suppressPositionUpdatesFromEngine &&
          positionNotifier.value != state.position) {
        positionNotifier.value = state.position;
        if (isAbRepeatActive) {
          checkAbRepeatBoundary(state.position);
        }
      }
      if (bufferedPositionNotifier.value != state.bufferedPosition) {
        bufferedPositionNotifier.value = state.bufferedPosition;
      }
      if (durationNotifier.value != state.duration) {
        durationNotifier.value = state.duration;
      }

      final shouldUseRust = state.engine.usesRustBackend;
      if (_usingRustBackend != shouldUseRust) {
        _usingRustBackend = shouldUseRust;
      }
      final shouldTrackReplayFromState = shouldTrackReplayFromPlaybackState(
        usingRustBackend: shouldUseRust,
        previousPosition: previous?.position,
        currentPosition: state.position,
      );

      final previousTrackId = previous?.currentTrack?.id;
      final currentTrackId = state.currentTrack?.id;
      final shouldSyncLoopedNotification =
          shouldSyncNotificationForRepeatOneLoop(
            loopMode: loopModeNotifier.value,
            sameTrack:
                previousTrackId != null && previousTrackId == currentTrackId,
            previousPosition: _lastPosition,
            currentPosition: state.position,
            trackDuration: state.duration,
          );
      if (previousTrackId != currentTrackId) {
        if (currentTrackId != null && currentTrackId == _restoredSongId) {
          _clearRestoredPlaybackContext(songId: currentTrackId);
        }
        if (_autoSyncGuardSongId != null &&
            _autoSyncGuardSongId == currentTrackId) {
          _clearAutoSyncGuard();
        }
        if (state.currentTrack != null) {
          _debugLog('[Playback] Track changed: ${state.currentTrack!.title}');
        } else {
          _debugLog('[Playback] Track cleared');
        }
        if (state.currentTrack != null) {
          _syncCurrentIndexToTrack(state.currentTrack!);
          _startReplayTracking(
            state.currentTrack!,
            initialPosition: state.position,
          );
          // just_audio keeps its own volume per player: fold the new track's
          // ReplayGain in whenever playback advances (auto-advance incl.).
          if (!_usingRustBackend) {
            unawaited(_applyReplayGainForSystemTier(state.currentTrack!));
          }
          unawaited(
            _syncUac2PlaybackStatus(
              state.currentTrack,
              isPlaying: state.isPlaying,
            ),
          );
          unawaited(_updateNotificationState());
          unawaited(
            _savePosition(song: state.currentTrack, position: state.position),
          );
          _maybeRerouteTrackToRustDecoder(
            state.currentTrack!,
            position: state.position,
          );
        } else {
          _clearReplayTracking();
        }
      } else if (previous?.isPlaying != state.isPlaying &&
          state.currentTrack != null) {
        unawaited(_updateNotificationState());
      }

      if (shouldSyncLoopedNotification && state.currentTrack != null) {
        _lastNotificationUpdate = DateTime.now();
        unawaited(_updateNotificationState());
      }

      if (shouldTrackReplayFromState) {
        _trackReplayProgress(state.position);
      }

      _lastPosition = state.position;

      _checkPlaybackDesync(state);

      final criticalDiagnosticsChange =
          previous == null ||
          previous.engine != state.engine ||
          previous.currentTrack?.id != state.currentTrack?.id ||
          previous.isPlaying != state.isPlaying;
      if (criticalDiagnosticsChange) {
        _playbackDiagnosticsDebounceTimer?.cancel();
        _playbackDiagnosticsDebounceTimer = null;
        unawaited(
          _refreshAudioOutputDiagnostics(
            reason: 'playback state changed',
            activeSong: state.currentTrack,
          ),
        );
      } else {
        // A 50 ms progress stream must not continually reset this deadline:
        // USB stability/payload checks become ready after the startup snapshot.
        _playbackDiagnosticsDebounceTimer = coalescePlaybackDiagnosticsRefresh(
          pending: _playbackDiagnosticsDebounceTimer,
          interval: _playbackDiagnosticsDebounce,
          refresh: () {
            _playbackDiagnosticsDebounceTimer = null;
            final snap = _lastPlaybackState;
            unawaited(
              _refreshAudioOutputDiagnostics(
                reason: 'playback state changed',
                activeSong: snap?.currentTrack,
              ),
            );
          },
        );
      }
    });
  }

  Future<void> refreshNotificationState() {
    return _updateNotificationState();
  }

  // ponytail: remote volume ticks can be rapid (slider drags); keep them on the
  // lightweight cast-only notification path instead of a full metadata refresh.
  void _onRemoteVolumeChanged() {
    final v = _castingService.remoteVolumeNotifier.value;
    unawaited(
      _notificationService.updateCastState(
        isCasting: _castingService.isActive,
        castDeviceName: _castingService.activeDevice?.name,
        castVolumePercent: v == null ? null : (v * 100).round(),
      ),
    );
  }

  /// Toggles the current song's favorite state and refreshes the notification.
  /// Shared by the notification button and the car.
  Future<void> toggleCurrentFavorite() => _toggleFavoriteFromNotification();

  Future<void> _toggleFavoriteFromNotification() async {
    final song = currentSongNotifier.value;
    if (_allowsFavoriteActions(song)) {
      await _favoritesService.toggleFavorite(song!.id);
      _updateNotificationState();
      favoriteNotificationToggleNotifier.value++;
    }
  }

  Future<void> _updateNotificationState() async {
    final song = currentSongNotifier.value;
    if (song == null) return;

    var isFav = false;
    if (_allowsFavoriteActions(song)) {
      try {
        isFav = await _favoritesService.isFavorite(song.id);
      } catch (e) {
        _debugLog('Failed to load favorite state: $e');
      }
    }

    int? notificationColor;
    try {
      final colorMode = await _albumColorModePreferenceService.getMode();
      if (colorMode != AlbumColorMode.off &&
          song.albumArt != null &&
          song.albumArt!.isNotEmpty) {
        final songId = song.id;
        if (songId == _lastNotificationColorSongId &&
            _lastNotificationColor != null) {
          notificationColor = _lastNotificationColor;
        } else {
          final color = await _colorExtractionService.extractDominantColor(
            song.albumArt,
          );
          if (color != null) {
            notificationColor = color.toARGB32();
            _lastNotificationColor = notificationColor;
            _lastNotificationColorSongId = songId;
          }
        }
      }
    } catch (e) {
      _debugLog('Failed to extract notification color: $e');
    }

    await _notificationService.updateNotification(
      song: song,
      isPlaying: isPlayingNotifier.value,
      duration: durationNotifier.value,
      position: positionNotifier.value,
      isShuffle: isShuffleNotifier.value,
      loopMode: loopModeNotifier.value.sessionRepeat,
      isFavorite: isFav,
      color: notificationColor,
      isCasting: _castingService.isActive,
      castDeviceName: _castingService.activeDevice?.name,
      castVolumePercent: _castingService.remoteVolumeNotifier.value == null
          ? null
          : (_castingService.remoteVolumeNotifier.value! * 100).round(),
    );

    await _showFloatingPlayerOverlay();
  }

  Future<void> _onSongFinished({
    SourceIdentity? endedSource,
    BigInt? nextPlaybackId,
  }) {
    return _enqueuePlaybackRequest(
      () => _onSongFinishedInternal(
        endedSource: endedSource,
        nextPlaybackId: nextPlaybackId,
      ),
    );
  }

  @visibleForTesting
  Future<void> handleRustTrackEnded(
    SourceIdentity source,
    BigInt? nextPlaybackId,
  ) async {
    if (!_usingRustBackend) return;
    await _onSongFinished(endedSource: source, nextPlaybackId: nextPlaybackId);
  }

  @visibleForTesting
  Future<void> handleRustCrossfadeStarted(
    SourceIdentity from,
    SourceIdentity to,
  ) => _enqueuePlaybackRequest(() => _onCrossfadeStarted(from, to));

  Future<void> _onSongFinishedInternal({
    SourceIdentity? endedSource,
    BigInt? nextPlaybackId,
  }) async {
    _debugLog(
      '_onSongFinished: loopMode=${loopModeNotifier.value}, currentIndex=$_currentIndex, playlistLength=${_playlist.length}, usingRustBackend=$_usingRustBackend, endedPath=${endedSource?.path}',
    );
    _debugLog(
      '[crossfade] completion: gapless=$_isGaplessActive, '
      'active=$_isCrossfadeActive, '
      'preference=${_rustAudioService.crossfadeEnabledNotifier.value}, '
      'locked=$isBitPerfectProcessingLocked, '
      'duration=${_rustAudioService.crossfadeDurationNotifier.value}s, '
      'handoff=${_isGaplessActive || _isCrossfadeActive ? "native" : "manual"}',
    );

    if (endedSource != null) {
      if (!_usingRustBackend) return;
      final acceptedId = _rustAudioService.acceptedPlaybackId;
      if (_crossfadeUiHandoffFrom == endedSource) {
        _crossfadeUiHandoffFrom = null;
        if (nextPlaybackId != null && nextPlaybackId == acceptedId) {
          // The UI already follows the incoming track. Only now can we
          // replace the native successor slot without disturbing the fade.
          unawaited(_queueNextTrackForGapless());
          if (isPlayingNotifier.value) _updateNotificationState();
          return;
        }
      }
      // This is checked when the serialized request runs, not at event poll
      // time. A newly accepted play may use the exact same file and CUE range.
      if (endedSource.playbackId != acceptedId) {
        _debugLog(
          'Ignoring completion for superseded play: ${endedSource.path}',
        );
        return;
      }
      if (nextPlaybackId == null) {
        _lastActiveUsbPlayback = null;
        _usbReconnectIntent = null;
      }
    }

    // A handoff can already have happened before Repeat One was enabled,
    // even if the crossfade-start event hasn't moved the UI yet.
    if (nextPlaybackId != null || _isGaplessActive || _isCrossfadeActive) {
      await _handleGaplessTrackEnded(nextPlaybackId: nextPlaybackId);
      return;
    }

    if (!shouldHandleManualCompletion(
      usingRustBackend: _usingRustBackend,
      loopMode: loopModeNotifier.value,
    )) {
      _debugLog('_onSongFinished: skipping manual completion handling');
      return;
    }

    if (loopModeNotifier.value == LoopMode.stopAfterCurrent) {
      _debugLog('_onSongFinished: stopAfterCurrent, pausing');
      trackCompletionNotifier.value++;
      await _pauseInternal();
      await _seekInternal(Duration.zero);
      // Paused checkpoints no longer refresh this; persist the rewind
      // explicitly instead of leaving the end-of-track position saved.
      await _savePosition(position: Duration.zero);
      return;
    }

    if (loopModeNotifier.value == LoopMode.one) {
      final songToReplay = currentSongNotifier.value ?? _songAtCurrentIndex();
      if (songToReplay != null) {
        _debugLog('_onSongFinished: LoopMode.one, replaying current song');
        trackCompletionNotifier.value++;
        await _playInternal(songToReplay, restartingCompletedTrack: true);
      }
    } else {
      _debugLog('_onSongFinished: Calling next()');
      await _nextInternal();
    }
  }

  /// The engine has begun fading the queued successor in. Move the playlist UI
  /// to the incoming track immediately so the app follows the audible handoff
  /// instead of waiting for the outgoing track's TrackEnded event (which now
  /// only queues the following successor).
  Future<void> _onCrossfadeStarted(
    SourceIdentity from,
    SourceIdentity to,
  ) async {
    if (!_usingRustBackend || _playlist.isEmpty || _currentIndex < 0) return;
    if (_crossfadeUiHandoffFrom == from) return;
    if (from.playbackId != _rustAudioService.acceptedPlaybackId) return;

    final fromSong = currentSongNotifier.value;
    if (fromSong == null) return;

    // The completion path owns the pause-and-rewind behaviour; do not move the
    // UI for a fade that is about to be stopped.
    if (loopModeNotifier.value == LoopMode.stopAfterCurrent) return;

    // The engine only fades into the successor queued by
    // _queueNextTrackForGapless, which follows linear playlist order.
    final isLastTrack = _currentIndex >= _playlist.length - 1;
    final nextIndex = isLastTrack ? 0 : _currentIndex + 1;
    if (nextIndex == _currentIndex) return;
    final nextSong = _playlist[nextIndex];
    // An HTTP source uses a native label, not the path of a local cache file.
    final nextResolved = nextSong.isNetworkSource
        ? null
        : await _resolveRustPath(nextSong);
    if (nextResolved != null &&
        !matchesPlaybackSource(nextSong, nextResolved, to)) {
      return;
    }
    if (_rustAudioService.currentSource?.playbackId != to.playbackId) return;

    _crossfadeUiHandoffFrom = from;
    _rustAudioService.acceptNativeHandoff(to.playbackId);
    _setCurrentIndex(nextIndex);
    currentSongNotifier.value = nextSong;
    // Keep the engine's reported track in sync so playback-state emissions
    // cannot revert the UI to the outgoing song while the fade finishes.
    _playbackManager.updateTrack(nextSong);
    _consumeQueueEntryAt(_currentIndex);
    _updatePriorityAnchor();
    if (isPlayingNotifier.value) {
      _updateNotificationState();
    }
    _debugLog(
      '[crossfade] UI handoff at fade start: ${fromSong.title} -> '
      '${nextSong.title}',
    );
  }

  Future<void> _handleGaplessTrackEnded({BigInt? nextPlaybackId}) async {
    if (_playlist.isEmpty) return;

    if (loopModeNotifier.value == LoopMode.stopAfterCurrent) {
      trackCompletionNotifier.value++;
      await _pauseInternal();
      await _seekInternal(Duration.zero);
      await _savePosition(position: Duration.zero);
      return;
    }

    if (_currentIndex < _playlist.length - 1) {
      _setCurrentIndex(_currentIndex + 1);
    } else if (nextPlaybackId != null) {
      // Native look-ahead only queues index zero at the end of a playlist.
      // Preserve that handoff even if the loop mode changed meanwhile.
      _setCurrentIndex(0);
    } else if (shuffleModeNotifier.value == ShuffleMode.songsAndCategories ||
        shuffleModeNotifier.value == ShuffleMode.categories) {
      await _advanceToRandomCategory();
      return;
    } else if (loopModeNotifier.value == LoopMode.all) {
      _setCurrentIndex(0);
    } else if (loopModeNotifier.value.isAdvanceMode) {
      await _advanceForMode(loopModeNotifier.value);
      return;
    } else {
      await _handleQueueEnd();
      return;
    }

    final currentSong = _songAtCurrentIndex();
    if (currentSong == null) return;
    if (nextPlaybackId == null) {
      await _playSongAtCurrentIndex();
      return;
    }

    final expectedPath = currentSong.isNetworkSource
        ? null
        : await _resolveRustPath(currentSong);
    final engineSource = _rustAudioService.currentSource;
    if (engineSource?.playbackId == nextPlaybackId &&
        expectedPath != null &&
        !matchesPlaybackSource(currentSong, expectedPath, engineSource)) {
      _debugLog(
        '[crossfade] reloading ${currentSong.title} after handoff mismatch',
      );
      await _playSongAtCurrentIndex();
      return;
    }

    // The successor may itself have ended before Dart handles this event.
    // Adopt its playback ID so its own EOF can drive the next decision.
    _rustAudioService.acceptNativeHandoff(nextPlaybackId);
    currentSongNotifier.value = currentSong;
    _playbackManager.updateTrack(currentSong);
    _consumeQueueEntryAt(_currentIndex);
    _updatePriorityAnchor();
    unawaited(_queueNextTrackForGapless());

    if (isPlayingNotifier.value) {
      _updateNotificationState();
    }
  }

  Future<void> _stopPlayback() {
    _cancelUsbReconnect();
    _wasPlayingBeforeAudioInterruption = false;
    _audioInterruptionGeneration++;
    return _enqueuePlaybackRequest(_stopPlaybackInternal);
  }

  Future<void> _stopPlaybackInternal() async {
    _cancelUsbReconnect();
    _crossfadeUiHandoffFrom = null;
    _cancelUsbIdleReleaseTimer();
    _stopPositionSaveTimer();
    await _savePosition();
    _clearReplayTracking();
    _updatePriorityAnchor();
    try {
      await _playbackManager.stop();
    } catch (e) {
      _debugLog('Stop failed: $e');
    }
    _releasedUsbOutput = null;
    isPlayingNotifier.value = false;
    await _notificationService.hideNotification();
    _updatePriorityAnchor();
    if (currentEngineType != AudioEngineType.usbDacExperimental) {
      await _deactivateAndroidAudioSession();
    }
    await _refreshAudioOutputDiagnostics(reason: 'playback stopped');
    cancelSleepTimer();
  }

  void _onAppRouterOwnershipChanged() {
    _updateMotionArtSuppression();
    if (!_appRouterService.blocksLocalPlayback) return;
    ++_audioOutputDiagnosticsGeneration;
    audioOutputDiagnosticsNotifier.value = null;
    _cancelUsbReconnect();
    _cancelUsbIdleReleaseTimer();
    _wasPlayingBeforeAudioInterruption = false;
    _audioInterruptionGeneration++;
  }

  Future<void> prepareForAppRouter() => _prepareForExternalAudio('App Router');

  Future<void> prepareForTvListening() =>
      _prepareForExternalAudio('TV Listening');

  /// Stop normal playback and keep the queue intact while Listening Lab uses
  /// the current output route. Unlike external audio handoff, the engine stays
  /// attached so the lab inherits the active output configuration.
  Future<void> prepareForListeningLab() async {
    if (_castingService.isActive) {
      throw StateError('Stop casting before starting Listening Lab.');
    }
    final owner = _reservedAudioOutput;
    if (owner != null) {
      throw StateError('Stop $owner before starting Listening Lab.');
    }
    await _audioInitInFlight;
    await _physicalOutputGuardInFlight;
    await _stopPlayback();
  }

  /// Resolve a local library song to a filesystem path the Rust lab decoder
  /// can open. Network, DSD, and WavPack sources stay out of the offline lab.
  Future<String> resolvePathForListeningLab(Song song) async {
    if (_castingService.isActive) {
      throw StateError('Stop casting before starting Listening Lab.');
    }
    final owner = _reservedAudioOutput;
    if (owner != null) {
      throw StateError('Stop $owner before starting Listening Lab.');
    }
    if (song.isNetworkSource) {
      throw StateError('network_source');
    }
    if (song.isDsd || song.isWavPack) {
      throw StateError('unsupported_format');
    }
    final path = await _resolveRustPath(song);
    if (path == null || path.isEmpty) {
      throw StateError('missing_file');
    }
    return path;
  }

  /// The receiving service reserves playback before this serialized handoff.
  /// Release direct USB and managed audio while keeping the playlist and mode.
  Future<void> _prepareForExternalAudio(String feature) {
    _cancelUsbReconnect();
    _wasPlayingBeforeAudioInterruption = false;
    _audioInterruptionGeneration++;
    return _enqueuePlaybackRequest(() async {
      if (_castingService.isActive) {
        throw StateError('Stop casting before starting $feature.');
      }
      await _audioInitInFlight;
      await _physicalOutputGuardInFlight;
      final song = currentSongNotifier.value;
      final position = positionNotifier.value;
      await _stopPlaybackInternal();
      await _playbackManager.detachEngine(disposeCurrent: false);
      await _disposeUsbEngine();
      await _disposeAndroidEngine();
      _usingRustBackend = false;
      await _deactivateAndroidAudioSession();
      await _uac2Service.releaseAndroidDirectUsbRuntime();
      _sessionManager.markEngineDetached();
      if (song != null) _rememberRestoredPlaybackContext(song, position);
      audioOutputDiagnosticsNotifier.value = null;
    }, propagateErrors: true);
  }

  Future<void> _requireLocalPlayback() async {
    await _appRouterService.initialize();
    await _appRouterService.refresh();
    final owner = _reservedAudioOutput;
    if (owner != null) {
      isNetworkLoadingNotifier.value = false;
      throw StateError('Stop $owner before playing music in Flick.');
    }
  }

  String? get _reservedAudioOutput {
    if (_appRouterService.blocksLocalPlayback) return 'App Router';
    if (TvListeningService.instance.blocksLocalPlayback) return 'TV Listening';
    return null;
  }

  void _requireUnreservedAudioOutput() {
    final owner = _reservedAudioOutput;
    if (owner != null) throw StateError('$owner owns audio output.');
  }

  /// Build audio sources for the playlist (gapless playback).
  // ignore: deprecated_member_use
  Future<just_audio.ConcatenatingAudioSource> _buildAudioSources() async {
    if (_playlist.isEmpty) {
      // ignore: deprecated_member_use
      return just_audio.ConcatenatingAudioSource(children: const []);
    }

    const batchSize = 12;
    final sources = <just_audio.AudioSource>[];

    for (var start = 0; start < _playlist.length; start += batchSize) {
      final end = (start + batchSize).clamp(0, _playlist.length);
      final batch = _playlist.sublist(start, end);
      final resolvedBatch = await Future.wait(
        batch.map(
          (song) => _buildAudioSourceForSong(song, probeLocalAccess: false),
        ),
      );
      sources.addAll(resolvedBatch);
    }

    // ignore: deprecated_member_use
    _audioSourceSequence = just_audio.ConcatenatingAudioSource(
      children: sources,
    );
    return _audioSourceSequence!;
  }

  Future<just_audio.AudioSource> _buildAudioSourceForSong(
    Song song, {
    bool probeLocalAccess = true,
  }) async {
    if (song.filePath == null && song.mediaStoreUri == null) {
      return just_audio.AudioSource.uri(Uri.parse(''));
    }

    // Playlist construction must not fail because one non-current row is
    // temporarily unreadable. The strict preflight runs before playback of the
    // selected track; here an unresolved row keeps its stored URI so ExoPlayer
    // can play it if the path's storage grant is only missing for direct paths.
    String? resolvedSource;
    if (!song.isNetworkSource) {
      resolvedSource = probeLocalAccess
          ? await _tryAccessibleLocalSource(song)
          : _preferredLocalSourceWithoutProbe(song);
    }
    final streamSource = _streamSourceForSong(song, sourcePath: resolvedSource);
    if (streamSource != null) {
      // Clipping is folded into the virtual WAV layout; ClippingAudioSource
      // cannot wrap a StreamAudioSource (it requires a UriAudioSource).
      return streamSource;
    }

    if (song.isNetworkSource) {
      final needsClipping =
          song.startOffsetMs != null || song.endOffsetMs != null;
      final protected = NetworkProtocol.usesAuthenticatedHttp(song.sourceType);
      final remote = RemoteSourceService.instance;
      final stream = protected && needsClipping
          ? null
          : await remote.resolveHttpPlayback(song);
      if (stream != null) {
        if (!protected && stream.headers.isEmpty) {
          return clipPlaybackSource(
            song,
            just_audio.AudioSource.uri(Uri.parse(stream.url)),
          );
        }
        if (!needsClipping) {
          return AuthenticatedHttpAudioSource(
            resolve: () => remote.resolveHttpPlayback(song),
          );
        }
      }
    }

    // ClippingAudioSource requires a URI. A clipped authenticated track uses
    // the original cached file rather than handing ExoPlayer credentials.
    final path = await _resolvePreparedPlaybackPath(
      song,
      resolvedSource: resolvedSource ?? song.filePath ?? song.mediaStoreUri,
    );
    final uri = path == null || path.isEmpty ? Uri() : _toPlaybackUri(path);
    return clipPlaybackSource(song, just_audio.AudioSource.uri(uri));
  }

  /// Cheap source choice for non-current playlist rows. A MediaStore URI is
  /// handed directly to ExoPlayer (no probe/staging) when no WAV streaming is
  /// needed; WAV-streamed formats keep the raw path to avoid staging on every
  /// advance. The selected track is still strictly checked before playback.
  String? _preferredLocalSourceWithoutProbe(Song song) {
    final filePath = song.filePath?.trim();
    final mediaStoreUri = song.mediaStoreUri?.trim();
    final hasMediaStoreUri =
        mediaStoreUri != null && mediaStoreUri.startsWith('content://');
    if (hasMediaStoreUri && !_shouldConvertToWav(song)) {
      return mediaStoreUri;
    }
    if (filePath != null && filePath.isNotEmpty) return filePath;
    return mediaStoreUri == null || mediaStoreUri.isEmpty
        ? null
        : mediaStoreUri;
  }

  /// Decodes ALAC/M4A/AIFF through the Rust engine without writing a WAV.
  ///
  /// Everything else keeps the existing direct-URI path: only formats that
  /// previously forced an eager `wav_cache` conversion are streamed, so
  /// external handoffs and unsupported content URIs are untouched.
  just_audio.AudioSource? _streamSourceForSong(
    Song song, {
    String? sourcePath,
  }) {
    if (kIsWeb || song.isNetworkSource || !_shouldConvertToWav(song)) {
      return null;
    }
    final filePath = sourcePath ?? song.filePath;
    if (filePath == null || filePath.isEmpty) return null;
    final startOffsetMs = song.startOffsetMs;
    return WavStreamAudioSource(
      filePath: filePath,
      durationHint: song.duration,
      extensionHint: _preferredExtension(song),
      startOffset: startOffsetMs != null && startOffsetMs > 0
          ? Duration(milliseconds: startOffsetMs)
          : null,
      endOffset: song.endOffsetMs != null && song.endOffsetMs! > 0
          ? Duration(milliseconds: song.endOffsetMs!)
          : null,
    );
  }

  Future<void> _insertIntoAudioSequence(int playlistIndex, Song song) async {
    if (_usingRustBackend || _audioSourceSequence == null) return;
    final source = await _buildAudioSourceForSong(
      song,
      probeLocalAccess: false,
    );
    _audioSourceSequence!.insert(playlistIndex, source);
  }

  void _removeFromAudioSequence(int playlistIndex) {
    if (_usingRustBackend || _audioSourceSequence == null) return;
    if (playlistIndex < _audioSourceSequence!.children.length) {
      _audioSourceSequence!.removeAt(playlistIndex);
    }
  }

  Future<String?> _resolvePreparedPlaybackPath(
    Song song, {
    String? resolvedSource,
  }) async {
    final filePath = song.filePath;
    if (song.isNetworkSource) {
      if (filePath == null || filePath.isEmpty) return null;
      // Network songs always play from the local network cache: a cache hit
      // is instant (gapless/crossfade handoff), a miss downloads first.
      return RemoteSourceService.instance.ensureLocal(song);
    }

    final selectedSource =
        resolvedSource ?? await _requireAccessibleLocalSource(song);
    if (selectedSource.isEmpty) return null;

    final sourceKey = selectedSource;
    var resolvedPath = selectedSource;
    final parsed = Uri.tryParse(selectedSource);
    final isAndroidContentUri =
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        parsed?.scheme == 'content';

    final needsWavWork = isAndroidContentUri || _shouldConvertToWav(song);
    if (needsWavWork) {
      final normalizedType = _playbackFileType(song);
      _debugLog(
        '[WAV-conv] resolve path: file=${song.title} '
        'normType=$normalizedType engine=$currentEngineType '
        'isContentUri=$isAndroidContentUri shouldConvert=${_shouldConvertToWav(song)}',
      );
    }

    if (isAndroidContentUri && _shouldStageContentUriForPlayback(song)) {
      final stagedPath = await _stageContentUriForPlayback(
        selectedSource,
        extensionHint: _preferredExtension(song),
      );
      _debugLog('[WAV-conv] staged: ${stagedPath ?? "null"}');
      if (stagedPath != null) {
        resolvedPath = stagedPath;
      }
    }

    if (_shouldConvertToWav(song)) {
      final convertedPath = await _convertPlaybackPathToWav(
        sourceKey: sourceKey,
        sourcePath: resolvedPath,
      );
      _debugLog(
        '[WAV-conv] converted: ${convertedPath ?? "null (fallback to native)"}',
      );
      if (convertedPath != null) {
        resolvedPath = convertedPath;
      }
    }

    if (needsWavWork) {
      _debugLog('[WAV-conv] final resolved path: $resolvedPath');
    }
    return resolvedPath;
  }

  bool _shouldStageForPlayback(Song song) {
    final normalized = _playbackFileType(song);
    return normalized == 'm4a' || normalized == 'aiff';
  }

  bool _shouldStageContentUriForPlayback(Song song) {
    return song.isExternal || _shouldStageForPlayback(song);
  }

  Future<String?> _stageContentUriForPlayback(
    String uri, {
    required String extensionHint,
  }) async {
    final cached = _stagedPlaybackPathCache[uri];
    try {
      if (cached != null && cached.isNotEmpty && await File(cached).exists()) {
        return cached;
      }
      final stagedPath = await stagePlaybackUri(
        uri,
        extensionHint: extensionHint,
      );
      if (stagedPath != null && stagedPath.isNotEmpty) {
        _stagedPlaybackPathCache[uri] = stagedPath;
        return stagedPath;
      }
    } catch (e) {
      _debugLog('Failed to stage content URI for playback: $e');
      AppLog.instance.add('[Playback] Content URI staging failed: $e');
    }
    return null;
  }

  String _preferredExtension(Song song) {
    final fileType = _playbackFileType(song);
    if (fileType == 'aiff' || fileType == 'm4a') return fileType;
    if (RegExp(r'^[a-z0-9]+$').hasMatch(fileType) && fileType.isNotEmpty) {
      return fileType;
    }

    final filePath = song.filePath;
    if (filePath != null) {
      final extension = extractPlaybackPathExtension(filePath);
      if (extension.isNotEmpty) {
        return extension;
      }
    }
    return 'm4a';
  }

  Uri _toPlaybackUri(String rawPath) {
    // Handle Windows absolute paths like C:\Music\song.flac.
    if (RegExp(r'^[a-zA-Z]:\\').hasMatch(rawPath)) {
      return Uri.file(rawPath, windows: true);
    }

    final parsed = Uri.tryParse(rawPath);
    if (parsed != null && parsed.scheme.isNotEmpty) {
      return parsed;
    }

    // Local filesystem path.
    return Uri.file(rawPath);
  }

  bool _shouldConvertToWav(Song song) {
    // ponytail: standard engine also routes ALAC/AIFF via the Rust converter.
    // AAC-in-M4A fails the Symphonia probe (no default AAC), lands in
    // _unsupportedWavConversionSources, and falls back to the staged M4A
    // path so ExoPlayer plays it natively. Probe, not extension, decides A/B.
    final normalized = _playbackFileType(song);
    return normalized == 'm4a' || normalized == 'aiff';
  }

  Future<String?> _convertPlaybackPathToWav({
    required String sourceKey,
    required String sourcePath,
  }) async {
    if (_unsupportedWavConversionSources.contains(sourceKey)) {
      return null;
    }

    final cached = _convertedPlaybackPathCache[sourceKey];
    if (cached != null && cached.isNotEmpty) {
      final cachedFile = Uri.file(cached).toFilePath();
      if (await File(cachedFile).exists()) {
        return cached;
      }
      _convertedPlaybackPathCache.remove(sourceKey);
    }

    final playbackUri = _toPlaybackUri(sourcePath);
    if (playbackUri.scheme != 'file') {
      _debugLog('[WAV-conv] skipping: not a file: scheme');
      return null;
    }

    final localPath = playbackUri.toFilePath();

    // Persistent cache: reuse a previously converted WAV, skipping probe +
    // conversion. Avoids re-reading/re-converting every launch.
    final persisted = await AlacConverterService.tryGetCachedWav(localPath);
    if (persisted != null) {
      _convertedPlaybackPathCache[sourceKey] = persisted;
      _debugLog('[WAV-conv] using persisted cache: $persisted');
      return persisted;
    }

    _debugLog(
      '[WAV-conv] convert check: sourceScheme=${playbackUri.scheme} '
      'sourcePath=$sourcePath',
    );
    final canConvert = await AlacConverterService.canConvertToWavFile(
      localPath,
    );
    _debugLog('[WAV-conv] canConvert=$canConvert localPath=$localPath');
    if (!canConvert) {
      _unsupportedWavConversionSources.add(sourceKey);
      return null;
    }

    try {
      final convertedPath = await AlacConverterService.convertToWavFile(
        localPath,
      );
      _convertedPlaybackPathCache[sourceKey] = convertedPath;
      _unsupportedWavConversionSources.remove(sourceKey);
      _debugLog('[WAV-conv] success: $convertedPath');
      return convertedPath;
    } catch (e) {
      _unsupportedWavConversionSources.add(sourceKey);
      _debugLog('Failed to convert playback path to WAV: $e');
      return null;
    }
  }

  String _playbackFileType(Song song) {
    return canonicalPlaybackFileType(
      fileType: song.fileType,
      filePath: song.filePath,
    );
  }

  final LinkedHashSet<NetworkCacheLease> _networkPathLeases =
      LinkedHashSet<NetworkCacheLease>();

  String _retainNetworkPlaybackPath(String path) {
    final lease = NetworkCacheService.retainPath(path);
    _networkPathLeases.add(lease);
    while (_networkPathLeases.length > 4) {
      final oldest = _networkPathLeases.first;
      _networkPathLeases.remove(oldest);
      oldest.release();
    }
    return path;
  }

  void _releaseNetworkPathLeases() {
    for (final lease in _networkPathLeases) {
      lease.release();
    }
    _networkPathLeases.clear();
  }

  Future<String?> _resolveRustPath(Song song) async {
    final resolvedPath = await _resolvePreparedPlaybackPath(song);
    if (resolvedPath == null || resolvedPath.isEmpty) return null;

    final uri = _toPlaybackUri(resolvedPath);
    if (uri.scheme == 'file') {
      final localPath = uri.toFilePath();
      return song.isNetworkSource
          ? _retainNetworkPlaybackPath(localPath)
          : localPath;
    }

    if (uri.scheme == 'content') {
      final stagedPath = await _stageContentUriForPlayback(
        resolvedPath,
        extensionHint: _preferredExtension(song),
      );
      if (stagedPath != null && stagedPath.isNotEmpty) {
        return stagedPath;
      }
      AppLog.instance.add(
        '[Playback] Rust source unavailable: "${song.title}" content URI '
        'could not be staged (SAF access missing?)',
      );
      throw PlaybackSourceAccessException(
        songId: song.id,
        title: song.title,
        status: LocalPlaybackSourceStatus.unavailable,
        diagnostic: 'content URI staging failed',
      );
    }

    if (uri.scheme.isEmpty) {
      return resolvedPath;
    }

    return null;
  }

  Future<String> _requireAccessibleLocalSource(Song song) async {
    final resolution = await _playbackSourceResolver.resolve(song);
    final source = resolution.source;
    if (source != null) return source;
    throw PlaybackSourceAccessException(
      songId: song.id,
      title: song.title,
      status: resolution.failureReason,
      diagnostic: resolution.diagnostic,
    );
  }

  Future<String?> _tryAccessibleLocalSource(Song song) async {
    try {
      return (await _playbackSourceResolver.resolve(song)).source;
    } catch (_) {
      return null;
    }
  }

  Future<void> _prepareImmediatePlaybackAsset(Song song) async {
    final localSource = song.isNetworkSource
        ? null
        : await _requireAccessibleLocalSource(song);
    if (!_usingRustBackend &&
        _streamSourceForSong(song, sourcePath: localSource) != null) {
      // The just_audio stream source stages/decodes lazily; pre-converting
      // here would write the WAV that source exists to avoid.
      return;
    }
    if (!_shouldStageContentUriForPlayback(song) &&
        !_shouldConvertToWav(song)) {
      return;
    }

    await _resolvePreparedPlaybackPath(song, resolvedSource: localSource);
  }

  RustAudioEngine _createRustEngine(AudioEngineType playbackMode) {
    return RustAudioEngine(
      playbackMode: playbackMode,
      rustAudioService: _rustAudioService,
      ensureInitialized: () => _ensureRustEngineInitialized(playbackMode),
      resolvePlaybackPath: _resolveRustPath,
      resolveHttpSource: _resolveRustHttpSource,
      disposeEngine: _disposeUsbEngine,
      requestAudioFocus: playbackMode == AudioEngineType.usbDacExperimental
          ? null
          : _activateAudioSessionForRustEngine,
      canStartPlayback: () {
        final reconnect = _activeUsbReconnect;
        return reconnect == null || _isUsbReconnectRouteCurrent(reconnect);
      },
    );
  }

  /// HTTP-first source resolver for network songs. Returns null for local
  /// songs or protocols without byte-range support (then the engine falls back
  /// to cache-then-play via [_resolveRustPath]).
  Future<({String url, Map<String, String> headers})?> _resolveRustHttpSource(
    Song song,
  ) async {
    if (!song.isNetworkSource) return null;
    try {
      return await RemoteSourceService.instance.resolveHttpPlayback(song);
    } catch (e) {
      _debugLog('HTTP source resolve failed (${e.runtimeType})');
      return null;
    }
  }

  Future<void> _ensureRustEngineInitialized(
    AudioEngineType playbackMode,
  ) async {
    final inFlight = _rustEnginePreparationInFlight;
    if (inFlight != null) {
      _debugLog(
        '[Engine] Waiting for in-flight Rust engine preparation to complete',
      );
      await inFlight;
      return;
    }

    final future = _doEnsureRustEngineInitialized(playbackMode);
    _rustEnginePreparationInFlight = future;
    try {
      await future;
    } finally {
      if (identical(_rustEnginePreparationInFlight, future)) {
        _rustEnginePreparationInFlight = null;
      }
    }
  }

  Future<void> _doEnsureRustEngineInitialized(
    AudioEngineType playbackMode,
  ) async {
    final requiresUsbDac =
        playbackMode == AudioEngineType.usbDacExperimental &&
        Platform.isAndroid;
    if (requiresUsbDac) {
      final deviceInfo = await AndroidAudioDeviceService.instance.refresh();
      if (!deviceInfo.hasUsbDac && !_uac2Service.hasClaimedDirectUsbDac) {
        _debugLog('[Engine] USB init blocked: no USB DAC detected');
        throw StateError('Rust USB engine requires a USB DAC');
      }
    }

    if (!_rustAudioService.isInitialized) {
      _debugLog(
        '[Engine] Initializing Rust engine for ${playbackMode.logLabel}',
      );
    }

    final rustAvailable = await _ensureRustBackendAvailable();
    if (!rustAvailable) {
      throw StateError(
        'Rust audio engine is unavailable for ${playbackMode.logLabel}',
      );
    }

    if (Platform.isAndroid) {
      await _rustAudioService.setHighResMode(
        playbackMode == AudioEngineType.dapInternalHighRes,
      );
      await _uac2Service.initialize();
      await _refreshRustCapabilityInfo();

      Uac2AudioFormat? directUsbFormat;
      final preferredSampleRate = await _resolvePreferredRustSampleRate(
        playbackMode,
      );
      if (playbackMode == AudioEngineType.usbDacExperimental) {
        _debugLog(
          '[Engine] Ensuring USB DAC is registered before engine preparation',
        );
        final dacRegistered = await _ensureUsbDacRegistered();
        if (!dacRegistered) {
          _debugLog(
            '[Engine] Failed to register USB DAC before engine preparation',
          );
          throw StateError('USB DAC registration failed');
        }

        directUsbFormat =
            _uac2Service.lastOutputFormatPlan?.outputFormat ??
            _uac2Service.currentDeviceStatus?.currentFormat ??
            _uac2Service.lastKnownFormat;
        await _rustAudioService.setPipelineModePassthrough(
          _uac2Service.isBitPerfectEnabledSync,
        );
        await _rustAudioService.setPipelineModeVolumeOnly(
          _isVolumeOnlyModeEnabledFor(playbackMode),
        );
      }

      try {
        await _rustAudioService.prepareEngine(
          preferredSampleRate: preferredSampleRate,
        );
      } catch (error) {
        final recovered =
            playbackMode == AudioEngineType.usbDacExperimental &&
            _activeUsbReconnect == null &&
            directUsbFormat != null &&
            await _retryAndroidDirectUsbPreparationWithFallbackRate(
              initialError: error,
              currentFormat: directUsbFormat,
            );
        if (!recovered) {
          rethrow;
        }
      }

      final connection = _usbDacVolumeRestore.connectionGeneration;
      try {
        await _applyRustPlaybackProcessingPolicy(playbackMode);
      } on _UsbVolumeSafetyStateChanged {
        // Preparation can publish a new hardware volume authority while the
        // restore is in progress. Before loading audio, allow one fresh
        // restore on the same connection after its safety pause succeeds.
        final pause = _usbVolumeSafetyPause;
        if (playbackMode != AudioEngineType.usbDacExperimental ||
            connection != _usbDacVolumeRestore.connectionGeneration ||
            pause == null ||
            !await pause ||
            connection != _usbDacVolumeRestore.connectionGeneration) {
          rethrow;
        }
        _debugLog('[VolFlow] Rechecking DAC volume before loading audio');
        await _applyRustPlaybackProcessingPolicy(playbackMode);
      }
    }

    _setupRustAudioListeners();
  }

  Future<int?> _resolvePreferredRustSampleRate(
    AudioEngineType playbackMode,
  ) async {
    if (!Platform.isAndroid) return null;
    // Direct USB opens the native format staged by Uac2Service.
    if (playbackMode != AudioEngineType.rustOboe) {
      return null;
    }

    final debugState = await _uac2Service.getAndroidPlaybackDebugState();
    final rustAudioState = _mapValue(debugState?['rustAudioState']);
    final deviceProfile = _mapValue(rustAudioState?['device_profile']);
    if (!_isDetectedDapProfile(deviceProfile)) {
      return null;
    }

    final deviceInfo = await AndroidAudioDeviceService.instance.refresh();
    final internalRoute = switch (deviceInfo.routeType) {
      null || 'unknown' || 'internal' || 'wired' => true,
      _ => false,
    };
    if (!internalRoute || deviceInfo.hasUsbDac || deviceInfo.isBluetoothRoute) {
      return null;
    }

    final formatPreference = await _preferencesService.getFormatPreference();
    int? preferredSampleRate;
    if (formatPreference == Uac2FormatPreference.highestQuality) {
      // Bit-perfect DAP is OFF in rustOboe mode; Rust forces 48k via
      // dap_force_dsp. Pin the same rate here so the intent is explicit
      // and the Dart/Rust layers agree.
      preferredSampleRate = 48000;
    } else {
      preferredSampleRate = await _preferredSampleRateForFormatStrategy(
        formatPreference,
      );
    }
    if (preferredSampleRate == null || preferredSampleRate <= 0) {
      return null;
    }

    _debugLog(
      '[Engine] DAP managed playback pinned to $preferredSampleRate Hz '
      '(${formatPreference.name}) while Bit-perfect (DAP Internal) is disabled',
    );
    return preferredSampleRate;
  }

  Future<int?> _preferredSampleRateForFormatStrategy(
    Uac2FormatPreference formatPreference,
  ) async {
    switch (formatPreference) {
      case Uac2FormatPreference.source:
        return null;
      case Uac2FormatPreference.highestQuality:
        final capabilityInfo = await _uac2Service
            .getAndroidAudioCapabilityInfo();
        final maxSampleRate = capabilityInfo.maxSampleRate;
        return maxSampleRate != null && maxSampleRate > 0
            ? maxSampleRate
            : 48000;
      case Uac2FormatPreference.compatibility:
        return 48000;
      case Uac2FormatPreference.custom:
        final customFormat = await _preferencesService.loadPreferredFormat();
        return customFormat?.sampleRate ?? 48000;
    }
  }

  Future<({DirectUsbOutputStrategy strategy, Uac2AudioFormat? customFormat})>
  _loadDirectUsbOutputPreference() async {
    if (_uac2Service.isBitPerfectEnabledSync ||
        _uac2Service.isVolumeOnlyEnabledSync ||
        !await _preferencesService.getAudioFormatEnabled()) {
      return (
        strategy: DirectUsbOutputStrategy.matchSource,
        customFormat: null,
      );
    }
    final formatPreference = await _preferencesService.getFormatPreference(
      directUsb: true,
    );
    final strategy = switch (formatPreference) {
      Uac2FormatPreference.source => DirectUsbOutputStrategy.matchSource,
      Uac2FormatPreference.highestQuality =>
        DirectUsbOutputStrategy.highestQuality,
      Uac2FormatPreference.compatibility =>
        DirectUsbOutputStrategy.compatibility,
      Uac2FormatPreference.custom => DirectUsbOutputStrategy.custom,
    };
    final customFormat = strategy == DirectUsbOutputStrategy.custom
        ? await _preferencesService.loadPreferredFormat()
        : null;
    return (strategy: strategy, customFormat: customFormat);
  }

  /// Ensures USB DAC is registered with Rust before engine preparation.
  /// This fixes the race condition where prepareEngine checks DAC state
  /// before the DAC has been registered via JNI.
  Future<bool> _ensureUsbDacRegistered() async {
    try {
      // Check if already registered
      final diagnostics = await _uac2Service.getAndroidPlaybackDebugState();
      final directUsbState = _mapValue(
        _mapValue(diagnostics?['rustAudioState'])?['direct_usb'],
      );
      final alreadyRegistered = directUsbState?['registered'] == true;
      final hasPlaybackFormat =
          directUsbState?['playback_format_sample_rate'] != null;
      final reconnect = _activeUsbReconnect;
      if (reconnect != null) {
        return alreadyRegistered &&
            hasPlaybackFormat &&
            directUsbState?['device_name'] == reconnect.device.deviceName &&
            _isUsbReconnectRouteCurrent(reconnect);
      }

      if (alreadyRegistered && hasPlaybackFormat) {
        _debugLog('[Engine] USB DAC already registered with playback format');
        return true;
      }

      _debugLog(
        '[Engine] Preparing USB DAC for playback (registered=$alreadyRegistered, hasFormat=$hasPlaybackFormat)',
      );

      // Recover the saved strategy on the newly registered DAC. A cached
      // output rate may be a fallback or the previous track's DSD carrier.
      final preference = await _loadDirectUsbOutputPreference();
      final format =
          _uac2Service.lastOutputFormatPlan?.sourceFormat ??
          _lastDirectUsbOutputPlan?.sourceFormat ??
          _deriveUac2FormatFromSong(currentSongNotifier.value) ??
          _uac2Service.currentDeviceStatus?.currentFormat ??
          const Uac2AudioFormat(sampleRate: 48000, bitDepth: 16, channels: 2);

      final prepared = await _uac2Service.prepareAndroidExperimentalUsbPlayback(
        format: format,
        outputStrategy: preference.strategy,
        customFormat: preference.customFormat,
      );

      if (!prepared) {
        _debugLog('[Engine] Failed to prepare USB DAC for playback');
        return false;
      }

      // Verify registration and format are set
      final verifyDiagnostics = await _uac2Service
          .getAndroidPlaybackDebugState();
      final verifyDirectUsbState = _mapValue(
        _mapValue(verifyDiagnostics?['rustAudioState'])?['direct_usb'],
      );
      final nowRegistered = verifyDirectUsbState?['registered'] == true;
      final nowHasFormat =
          verifyDirectUsbState?['playback_format_sample_rate'] != null;

      if (nowRegistered && nowHasFormat) {
        _debugLog(
          '[Engine] USB DAC successfully prepared: registered=$nowRegistered, hasFormat=$nowHasFormat, rate=${verifyDirectUsbState?['playback_format_sample_rate']}',
        );
      } else {
        _debugLog(
          '[Engine] USB DAC preparation incomplete: registered=$nowRegistered, hasFormat=$nowHasFormat',
        );
      }

      return nowRegistered && nowHasFormat;
    } catch (e) {
      _debugLog('[Engine] Error ensuring USB DAC registration: $e');
      return false;
    }
  }

  Future<void> _applyRustPlaybackProcessingPolicy(
    AudioEngineType playbackMode, {
    Song? song,
    bool preparingIdleResume = false,
  }) async {
    if (!_rustAudioService.isInitialized ||
        (_usbIdleSuspended && !preparingIdleResume)) {
      return;
    }

    // Repeat One is authoritative: it clears any queued successor in the
    // engine and blocks new queue requests, independent of bit-perfect/DSP
    // processing decisions below.
    await _rustAudioService.setRepeatOne(
      loopModeNotifier.value == LoopMode.one,
    );

    // The incoming track may not be published by the engine yet. Decide its
    // volume authority before PCM/DSD playback, not from the outgoing song.
    if (!preparingIdleResume) {
      await _restoreUsbDacVolumeBeforePlayback(playbackMode, song: song);
    }
    final activeSong = song ?? currentSongNotifier.value;
    final usbDsdWireActive =
        activeSong != null &&
        _usbDsdWireForSong(activeSong, playbackMode: playbackMode);
    final bitPerfect = _isBitPerfectModeEnabledFor(playbackMode);
    final volumeOnly = _isVolumeOnlyModeEnabledFor(playbackMode);
    final restricted =
        bitPerfect ||
        volumeOnly ||
        Uac2PreferencesService.is432HzTuningEnabledSync;

    // Bit-perfect and Volume-only both bypass optional DSP including
    // ReplayGain. Clear the engine's effective gain before requesting
    // passthrough so a stale ReplayGain flag cannot keep the DSP path active.
    if (bitPerfect || volumeOnly) {
      try {
        await _rustAudioService.setReplayGain(0.0);
        await _rustAudioService.setReplayGainDefault(0.0);
      } catch (e) {
        _debugLog('[RG] reset to unity failed: $e');
      }
    }

    _debugLog(
      '[crossfade] policy: engine=${playbackMode.logLabel}, '
      'preference=${_rustAudioService.crossfadeEnabledNotifier.value}, '
      'locked=$isBitPerfectProcessingLocked, bitPerfect=$bitPerfect, '
      'duration=${_rustAudioService.crossfadeDurationNotifier.value}s',
    );

    // The engine can remain in passthrough after bit-perfect is disabled.
    // Select DSP before sending software volume so the callback applies it.
    final convertedUsbDsd =
        playbackMode == AudioEngineType.usbDacExperimental &&
        (song ?? currentSongNotifier.value)?.isDsd == true &&
        Uac2PreferencesService.dsdOutputModeSync == DsdOutputMode.forcePcm;
    if (!bitPerfect || convertedUsbDsd) {
      await _rustAudioService.setPipelineModePassthrough(false);
    }
    if (playbackMode == AudioEngineType.usbDacExperimental) {
      await _rustAudioService.setPipelineModeVolumeOnly(volumeOnly);
    }

    Future<void> applyVolumePolicy({required bool passthroughActive}) async {
      if (preparingIdleResume) {
        // Restore DSP attenuation without writing a DAC Feature Unit or
        // reinterpreting its temporarily unavailable volume authority.
        final tier = volumeTierNotifier.value;
        final base = !usbDsdWireActive && tier == VolumeTier.software
            ? _currentVolume
            : 1.0;
        final duck =
            _isDucked &&
            !usbDsdWireActive &&
            !passthroughActive &&
            tier != VolumeTier.unavailable;
        await _rustAudioService.setVolume(
          duck ? attenuateSoftwareVolume(base, _duckVolumeScale) : base,
        );
        return;
      }
      await _reconcileVolumeForTier(
        _determineCurrentTier(song: song, playbackMode: playbackMode),
        usbDsdWireActive: usbDsdWireActive,
        playbackMode: playbackMode,
        passthroughActive: passthroughActive,
      );
    }

    if (bitPerfect) {
      await _rustAudioService.setCrossfade(
        enabled: false,
        durationSecs: _rustAudioService.crossfadeDurationNotifier.value,
      );
      if (!convertedUsbDsd &&
          (playbackMode == AudioEngineType.usbDacExperimental ||
              playbackMode == AudioEngineType.dapInternalHighRes)) {
        await _rustAudioService.setPipelineModePassthrough(true);
      }
      await applyVolumePolicy(passthroughActive: !convertedUsbDsd);
      await _rustAudioService.setPlaybackSpeed(1.0);
      await _rustAudioService.setPitchShiftSemitones(0.0);
    } else if (playbackMode == AudioEngineType.usbDacExperimental &&
        volumeOnly) {
      await applyVolumePolicy(passthroughActive: false);
      await _rustAudioService.setPlaybackSpeed(1.0);
      await _rustAudioService.setPitchShiftSemitones(0.0);
      await _rustAudioService.setCrossfade(
        enabled: false,
        durationSecs: _rustAudioService.crossfadeDurationNotifier.value,
      );
    } else {
      if (playbackMode == AudioEngineType.usbDacExperimental) {
        await applyVolumePolicy(passthroughActive: false);
      } else {
        await _rustAudioService.setVolume(
          _isDucked
              ? attenuateSoftwareVolume(_currentVolume, _duckVolumeScale)
              : _currentVolume,
        );
      }
      await _rustAudioService.setPlaybackSpeed(playbackSpeedNotifier.value);
      await _rustAudioService.setPitchShiftSemitones(
        restricted ? 0.0 : pitchSemitonesNotifier.value,
      );
      if (!restricted && activeSong != null) {
        try {
          await _refreshReplayGainForSong(activeSong, pushSpawnDefault: true);
          await _rustAudioService.setReplayGain(
            _effectiveReplayGainDb(_replayGainState.gainDb),
          );
        } catch (e) {
          _debugLog('[RG] DSP restore failed: $e');
        }
      }
      // Crossfade is suppressed whenever DSP processing is locked out — this
      // includes 432 Hz tuning, where the crossfade mix bypasses speed
      // resampling and would emit audio at the wrong pitch. Repeat One also
      // suppresses it: the engine must never fade into a successor while the
      // same track is supposed to restart.
      final crossfadeOn =
          loopModeNotifier.value != LoopMode.one &&
          !restricted &&
          _rustAudioService.crossfadeEnabledNotifier.value;
      await _rustAudioService.setCrossfade(
        enabled: crossfadeOn,
        durationSecs: _rustAudioService.crossfadeDurationNotifier.value,
      );
    }

    if (!restricted) {
      final curveIndex = await _appPreferencesService.getCrossfadeCurveIndex();
      final curves = <rust_audio.CrossfadeCurveType>[
        rust_audio.CrossfadeCurveType.equalPower,
        rust_audio.CrossfadeCurveType.linear,
        rust_audio.CrossfadeCurveType.squareRoot,
        rust_audio.CrossfadeCurveType.sCurve,
      ];
      final curve = curves[curveIndex.clamp(0, curves.length - 1)];
      await _rustAudioService.setCrossfadeCurve(curve);
    }

    if (!preparingIdleResume || _rustAudioService.isNativeAvailable) {
      await reapplyEqualizer();
    }
    // Crossfeed is a headphone refinement for the Rust DSP path and has no
    // just_audio equivalent; it is suppressed whenever DSP is locked out
    // (bit-perfect passthrough, 432 Hz tuning).
    final crossfeedLevel = await _appPreferencesService.getCrossfeedLevel();
    await _rustAudioService.setCrossfeed(restricted ? 0 : crossfeedLevel);
    await _rustAudioService.setPitchShiftSemitones(
      restricted ? 0.0 : pitchSemitonesNotifier.value,
    );
    _updatePriorityAnchor();
  }

  Future<bool> _retryAndroidDirectUsbPreparationWithFallbackRate({
    required Object initialError,
    required Uac2AudioFormat currentFormat,
  }) async {
    final plan = _uac2Service.lastOutputFormatPlan;
    if (currentFormat.isDsdStream ||
        plan?.sourceFormat.isDsdStream == true ||
        !_isDirectUsbClockSetupFailure(initialError.toString())) {
      return false;
    }
    if (await _uac2Service.isBitPerfectEnabled()) {
      _debugLog(
        '[Engine] Bit-perfect (USB DAC) requires an exact verified DAC rate; '
        'skipping fallback-rate direct retry from '
        '${currentFormat.sampleRate} Hz',
      );
      return false;
    }

    final fallbackFormat = await _uac2Service
        .suggestAndroidExperimentalUsbOutputFormat(
          requested: currentFormat,
          disallowedSampleRates: <int>{currentFormat.sampleRate},
        );
    if (fallbackFormat == null ||
        fallbackFormat.sampleRate == currentFormat.sampleRate) {
      return false;
    }

    _debugLog(
      '[Engine] Direct USB clock setup failed at ${currentFormat.sampleRate} Hz; '
      'retrying direct USB at ${fallbackFormat.sampleRate} Hz',
    );

    final reset = await _uac2Service.resetAndroidDirectUsbPath(
      format: fallbackFormat,
      fixedSampleRate: plan?.fixedSampleRate ?? false,
    );
    if (!reset) {
      return false;
    }

    await _refreshRustCapabilityInfo();
    await _rustAudioService.setPipelineModePassthrough(false);
    await _rustAudioService.prepareEngine();
    return true;
  }

  Future<void> _disposeAndroidEngine() async {
    _androidEngine = null;
    final player = _justAudioPlayer;
    if (player == null) return;

    _debugLog('[Engine] Disposing Android engine');

    try {
      await player.stop();
    } catch (_) {}

    await player.dispose();
    await _deactivateAndroidAudioSession();
    _justAudioPlayer = null;
    _audioSourceSequence = null;
  }

  Future<void> _disposeUsbEngine() async {
    _cancelUsbIdleReleaseTimer();
    _releasedUsbOutput = null;
    if (!_rustAudioService.isInitialized) return;

    _debugLog('[Engine] Disposing Rust engine');
    if (_rustListenersAttached) {
      if (_rustStateListener != null) {
        _rustAudioService.stateNotifier.removeListener(_rustStateListener!);
      }
      if (_rustPositionListener != null) {
        _rustAudioService.positionNotifier.removeListener(
          _rustPositionListener!,
        );
      }
      if (_rustDurationListener != null) {
        _rustAudioService.durationNotifier.removeListener(
          _rustDurationListener!,
        );
      }
      _rustStateListener = null;
      _rustPositionListener = null;
      _rustDurationListener = null;
      _rustListenersAttached = false;
    }
    try {
      await _rustAudioService.stop();
    } catch (_) {}

    try {
      await _rustAudioService.shutdown();
    } catch (_) {}

    _rustBackendAvailable = false;
    _rustEngine = null;

    if (Platform.isAndroid) {
      await _rustAudioService.setHighResMode(false);
    }
    _usingRustBackend = false;
  }

  Future<void> _handleEngineSwitch({
    required AudioEngineType? from,
    required AudioEngineType to,
    required bool initializeNewEngine,
    required String reason,
  }) async {
    if (initializeNewEngine) {
      _requireUnreservedAudioOutput();
    }
    _cancelUsbIdleReleaseTimer();
    _releasedUsbOutput = null;
    if (!initializeNewEngine) {
      await _playbackManager.detachEngine();
      _usingRustBackend = false;
      await _refreshAudioOutputDiagnostics(reason: 'engine detached');
      return;
    }

    // ALWAYS fully dispose the outgoing engine before initializing the new one.
    // This prevents USB "Resource busy" from overlapping sessions.
    if (from != to || from == null) {
      if (_rustEngine != null) {
        _debugLog('[Engine] Full dispose of Rust engine before ${to.logLabel}');
        await _disposeUsbEngine();
      }
      if (_justAudioPlayer != null) {
        _debugLog(
          '[Engine] Full dispose of Android engine before ${to.logLabel}',
        );
        await _disposeAndroidEngine();
      }
    }

    if (to == AudioEngineType.usbDacExperimental) {
      await _releaseAndroidManagedAudioResources(
        reason: 'switching to USB_DAC_EXPERIMENTAL',
      );
    }

    final hasDetachedAndroidPrewarm = _justAudioPlayer != null;
    if (hasDetachedAndroidPrewarm) {
      _debugLog(
        '[Engine] Disposing detached Android prewarm before ${to.logLabel}',
      );
      await _disposeAndroidEngine();
    }

    if (to.usesRustBackend) {
      await _playbackManager.ensureEngine(
        engineType: to,
        createEngine: () async {
          _rustEngine = _createRustEngine(to);
          return _rustEngine!;
        },
      );
      _usingRustBackend = true;
      await _reconcileVolumeForTier(_determineCurrentTier());
    } else {
      await _playbackManager.ensureEngine(
        engineType: to,
        createEngine: () async => _createAndroidEngine(),
      );
      _usingRustBackend = false;
    }

    _debugLog(
      '[Engine] Switch complete: ${from?.logLabel ?? 'none'} -> '
      '${to.logLabel} ($reason)',
    );
    await _refreshAudioOutputDiagnostics(reason: 'engine switch complete');
  }

  Song? _songAtCurrentIndex() {
    if (_currentIndex < 0 || _currentIndex >= _playlist.length) {
      return null;
    }
    return _playlist[_currentIndex];
  }

  void _syncCurrentIndexToTrack(Song song) {
    if (_playlist.isEmpty) {
      return;
    }

    final resolvedIndex = _playlist.indexWhere((entry) => entry.id == song.id);
    if (resolvedIndex == -1 || resolvedIndex == _currentIndex) {
      return;
    }

    _setCurrentIndex(resolvedIndex);
  }

  void _rememberRestoredPlaybackContext(Song song, Duration position) {
    _restoredSongId = song.id;
    _restoredPosition = position;
  }

  Duration _consumeRestoredPositionForSong(Song song) {
    if (_restoredSongId != song.id) {
      return Duration.zero;
    }

    final restoredPosition = _restoredPosition;
    _clearRestoredPlaybackContext(songId: song.id);
    return restoredPosition;
  }

  void _clearRestoredPlaybackContext({String? songId}) {
    if (songId != null && _restoredSongId != songId) {
      return;
    }

    _restoredSongId = null;
    _restoredPosition = Duration.zero;
  }

  Future<AudioEngineType> _normalizeRequestedEngine(
    AudioEngineType desiredEngine, {
    required String reason,
  }) async {
    if (desiredEngine != AudioEngineType.usbDacExperimental ||
        !Platform.isAndroid) {
      return desiredEngine;
    }

    final deviceInfo = await AndroidAudioDeviceService.instance.refresh();
    if (deviceInfo.hasUsbDac || _uac2Service.hasClaimedDirectUsbDac) {
      return desiredEngine;
    }

    _debugLog(
      '[Engine] USB engine requested without a USB DAC; '
      'falling back to Android ($reason)',
    );
    return AudioEngineType.normalAndroid;
  }

  Future<AudioEngineType> _ensureEngineReady(
    AudioEngineType desiredEngine, {
    required Song song,
    required String reason,
    _UsbReconnectAttempt? reconnect,
  }) async {
    _requireUnreservedAudioOutput();
    final preparedEngine = await _prepareRequestedEngineForSong(
      desiredEngine,
      song: song,
      reason: reason,
      reconnect: reconnect,
    );
    if (reconnect != null &&
        (preparedEngine != AudioEngineType.usbDacExperimental ||
            !_isUsbReconnectRouteCurrent(reconnect))) {
      throw StateError('Direct USB reconnect could not prepare the same DAC');
    }
    await _sessionManager.switchMode(
      preparedEngine,
      initializeNewEngine: true,
      reason: reason,
    );
    // An explicit selection of a track uses the usual format/volume preflight,
    // even when the existing Dart engine still owns a closed idle output.
    if (preparedEngine == AudioEngineType.usbDacExperimental &&
        _usbIdleReleased) {
      final engine = _rustEngine!;
      await _rustAudioService.prepareEngine();
      engine.discardReleasedTrack();
      _releasedUsbOutput = null;
    }
    return preparedEngine;
  }

  Future<AudioEngineType> _prepareRequestedEngineForSong(
    AudioEngineType desiredEngine, {
    required Song song,
    required String reason,
    _UsbReconnectAttempt? reconnect,
  }) async {
    final normalizedEngine = reconnect != null
        ? AudioEngineType.usbDacExperimental
        : await _normalizeRequestedEngine(desiredEngine, reason: reason);

    if (!Platform.isAndroid && !(_testDirectUsb && reconnect != null)) {
      _sessionManager.clearFallbackReason();
      return normalizedEngine;
    }

    final engineForSong = _routeEngineForSong(normalizedEngine, song);
    if (engineForSong != AudioEngineType.usbDacExperimental) {
      _lastDirectUsbOutputPlan = null;
    }

    switch (engineForSong) {
      case AudioEngineType.normalAndroid:
        await _uac2Service.releaseAndroidDirectUsbRuntime();
        await _rustAudioService.setHighResMode(false);
        // Keep the failure reason visible so disabling crossfade can tell the
        // user-initiated Standard selection apart from a Rust fallback.
        if (_sessionManager.fallbackRequestedMode == null) {
          _sessionManager.clearFallbackReason();
        }
        return engineForSong;
      case AudioEngineType.rustOboe:
        await _uac2Service.releaseAndroidDirectUsbRuntime();
        await _rustAudioService.setHighResMode(false);
        _sessionManager.clearFallbackReason();
        return engineForSong;
      case AudioEngineType.dapInternalHighRes:
        await _uac2Service.releaseAndroidDirectUsbRuntime();
        await _rustAudioService.setHighResMode(true);
        _sessionManager.clearFallbackReason();
        return engineForSong;
      case AudioEngineType.usbDacExperimental:
        if (Platform.isAndroid) {
          await _releaseAndroidManagedAudioResources(
            reason: 'before direct USB initialization',
          );
        }
        final trackFormat = await resolveDirectUsbTrackFormat(
          song,
          metadataFormat: _deriveUac2FormatFromSong(song),
          probe: () async {
            final path = await _resolveRustPath(song);
            if (path == null || path.isEmpty) return null;
            return rust_audio.audioProbeFormat(path: path);
          },
        );
        if (trackFormat == null) {
          const failure =
              'track format is unavailable before USB engine startup';
          if (reconnect != null) throw StateError(failure);
          _debugLog(
            '[Engine] Direct USB refused unavailable track format; keeping '
            'Direct USB selected for compatible tracks',
          );
          throw StateError('Direct USB track format refused: $failure');
        }

        final alreadyInUsbMode =
            _sessionManager.initializedMode ==
                AudioEngineType.usbDacExperimental &&
            _rustEngine != null;
        final bitPerfectUsb = _uac2Service.isBitPerfectEnabledSync;
        DirectUsbOutputFormatPlan? outputPlan;
        DirectUsbOutputStrategy? outputStrategy;
        Uac2AudioFormat? customFormat;
        if (!bitPerfectUsb) {
          final preference = await _loadDirectUsbOutputPreference();
          outputStrategy = preference.strategy;
          customFormat = preference.customFormat;
          outputPlan = await _uac2Service.resolveAndroidDirectUsbOutputPlan(
            sourceFormat: trackFormat,
            strategy: outputStrategy,
            customFormat: customFormat,
          );
        }
        final Uac2AudioFormat targetUsbOutputFormat;
        if (outputPlan != null) {
          targetUsbOutputFormat = outputPlan.outputFormat;
        } else {
          targetUsbOutputFormat =
              (alreadyInUsbMode
                  ? await _uac2Service
                        .suggestAndroidExperimentalUsbOutputFormat(
                          requested: trackFormat,
                        )
                  : null) ??
              trackFormat;
        }
        final currentUsbFormat =
            _uac2Service.lastKnownFormat ??
            _uac2Service.currentDeviceStatus?.currentFormat;
        final previousPlan = _uac2Service.lastOutputFormatPlan;
        final strategyMatches = outputPlan == null
            ? previousPlan == null ||
                  (!previousPlan.fixedSampleRate &&
                      previousPlan.strategy ==
                          DirectUsbOutputStrategy.matchSource)
            : previousPlan != null &&
                  previousPlan.strategy == outputPlan.strategy &&
                  previousPlan.fixedSampleRate == outputPlan.fixedSampleRate &&
                  _sameUac2Format(
                    previousPlan.requestedFormat,
                    outputPlan.requestedFormat,
                  );
        final formatToReuse =
            strategyMatches &&
                previousPlan != null &&
                previousPlan.fixedSampleRate &&
                previousPlan.fallbackReason != null
            ? previousPlan.outputFormat
            : targetUsbOutputFormat;
        var formatMatches =
            reconnect == null &&
            alreadyInUsbMode &&
            _uac2Service.currentDeviceStatus?.directUsbRegistered == true &&
            _sameUac2Format(currentUsbFormat, formatToReuse) &&
            strategyMatches;
        if (formatMatches && outputPlan?.fixedSampleRate == true) {
          final debugState = await _uac2Service.getAndroidPlaybackDebugState();
          final usb = _mapValue(
            _mapValue(debugState?['rustAudioState'])?['direct_usb'],
          );
          formatMatches =
              usb?['registered'] == true &&
              usb?['requested_playback_format_pinned'] == true &&
              usb?['requested_playback_sample_rate'] ==
                  formatToReuse.sampleRate &&
              usb?['requested_playback_bit_depth'] == formatToReuse.bitDepth &&
              usb?['requested_playback_channels'] == formatToReuse.channels;
        }

        if (formatMatches) {
          _lastDirectUsbOutputPlan = previousPlan ?? outputPlan;
          _debugLog(
            '[Engine] USB engine already active with matching format '
            '(${formatToReuse.sampleRate}Hz/'
            '${formatToReuse.bitDepth}-bit/'
            '${formatToReuse.channels}ch, '
            'pinned=${outputPlan?.fixedSampleRate ?? false}), '
            'skipping re-preparation',
          );
          _sessionManager.clearFallbackReason();
          return normalizedEngine;
        }

        if (reconnect != null && !reconnect.isCurrent()) {
          throw StateError('Direct USB reconnect was cancelled');
        }
        final prepared = await _uac2Service
            .prepareAndroidExperimentalUsbPlayback(
              format: outputPlan != null ? trackFormat : targetUsbOutputFormat,
              reconnect: reconnect,
              outputStrategy: outputPlan == null ? null : outputStrategy,
              customFormat: customFormat,
              fixedSampleRate: outputPlan?.fixedSampleRate ?? false,
            );
        if (!prepared) {
          final failure =
              _uac2Service.currentDeviceStatus?.errorMessage ??
              'experimental direct USB path could not be prepared';
          if (reconnect != null) throw StateError(failure);
          if (isDirectUsbTrackFormatRefusal(failure)) {
            _debugLog(
              '[Engine] Direct USB refused track format during preparation: '
              '$failure; keeping Direct USB selected for compatible tracks',
            );
            throw StateError('Direct USB track format refused: $failure');
          }
          await _uac2Service.markAndroidDirectUsbFallback(failure);
          await _uac2Service.releaseAndroidDirectUsbRuntime();
          await _rustAudioService.setHighResMode(false);
          await _sessionManager.recordFallback(
            requestedMode: normalizedEngine,
            fallbackMode: AudioEngineType.normalAndroid,
            reason: failure,
          );
          return AudioEngineType.normalAndroid;
        }

        final preparedUsbFormat =
            _uac2Service.currentDeviceStatus?.currentFormat ??
            _uac2Service.lastKnownFormat ??
            trackFormat;
        final preparedPlan = _uac2Service.lastOutputFormatPlan;
        final pinChanged =
            previousPlan?.fixedSampleRate != preparedPlan?.fixedSampleRate;
        _lastDirectUsbOutputPlan = preparedPlan ?? outputPlan;
        final needsDirectUsbPrewarm =
            alreadyInUsbMode &&
            !_usbIdleReleased &&
            (!_sameUac2Format(currentUsbFormat, preparedUsbFormat) ||
                pinChanged);
        if (needsDirectUsbPrewarm && _rustAudioService.isInitialized) {
          _debugLog(
            '[Engine] Prewarming active USB engine for '
            '${preparedUsbFormat.sampleRate}Hz/${preparedUsbFormat.bitDepth}-bit/'
            '${preparedUsbFormat.channels}ch before playback',
          );
          _uac2Service.setPrewarming();
          await _rustAudioService.setPipelineModePassthrough(bitPerfectUsb);
          await _rustAudioService.setPipelineModeVolumeOnly(
            normalizedEngine == AudioEngineType.usbDacExperimental &&
                _isVolumeOnlyModeEnabledFor(normalizedEngine),
          );
          try {
            await _rustAudioService.prepareEngine();
          } catch (error) {
            if (reconnect != null ||
                !await _retryAndroidDirectUsbPreparationWithFallbackRate(
                  initialError: error,
                  currentFormat: preparedUsbFormat,
                )) {
              rethrow;
            }
          }
          await _applyRustPlaybackProcessingPolicy(
            normalizedEngine,
            song: song,
          );
        }

        if (Platform.isAndroid) await _rustAudioService.setHighResMode(false);
        _sessionManager.clearFallbackReason();
        return normalizedEngine;
    }
  }

  /// The Android system tier cannot decode DSD or WavPack containers: route
  /// those tracks to the Rust shared output (PCM on non-bit-perfect routes)
  /// regardless of what the current audio route prefers.
  AudioEngineType _routeEngineForSong(
    AudioEngineType desiredEngine,
    Song song,
  ) {
    final routed = resolveEngineForSong(
      preferred: desiredEngine,
      requiresRustDecoder: song.requiresRustDecoder,
    );
    if (routed != desiredEngine) {
      _debugLog(
        '[Engine] ${song.title} needs the Rust decoder '
        '(${song.fileType.toUpperCase()}); routing '
        '${desiredEngine.logLabel} -> ${routed.logLabel}',
      );
    }
    return routed;
  }

  /// Track ids already rerouted (or attempted) from the system tier to the
  /// Rust engine because ExoPlayer cannot decode their container.
  final Set<String> _rustDecoderRerouteAttempts = <String>{};

  /// Auto-advance and crossfade swaps inside a just_audio playlist never pass
  /// through [_playInternal]; restart a DSF/DFF/WavPack track the system tier
  /// cannot decode on the Rust engine.
  void _maybeRerouteTrackToRustDecoder(
    Song song, {
    required Duration position,
  }) {
    if (_usingRustBackend || !song.requiresRustDecoder) return;
    if (song.filePath == null || _castingService.isActive) return;
    if (!_rustDecoderRerouteAttempts.add(song.id)) return;
    _debugLog(
      '[Engine] ${song.title} needs the Rust decoder; rerouting from '
      '${currentEngineType.logLabel}',
    );
    unawaited(
      _enqueuePlaybackRequest(() => _rerouteTrackToRustDecoder(song, position)),
    );
  }

  Future<void> _rerouteTrackToRustDecoder(Song song, Duration position) async {
    try {
      await initAudio();
      final activeEngine = await _ensureEngineReady(
        AudioEngineType.rustOboe,
        song: song,
        reason: 'container requires the Rust decoder',
      );
      if (!_usingRustBackend) return;
      final index = _playlist.indexWhere((entry) => entry.id == song.id);
      if (index != -1) {
        _setCurrentIndex(index);
      }
      await _prepareImmediatePlaybackAsset(song);
      await _applyRustPlaybackProcessingPolicy(activeEngine, song: song);
      await _refreshReplayGainForSong(song, pushSpawnDefault: true);
      await _runWithSuppressedSequenceStateUpdates(() async {
        await _playbackManager.playTrack(song, initialPosition: position);
      });
      _ensurePositionSaveTimer();
      _updatePriorityAnchor();
      if (_shouldQueueNextTrack && _playlist.length > 1) {
        unawaited(_queueNextTrackForGapless());
      }
      await _refreshAudioOutputDiagnostics(
        reason: 'track rerouted to Rust decoder',
        activeSong: song,
      );
    } catch (e) {
      _debugLog('[Engine] Rust decoder reroute failed for ${song.title}: $e');
    }
  }

  /// Play a specific song.
  Future<void> play(
    Song song, {
    List<Song>? playlist,
    PlaybackContext? context,
  }) async {
    _debugLog('[UI] tap(${song.id})');
    _cancelUsbReconnect();
    if (_needsExperimentalDsdConfirmation(song) &&
        !await _confirmExperimentalDsdPlayback(song)) {
      return;
    }
    if (context != null) setPlaybackContext(context);
    // Immediate UI feedback: surface the loading state synchronously so the
    // mini-player shows a spinner before the (possibly queued) playback
    // request even starts running. Cleared by _playInternal's finally.
    if (song.isNetworkSource) isNetworkLoadingNotifier.value = true;
    await _enqueuePlaybackRequest(
      () => _playInternal(song, playlist: playlist),
    );
  }

  /// Whether [song] needs a dialog before playback is enqueued. Checked
  /// synchronously so non-experimental tracks keep the historical
  /// enqueue-within-the-call behavior.
  bool _needsExperimentalDsdConfirmation(Song song) =>
      song.isExperimentalDsd && experimentalDsdPlaybackGuard != null;

  /// Asks the app shell to confirm an experimental DSD resolution before a
  /// user-initiated playback request starts. No shell attached means yes.
  Future<bool> _confirmExperimentalDsdPlayback(Song song) async {
    if (!song.isExperimentalDsd) return true;
    final guard = experimentalDsdPlaybackGuard;
    if (guard == null) return true;
    final confirmed = await guard(song);
    if (!confirmed) {
      _debugLog('[Playback] experimental DSD playback declined for ${song.id}');
    }
    return confirmed;
  }

  Future<void> _enqueuePlaybackRequest(
    Future<void> Function() action, {
    bool propagateErrors = false,
  }) {
    _debugLog('[PlayerService] _enqueuePlaybackRequest called');
    final operation = _playRequestQueue.then<void>((_) async {
      _debugLog(
        '[PlayerService] _enqueuePlaybackRequest: previous operation complete, executing action',
      );
      try {
        await action();
      } catch (e, stack) {
        _debugLog(
          '[PlayerService] _enqueuePlaybackRequest action error: $e\n$stack',
        );
        rethrow;
      }
    });
    _playRequestQueue = operation.catchError((Object e) {
      _debugLog('[PlayerService] _enqueuePlaybackRequest queue error: $e');
    });
    return propagateErrors ? operation : _playRequestQueue;
  }

  Future<void> playForCar(
    Song song, {
    required List<Song> playlist,
    required PlaybackContext context,
  }) {
    _cancelUsbReconnect();
    return _enqueuePlaybackRequest(
      () => _startCarPlayback(song, () async {
        setPlaybackContext(context);
        await _playInternal(song, playlist: playlist, propagateErrors: true);
      }),
      propagateErrors: true,
    );
  }

  Future<void> resumeForCar() {
    _cancelUsbReconnect();
    return _enqueuePlaybackRequest(() async {
      final song = currentSongNotifier.value ?? _songAtCurrentIndex();
      if (song == null) throw StateError('There is no track to resume');
      await _startCarPlayback(song, () async {
        if (!await _resumeInternal()) {
          throw StateError('The track could not be resumed');
        }
      });
    }, propagateErrors: true);
  }

  Future<void> playCarQueueItem(int queueId) {
    _cancelUsbReconnect();
    return _enqueuePlaybackRequest(() async {
      final row = _carQueueIds.rowFor(queueId);
      if (row == null) throw StateError('The upcoming queue has changed');
      final snapshot = upcoming;
      final song = row < snapshot.fromYou.length
          ? snapshot.fromYou[row]
          : snapshot.fromContext[row - snapshot.fromYou.length];
      await _startCarPlayback(song, () {
        // The phone can edit the queue while the foreground service starts.
        if (_carQueueIds.rowFor(queueId) != row) {
          throw StateError('The upcoming queue has changed');
        }
        final index = snapshot.order[row];
        return snapshot.fromManualQueue
            ? _playFromQueueIndexInternal(index, propagateErrors: true)
            : _playFromUpNextIndexInternal(index, propagateErrors: true);
      });
    }, propagateErrors: true);
  }

  Future<void> _startCarPlayback(
    Song song,
    Future<void> Function() start,
  ) async {
    await _requireLocalPlayback();
    if (song.filePath == null && song.mediaStoreUri == null) {
      throw StateError('The track has no audio source');
    }
    final preparation = await _notificationService.beginCarPlayback(song.title);
    var started = false;
    try {
      await start();
      bool accepted(PlaybackState? state) =>
          state?.isPlaying == true && state?.currentTrack?.id == song.id;
      final castStarted =
          _castingService.isActive &&
          isPlayingNotifier.value &&
          currentSongNotifier.value?.id == song.id;
      if (!castStarted && !accepted(_playbackManager.latestState)) {
        await _playbackManager.playbackState
            .where(accepted)
            .timeout(const Duration(seconds: 3))
            .first;
      }
      started = true;
    } finally {
      if (preparation != 0) {
        try {
          await _notificationService.finishCarPlayback(
            preparation,
            started: started,
          );
        } catch (e) {
          _debugLog('[Car] Failed to finish playback preparation: $e');
        }
      }
    }
  }

  List<Song> _wrapAroundPlaylist(List<Song> songs, Song current) {
    final start = songs.indexWhere((s) => s.id == current.id);
    if (start <= 0) return songs;
    return [...songs.sublist(start), ...songs.sublist(0, start)];
  }

  Future<void> _playInternal(
    Song song, {
    List<Song>? playlist,
    bool atCurrentIndex = false,
    bool propagateErrors = false,
    bool restartingCompletedTrack = false,
  }) async {
    await _requireLocalPlayback();
    // Non-blocking heads-up for experimental resolutions that start without a
    // foreground tap (autoplay, queue advance). Manual playback was already
    // confirmed by the play() guard.
    experimentalDsdAutoPlayNotice?.call(song);
    final playbackIntent = _usbPlaybackIntentRevision;
    await initAudio();
    await _ensurePhysicalOutputVolumeBeforePlayback();
    final loadingGen = ++_networkLoadingGen;
    try {
      _debugLog(
        '[Playback] play() called for ${song.title} '
        '(selected mode: ${_sessionManager.selectedMode.logLabel})',
      );

      _stopPositionSaveTimer();
      clearAbRepeat();
      _crossfadeUiHandoffFrom = null;

      if (playlist != null) {
        final sourcePlaylist = wrapAroundQueueNotifier.value
            ? _wrapAroundPlaylist(playlist, song)
            : playlist;
        _replacePlaybackContext(sourcePlaylist);
        _setCurrentIndex(_playlist.indexWhere((entry) => entry.id == song.id));
        if (isShuffleNotifier.value) {
          final shuffled = buildShufflePlaybackOrder(
            songs: _playlist,
            current: song,
          );
          _playlist
            ..clear()
            ..addAll(shuffled);
          _playlistQueueEntryIds
            ..clear()
            ..addAll(List<int?>.filled(shuffled.length, null));
          _setCurrentIndex(0);
        }
        _insertQueuedEntriesAfterCurrent();
      } else if (!atCurrentIndex || _songAtCurrentIndex()?.id != song.id) {
        final existingIndex = _playlist.indexWhere(
          (entry) => entry.id == song.id,
        );
        if (existingIndex == -1) {
          _replacePlaybackContext([song]);
          _setCurrentIndex(0);
        } else {
          _setCurrentIndex(existingIndex);
        }
      }

      if (_currentIndex == -1) {
        _setCurrentIndex(0);
      }

      _armAutoSyncGuard(song);
      _consumeQueueEntryAt(_currentIndex);
      _clearRestoredPlaybackContext(songId: song.id);

      if (_castingService.isActive) {
        final handled = await _castingService.delegatePlay(song);
        if (handled) return;
      }

      if (song.filePath != null || song.mediaStoreUri != null) {
        await _prepareImmediatePlaybackAsset(song);
        // Route changes are already pushed into the session manager via the
        // device listener initialized in initAudio(). Re-querying the platform
        // here adds latency to the first tap on stable speaker routes.
        final desiredEngine = _sessionManager.selectedMode;
        final activeEngine = await _ensureEngineReady(
          desiredEngine,
          song: song,
          reason: 'playback requested',
        );
        _debugLog(
          '[Engine] Playback route resolved to ${activeEngine.logLabel}',
        );
        if (_usingRustBackend) {
          await _applyRustPlaybackProcessingPolicy(activeEngine, song: song);
          // ReplayGain must reach the engine before the play command so the
          // spawned source is stamped with this track's gain.
          await _refreshReplayGainForSong(song, pushSpawnDefault: true);
        }
        // Engine preparation can change volume authority after the first
        // preflight (including a direct-USB fallback).
        await _ensurePhysicalOutputVolumeBeforePlayback();
        if (playbackIntent == _usbPlaybackIntentRevision) {
          _usbReconnectBlocked = false;
        }
        await _runWithSuppressedSequenceStateUpdates(() async {
          await _playbackManager.playTrack(song);
        });
        if (restartingCompletedTrack) trackRestartNotifier.value++;
        if (!_usingRustBackend) {
          unawaited(_applyReplayGainForSystemTier(song));
        }
        _ensurePositionSaveTimer();
        _updatePriorityAnchor();
        if (_shouldQueueNextTrack && _playlist.length > 1) {
          unawaited(_queueNextTrackForGapless());
        }
        await _refreshAudioOutputDiagnostics(
          reason: 'playback started',
          activeSong: song,
        );
      }
    } catch (e, stackTrace) {
      if (e is SmbFailure) {
        _reportSmbPlaybackFailure(e);
        if (propagateErrors) rethrow;
        return;
      }
      if (e is PlaybackSourceAccessException) {
        _reportPlaybackSourceFailure(e);
        if (propagateErrors) rethrow;
        return;
      }
      final recovered = await _handleDirectUsbStartupRefusal(
        e,
        song: song,
        initialPosition: Duration.zero,
      );
      if (recovered) {
        return;
      }
      final rustRecovered = await _handleDeadRustEngineFailure(
        e,
        song: song,
        initialPosition: Duration.zero,
      );
      if (rustRecovered) {
        return;
      }
      if (song.sourceType == 'smb') {
        _reportSmbPlaybackFailure(const SmbFailure('decode', 'protocol'));
        if (propagateErrors) rethrow;
        return;
      }
      _debugLog(
        '[Playback] play() failed for ${song.title} '
        'on ${currentEngineType.logLabel}: $e',
      );
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    } finally {
      // Only the most-recent play request is allowed to clear the loading
      // flag. Superseded requests (user tapped another song while this one
      // was still queued/loading) leave it untouched so the spinner stays up
      // until the latest tap resolves.
      if (loadingGen == _networkLoadingGen) {
        isNetworkLoadingNotifier.value = false;
      }
    }
  }

  void _reportSmbPlaybackFailure(SmbFailure failure) {
    AppLog.instance.add('$failure result=failed');
    // Reset so repeated attempts with the same failure still notify the UI.
    networkPlaybackErrorNotifier.value = null;
    networkPlaybackErrorNotifier.value = '${failure.message} ($failure)';
  }

  void _reportPlaybackSourceFailure(PlaybackSourceAccessException failure) {
    const tag = '[PlaybackSource]';
    final diagnostic =
        '$tag result=failed songId=${failure.songId} '
        'status=${failure.status.name} attempts=${failure.diagnostic}';
    AppLog.instance.add(diagnostic);
    _debugLog(diagnostic);
    // Reset so repeated attempts on the same blocked track still notify the UI.
    playbackSourceErrorNotifier.value = null;
    playbackSourceErrorNotifier.value = failure;
  }

  Future<void> _playSongAtCurrentIndex({bool propagateErrors = false}) async {
    final song = _songAtCurrentIndex();
    if (song == null) {
      return;
    }
    await _playInternal(
      song,
      atCurrentIndex: true,
      propagateErrors: propagateErrors,
    );
  }

  Future<void> _queueNextTrackForGapless() async {
    if (!_shouldQueueNextTrack || _playlist.isEmpty) {
      _debugLog(
        '[crossfade] queue skipped: rust=$_usingRustBackend, '
        'gapless=$_isGaplessActive, active=$_isCrossfadeActive, '
        'preference=${_rustAudioService.crossfadeEnabledNotifier.value}, '
        'locked=$isBitPerfectProcessingLocked, loop=${loopModeNotifier.value}, '
        'playlistLength=${_playlist.length}',
      );
      return;
    }

    final isLastTrack = _currentIndex >= _playlist.length - 1;
    if (isLastTrack && loopModeNotifier.value != LoopMode.all) {
      _debugLog('[crossfade] queue skipped: end of non-repeating playlist');
      return;
    }

    // A queue request resolves paths asynchronously. Remember which track it
    // was for and re-check before every native queue call: the user may have
    // changed tracks or enabled Repeat One while the request was in flight.
    final queuedForSongId = _songAtCurrentIndex()?.id;
    final queuedForIndex = _currentIndex;
    final queuedForPlaybackId = _rustAudioService.acceptedPlaybackId;

    bool stillCurrent() =>
        _shouldQueueNextTrack &&
        _rustAudioService.acceptedPlaybackId == queuedForPlaybackId &&
        _currentIndex == queuedForIndex &&
        _songAtCurrentIndex()?.id == queuedForSongId;

    final nextIndex = isLastTrack ? 0 : _currentIndex + 1;
    final nextSong = _playlist[nextIndex];
    _debugLog(
      '[crossfade] queue successor: index=$nextIndex, title=${nextSong.title}, '
      'active=$_isCrossfadeActive, '
      'duration=${_rustAudioService.crossfadeDurationNotifier.value}s',
    );

    // HTTP-first: try a direct ranged stream, fall back to cache-then-play.
    if (nextSong.isNetworkSource) {
      try {
        final http = await RemoteSourceService.instance.resolveHttpPlayback(
          nextSong,
        );
        if (http != null) {
          if (!stillCurrent()) {
            _debugLog(
              '[crossfade] HTTP queue abandoned: playback moved on while resolving',
            );
            return;
          }
          await _rustAudioService.setReplayGainDefault(
            await _computeReplayGainDbFor(nextSong),
          );
          if (!stillCurrent()) {
            _debugLog(
              '[crossfade] HTTP queue abandoned after ReplayGain update',
            );
            return;
          }
          await _rustAudioService.queueNextHttp(
            url: http.url,
            headers: http.headers,
            startSecs: nextSong.startOffsetMs == null
                ? null
                : nextSong.startOffsetMs! / 1000,
            endSecs: nextSong.endOffsetMs == null
                ? null
                : nextSong.endOffsetMs! / 1000,
          );
          _debugLog(
            '[crossfade] HTTP queue request returned; readiness reported separately',
          );
          return;
        }
      } catch (e) {
        _debugLog(
          'HTTP queue-next failed, falling back to cache (${e.runtimeType})',
        );
      }
    }

    final nextPath = await _resolveGaplessNextPath(nextSong);
    if (nextPath != null) {
      if (!stillCurrent()) {
        _debugLog(
          '[crossfade] local queue abandoned: playback moved on while resolving',
        );
        return;
      }
      await _rustAudioService.setReplayGainDefault(
        await _computeReplayGainDbFor(nextSong),
      );
      if (!stillCurrent()) {
        _debugLog('[crossfade] local queue abandoned after ReplayGain update');
        return;
      }
      await _rustAudioService.queueNext(
        nextPath,
        startSecs: nextSong.startOffsetMs == null
            ? null
            : nextSong.startOffsetMs! / 1000,
        endSecs: nextSong.endOffsetMs == null
            ? null
            : nextSong.endOffsetMs! / 1000,
      );
      _debugLog(
        '[crossfade] local queue request returned; readiness reported separately',
      );
    } else {
      _debugLog(
        '[crossfade] queue skipped: no playable path for ${nextSong.title}',
      );
    }
  }

  /// Resolve the next local path without letting an unawaited gapless
  /// preparation task throw. Network sources (notably SMB) download on this
  /// path; a failed transfer must leave the current track untouched and be
  /// reported like any other SMB playback failure.
  Future<String?> _resolveGaplessNextPath(Song nextSong) async {
    try {
      return await _resolveRustPath(nextSong);
    } on SmbFailure catch (failure) {
      _debugLog(
        '[crossfade] next-track SMB prepare failed: '
        '${failure.stage}/${failure.code}',
      );
      _reportSmbPlaybackFailure(failure);
      return null;
    } catch (e) {
      _debugLog('[crossfade] next-track path resolve failed: $e');
      return null;
    }
  }

  /// Resolves the next song for the just_audio crossfade engine. Mirrors the
  /// linear-next rule used by the Rust gapless path (shuffle is honoured
  /// because [_playlist] is pre-shuffled at play time). Returns null when there
  /// is no successor so the engine lets the track end naturally.
  Song? _resolveAndroidCrossfadeNext() {
    if (_playlist.isEmpty) return null;
    if (loopModeNotifier.value == LoopMode.one) return null;
    final isLastTrack = _currentIndex >= _playlist.length - 1;
    if (isLastTrack) {
      if (loopModeNotifier.value != LoopMode.all) return null;
      return _playlist[0];
    }
    return _playlist[_currentIndex + 1];
  }

  /// Called by the just_audio engine after a crossfade swap completes. The
  /// engine's emitted PlaybackState already drives currentSongNotifier, index
  /// sync, notification, replay tracking and position save via
  /// [_bindPlaybackState]; this only covers the two gaps that path leaves out.
  void _onAndroidTrackAdvanced(Song song) {
    final index = _playlist.indexWhere((entry) => entry.id == song.id);
    if (index >= 0) {
      _setCurrentIndex(index);
    }
    _consumeQueueEntryAt(_currentIndex);
    _updatePriorityAnchor();
  }

  /// Called when the system tier errors while a track is loaded. DSD and
  /// WavPack containers are not decodable by ExoPlayer, so retry them on the
  /// Rust decoder instead of leaving playback stalled on the failed track.
  void _onAndroidTrackError(Song song) {
    if (!song.requiresRustDecoder) {
      if (song.sourceType == 'smb') {
        _reportSmbPlaybackFailure(const SmbFailure('decode', 'protocol'));
      }
      return;
    }
    _debugLog(
      '[Playback] System tier failed to decode ${song.title}; '
      'retrying on the Rust decoder',
    );
    _maybeRerouteTrackToRustDecoder(song, position: positionNotifier.value);
  }

  Future<void> _savePosition({Song? song, Duration? position}) async {
    final resolvedSong = song ?? currentSongNotifier.value;
    if (!_shouldPersistSong(resolvedSong)) return;
    final persistedSong = resolvedSong!;

    try {
      await _lastPlayedService.saveLastPlayed(
        persistedSong.id,
        position ?? positionNotifier.value,
        playlistSongIds: _playlistNonQueueIds(),
        currentIndex: _currentIndex,
        wasPlaying: isPlayingNotifier.value,
      );
    } catch (e) {
      _debugLog('Failed to save last played position: $e');
    }
  }

  Future<void> persistLastPlayed() async {
    await _savePosition();
  }

  Future<void> restorePlaybackModes() async {
    final shuffleIdx = await _appPreferencesService.getShuffleMode();
    if (shuffleIdx >= 0 && shuffleIdx < ShuffleMode.values.length) {
      shuffleModeNotifier.value = ShuffleMode.values[shuffleIdx];
    }
    final loopIdx = await _appPreferencesService.getLoopMode();
    if (loopIdx >= 0 && loopIdx < LoopMode.values.length) {
      loopModeNotifier.value = LoopMode.values[loopIdx];
      await _updateLoopMode();
    }
    final advanceIdx = await _appPreferencesService.getAdvanceListOrder();
    if (advanceIdx >= 0 && advanceIdx < AdvanceListOrder.values.length) {
      _advanceListOrder = AdvanceListOrder.values[advanceIdx];
    }
    wrapAroundQueueNotifier.value = await _appPreferencesService
        .getWrapAroundQueue();
    autoplayOnQueueEndNotifier.value = await _appPreferencesService
        .getAutoplayOnQueueEnd();
  }

  Future<void> restoreLastPlayed() async {
    if (currentSongNotifier.value != null || isPlayingNotifier.value) {
      return;
    }

    final lastPlayed = await _lastPlayedService.getLastPlayed();
    if (lastPlayed != null) {
      if (currentSongNotifier.value != null || isPlayingNotifier.value) {
        return;
      }

      final restoredPlaylist = lastPlayed.playlist;

      if (restoredPlaylist != null && restoredPlaylist.isNotEmpty) {
        _replacePlaybackContext(restoredPlaylist);
        final fallbackIndex = restoredPlaylist.indexWhere(
          (song) => song.id == lastPlayed.song.id,
        );
        _setCurrentIndex(
          lastPlayed.playlistIndex ?? (fallbackIndex >= 0 ? fallbackIndex : 0),
        );
      } else {
        _replacePlaybackContext([lastPlayed.song]);
        _setCurrentIndex(0);
      }

      if (_currentIndex < 0 || _currentIndex >= _playlist.length) {
        _setCurrentIndex(0);
      }

      final restoredSong = _playlist[_currentIndex];
      _rememberRestoredPlaybackContext(restoredSong, lastPlayed.position);
      _publishRestoredPlaybackState(
        restoredSong,
        position: lastPlayed.position,
      );

      if (restoredSong.filePath != null) {
        _debugLog(
          '[Playback] Restored ${restoredSong.title} at '
          '${lastPlayed.position.inMilliseconds}ms; waiting for explicit playback',
        );
      }
    }
  }

  Future<void> pause() {
    _debugLog('[PlayerService] pause() called');
    _cancelUsbReconnect();
    // Manual pause cancels any pending auto-resume from a transient focus
    // loss; otherwise the next notification's end event restarts playback.
    // Interruption pauses bypass this manual cancellation path.
    _wasPlayingBeforeAudioInterruption = false;
    _audioInterruptionGeneration++;
    return _enqueuePlaybackRequest(_pauseInternal);
  }

  Future<void> _pauseInternal({
    bool releaseAudioFocus = true,
    bool preserveUsbResumeIntent = false,
  }) async {
    if (!preserveUsbResumeIntent) _cancelUsbReconnect();
    if (_castingService.isActive) {
      await _castingService.delegatePause();
      return;
    }
    _debugLog(
      '[Playback] pause() called, hasAttachedEngine=${_playbackManager.hasAttachedEngine}',
    );
    final wasPlaying = isPlayingNotifier.value;
    if (wasPlaying) {
      isPlayingNotifier.value = false;
    }
    _updatePriorityAnchor();
    // Stop before the engine pause so a state tick during the transition does
    // not trigger the external-pause save a second time.
    _stopPositionSaveTimer();
    try {
      // If no engine has been attached yet (e.g. pausing a restored-but-not-started
      // track), there is nothing to pause — the optimistic update above is enough.
      if (!_playbackManager.hasAttachedEngine) {
        _debugLog(
          '[Playback] pause(): no engine attached, returning after optimistic update',
        );
        if (releaseAudioFocus &&
            currentEngineType != AudioEngineType.usbDacExperimental) {
          await _deactivateAndroidAudioSession();
        }
        return;
      }
      try {
        await _playbackManager.pause();
      } catch (e) {
        _debugLog('Pause failed: $e');
      }
      if (releaseAudioFocus &&
          currentEngineType != AudioEngineType.usbDacExperimental) {
        await _deactivateAndroidAudioSession();
      }
      await _refreshAudioOutputDiagnostics(
        reason: 'playback paused',
        activeSong: currentSongNotifier.value,
      );
    } finally {
      // Checkpoints are only useful while the position advances. Persist the
      // pause point once so a process death still restores it.
      if (wasPlaying) {
        await _savePosition();
      }
      _syncUsbIdleReleaseTimer();
    }
  }

  Future<void> resume() {
    _cancelUsbReconnect();
    return _enqueuePlaybackRequest(() async {
      await _resumeInternal();
    });
  }

  bool _isUsbReconnectRouteCurrent(_UsbReconnectAttempt reconnect) {
    final status = _uac2Service.currentDeviceStatus;
    return reconnect.isCurrent() &&
        status?.directUsbRegistered == true &&
        status!.device.deviceName == reconnect.device.deviceName &&
        Uac2Service.sameUsbReconnectDevice(status.device, reconnect.device);
  }

  Future<bool> _resumeInternal({
    _UsbReconnectAttempt? reconnect,
    AudioEngineType? requestedMode,
    Duration? retainedPosition,
    bool Function()? canStart,
  }) async {
    await _requireLocalPlayback();
    final playbackIntent = _usbPlaybackIntentRevision;
    bool requestIsCurrent() =>
        (reconnect?.isCurrent() ?? true) && (canStart?.call() ?? true);
    if (_castingService.isActive) {
      if (reconnect != null || canStart != null) return false;
      await _castingService.delegateResume();
      return true;
    }
    if (!requestIsCurrent()) return false;
    if (_usbIdleReleased &&
        _releasedUsbOutput != null &&
        reconnect == null &&
        requestedMode == null) {
      return _resumeUsbEngineFromIdle(requestIsCurrent);
    }
    await initAudio();
    await _ensurePhysicalOutputVolumeBeforePlayback();

    final song = currentSongNotifier.value ?? _songAtCurrentIndex();
    if (song == null ||
        (song.filePath == null && song.mediaStoreUri == null) ||
        !requestIsCurrent()) {
      return false;
    }
    if (!song.isNetworkSource) {
      try {
        await _requireAccessibleLocalSource(song);
      } on PlaybackSourceAccessException catch (failure) {
        _reportPlaybackSourceFailure(failure);
        return false;
      }
    }
    if (!requestIsCurrent()) return false;

    _debugLog('[Playback] resume() called');
    // Use the cached route selection maintained by the session manager's device
    // listener rather than doing another blocking device probe on resume.
    final desiredEngine = requestedMode ?? _sessionManager.selectedMode;
    final activeEngine = await _ensureEngineReady(
      desiredEngine,
      song: song,
      reason: 'resume requested',
      reconnect: reconnect,
    );
    _debugLog('[Engine] Resume route resolved to ${activeEngine.logLabel}');
    // A matching prepared engine may be reused without re-running its policy.
    // Retry a low DAC level if a previous control failure held playback.
    final latestState = _playbackManager.latestState;
    final canResumeDirectly =
        reconnect == null &&
        _playbackManager.canResumeCurrentTrack &&
        latestState != null &&
        latestState.engine == activeEngine &&
        latestState.currentTrack?.id == song.id;
    if (reconnect != null) {
      await _prepareImmediatePlaybackAsset(song);
      if (!_isUsbReconnectRouteCurrent(reconnect)) return false;
      await _runWithSuppressedSequenceStateUpdates(() async {
        await _playbackManager.playTrack(
          song,
          initialPosition: retainedPosition ?? positionNotifier.value,
          autoPlay: false,
        );
      });
      await _restoreUsbVolumeForResume(activeEngine, song: song);
      await _ensurePhysicalOutputVolumeBeforePlayback();
      if (_sessionManager.initializedMode !=
              AudioEngineType.usbDacExperimental ||
          !_isUsbReconnectRouteCurrent(reconnect) ||
          !await _uac2Service.setAndroidUsbReconnectTarget(
            reconnect.device.deviceName,
          )) {
        return false;
      }
      try {
        if (!_isUsbReconnectRouteCurrent(reconnect)) return false;
        await _playbackManager.play();
        if (!_isUsbReconnectRouteCurrent(reconnect)) return false;
      } finally {
        await _uac2Service.setAndroidUsbReconnectTarget(null);
      }
    } else {
      await _restoreUsbVolumeForResume(activeEngine, song: song);
      await _ensurePhysicalOutputVolumeBeforePlayback();
      if (!requestIsCurrent()) return false;
      if (playbackIntent == _usbPlaybackIntentRevision) {
        _usbReconnectBlocked = false;
      }
      if (canResumeDirectly) {
        await _playbackManager.play();
      } else {
        final resumePosition =
            retainedPosition ??
            (positionNotifier.value > Duration.zero
                ? positionNotifier.value
                : _consumeRestoredPositionForSong(song));
        await _prepareImmediatePlaybackAsset(song);
        if (!requestIsCurrent()) return false;
        await _runWithSuppressedSequenceStateUpdates(() async {
          await _playbackManager.playTrack(
            song,
            initialPosition: resumePosition,
          );
        });
      }
    }

    await _finishPlaybackResume(song);
    return true;
  }

  Future<void> _finishPlaybackResume(Song song) async {
    _ensurePositionSaveTimer();
    // A resume only loads the current track. Without a successor queued the
    // first transition hard-cuts and can never crossfade, so mirror the
    // queueing that _playInternal does when starting a track.
    if (_shouldQueueNextTrack &&
        _playlist.length > 1 &&
        !_rustAudioService.hasQueuedNext) {
      unawaited(_queueNextTrackForGapless());
    }
    _updatePriorityAnchor();
    await _refreshAudioOutputDiagnostics(
      reason: 'playback resumed',
      activeSong: song,
    );
  }

  // ==================== Direct USB idle release ====================

  void _watchUsbIdleRelease() {
    isPlayingNotifier.addListener(_syncUsbIdleReleaseTimer);
    currentSongNotifier.addListener(_syncUsbIdleReleaseTimer);
    audioOutputDiagnosticsNotifier.addListener(_syncUsbIdleReleaseTimer);
    selectedPlaybackModeNotifier.addListener(_syncUsbIdleReleaseTimer);
    _castingService.isActiveNotifier.addListener(_syncUsbIdleReleaseTimer);
  }

  bool _hasIdleUsbRoute(_UsbIdlePause pause) {
    final status = _uac2Service.currentDeviceStatus;
    return identical(_rustEngine, pause.engine) &&
        _usingRustBackend &&
        !_castingService.isActive &&
        _sessionManager.initializedMode == AudioEngineType.usbDacExperimental &&
        _sessionManager.selectedMode == AudioEngineType.usbDacExperimental &&
        pause.connection == _usbConnectionGeneration &&
        pause.engine.loadedTrackId == pause.song.id &&
        currentSongNotifier.value?.id == pause.song.id &&
        status?.directUsbRegistered == true &&
        _sameUsbVolumeDevice(pause.device, status?.device);
  }

  bool get _canCountUsbIdlePause =>
      !_usbIdleSuspended &&
      !isPlayingNotifier.value &&
      !usbVolumeSafetyBlockedNotifier.value &&
      !_physicalOutputVolumeSafetyBlocked &&
      _rustAudioService.stateNotifier.value == RustPlaybackState.paused &&
      audioOutputDiagnosticsNotifier.value?.pathManagement ==
          AudioPathManagement.directUsbExperimental;

  void _syncUsbIdleReleaseTimer() {
    final previous = _usbIdlePause;
    if (_canCountUsbIdlePause &&
        previous != null &&
        _hasIdleUsbRoute(previous)) {
      return;
    }
    _cancelUsbIdleReleaseTimer();
    if (!_canCountUsbIdlePause) return;
    final song = currentSongNotifier.value;
    final engine = _rustEngine;
    final device = _uac2Service.currentDeviceStatus?.device;
    if (song == null || engine == null || device == null) return;
    final pause = _UsbIdlePause(song, engine, device, _usbConnectionGeneration);
    if (!_hasIdleUsbRoute(pause)) return;
    _usbIdlePause = pause;
    _usbIdleReleaseTimer = Timer(usbIdleReleaseDelay, () {
      unawaited(_enqueuePlaybackRequest(() => _releaseUsbEngineForIdle(pause)));
    });
  }

  void _cancelUsbIdleReleaseTimer() {
    _usbIdleReleaseTimer?.cancel();
    _usbIdleReleaseTimer = null;
    _usbIdlePause = null;
  }

  Future<void> _releaseUsbEngineForIdle(
    _UsbIdlePause pause, {
    bool retryIfBusy = true,
  }) async {
    if (!identical(pause, _usbIdlePause)) return;
    if (!_canCountUsbIdlePause || !_hasIdleUsbRoute(pause)) {
      _cancelUsbIdleReleaseTimer();
      return;
    }
    _closingIdleUsbOutput = true;
    _audioOutputDiagnosticsGeneration++;
    _stopHwVolumeHealthTimer();
    _syncDacVolumeKeys();
    try {
      if (!await pause.engine.releaseOutput()) {
        if (retryIfBusy && identical(pause, _usbIdlePause)) {
          // A volume readback can briefly hold the native release guard.
          _usbIdleReleaseTimer = Timer(const Duration(seconds: 1), () {
            unawaited(
              _enqueuePlaybackRequest(
                () => _releaseUsbEngineForIdle(pause, retryIfBusy: false),
              ),
            );
          });
        }
        return;
      }
      _releasedUsbOutput = pause;
      _cancelUsbIdleReleaseTimer();
      const message =
          '[Engine] Direct USB stream released while paused; DAC still claimed';
      _debugLog(message);
      AppLog.instance.add(message);
      await _refreshAudioOutputDiagnostics(
        reason: 'USB idle release',
        activeSong: pause.song,
      );
    } catch (error) {
      _debugLog('[Engine] Direct USB idle release failed: $error');
    } finally {
      _closingIdleUsbOutput = false;
      _syncDacVolumeKeys();
      if (!_usbIdleReleased &&
          volumeTierNotifier.value == VolumeTier.hardware) {
        _startHwVolumeHealthTimer();
      }
    }
  }

  Future<bool> _resumeUsbEngineFromIdle(
    bool Function() requestIsCurrent,
  ) async {
    final pause = _releasedUsbOutput;
    if (pause == null) return false;
    final intent = _usbPlaybackIntentRevision;
    bool isCurrent() =>
        intent == _usbPlaybackIntentRevision &&
        requestIsCurrent() &&
        _hasIdleUsbRoute(pause) &&
        !usbVolumeSafetyBlockedNotifier.value &&
        !_physicalOutputVolumeSafetyBlocked;

    if (!isCurrent()) return false;
    _resumingIdleUsbOutput = true;
    try {
      final started = await pause.engine.resumeReleasedOutput(
        isCurrent: isCurrent,
        prepare: () async {
          await _rustAudioService.prepareEngine();
          if (!isCurrent()) return;
          await _applyRustPlaybackProcessingPolicy(
            AudioEngineType.usbDacExperimental,
            song: pause.song,
            preparingIdleResume: true,
          );
          await _refreshReplayGainForSong(pause.song, pushSpawnDefault: true);
        },
      );
      if (!started) return false;
      _releasedUsbOutput = null;
      if (!isCurrent()) {
        await pause.engine.pause();
        return false;
      }
      _usbReconnectBlocked = false;
      _handleRustPlaybackStateChanged();
      if (volumeTierNotifier.value == VolumeTier.hardware) {
        _startHwVolumeHealthTimer();
      }
      await _finishPlaybackResume(pause.song);
      return true;
    } catch (error) {
      // A failed idle resume is deliberately not eligible for a managed route.
      _debugLog('[Engine] Direct USB idle resume refused: $error');
      AppLog.instance.add(
        '[Engine] USB idle resume refused; playback stayed paused',
      );
      return false;
    } finally {
      _resumingIdleUsbOutput = false;
      _syncDacVolumeKeys();
    }
  }

  bool _isDirectUsbStartupRefusal(String message) {
    final normalized = message.toLowerCase();
    // A volume safety failure must stay stopped, not auto-resume on another
    // output whose level has not been restored.
    if (normalized.contains(
      'failed to restore usb dac hardware volume before playback',
    )) {
      return false;
    }
    return message.contains('Requested ') ||
        message.contains('No isochronous OUT endpoint can carry') ||
        message.contains('requires explicit feedback endpoint') ||
        message.contains('cannot be verified') ||
        message.contains('requires PCM transport') ||
        message.contains('requires at least') ||
        message.contains('transport, got') ||
        normalized.contains('android direct usb') ||
        normalized.contains('direct usb backend') ||
        normalized.contains('no android direct usb') ||
        normalized.contains('isochronous transfer') ||
        normalized.contains('failed to set usb clock') ||
        normalized.contains('failed to set usb alt setting') ||
        normalized.contains('requires verified dac rate') ||
        normalized.contains('is not supported by clock') ||
        normalized.contains('android usb direct') ||
        normalized.contains('usb dac disconnected') ||
        normalized.contains('usb session already active') ||
        normalized.contains('failed to claim usb interface') ||
        normalized.contains('android managed output stream') ||
        normalized.contains('sending on a disconnected channel') ||
        normalized.contains('refusing direct usb') ||
        normalized.contains('failed to set uac1 sampling frequency');
  }

  bool _isDirectUsbClockSetupFailure(String message) {
    final normalized = message.toLowerCase();
    return normalized.contains('failed to set usb clock') ||
        normalized.contains('requires verified dac rate') ||
        normalized.contains('cannot be verified') ||
        normalized.contains('is not supported by clock') ||
        normalized.contains('dac reports');
  }

  bool _isExclusiveUsbUnavailableFailure(String message) {
    final normalized = message.toLowerCase();
    return normalized.contains('input/output error') ||
        normalized.contains('device or resource busy') ||
        normalized.contains('resource busy') ||
        normalized.contains('access denied') ||
        normalized.contains('permission denied') ||
        normalized.contains('usb session already active');
  }

  /// USB access denied needs a user permission grant, not a session
  /// suppression: keep the direct path retryable instead of hiding it.
  bool _isDirectUsbPermissionFailure(String message) {
    final normalized = message.toLowerCase();
    return normalized.contains('access denied') ||
        normalized.contains('permission denied');
  }

  static const List<Duration> _directUsbRetryDelays = [
    Duration(milliseconds: 150),
    Duration(milliseconds: 400),
    Duration(milliseconds: 900),
  ];

  /// Cheap dongles lose the first isochronous start while the kernel driver
  /// detaches or the bus resets. Retry before condemning the session.
  Future<bool> _retryDirectUsbStart({
    required Song song,
    required Duration initialPosition,
    required bool autoPlay,
  }) async {
    for (final delay in _directUsbRetryDelays) {
      await Future<void>.delayed(delay);
      try {
        await _prepareImmediatePlaybackAsset(song);
        await _runWithSuppressedSequenceStateUpdates(() async {
          await _playbackManager.playTrack(
            song,
            initialPosition: initialPosition,
            autoPlay: autoPlay,
          );
        });
        return true;
      } catch (e) {
        _debugLog('[Engine] Direct USB startup retry failed: $e');
      }
    }
    return false;
  }

  @visibleForTesting
  Future<bool> handleDirectUsbStartupRefusalForTesting(
    Object error, {
    Song? song,
    Duration initialPosition = Duration.zero,
    bool autoResumeAfterFallback = true,
  }) => _handleDirectUsbStartupRefusal(
    error,
    song: song,
    initialPosition: initialPosition,
    autoResumeAfterFallback: autoResumeAfterFallback,
  );

  Future<bool> _handleDirectUsbStartupRefusal(
    Object error, {
    required Song? song,
    required Duration initialPosition,
    bool autoResumeAfterFallback = true,
  }) async {
    if (_reservedAudioOutput != null) return false;
    if (!(Platform.isAndroid || _testDirectUsb) ||
        currentEngineType != AudioEngineType.usbDacExperimental) {
      return false;
    }

    final message = error.toString();
    if (!_isDirectUsbStartupRefusal(message)) {
      return false;
    }

    _debugLog(
      '[Engine] Direct USB startup refused: $message. Falling back to NORMAL_ANDROID',
    );
    final permissionFailure = _isDirectUsbPermissionFailure(message);
    final transientBusFailure =
        _isExclusiveUsbUnavailableFailure(message) && !permissionFailure;

    if (transientBusFailure && song != null) {
      final recovered = await _retryDirectUsbStart(
        song: song,
        initialPosition: initialPosition,
        autoPlay: autoResumeAfterFallback,
      );
      if (recovered) {
        _debugLog('[Engine] Direct USB startup recovered after retry');
        if (autoResumeAfterFallback) {
          _ensurePositionSaveTimer();
        }
        await _refreshAudioOutputDiagnostics(
          reason: 'direct USB retry succeeded',
          activeSong: song,
        );
        return true;
      }
    }

    if (isDirectUsbTrackFormatRefusal(message)) {
      _debugLog(
        '[Engine] Direct USB refused this track format: $message. Keeping '
        'Direct USB selected for the next compatible track.',
      );
      return false;
    }

    await _uac2Service.markAndroidDirectUsbFallback(message);
    await _uac2Service.releaseAndroidDirectUsbRuntime();
    await _rustAudioService.setHighResMode(false);
    if (transientBusFailure) {
      await _sessionManager.suppressExperimentalUsbForCurrentDevice(
        reason: message,
      );
    } else if (permissionFailure) {
      _debugLog(
        '[Engine] USB permission denied; keeping the direct USB engine '
        'available for a manual retry',
      );
    }
    await _sessionManager.recordFallback(
      requestedMode: AudioEngineType.usbDacExperimental,
      fallbackMode: AudioEngineType.normalAndroid,
      reason: message,
    );
    await _sessionManager.switchMode(
      AudioEngineType.normalAndroid,
      initializeNewEngine: true,
      reason: 'direct USB startup refused',
    );
    // The failed direct engine may have held full-scale output. Enforce the
    // physical-output ceiling before the fallback route starts playing.
    await _applyPhysicalOutputSafetyVolume();

    if (song != null) {
      await _prepareImmediatePlaybackAsset(song);
      await _runWithSuppressedSequenceStateUpdates(() async {
        await _playbackManager.playTrack(
          song,
          initialPosition: initialPosition,
          autoPlay: autoResumeAfterFallback,
        );
      });
      if (autoResumeAfterFallback) {
        _ensurePositionSaveTimer();
      }
      await _refreshAudioOutputDiagnostics(
        reason: autoResumeAfterFallback
            ? 'direct USB fallback resumed'
            : 'direct USB fallback paused (pause-on-disconnect)',
        activeSong: song,
      );
    }

    return true;
  }

  /// Recovery for a Rust engine whose command thread died mid-session
  /// (FRB "disconnected channel" errors or a thread-crash event). The
  /// service layer already retried once against a respawned engine; if we
  /// land here the failure is persistent, so try one more explicit respawn
  /// and, failing that, fall back to the plain Android engine.
  Future<bool> _handleDeadRustEngineFailure(
    Object error, {
    required Song? song,
    required Duration initialPosition,
  }) async {
    if (_reservedAudioOutput != null) return false;
    if (!Platform.isAndroid || !_usingRustBackend) {
      return false;
    }

    final message = error.toString();
    if (!isDeadRustEngineError(message)) {
      return false;
    }
    if (_deadRustEngineRecoveryActive) {
      return false;
    }

    _deadRustEngineRecoveryActive = true;
    try {
      final now = DateTime.now();
      _deadRustEngineRecoveryTimestamps.removeWhere(
        (timestamp) =>
            now.difference(timestamp) >= deadRustEngineRecoveryWindow,
      );
      _deadRustEngineRecoveryTimestamps.add(now);
      final forceFallback = shouldForceRustEngineFallback(
        recoveryTimestamps: _deadRustEngineRecoveryTimestamps,
        now: now,
      );

      _debugLog(
        forceFallback
            ? '[Engine] Rust engine failed '
                  '${_deadRustEngineRecoveryTimestamps.length} times within '
                  '${deadRustEngineRecoveryWindow.inSeconds}s ($message); '
                  'skipping respawn and falling back to NORMAL_ANDROID'
            : '[Engine] Rust engine unreachable ($message); attempting respawn',
      );
      var revived = false;
      if (!forceFallback) {
        try {
          await _rustAudioService.prepareEngine();
          if (_reservedAudioOutput != null) return false;
          revived = true;
        } catch (e) {
          _debugLog('[Engine] Rust engine respawn failed: $e');
        }
      }

      if (shouldStopForRustOnlyContainer(
        revived: revived,
        requiresRustDecoder: song?.requiresRustDecoder ?? false,
      )) {
        // DSF/DFF/WavPack cannot ride ExoPlayer: switching to NORMAL_ANDROID
        // fails to decode and bounces straight back to the dead Rust engine.
        // Stop with a shareable reason instead of starting a fallback loop.
        final title = song?.title ?? 'this track';
        const stopReason =
            'Rust engine unrecoverable; ExoPlayer cannot decode this '
            'container — stopping playback instead of falling back';
        _debugLog('[Engine] $title: $stopReason');
        AppLog.instance.add('[Engine] $title: $stopReason');
        try {
          await _pauseInternal();
        } catch (e) {
          _debugLog('[Playback] Failed to stop after Rust engine loss: $e');
        }
        return true;
      }

      if (!revived) {
        if (_reservedAudioOutput != null) return false;
        await _rustAudioService.setHighResMode(false);
        await _sessionManager.recordFallback(
          requestedMode: currentEngineType,
          fallbackMode: AudioEngineType.normalAndroid,
          reason: forceFallback
              ? 'rust audio engine failed repeatedly: $message'
              : 'rust audio engine unrecoverable: $message',
        );
        await _sessionManager.switchMode(
          AudioEngineType.normalAndroid,
          initializeNewEngine: true,
          reason: 'rust audio engine command channel dead',
        );
        await _applyPhysicalOutputSafetyVolume();
      }

      if (song != null) {
        await _prepareImmediatePlaybackAsset(song);
        if (_reservedAudioOutput != null) return false;
        await _runWithSuppressedSequenceStateUpdates(() async {
          await _playbackManager.playTrack(
            song,
            initialPosition: initialPosition,
          );
        });
        _ensurePositionSaveTimer();
        await _refreshAudioOutputDiagnostics(
          reason: revived
              ? 'rust engine respawned'
              : 'rust engine fallback to NORMAL_ANDROID',
          activeSong: song,
        );
      }
      return true;
    } finally {
      _deadRustEngineRecoveryActive = false;
    }
  }

  Future<void> togglePlayPause() {
    _debugLog(
      '[PlayerService] togglePlayPause called, isPlaying=${isPlayingNotifier.value}',
    );
    final wasPlaying = isPlayingNotifier.value;
    _cancelUsbReconnect();
    return _enqueuePlaybackRequest(() async {
      _debugLog(
        '[PlayerService] togglePlayPause executing, isPlaying=${isPlayingNotifier.value}',
      );
      try {
        if (wasPlaying || isPlayingNotifier.value) {
          _wasPlayingBeforeAudioInterruption = false;
          await _pauseInternal();
        } else {
          await _resumeInternal();
        }
      } catch (e, stack) {
        final recovered = await _handleDirectUsbStartupRefusal(
          e,
          song: currentSongNotifier.value,
          initialPosition: positionNotifier.value,
        );
        if (recovered) {
          return;
        }
        _debugLog('[PlayerService] togglePlayPause error: $e\n$stack');
      }
    });
  }

  Future<void> seek(Duration position) =>
      _enqueuePlaybackRequest(() => _seekInternal(position));

  /// Seek by [delta] from the current playback position. Rapid calls accumulate
  /// and coalesce into the queued seek, clamped to the current track bounds.
  Future<void> seekRelative(Duration delta) {
    final song = currentSongNotifier.value;
    if (song == null) return Future<void>.value();
    if (_relativeSeekSongId != song.id) {
      _relativeSeekSongId = song.id;
      _relativeSeekTarget = null;
    }
    final duration = durationNotifier.value > Duration.zero
        ? durationNotifier.value
        : song.duration;
    final target = resolveRelativeSeekTarget(
      position: _relativeSeekTarget ?? positionNotifier.value,
      delta: delta,
      duration: duration,
    );
    _relativeSeekTarget = target;
    if (positionNotifier.value != target) {
      positionNotifier.value = target;
    }
    return _enqueuePlaybackRequest(() async {
      if (currentSongNotifier.value?.id != song.id) return;
      final pending = _relativeSeekTarget;
      if (pending == null) return;
      await _seekInternal(pending);
      if (_relativeSeekTarget == pending) {
        _relativeSeekTarget = null;
      }
    });
  }

  Future<void> _seekInternal(Duration position) async {
    if (_castingService.isActive) {
      await _castingService.delegateSeek(position);
      return;
    }
    try {
      await _playbackManager.seek(position);
    } catch (e) {
      _debugLog('Seek failed: $e');
    }
    unawaited(_updateNotificationState());
  }

  Future<void> next() {
    _debugLog('[PlayerService] next() called');
    _cancelUsbReconnect();
    return _enqueuePlaybackRequest(_nextInternal);
  }

  Future<void> _nextInternal() async {
    _debugLog(
      '[PlayerService] _nextInternal() called, playlist.length=${_playlist.length}, currentIndex=$_currentIndex',
    );
    if (_playlist.isEmpty) {
      _debugLog(
        '[PlayerService] _nextInternal: playlist is empty, returning early',
      );
      return;
    }

    _debugLog(
      'next(): currentIndex=$_currentIndex, playlistLength=${_playlist.length}, loopMode=${loopModeNotifier.value}',
    );

    if (shuffleModeNotifier.value == ShuffleMode.random &&
        _playlist.length > 1) {
      final rng = math.Random();
      int targetIndex;
      do {
        targetIndex = rng.nextInt(_playlist.length);
      } while (targetIndex == _currentIndex && _playlist.length > 1);
      _setCurrentIndex(targetIndex);
      await _playSongAtCurrentIndex();
      return;
    }

    if (_currentIndex < _playlist.length - 1) {
      final targetIndex = _currentIndex + 1;
      _setCurrentIndex(targetIndex);
      await _playSongAtCurrentIndex();
      return;
    }

    final shuffle = shuffleModeNotifier.value;
    if (shuffle == ShuffleMode.songsAndCategories ||
        shuffle == ShuffleMode.categories) {
      _debugLog(
        'next(): category shuffle active, advancing to random category',
      );
      await _advanceToRandomCategory();
      return;
    }

    if (loopModeNotifier.value == LoopMode.all) {
      _debugLog('next(): LoopMode.all, wrapping to index 0');
      _setCurrentIndex(0);
      await _playSongAtCurrentIndex();
      return;
    }

    if (loopModeNotifier.value.isAdvanceMode) {
      _debugLog(
        'next(): ${loopModeNotifier.value}, advancing to next category',
      );
      await _advanceForMode(loopModeNotifier.value);
      return;
    }

    _debugLog('next(): End of playlist');
    await _handleQueueEnd();
  }

  Future<void> previous({bool allowRestart = true}) {
    _debugLog('[PlayerService] previous() called (allowRestart=$allowRestart)');
    _cancelUsbReconnect();
    return _enqueuePlaybackRequest(
      () => _previousInternal(allowRestart: allowRestart),
    );
  }

  /// Swipe/slide to previous: always goes to previous track, ignoring >3s restart rule.
  /// Use this for carousel swipe gestures.
  Future<void> previousBySwipe() => previous(allowRestart: false);

  Future<void> _previousInternal({required bool allowRestart}) async {
    _debugLog(
      '[PlayerService] _previousInternal() called, playlist.length=${_playlist.length}, currentIndex=$_currentIndex, allowRestart=$allowRestart',
    );
    if (_playlist.isEmpty) {
      _debugLog(
        '[PlayerService] _previousInternal: playlist is empty, returning early',
      );
      return;
    }

    if (allowRestart && positionNotifier.value.inSeconds > 3) {
      await _seekInternal(Duration.zero);
      return;
    }

    if (_currentIndex > 0) {
      final targetIndex = _currentIndex - 1;
      _setCurrentIndex(targetIndex);
      await _playSongAtCurrentIndex();
      return;
    }

    if (wrapAroundQueue && _playlist.length > 1) {
      _setCurrentIndex(_playlist.length - 1);
      await _playSongAtCurrentIndex();
      return;
    }

    await _seekInternal(Duration.zero);
  }

  // ========== Carousel peek helpers (Poweramp-style swipe) ==========
  // Lightweight, synchronous peek into the *linear* queue order. Mirrors the
  // core of _nextInternal/_previousInternal without side-effects so the UI
  // can render adjacent stages during a drag. Shuffle random is approximated
  // linearly (heavy category/advance modes return null -> rubber-band).
  Song? get peekNext {
    if (_playlist.isEmpty) return null;
    final shuffle = shuffleModeNotifier.value;
    // Random shuffle: next is non-deterministic; approximate with linear next
    // so the user still sees a peek. Visual mismatch is preferable to no peek.
    if (shuffle == ShuffleMode.random) {
      if (_currentIndex < _playlist.length - 1)
        return _playlist[_currentIndex + 1];
      if (loopModeNotifier.value == LoopMode.all) return _playlist.first;
      return null;
    }
    // Category shuffles / advance modes are complex (async repo lookups);
    // peek returns linear next; commit will resolve via real _nextInternal.
    if (shuffle == ShuffleMode.categories ||
        shuffle == ShuffleMode.songsAndCategories) {
      if (_currentIndex < _playlist.length - 1)
        return _playlist[_currentIndex + 1];
      return null;
    }
    if (_currentIndex < _playlist.length - 1)
      return _playlist[_currentIndex + 1];
    if (loopModeNotifier.value == LoopMode.all) return _playlist.first;
    if (loopModeNotifier.value.isAdvanceMode) return null; // async advance
    return null;
  }

  Song? get peekPrevious {
    if (_playlist.isEmpty) return null;
    // For swipe/slide (previousBySwipe / allowRestart=false) the peek always
    // shows the previous track so the carousel can slide. For the control
    // button (allowRestart=true) the 3s restart is handled inside
    // _previousInternal and FullPlayerScreen avoids animating when it would
    // restart, so peek remains unconditional for the slide gesture.
    if (_currentIndex > 0) return _playlist[_currentIndex - 1];
    if (wrapAroundQueue && _playlist.length > 1) return _playlist.last;
    return null;
  }

  bool get hasNext => peekNext != null;
  bool get hasPrevious => peekPrevious != null;

  /// Rebuild the current playlist with updated settings
  Future<void> _rebuildPlaylist() async {
    if (_usingRustBackend) return;
    if (_playlist.isEmpty || _currentIndex < 0) return;

    try {
      _isRebuildingPlaylist = true;
      final player = _justAudioPlayer;
      if (player == null) return;
      final wasPlaying = isPlayingNotifier.value;
      final currentPosition = positionNotifier.value;

      final source = await _buildAudioSources();
      _audioSourceSequence = source;

      await _runWithSuppressedSequenceStateUpdates(() async {
        await player.setAudioSource(
          _audioSourceSequence!,
          initialIndex: _currentIndex,
          initialPosition: currentPosition,
          preload: true,
        );

        await _updateLoopMode();
      });

      if (wasPlaying) {
        await player.play();
      }
    } catch (e) {
      _debugLog('Error rebuilding playlist: $e');
    } finally {
      _isRebuildingPlaylist = false;
    }
  }

  /// Update loop mode based on current loop mode setting
  Future<void> _updateLoopMode() async {
    final player = _justAudioPlayer;
    if (player == null) return;

    switch (loopModeNotifier.value) {
      case LoopMode.off:
      case LoopMode.advanceAlbum:
      case LoopMode.advanceArtist:
      case LoopMode.advanceFolder:
      case LoopMode.advancePlaylist:
      case LoopMode.stopAfterCurrent:
        await player.setLoopMode(just_audio.LoopMode.off);
        break;
      case LoopMode.one:
        await player.setLoopMode(just_audio.LoopMode.one);
        break;
      case LoopMode.all:
        await player.setLoopMode(just_audio.LoopMode.all);
        break;
    }
  }

  // ==================== Shuffle/Loop Toggles ====================

  Future<void> toggleShuffle() async {
    final enable = !shuffleModeNotifier.value.isActive;
    await setShuffleMode(enable ? ShuffleMode.songs : ShuffleMode.off);
  }

  Future<void> setShuffleMode(ShuffleMode mode) async {
    final wasActive = shuffleModeNotifier.value.isActive;
    shuffleModeNotifier.value = mode;
    _playedCategoryIds.clear();
    unawaited(_appPreferencesService.setShuffleMode(mode.index));

    final enable = mode.isActive;
    if (enable == wasActive) return;

    final current = currentSongNotifier.value;
    final oldCurrentIndex = _currentIndex;
    final basePlaylist = <Song>[];
    for (var i = 0; i < _playlist.length; i++) {
      if (_playlistQueueEntryIds[i] == null) {
        basePlaylist.add(_playlist[i]);
      }
    }

    final reorderedBasePlaylist = enable
        ? buildShufflePlaybackOrder(songs: basePlaylist, current: current)
        : restorePlaybackOrder(
            originalPlaylist: _originalPlaylist,
            current: current,
            insertionIndex: _currentIndex,
          );

    _carQueueIds.invalidate();
    _playlist
      ..clear()
      ..addAll(reorderedBasePlaylist);
    _playlistQueueEntryIds
      ..clear()
      ..addAll(List<int?>.filled(reorderedBasePlaylist.length, null));
    if (current != null) {
      _setCurrentIndex(_playlist.indexWhere((song) => song.id == current.id));
    }
    if (_currentIndex < 0 && _playlist.isNotEmpty) {
      _setCurrentIndex(0);
    }
    _insertQueuedEntriesAfterCurrent();
    _notifyUpNextChanged();

    if (!_usingRustBackend) {
      await _syncPlaylistAfterShuffle(oldCurrentIndex: oldCurrentIndex);
    }
    await _updateNotificationState();
  }

  Future<void> _syncPlaylistAfterShuffle({required int oldCurrentIndex}) async {
    final player = _justAudioPlayer;
    final seq = _audioSourceSequence;
    if (player == null || seq == null) {
      await _rebuildPlaylist();
      return;
    }
    if (_playlist.isEmpty || _currentIndex < 0) {
      await _rebuildPlaylist();
      return;
    }
    final seqLen = seq.children.length;
    if (oldCurrentIndex < 0 || oldCurrentIndex >= seqLen) {
      await _rebuildPlaylist();
      return;
    }
    if (seqLen != _playlist.length) {
      await _rebuildPlaylist();
      return;
    }

    _isRebuildingPlaylist = true;
    try {
      final newSources = <just_audio.AudioSource>[];
      for (final song in _playlist) {
        newSources.add(
          await _buildAudioSourceForSong(song, probeLocalAccess: false),
        );
      }

      await _runWithSuppressedSequenceStateUpdates(() async {
        final int newIdx = _currentIndex;

        if (oldCurrentIndex > 0) {
          seq.removeRange(0, oldCurrentIndex);
        }
        final afterCurrent = seq.children.length - 1;
        if (afterCurrent > 0) {
          seq.removeRange(1, seq.children.length);
        }

        if (newIdx > 0) {
          seq.insertAll(0, newSources.sublist(0, newIdx));
        }
        if (newIdx + 1 < newSources.length) {
          seq.insertAll(newIdx + 1, newSources.sublist(newIdx + 1));
        }

        await _updateLoopMode();

        // Give ExoPlayer's queued index-change events time to drain while
        // suppression is still active so they don't flash the wrong song.
        await Future.delayed(const Duration(milliseconds: 50));
      });
    } finally {
      _isRebuildingPlaylist = false;
    }
  }

  static const _quickLoopCycle = [LoopMode.off, LoopMode.all, LoopMode.one];

  Future<void> toggleLoopMode() => _enqueuePlaybackRequest(() {
    final current = loopModeNotifier.value;
    final quickIdx = _quickLoopCycle.indexOf(current);
    final next = quickIdx == -1
        ? LoopMode.off
        : _quickLoopCycle[(quickIdx + 1) % _quickLoopCycle.length];
    return _setLoopModeInternal(next);
  });

  Future<void> setLoopMode(LoopMode mode) =>
      _enqueuePlaybackRequest(() => _setLoopModeInternal(mode));

  Future<void> _setLoopModeInternal(LoopMode mode) async {
    loopModeNotifier.value = mode;
    unawaited(_appPreferencesService.setLoopMode(mode.index));
    await _updateLoopMode();
    if (_usingRustBackend && _rustAudioService.isInitialized) {
      await _rustAudioService.setRepeatOne(mode == LoopMode.one);
      if (_rustAudioService.hasNativeEngine) {
        if (mode == LoopMode.one) {
          // The Repeat One command finishes any active handoff first.
          await _rustAudioService.setCrossfade(
            enabled: false,
            durationSecs: _rustAudioService.crossfadeDurationNotifier.value,
          );
        } else {
          if (await _applyProcessingPreferenceSafely() &&
              isPlayingNotifier.value) {
            unawaited(_queueNextTrackForGapless());
          }
        }
      }
    }
    if (!_usingRustBackend && mode == LoopMode.all) {
      await _rebuildPlaylist();
    }
    // The media session shows the repeat state.
    unawaited(_updateNotificationState());
  }

  // ==================== Volume ====================

  _VolumeRoute _captureVolumeRoute() {
    final tier = _determineCurrentTier();
    final hardware = tier == VolumeTier.hardware;
    final usb = _isDirectUsbPath || hardware;
    final status = _uac2Service.currentDeviceStatus;
    return (
      casting: _castingService.isActive,
      engine: currentEngineType,
      tier: tier,
      device: usb ? status?.device : null,
      usbConnection: usb ? _usbConnectionGeneration : null,
      hardwareGeneration: hardware ? status?.hardwareVolumeGeneration : null,
    );
  }

  bool _isCurrentVolumeRoute(_VolumeRoute route) {
    final current = _captureVolumeRoute();
    return current.casting == route.casting &&
        current.engine == route.engine &&
        current.tier == route.tier &&
        current.usbConnection == route.usbConnection &&
        current.hardwareGeneration == route.hardwareGeneration &&
        _sameUsbVolumeDevice(current.device, route.device);
  }

  VolumeSliderAdjustment beginVolumeSliderAdjustment() {
    final route = _captureVolumeRoute();
    final live =
        !route.casting && route.tier == VolumeTier.hardware && _isDirectUsbPath;
    return VolumeSliderAdjustment(
      live: live,
      isCurrent: () => _isCurrentVolumeRoute(route),
      apply: (volume) => _setVolumeOnRoute(volume, route, sliderCurve: live),
    );
  }

  Future<void> setVolume(double volume) =>
      _setVolumeOnRoute(volume, _captureVolumeRoute());

  Future<void> _setVolumeOnRoute(
    double volume,
    _VolumeRoute route, {
    bool sliderCurve = false,
    _DacVolumeKeyChange? keyChange,
  }) async {
    // A user adjustment follows (rather than racing) the one-shot safety write.
    await _waitForPhysicalOutputVolumeGuard();
    if (!volume.isFinite ||
        _switchingDsdForVolume ||
        (_usbIdleSuspended && !route.casting && _isDirectUsbPath) ||
        !_isCurrentVolumeRoute(route)) {
      return;
    }
    final tier = route.tier;
    final tierSupportsBoost =
        _extendedVolumeEnabled &&
        (tier == VolumeTier.software || tier == VolumeTier.system);
    final maxForTier = tierSupportsBoost ? 2.0 : 1.0;
    final clampedVolume = volume.clamp(0.0, maxForTier).toDouble();

    if (route.casting) {
      // Cast devices cannot exceed 100 %.
      _currentVolume = clampedVolume.clamp(0.0, 1.0);
      await _castingService.delegateSetVolume(_currentVolume);
      await _reconcileSystemVolumeBoost(0.0);
      return;
    }
    // The active transport, not the PCM bit-perfect preference, protects both
    // DoP and native DSD. Never update the UI for an ignored/failed request.
    if (_isDirectUsbPath &&
        usbVolumeSafetyBlockedNotifier.value &&
        tier != VolumeTier.hardware) {
      return;
    }
    if (_usbDsdWireActive) {
      if (tier == VolumeTier.hardware) {
        _debugLog('[VolFlow] DSD HW path: uac2 setVolume($clampedVolume)');
        await _hardwareVolumeWriter.submit((
          volume: clampedVolume,
          route: route,
          sliderCurve: sliderCurve,
          keyChange: keyChange,
        ));
        if (!_isCurrentVolumeRoute(route)) return;
      } else if (Uac2PreferencesService.autoSwitchDsdForVolumeSync &&
          clampedVolume < 1.0 &&
          _usingRustBackend &&
          _rustAudioService.isInitialized) {
        await _switchDoPForVolumeTrack(clampedVolume);
      } else {
        _debugLog(
          '[VolFlow] DSD: no verified hardware volume — volume unchanged',
        );
      }
      await _reconcileSystemVolumeBoost(0.0);
      return;
    }

    volumeTierNotifier.value = tier;
    switch (tier) {
      case VolumeTier.hardware:
        _debugLog('[VolFlow] HW path: uac2 setVolume($clampedVolume)');
        await _hardwareVolumeWriter.submit((
          volume: clampedVolume,
          route: route,
          sliderCurve: sliderCurve,
          keyChange: keyChange,
        ));
        if (_isCurrentVolumeRoute(route)) {
          await _reconcileSystemVolumeBoost(0.0);
        }
        break;
      case VolumeTier.software:
        if (_usingRustBackend) {
          _debugLog('[VolFlow] SW path: engine setVolume($clampedVolume)');
          await _rustAudioService.setVolume(
            _isDucked
                ? attenuateSoftwareVolume(clampedVolume, _duckVolumeScale)
                : clampedVolume,
          );
        }
        _rememberSoftwareVolume(clampedVolume);
        // No native effect on the Rust path; ensure any stale boost is released.
        await _reconcileSystemVolumeBoost(0.0);
        break;
      case VolumeTier.system:
        final effective =
            math.min(clampedVolume, 1.0) * _replayGainState.linear;
        // ExoPlayer clamps at 1.0; the boost portion (>1.0, from extended
        // volume and/or ReplayGain) is applied via Android LoudnessEnhancer.
        await _setAndroidPlayerVolume(
          math.min(effective, 1.0) * (_isDucked ? _duckVolumeScale : 1.0),
        );
        _rememberSoftwareVolume(clampedVolume);
        await _reconcileSystemVolumeBoost(effective);
        break;
      case VolumeTier.unavailable:
        _debugLog(
          '[VolFlow] Volume unavailable (bit-perfect passthrough) — ignored',
        );
        await _reconcileSystemVolumeBoost(0.0);
        break;
    }
  }

  // ==================== Volume keys ====================

  int? get _dacVolumeKeyGeneration {
    final status = _uac2Service.currentDeviceStatus;
    final generation = status?.hardwareVolumeGeneration;
    if (_dacVolumeKeysDisposed ||
        _usbIdleSuspended ||
        generation == null ||
        generation == _detachedDacVolumeGeneration ||
        status?.directUsbRegistered != true ||
        status?.volumeControlWritable != true ||
        status?.volume?.isFinite != true ||
        _sessionManager.initializedMode != AudioEngineType.usbDacExperimental ||
        !shouldRouteVolumeKeysToDac(
          tier: _determineCurrentTier(),
          isDirectUsbPath: _isDirectUsbPath,
          isCasting: _castingService.isActive,
        )) {
      return null;
    }
    return generation;
  }

  bool get dacVolumeKeysActive => _dacVolumeKeyGeneration != null;

  ({int generation, int percent})? _dacVolumeKeysPublished;
  int? _detachedDacVolumeGeneration;
  ({double level, _VolumeRoute route})? _pendingDacVolumeKey;
  _DacVolumeKeyRemainder? _dacVolumeKeyRemainder;
  int _dacVolumeKeyRevision = 0;
  bool _dacVolumeKeysDisposed = false;
  VoidCallback? _removeUsbVolumeStatusListener;

  void _syncDacVolumeKeys({bool force = false}) {
    final generation = _dacVolumeKeyGeneration;
    final state = generation == null
        ? null
        : (
            generation: generation,
            percent:
                (_uac2Service.currentDeviceStatus!.volume!.clamp(0.0, 1.0) *
                        100)
                    .round(),
          );
    if (!force && state == _dacVolumeKeysPublished) return;
    final pending = _pendingDacVolumeKey;
    if (pending != null &&
        (generation != pending.route.hardwareGeneration ||
            !_isCurrentVolumeRoute(pending.route))) {
      _pendingDacVolumeKey = null;
      _dacVolumeKeyRevision++;
    }
    if (generation != _dacVolumeKeysPublished?.generation) {
      _dacVolumeKeyRemainder = null;
      volumeKeyFeedbackNotifier.value = null;
    }
    _dacVolumeKeysPublished = state;
    unawaited(
      _notificationService.updateDacVolume(
        generation: state?.generation,
        volumePercent: state?.percent,
      ),
    );
  }

  @visibleForTesting
  void syncDacVolumeKeysForTesting() => _syncDacVolumeKeys();

  /// One volume key press (or media-session volume step), [direction] +1 or -1.
  /// Presses that arrive while a USB write is in flight build on the pending
  /// target instead of the stale level, so a held key keeps its pace.
  Future<void> stepDacVolumeFromKey(
    int direction, {
    required int generation,
    bool showFeedback = true,
  }) async {
    if (direction == 0 || generation != _dacVolumeKeyGeneration) return;
    final route = _captureVolumeRoute();
    final pending = _pendingDacVolumeKey;
    final remainder = _dacVolumeKeyRemainder;
    final currentLevel = _uac2Service.currentDeviceStatus!.volume!;
    var base = currentLevel;
    if (pending != null && _isCurrentVolumeRoute(pending.route)) {
      base = pending.level;
    } else if (remainder != null &&
        remainder.verified == currentLevel &&
        remainder.volumeRevision == _usbHardwareVolumeRevision &&
        (remainder.requested - currentLevel) * direction > 0 &&
        !usbVolumeSafetyBlockedNotifier.value &&
        _isCurrentVolumeRoute(remainder.route)) {
      base = remainder.requested;
    }
    final target = stepDacVolume(base, direction);
    if (target == base) {
      if (pending == null && showFeedback) _showVolumeKeyFeedback(currentLevel);
      return;
    }
    await _driveDacVolumeTo(
      target,
      route,
      relative: true,
      showFeedback: showFeedback,
    );
  }

  /// The media session's volume panel asked for an absolute level.
  Future<void> setDacVolumeFromSession(
    double volume, {
    required int generation,
  }) async {
    if (!volume.isFinite || generation != _dacVolumeKeyGeneration) return;
    await _driveDacVolumeTo(
      volume.clamp(0.0, 1.0).toDouble(),
      _captureVolumeRoute(),
      relative: false,
      showFeedback: false,
    );
  }

  Future<void> _driveDacVolumeTo(
    double target,
    _VolumeRoute route, {
    required bool relative,
    required bool showFeedback,
  }) async {
    final revision = ++_dacVolumeKeyRevision;
    _pendingDacVolumeKey = (level: target, route: route);
    _dacVolumeKeyRemainder = null;
    try {
      // Use the same coalescer and safety gates as the slider, but keep the
      // claim captured by the key press, and use the DAC's full-range scale.
      await _setVolumeOnRoute(
        target,
        route,
        keyChange: (revision: revision, relative: relative),
      );
      if (showFeedback &&
          revision == _dacVolumeKeyRevision &&
          route.hardwareGeneration == _dacVolumeKeyGeneration &&
          _isCurrentVolumeRoute(route)) {
        _showVolumeKeyFeedback(_uac2Service.currentDeviceStatus!.volume!);
      }
    } catch (error) {
      _debugLog('[VolFlow] DAC volume key failed: $error');
    } finally {
      if (revision == _dacVolumeKeyRevision) _pendingDacVolumeKey = null;
    }
  }

  void _showVolumeKeyFeedback(double level) {
    if (!usbVolumeSafetyBlockedNotifier.value) {
      volumeKeyFeedbackNotifier.value = VolumeKeyFeedback(
        level.clamp(0.0, 1.0),
        muted: _uac2Service.currentDeviceStatus?.muted == true,
      );
    }
  }

  void _rememberSoftwareVolume(double volume) {
    _currentVolume = volume;
    final engine = currentEngineType;
    if (engine == AudioEngineType.usbDacExperimental) {
      _usbSoftwareVolumeUsed = true;
      final device = _uac2Service.currentDeviceStatus?.device;
      if (device != null) {
        unawaited(
          _preferencesService.setUsbVolumeForDevice(
            device,
            volume,
            authority: UsbVolumeAuthority.software,
          ),
        );
      } else {
        unawaited(_preferencesService.setUsbSoftwareVolume(volume));
      }
    } else if (engine == AudioEngineType.dapInternalHighRes) {
      unawaited(_preferencesService.setUsbSoftwareVolume(volume));
    }
  }

  // ==================== ReplayGain ====================

  ReplayGainAppliedState get replayGainState => _replayGainState;

  /// Compute the effective ReplayGain (dB) for [song] from the persisted
  /// settings. 0.0 when the mode is off or tags are missing.
  Future<double> _computeReplayGainDbFor(Song song) async {
    final mode = await _appPreferencesService.getReplayGainMode();
    if (mode == ReplayGainMode.off) return 0.0;
    final preampDb = await _appPreferencesService.getReplayGainPreampDb();
    final preventClipping = await _appPreferencesService
        .getReplayGainPreventClipping();
    return _effectiveReplayGainDb(
      computeReplayGainDbForSong(
        song,
        mode: mode,
        preampDb: preampDb,
        preventClipping: preventClipping,
      ),
    );
  }

  /// ReplayGain is optional processing. Bit Perfect and Volume only require
  /// source gain to stay at unity; saved preferences remain available to DSP.
  double _effectiveReplayGainDb(double gainDb) {
    final bypassed =
        _isBitPerfectModeEnabledFor(currentEngineType) ||
        _isVolumeOnlyModeEnabledFor(currentEngineType);
    return bypassed ? 0.0 : gainDb;
  }

  /// Recompute [_replayGainState] from persisted settings for [song]. When
  /// [pushSpawnDefault], also pushes the value as the spawn-time default to
  /// the Rust engine (must run before [play]/[queueNext] so the spawned
  /// source is stamped with this track's gain — the running source, if any,
  /// keeps its own gain).
  Future<void> _refreshReplayGainForSong(
    Song? song, {
    bool pushSpawnDefault = false,
  }) async {
    final mode = await _appPreferencesService.getReplayGainMode();
    if (mode == ReplayGainMode.off || song == null) {
      _replayGainState = ReplayGainAppliedState.neutral;
    } else {
      final preampDb = await _appPreferencesService.getReplayGainPreampDb();
      final preventClipping = await _appPreferencesService
          .getReplayGainPreventClipping();
      _replayGainState = ReplayGainAppliedState(
        mode: mode,
        gainDb: computeReplayGainDbForSong(
          song,
          mode: mode,
          preampDb: preampDb,
          preventClipping: preventClipping,
        ),
      );
    }
    if (pushSpawnDefault &&
        _usingRustBackend &&
        _rustAudioService.isInitialized) {
      try {
        await _rustAudioService.setReplayGainDefault(
          _effectiveReplayGainDb(_replayGainState.gainDb),
        );
      } catch (e) {
        _debugLog('[RG] default push to engine failed: $e');
      }
    }
  }

  /// Fold [_replayGainState] into the just_audio (system tier) volume and
  /// LoudnessEnhancer boost for [song].
  Future<void> _applyReplayGainForSystemTier(Song? song) async {
    await _waitForPhysicalOutputVolumeGuard();
    await _refreshReplayGainForSong(song);
    if (_determineCurrentTier() != VolumeTier.system) return;
    final player = _justAudioPlayer;
    if (player == null) return;
    final effective =
        math.min(_currentVolume.clamp(0.0, 1.0), 1.0) * _replayGainState.linear;
    try {
      await _setAndroidPlayerVolume(
        math.min(effective, 1.0) * (_isDucked ? _duckVolumeScale : 1.0),
      );
    } catch (e) {
      _debugLog('[RG] system-volume fold failed: $e');
    }
    await _reconcileSystemVolumeBoost(effective);
  }

  /// Re-apply ReplayGain to the current track after the user changes the
  /// settings (mode / pre-amp / clipping prevention).
  Future<void> applyReplayGainFromSettings() async {
    final song =
        currentSongNotifier.value ?? _playbackManager.latestState?.currentTrack;
    await _refreshReplayGainForSong(song);
    if (_usingRustBackend && _rustAudioService.isInitialized) {
      try {
        // Live update: the running source must change with the settings too.
        await _rustAudioService.setReplayGain(
          _effectiveReplayGainDb(_replayGainState.gainDb),
        );
      } catch (e) {
        _debugLog('[RG] live push to engine failed: $e');
      }
    }
    if (!_usingRustBackend && _determineCurrentTier() == VolumeTier.system) {
      await _applyReplayGainForSystemTier(song);
    }
  }

  /// Opt-in DSD-to-PCM conversion must renegotiate the USB transport as well
  /// as the decoder. Seeking alone can feed PCM into the old DoP endpoint.
  Future<void> _switchDoPForVolumeTrack(double volume) async {
    final path = _rustAudioService.currentPath;
    if (path == null || _switchingDsdForVolume) return;
    final previousMode = Uac2PreferencesService.dsdOutputModeSync;
    final wasPlaying = _rustAudioService.isPlaying;
    final progress = rust_audio.audioGetProgress();
    final posSecs = progress?.positionSecs ?? 0.0;
    _switchingDsdForVolume = true;
    try {
      _debugLog('[VolFlow] DSD → PCM opt-in conversion for volume=$volume');
      await _rustAudioService.stop();
      await Uac2PreferencesService().setDsdOutputMode(DsdOutputMode.forcePcm);
      rust_audio.audioSetDsdOutputMode(mode: 0);
      // Stage the replacement engine's gain before its first PCM callback,
      // avoiding an initial full-scale playback burst.
      await _rustAudioService.setVolume(volume);
      await _rustAudioService.play(path);
      if (!wasPlaying) await _rustAudioService.pause();
      await _rustAudioService.seek(
        Duration(milliseconds: (posSecs * 1000).round()),
      );
      await _refreshAudioOutputDiagnostics(reason: 'DSD volume PCM conversion');
      if (_currentUsbDsdMode != 'pcm') {
        throw StateError(
          'DSD volume conversion did not activate direct USB PCM',
        );
      }
      _rememberSoftwareVolume(volume);
      _debugLog('[VolFlow] DSD → PCM transport and decoder reconfigured');
    } catch (error) {
      // Fail stopped: never resume packed DSD through an uncertain format.
      await _rustAudioService.stop();
      await Uac2PreferencesService().setDsdOutputMode(previousMode);
      rust_audio.audioSetDsdOutputMode(
        mode: switch (previousMode) {
          DsdOutputMode.auto => 3,
          DsdOutputMode.forcePcm => 0,
          DsdOutputMode.forceDop => 1,
          DsdOutputMode.native => 2,
        },
      );
      await _rustAudioService.setVolume(1.0);
      _activeUsbDsdMode = null;
      _activeUsbDsdSongId = null;
      await _syncUac2PlaybackStatus(
        currentSongNotifier.value,
        isPlaying: false,
      );
      _debugLog('[VolFlow] DSD → PCM conversion refused: $error');
      rethrow;
    } finally {
      _switchingDsdForVolume = false;
    }
    await _syncUac2PlaybackStatus(
      currentSongNotifier.value,
      isPlaying: wasPlaying,
    );
    await _reconcileVolumeForTier(_determineCurrentTier());
    unawaited(_queueNextTrackForGapless());
  }

  Future<int> addToQueue(Song song) async {
    _carQueueIds.invalidate();
    final entry = _QueueEntry(id: _nextQueueEntryId++, song: song);
    _queuedEntries.add(entry);
    final index = _queuedEntries.length - 1;
    if (_playlist.isNotEmpty) {
      final insertIndex = (_currentIndex + 1 + _queuedEntries.length - 1).clamp(
        0,
        _playlist.length,
      );
      _playlist.insert(insertIndex, song);
      _playlistQueueEntryIds.insert(insertIndex, entry.id);

      if (!_usingRustBackend && _audioSourceSequence != null) {
        await _insertIntoAudioSequence(insertIndex, song);
      }
    }
    _notifyQueueChanged();
    _notifyUpNextChanged();
    if (!_playlist.isNotEmpty ||
        _usingRustBackend ||
        _audioSourceSequence == null) {
      _debounceQueueChanged();
    }
    return index;
  }

  Future<void> playFromQueueIndex(int index) async {
    _cancelUsbReconnect();
    if (index >= 0 && index < _queuedEntries.length) {
      final song = _queuedEntries[index].song;
      if (_needsExperimentalDsdConfirmation(song) &&
          !await _confirmExperimentalDsdPlayback(song)) {
        return;
      }
    }
    await _enqueuePlaybackRequest(() => _playFromQueueIndexInternal(index));
  }

  Future<void> _playFromQueueIndexInternal(
    int index, {
    bool propagateErrors = false,
  }) async {
    if (index < 0 || index >= _queuedEntries.length) return;
    final entry = _queuedEntries.removeAt(index);
    final playlistIndex = _findPlaylistIndexForQueueEntry(entry.id);
    if (playlistIndex != -1) {
      _playlistQueueEntryIds[playlistIndex] = null;
      _notifyQueueChanged();
      _setCurrentIndex(playlistIndex);
      await _playSongAtCurrentIndex(propagateErrors: propagateErrors);
      return;
    }

    _notifyQueueChanged();
    _notifyUpNextChanged();
    await _playInternal(entry.song, propagateErrors: propagateErrors);
  }

  Future<void> clearQueue() async {
    if (_queuedEntries.isEmpty) return;
    final queuedIds = _queuedEntries.map((entry) => entry.id).toSet();
    for (var i = _playlistQueueEntryIds.length - 1; i >= 0; i--) {
      final queueId = _playlistQueueEntryIds[i];
      if (queueId != null && queuedIds.contains(queueId)) {
        _playlist.removeAt(i);
        _playlistQueueEntryIds.removeAt(i);
        if (i < _currentIndex) {
          _setCurrentIndex(_currentIndex - 1);
        }
      }
    }
    _queuedEntries.clear();
    _notifyUpNextChanged();
    _debounceQueueChanged();
  }

  /// Clears everything after the current song: both manual queue entries
  /// and all upcoming playlist items.
  Future<void> clearAllUpcoming() async {
    // First clear manual queue entries
    _queuedEntries.clear();

    // Then remove everything after the current index from the playlist
    if (_playlist.isNotEmpty && _currentIndex >= 0) {
      final keepCount = (_currentIndex + 1).clamp(0, _playlist.length);
      if (keepCount < _playlist.length) {
        _playlist.removeRange(keepCount, _playlist.length);
        _playlistQueueEntryIds.removeRange(
          keepCount,
          _playlistQueueEntryIds.length,
        );
      }
    }

    _notifyQueueChanged();
    _notifyUpNextChanged();
    _debounceQueueChanged();
  }

  /// Removes a single song from the up-next list by its upNext-relative index.
  /// Index 0 is the first song after the currently playing song.
  Future<void> removeFromUpNext(int upNextIndex) async {
    final playlistIndex = _currentIndex + 1 + upNextIndex;
    if (playlistIndex < 0 || playlistIndex >= _playlist.length) return;

    // If this playlist slot belongs to a manual queue entry, remove that too
    final queueEntryId = _playlistQueueEntryIds[playlistIndex];
    if (queueEntryId != null) {
      _queuedEntries.removeWhere((entry) => entry.id == queueEntryId);
      _notifyQueueChanged();
    }

    _playlist.removeAt(playlistIndex);
    _playlistQueueEntryIds.removeAt(playlistIndex);
    _removeFromAudioSequence(playlistIndex);

    _notifyUpNextChanged();
    if (_usingRustBackend || _audioSourceSequence == null) {
      _debounceQueueChanged();
    }
  }

  Future<void> removeFromQueue(int index) async {
    if (index < 0 || index >= _queuedEntries.length) return;
    final entry = _queuedEntries[index];
    await _removeQueueEntryById(entry.id);
  }

  Future<void> moveQueueItem(int oldIndex, int newIndex) async {
    if (oldIndex < 0 ||
        oldIndex >= _queuedEntries.length ||
        newIndex < 0 ||
        newIndex >= _queuedEntries.length) {
      return;
    }
    if (oldIndex == newIndex) return;

    final entry = _queuedEntries.removeAt(oldIndex);
    _queuedEntries.insert(newIndex, entry);

    for (var i = _playlistQueueEntryIds.length - 1; i >= 0; i--) {
      if (_playlistQueueEntryIds[i] != null) {
        _playlist.removeAt(i);
        _playlistQueueEntryIds.removeAt(i);
      }
    }
    _insertQueuedEntriesAfterCurrent();
    _notifyUpNextChanged();
    _debounceQueueChanged();
  }

  Future<void> playFromUpNextIndex(int index) async {
    _cancelUsbReconnect();
    final playlistIndex = _currentIndex + 1 + index;
    if (playlistIndex >= 0 && playlistIndex < _playlist.length) {
      final song = _playlist[playlistIndex];
      if (_needsExperimentalDsdConfirmation(song) &&
          !await _confirmExperimentalDsdPlayback(song)) {
        return;
      }
    }
    await _enqueuePlaybackRequest(() => _playFromUpNextIndexInternal(index));
  }

  Future<void> _playFromUpNextIndexInternal(
    int index, {
    bool propagateErrors = false,
  }) async {
    final playlistIndex = _currentIndex + 1 + index;
    if (playlistIndex < 0 || playlistIndex >= _playlist.length) {
      return;
    }

    _setCurrentIndex(playlistIndex);
    await _playSongAtCurrentIndex(propagateErrors: propagateErrors);
  }

  Future<void> moveQueueItemToNext(int index) async {
    if (index <= 0 || index >= _queuedEntries.length) return;
    await moveQueueItem(index, 0);
  }

  Future<void> moveUpNextItem(int oldIndex, int newIndex) async {
    final upNextLength = _playlist.length - _currentIndex - 1;
    if (oldIndex < 0 ||
        oldIndex >= upNextLength ||
        newIndex < 0 ||
        newIndex >= upNextLength) {
      return;
    }
    if (oldIndex == newIndex) return;

    final playlistOldIndex = _currentIndex + 1 + oldIndex;
    var playlistNewIndex = _currentIndex + 1 + newIndex;
    if (playlistOldIndex < playlistNewIndex) playlistNewIndex -= 1;

    final song = _playlist.removeAt(playlistOldIndex);
    final entryId = _playlistQueueEntryIds.removeAt(playlistOldIndex);
    _playlist.insert(playlistNewIndex, song);
    _playlistQueueEntryIds.insert(playlistNewIndex, entryId);

    _notifyUpNextChanged();
    _debounceQueueChanged();
  }

  // ==================== Playback Speed ====================

  Future<void> setPlaybackSpeed(double speed) async {
    final clampedSpeed = speed.clamp(0.5, 2.0).toDouble();
    if (_usbIdleSuspended) {
      if (!isBitPerfectProcessingLocked) {
        playbackSpeedNotifier.value = clampedSpeed;
      }
      return;
    }
    if (isBitPerfectProcessingLocked) {
      _debugLog(
        '[Playback] Ignoring playback-speed change while Bit-perfect (USB DAC) is enabled',
      );
      if (_usingRustBackend) {
        await _rustAudioService.setPlaybackSpeed(1.0);
      } else {
        final player = _justAudioPlayer;
        if (player != null) {
          await player.setSpeed(1.0);
        }
      }
      return;
    }
    playbackSpeedNotifier.value = clampedSpeed;
    if (_usingRustBackend) {
      await _rustAudioService.setPlaybackSpeed(clampedSpeed);
    } else {
      final player = _justAudioPlayer;
      if (player != null) {
        await player.setSpeed(clampedSpeed);
      }
    }
  }

  Future<void> cyclePlaybackSpeed() async {
    const speeds = [0.75, 1.0, 1.25, 1.5, 1.75, 2.0];
    final currentIndex = speeds.indexOf(playbackSpeedNotifier.value);
    final nextIndex = (currentIndex + 1) % speeds.length;
    await setPlaybackSpeed(speeds[nextIndex]);
  }

  // ==================== Pitch Shift ====================

  Future<void> setPitchSemitones(double semitones) async {
    final clamped = semitones.clamp(-12.0, 12.0).toDouble();
    if (_usbIdleSuspended) {
      if (!isBitPerfectProcessingLocked) pitchSemitonesNotifier.value = clamped;
      return;
    }
    debugPrint(
      '[PITCH] setPitchSemitones($semitones) -> clamped=$clamped, '
      'usingRustBackend=$_usingRustBackend, '
      'bitPerfectLocked=$isBitPerfectProcessingLocked',
    );
    if (isBitPerfectProcessingLocked) {
      _debugLog(
        '[Playback] Ignoring pitch-shift change while Bit-perfect (USB DAC) is enabled',
      );
      if (_usingRustBackend) {
        await _rustAudioService.setPitchShiftSemitones(0.0);
      } else {
        final player = _justAudioPlayer;
        if (player != null) {
          await player.setPitch(1.0);
        }
      }
      return;
    }
    pitchSemitonesNotifier.value = clamped;
    if (_usingRustBackend) {
      await _rustAudioService.setPitchShiftSemitones(clamped);
    } else {
      final player = _justAudioPlayer;
      if (player != null) {
        // ponytail: just_audio setPitch takes a frequency ratio (1.0 = no shift).
        final ratio = math.pow(2, clamped / 12).toDouble();
        await player.setPitch(ratio);
      }
    }
  }

  // ==================== Sleep Timer ====================

  void setSleepTimer(Duration duration) {
    cancelSleepTimer();

    sleepTimerRemainingNotifier.value = duration;

    _sleepTimer = Timer(duration, () {
      unawaited(_stopPlayback());
      sleepTimerRemainingNotifier.value = null;
    });

    _sleepTimerCountdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = sleepTimerRemainingNotifier.value;
      if (remaining != null && remaining.inSeconds > 0) {
        sleepTimerRemainingNotifier.value =
            remaining - const Duration(seconds: 1);
      } else {
        timer.cancel();
      }
    });
  }

  void cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepTimerCountdown?.cancel();
    _sleepTimerCountdown = null;
    sleepTimerRemainingNotifier.value = null;
  }

  bool get isSleepTimerActive => sleepTimerRemainingNotifier.value != null;

  void _armAutoSyncGuard(Song song) {
    _autoSyncGuardSongId = song.id;
  }

  void _clearAutoSyncGuard() {
    _autoSyncGuardSongId = null;
  }

  void _checkPlaybackDesync(PlaybackState state) {
    final engineTrack = state.currentTrack;
    _engineCurrentTrack = engineTrack;

    final uiSong = currentSongNotifier.value;

    if (engineTrack == null) {
      _desyncDetectionTimer?.cancel();
      _desyncDetectionTimer = null;
      if (playbackDesyncedNotifier.value) {
        playbackDesyncedNotifier.value = false;
      }
      return;
    }

    if (uiSong != null && uiSong.id == engineTrack.id) {
      _desyncDetectionTimer?.cancel();
      _desyncDetectionTimer = null;
      if (playbackDesyncedNotifier.value) {
        playbackDesyncedNotifier.value = false;
      }
      return;
    }

    if (_desyncDetectionTimer != null) return;

    _desyncDetectionTimer = Timer(_desyncThreshold, () {
      if (_engineCurrentTrack != null &&
          currentSongNotifier.value?.id != _engineCurrentTrack!.id) {
        playbackDesyncedNotifier.value = true;
      }
    });
  }

  void syncNow() {
    _desyncDetectionTimer?.cancel();
    _desyncDetectionTimer = null;
    playbackDesyncedNotifier.value = false;

    final engineTrack = _engineCurrentTrack;
    if (engineTrack == null) return;

    currentSongNotifier.value = engineTrack;
    _syncCurrentIndexToTrack(engineTrack);
    _syncUac2PlaybackStatus(engineTrack, isPlaying: isPlayingNotifier.value);
    _updateNotificationState();
  }

  void _ensurePositionSaveTimer() {
    if (_positionSaveTimer?.isActive ?? false) return;
    _positionSaveTimer?.cancel();
    // Cover a resume that starts inside the prefetch window without waiting
    // for the first checkpoint tick.
    _maybePrefetchNextNetworkSong();
    _positionSaveTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      // The state listener normally stops this, but a pause that lands while
      // playback is being started can precede the timer. Do not checkpoint a
      // paused session even then.
      if (!isPlayingNotifier.value) {
        _stopPositionSaveTimer();
        return;
      }
      _savePosition();
      _maybePrefetchNextNetworkSong();
    });
  }

  void _stopPositionSaveTimer() {
    final timer = _positionSaveTimer;
    if (timer == null) return;
    timer.cancel();
    _positionSaveTimer = null;
  }

  /// Keeps checkpoints aligned with the engine, including pauses that bypass
  /// [_pauseInternal] (volume safety, physical-output guard, direct USB).
  void _syncPositionSaveTimerWithPlayback({
    required bool isPlaying,
    required bool wasPlaying,
  }) {
    if (isPlaying) {
      _ensurePositionSaveTimer();
      return;
    }

    final wasRunning = _positionSaveTimer != null;
    _stopPositionSaveTimer();
    if (wasRunning && wasPlaying) {
      unawaited(_savePosition());
    }
  }

  @visibleForTesting
  void setPlaybackContextForTesting(List<Song> songs, {int currentIndex = 0}) {
    _replacePlaybackContext(songs);
    _setCurrentIndex(currentIndex);
  }

  @visibleForTesting
  void setCurrentIndexForTesting(int index) => _setCurrentIndex(index);

  @visibleForTesting
  bool get isPositionSaveTimerRunning => _positionSaveTimer?.isActive ?? false;

  @visibleForTesting
  bool get isUsbIdleReleaseTimerArmed =>
      _usbIdleReleaseTimer?.isActive ?? false;

  @visibleForTesting
  bool get isUsbEngineIdleReleased => _usbIdleReleased;

  @visibleForTesting
  void attachRustEngineForTesting(RustAudioEngine engine) =>
      _rustEngine = engine;

  @visibleForTesting
  void watchUsbDacDisconnectsForTesting() => _initUsbDacDisconnectHandling();

  @visibleForTesting
  Future<void> stopPlaybackForTesting() => _stopPlaybackInternal();

  @visibleForTesting
  Future<void> detachEngineForTesting() => _handleEngineSwitch(
    from: currentEngineType,
    to: AudioEngineType.normalAndroid,
    initializeNewEngine: false,
    reason: 'test',
  );

  @visibleForTesting
  void startPositionSaveTimerForTesting() => _ensurePositionSaveTimer();

  @visibleForTesting
  void stopPositionSaveTimerForTesting() => _stopPositionSaveTimer();

  @visibleForTesting
  void syncPositionSaveTimerForTesting({
    required bool isPlaying,
    required bool wasPlaying,
  }) => _syncPositionSaveTimerWithPlayback(
    isPlaying: isPlaying,
    wasPlaying: wasPlaying,
  );

  /// Last song id handed to [RemoteSourceService.prefetch]. Reset whenever the
  /// current track changes so a replayed song re-prefetches its successor.
  String? _prefetchedNextSongId;

  /// P1.7: when the current network-sourced track is within 10s of its end,
  /// start downloading the linear-next song so gapless/crossfade handoff reads
  /// a local path. Cache hits make repeated calls no-ops (and the marker is
  /// reset on track change, which also covers wrap-around).
  void _maybePrefetchNextNetworkSong() {
    final current = currentSongNotifier.value;
    if (current == null || !current.isNetworkSource) return;
    if (_playlist.isEmpty || _currentIndex < 0) return;

    final duration = durationNotifier.value;
    if (duration <= Duration.zero) return;
    if (positionNotifier.value < duration - const Duration(seconds: 10)) {
      return;
    }

    if (_currentIndex >= _playlist.length - 1 &&
        loopModeNotifier.value != LoopMode.all) {
      return;
    }
    final nextIndex = _currentIndex >= _playlist.length - 1
        ? 0
        : _currentIndex + 1;
    final next = _playlist[nextIndex];
    if (!next.isNetworkSource) return;
    if (next.id == _prefetchedNextSongId) return;

    _prefetchedNextSongId = next.id;
    unawaited(RemoteSourceService.instance.prefetch(next));
  }

  void _startHwVolumeHealthTimer() {
    // Route snapshots can arrive faster than the interval. Reconciliation must
    // not continually postpone the next hardware readback.
    if (_hwVolumeHealthTimer?.isActive ?? false) return;
    if (_usbIdleSuspended) return;
    _hwVolumeHealthTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _checkHwVolumeHealth(),
    );
  }

  void _stopHwVolumeHealthTimer() {
    _hwVolumeHealthTimer?.cancel();
    _hwVolumeHealthTimer = null;
  }

  Future<void> _checkHwVolumeHealth() async {
    if (_usbIdleSuspended || volumeTierNotifier.value != VolumeTier.hardware)
      return;
    final device = _uac2Service.currentDeviceStatus?.device;
    final generation = _usbDacVolumeRestore.connectionGeneration;
    final revision = _usbHardwareVolumeRevision;
    final healthy = await _uac2Service.verifyHardwareVolumeHealth();
    if (_usbIdleSuspended ||
        generation != _usbDacVolumeRestore.connectionGeneration ||
        revision != _usbHardwareVolumeRevision ||
        !_sameUsbVolumeDevice(
          device,
          _uac2Service.currentDeviceStatus?.device,
        )) {
      return;
    }
    if (healthy == false) {
      _debugLog(
        '[VolFlow] HW volume readback failed — reevaluating volume authority',
      );
      await _onHwVolumeResult(false);
    }
  }

  void _publishRestoredPlaybackState(Song song, {required Duration position}) {
    if (currentSongNotifier.value != song) {
      currentSongNotifier.value = song;
    }
    if (isPlayingNotifier.value) {
      isPlayingNotifier.value = false;
    }
    if (positionNotifier.value != position) {
      positionNotifier.value = position;
    }
    if (bufferedPositionNotifier.value != Duration.zero) {
      bufferedPositionNotifier.value = Duration.zero;
    }
    if (durationNotifier.value != song.duration) {
      durationNotifier.value = song.duration;
    }
  }

  void dispose() {
    _appRouterService.blocksPlayback.removeListener(
      _onAppRouterOwnershipChanged,
    );
    _playbackDiagnosticsDebounceTimer?.cancel();
    _playbackDiagnosticsDebounceTimer = null;
    _queueDebounceTimer?.cancel();
    _stopPositionSaveTimer();
    _stopHwVolumeHealthTimer();
    _cancelUsbIdleReleaseTimer();
    unawaited(_audioFocusSubscription?.cancel());
    unawaited(_bluetoothDeviceEventSubscription?.cancel());
    unawaited(_usbDacDetachSubscription?.cancel());
    unawaited(_usbDacAttachSubscription?.cancel());
    cancelSleepTimer();
    _releaseNetworkPathLeases();
    _notificationService.hideNotification();
    _floatingPlayerService.hide();
    if (_usingRustBackend && !_usbIdleReleased) {
      if (Uac2PreferencesService.isKillIsochronousUsbOnQuitSync) {
        unawaited(_rustAudioService.stop());
      }
    }

    final player = _justAudioPlayer;
    if (player != null) {
      unawaited(player.dispose());
      _justAudioPlayer = null;
    }
    _playbackStateSubscription?.cancel();
    unawaited(_playbackManager.dispose());
    selectedPlaybackModeNotifier.removeListener(
      _updateBitPerfectProcessingLocked,
    );
    selectedPlaybackModeNotifier.removeListener(_syncUsbIdleReleaseTimer);
    audioOutputDiagnosticsNotifier.removeListener(_syncUsbIdleReleaseTimer);
    initializedPlaybackModeNotifier.removeListener(
      _updateBitPerfectProcessingLocked,
    );
    _uac2Service.bitPerfectEnabledNotifier.removeListener(
      _onBitPerfectPreferenceNotifierChanged,
    );
    _uac2Service.dapBitPerfectEnabledNotifier.removeListener(
      _onBitPerfectPreferenceNotifierChanged,
    );
    _uac2Service.volumeOnlyEnabledNotifier.removeListener(
      _onBitPerfectPreferenceNotifierChanged,
    );
    _uac2Service.bitPerfectEnabledNotifier.removeListener(
      _updateBitPerfectProcessingLocked,
    );
    _uac2Service.dapBitPerfectEnabledNotifier.removeListener(
      _updateBitPerfectProcessingLocked,
    );
    _uac2Service.volumeOnlyEnabledNotifier.removeListener(
      _updateBitPerfectProcessingLocked,
    );
    Uac2PreferencesService.tuning432HzNotifier.removeListener(
      _on432HzTuningChanged,
    );
    if (_bitPerfectLockedListener != null) {
      bitPerfectProcessingLockedNotifier.removeListener(
        _bitPerfectLockedListener!,
      );
    }
    _castingService.isActiveNotifier.removeListener(_syncUsbIdleReleaseTimer);
    _castingService.isActiveNotifier.removeListener(_syncDacVolumeKeys);
    _castingService.remoteVolumeNotifier.removeListener(_onRemoteVolumeChanged);
    _sessionManager.initializedModeNotifier.removeListener(_syncDacVolumeKeys);
    _removeUsbVolumeStatusListener?.call();
    _removeUsbVolumeStatusListener = null;
    _dacVolumeKeysDisposed = true;
    _syncDacVolumeKeys();
    volumeKeyFeedbackNotifier.dispose();
    _sessionManager.dispose();
    audioOutputDiagnosticsNotifier.dispose();
    volumeTierNotifier.dispose();
    usbVolumeSafetyBlockedNotifier.dispose();
    volumeSafetyNoticeNotifier.dispose();
    currentVolumeNotifier.dispose();
    bitPerfectProcessingLockedNotifier.dispose();

    currentSongNotifier.dispose();
    isPlayingNotifier.dispose();
    trackCompletionNotifier.dispose();
    trackRestartNotifier.dispose();
    positionNotifier.dispose();
    durationNotifier.dispose();
    bufferedPositionNotifier.dispose();
    isNetworkLoadingNotifier.dispose();
    playbackSpeedNotifier.dispose();
    pitchSemitonesNotifier.dispose();
    sleepTimerRemainingNotifier.dispose();

    for (final stagedPath in _stagedPlaybackPathCache.values) {
      unawaited(_deleteTemporaryPlaybackFile(stagedPath));
    }
    // Converted WAVs in _convertedPlaybackPathCache all live in the persistent
    // wav_cache (manifest-tracked) since 0.21.0; deleting them here silently
    // defeated persistence. Size is bounded by enforceCacheCap instead.
  }

  Future<T> _runWithSuppressedSequenceStateUpdates<T>(
    Future<T> Function() action,
  ) async {
    final previousValue = _suppressSequenceStateUpdates;
    _suppressSequenceStateUpdates = true;
    try {
      return await action();
    } finally {
      _suppressSequenceStateUpdates = previousValue;
    }
  }

  Future<void> _deleteTemporaryPlaybackFile(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      _debugLog('Failed to delete temporary playback file: $e');
    }
  }

  // ─── Playback Context ──────────────────────────────────────────────

  void setPlaybackContext(PlaybackContext context) {
    _playbackContext = context;
    playbackContextNotifier.value = context;
    if (context.sourceId != null &&
        context.source != PlaybackSource.unknown &&
        context.source != PlaybackSource.allSongs) {
      _playedCategoryIds.add(context.sourceId!);
    }
  }

  // ─── Advance List ──────────────────────────────────────────────────

  void setAdvanceListOrder(AdvanceListOrder order) {
    _advanceListOrder = order;
    unawaited(_appPreferencesService.setAdvanceListOrder(order.index));
  }

  void setWrapAroundQueue(bool value) {
    wrapAroundQueueNotifier.value = value;
    unawaited(_appPreferencesService.setWrapAroundQueue(value));
  }

  void setAutoplayOnQueueEnd(bool value) {
    autoplayOnQueueEndNotifier.value = value;
    unawaited(_appPreferencesService.setAutoplayOnQueueEnd(value));
  }

  // ponytail: at a genuine queue end (loop off, no advance/shuffle left),
  // autoplay a random library track instead of stopping. Mirrors the
  // "autoplay" behaviour of mainstream players. Falls back to pause+rewind
  // when disabled, the library is empty, or the only song is the current one.
  Future<void> _handleQueueEnd() async {
    if (autoplayOnQueueEndNotifier.value) {
      try {
        final allSongs = await _songRepository.getAllSongs();
        final currentId = currentSongNotifier.value?.id;
        final candidates = allSongs.where((s) => s.id != currentId).toList();
        if (candidates.isNotEmpty) {
          final rng = math.Random();
          await _playInternal(
            candidates[rng.nextInt(candidates.length)],
            playlist: allSongs,
          );
          return;
        }
      } catch (e) {
        _debugLog('_handleQueueEnd autoplay error: $e');
      }
    }
    await _pauseInternal();
    await _seekInternal(Duration.zero);
    await _savePosition(position: Duration.zero);
  }

  Future<void> _advanceForMode(LoopMode mode) async {
    final song = currentSongNotifier.value;
    if (song == null) {
      await _handleQueueEnd();
      return;
    }

    try {
      final List<Song>? nextSongs;
      switch (mode) {
        case LoopMode.advanceAlbum:
          nextSongs = await _getNextAlbumSongs(song.album);
        case LoopMode.advanceArtist:
          nextSongs = await _getNextArtistSongs(song.artist);
        case LoopMode.advanceFolder:
          nextSongs = await _getNextFolderSongs(song.folderUri);
        case LoopMode.advancePlaylist:
          nextSongs = await _getNextPlaylistSongs(_playbackContext.sourceId);
        default:
          nextSongs = null;
      }

      if (nextSongs == null || nextSongs.isEmpty) {
        _debugLog('_advanceForMode($mode): no next category found');
        await _handleQueueEnd();
        return;
      }
      await _playInternal(nextSongs.first, playlist: nextSongs);
    } catch (e) {
      _debugLog('_advanceForMode($mode): error: $e');
      await _handleQueueEnd();
    }
  }

  Future<List<Song>?> _getNextAlbumSongs(String? currentAlbum) async {
    if (currentAlbum == null) return null;
    final groups = await _songRepository.getAlbumGroups();
    if (groups.isEmpty) return null;
    final sorted = _sortCategories(groups.map((g) => g.albumName).toList());
    final nextName = _pickNext(sorted, currentAlbum);
    if (nextName == null) return null;
    final nextGroup = groups.firstWhere((g) => g.albumName == nextName);
    setPlaybackContext(
      PlaybackContext(
        source: PlaybackSource.album,
        sourceId: nextName,
        sourceName: nextName,
      ),
    );
    return nextGroup.songs;
  }

  Future<List<Song>?> _getNextArtistSongs(String? currentArtist) async {
    if (currentArtist == null) return null;
    final artistMap = await _songRepository.getSongsByArtist();
    if (artistMap.isEmpty) return null;
    final sorted = _sortCategories(artistMap.keys.toList());
    final nextName = _pickNext(sorted, currentArtist);
    if (nextName == null) return null;
    setPlaybackContext(
      PlaybackContext(
        source: PlaybackSource.artist,
        sourceId: nextName,
        sourceName: nextName,
      ),
    );
    return artistMap[nextName];
  }

  Future<List<Song>?> _getNextFolderSongs(String? currentUri) async {
    if (currentUri == null) return null;
    final uris = await _songRepository.getUniqueFolderUris();
    if (uris.isEmpty) return null;
    final sorted = _sortCategories(uris);
    final nextUri = _pickNext(sorted, currentUri);
    if (nextUri == null) return null;
    final songs = await _songRepository.getSongsByFolder(nextUri);
    if (songs.isEmpty) return null;
    final folderName =
        Uri.tryParse(nextUri)?.pathSegments.lastOrNull ?? nextUri;
    setPlaybackContext(
      PlaybackContext(
        source: PlaybackSource.folder,
        sourceId: nextUri,
        sourceName: folderName,
      ),
    );
    return songs;
  }

  Future<List<Song>?> _getNextPlaylistSongs(String? currentId) async {
    if (currentId == null) return null;
    final playlists = await _playlistService.getPlaylists();
    if (playlists.isEmpty) return null;
    final sorted = _sortCategories(playlists.map((p) => p.id).toList());
    final nextId = _pickNext(sorted, currentId);
    if (nextId == null) return null;
    final playlist = playlists.firstWhere((p) => p.id == nextId);
    final allSongs = await _songRepository.getAllSongs();
    final songIdSet = playlist.songIds.toSet();
    final songs = allSongs.where((s) => songIdSet.contains(s.id)).toList();
    if (songs.isEmpty) return null;
    setPlaybackContext(
      PlaybackContext(
        source: PlaybackSource.playlist,
        sourceId: nextId,
        sourceName: playlist.name,
      ),
    );
    return songs;
  }

  List<String> _sortCategories(List<String> items) {
    switch (_advanceListOrder) {
      case AdvanceListOrder.alphabetical:
        return List.of(items)
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      case AdvanceListOrder.dateAdded:
        return items;
      case AdvanceListOrder.random:
        return List.of(items)..shuffle(math.Random());
    }
  }

  String? _pickNext(List<String> sorted, String current) {
    if (sorted.isEmpty) return null;
    final idx = sorted.indexOf(current);
    if (idx == -1) return sorted.first;
    if (idx >= sorted.length - 1) return null;
    return sorted[idx + 1];
  }

  Future<void> _advanceToRandomCategory() async {
    final ctx = _playbackContext;
    if (ctx.source == PlaybackSource.unknown ||
        ctx.source == PlaybackSource.allSongs) {
      await _handleQueueEnd();
      return;
    }

    try {
      final allIds = await _getAllCategoryIds(ctx.source);
      var available = allIds
          .where((id) => !_playedCategoryIds.contains(id))
          .toList();

      if (available.isEmpty) {
        if (loopModeNotifier.value == LoopMode.all) {
          _playedCategoryIds.clear();
          if (ctx.sourceId != null) _playedCategoryIds.add(ctx.sourceId!);
          available = allIds
              .where((id) => !_playedCategoryIds.contains(id))
              .toList();
        }
        if (available.isEmpty) {
          await _handleQueueEnd();
          return;
        }
      }

      final rng = math.Random();
      final nextId = available[rng.nextInt(available.length)];
      final songs = await _getCategorySongsById(ctx.source, nextId);
      if (songs == null || songs.isEmpty) {
        await _handleQueueEnd();
        return;
      }

      final shouldShuffle =
          shuffleModeNotifier.value == ShuffleMode.songsAndCategories;
      final ordered = shouldShuffle
          ? (List<Song>.of(songs)..shuffle(rng))
          : songs;
      await _playInternal(ordered.first, playlist: ordered);
    } catch (e) {
      _debugLog('_advanceToRandomCategory error: $e');
      await _handleQueueEnd();
    }
  }

  Future<List<String>> _getAllCategoryIds(PlaybackSource source) async {
    switch (source) {
      case PlaybackSource.album:
        final groups = await _songRepository.getAlbumGroups();
        return groups.map((g) => g.albumName).toList();
      case PlaybackSource.artist:
        final artistMap = await _songRepository.getSongsByArtist();
        return artistMap.keys.toList();
      case PlaybackSource.folder:
        return _songRepository.getUniqueFolderUris();
      case PlaybackSource.playlist:
        final playlists = await _playlistService.getPlaylists();
        return playlists.map((p) => p.id).toList();
      case PlaybackSource.allSongs:
      case PlaybackSource.network:
      case PlaybackSource.unknown:
        return [];
    }
  }

  Future<List<Song>?> _getCategorySongsById(
    PlaybackSource source,
    String id,
  ) async {
    switch (source) {
      case PlaybackSource.album:
        final groups = await _songRepository.getAlbumGroups();
        final group = groups.where((g) => g.albumName == id).firstOrNull;
        if (group == null) return null;
        setPlaybackContext(
          PlaybackContext(
            source: PlaybackSource.album,
            sourceId: id,
            sourceName: id,
          ),
        );
        return group.songs;
      case PlaybackSource.artist:
        final artistMap = await _songRepository.getSongsByArtist();
        final songs = artistMap[id];
        if (songs == null) return null;
        setPlaybackContext(
          PlaybackContext(
            source: PlaybackSource.artist,
            sourceId: id,
            sourceName: id,
          ),
        );
        return songs;
      case PlaybackSource.folder:
        final songs = await _songRepository.getSongsByFolder(id);
        if (songs.isEmpty) return null;
        final folderName = Uri.tryParse(id)?.pathSegments.lastOrNull ?? id;
        setPlaybackContext(
          PlaybackContext(
            source: PlaybackSource.folder,
            sourceId: id,
            sourceName: folderName,
          ),
        );
        return songs;
      case PlaybackSource.playlist:
        final playlist = await _playlistService.getPlaylist(id);
        if (playlist == null) return null;
        final allSongs = await _songRepository.getAllSongs();
        final songIdSet = playlist.songIds.toSet();
        final songs = allSongs.where((s) => songIdSet.contains(s.id)).toList();
        if (songs.isEmpty) return null;
        setPlaybackContext(
          PlaybackContext(
            source: PlaybackSource.playlist,
            sourceId: id,
            sourceName: playlist.name,
          ),
        );
        return songs;
      case PlaybackSource.allSongs:
      case PlaybackSource.network:
      case PlaybackSource.unknown:
        return null;
    }
  }

  // ─── A-B Repeat ────────────────────────────────────────────────────

  void setAbRepeatA() {
    abRepeatANotifier.value = positionNotifier.value;
  }

  void setAbRepeatB() {
    final b = positionNotifier.value;
    final a = abRepeatANotifier.value;
    if (a == null || b <= a) return;
    abRepeatBNotifier.value = b;
  }

  void clearAbRepeat() {
    abRepeatANotifier.value = null;
    abRepeatBNotifier.value = null;
  }

  bool get isAbRepeatActive =>
      abRepeatANotifier.value != null && abRepeatBNotifier.value != null;

  void checkAbRepeatBoundary(Duration position) {
    final a = abRepeatANotifier.value;
    final b = abRepeatBNotifier.value;
    if (a == null || b == null) return;
    if (position >= b) {
      seek(a);
    }
  }
}

typedef _UsbReconnectAttempt = ({
  Uac2DeviceInfo device,
  bool Function() isCurrent,
});

class _UsbIdlePause {
  const _UsbIdlePause(this.song, this.engine, this.device, this.connection);

  final Song song;
  final RustAudioEngine engine;
  final Uac2DeviceInfo device;
  final int connection;
}

class _UsbReconnectIntent {
  const _UsbReconnectIntent({
    required this.songId,
    required this.device,
    required this.position,
  });

  final String songId;
  final Uac2DeviceInfo device;
  final Duration position;
}

class _UsbVolumeSafetyStateChanged extends UsbDacVolumeRestoreError {
  _UsbVolumeSafetyStateChanged() : super('DAC volume safety state changed');
}

class _QueueEntry {
  final int id;
  final Song song;

  const _QueueEntry({required this.id, required this.song});
}

class _MutableValueNotifier<T> extends ValueNotifier<T> {
  _MutableValueNotifier(super.value) : _currentValue = value;

  T _currentValue;

  @override
  T get value => _currentValue;

  @override
  set value(T newValue) {
    if (identical(_currentValue, newValue)) {
      return;
    }
    _currentValue = newValue;
    notifyListeners();
  }
}

class _ShuffleBoolNotifier extends ValueNotifier<bool> {
  _ShuffleBoolNotifier(this._source) : super(_source.value.isActive) {
    _source.addListener(_sync);
  }

  final ValueNotifier<ShuffleMode> _source;

  void _sync() {
    final active = _source.value.isActive;
    if (value != active) {
      value = active;
    }
  }

  @override
  set value(bool newValue) {
    super.value = newValue;
    if (newValue && !_source.value.isActive) {
      _source.value = ShuffleMode.songs;
    } else if (!newValue && _source.value.isActive) {
      _source.value = ShuffleMode.off;
    }
  }

  @override
  void dispose() {
    _source.removeListener(_sync);
    super.dispose();
  }
}
