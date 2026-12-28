import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flick/src/rust/frb_generated.dart';
import 'package:flick/app/app.dart';
import 'package:flick/data/database.dart';
import 'package:flick/services/album_color_mode_preference_service.dart';
import 'package:flick/services/artist_name_parser.dart';
import 'package:flick/services/artist_separation_preferences_service.dart';
import 'package:flick/services/car/car_bridge.dart';
import 'package:flick/services/app_preferences_service.dart';
import 'package:flick/services/display_mode_service.dart';
import 'package:flick/services/external_playback_service.dart';
import 'package:flick/services/permission_service.dart';
import 'package:flick/services/offline_download_manager.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/services/playback_cache_maintenance.dart';
import 'package:flick/services/process_exit_diagnostics_service.dart';
import 'package:flick/services/sources/network_credential_migration.dart';
import 'package:flick/services/sources/tidal_removal_migration.dart';
import 'package:flick/services/network_sync/network_sync_scheduler.dart';
import 'package:flick/services/tv_listening_service.dart';
import 'package:flick/services/uac2_preferences_service.dart';
import 'package:flick/services/uac2_service.dart';
import 'package:flick/core/utils/app_log.dart';
import 'package:flick/core/utils/dev_log.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/core/utils/frame_timings_monitor.dart';
import 'package:flick/src/rust/api/logging.dart';

final Completer<void> _coreReady = Completer<void>();
ProviderContainer? _activeContainer;
bool _installFreshnessCaptured = false;
Future<void>? _rustInitFuture;
bool _uiStarted = false;
bool _uiStartRequested = false;
Future<void>? _uiStartFuture;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final container = ProviderContainer();
  _activeContainer = container;
  final launchMode = await NetworkSyncScheduler.instance.consumeLaunchMode();
  NetworkSyncScheduler.instance.registerMethodCallHandlers(
    onStartScheduledSync: _startScheduledSync,
    onInterruptScheduledSync: _interruptScheduledSync,
    onAttachUi: _requestUiAttach,
  );

  if (launchMode == 'background') {
    await _runHeadless(container);
  } else {
    await _runUi(container);
  }
}

Future<void> _runHeadless(ProviderContainer container) async {
  await _ensureCoreStorage();
  if (_uiStartRequested) {
    await _startUi(container);
  }
}

/// Minimal startup needed before a scheduled sync can touch Isar/credentials.
/// Deliberately avoids UI, audio/Rust playback, TV, Car, permissions and
/// offline-download startup side effects.
Future<void> _ensureCoreStorage() async {
  await _ensureInstallFreshness();
  // Resolve and persist the USB permission prompt default before any other
  // preference writes, so existing installs keep the previous behavior.
  await Uac2PreferencesService().initializeUsbPermissionPromptTimingCache();
  await _ensureRustInitialized();
  await Database.init();
  // Move legacy plaintext network secrets into Keystore-backed storage before
  // any network work can read them.
  await NetworkCredentialMigration.run();
  if (!_coreReady.isCompleted) _coreReady.complete();
}

Future<void> _ensureRustInitialized() {
  return _rustInitFuture ??= RustLib.init();
}

Future<void> _ensureInstallFreshness() async {
  if (_installFreshnessCaptured) return;
  _installFreshnessCaptured = true;
  // Snapshot install freshness before anything can write to the preference
  // store: new installations start on the adaptive refresh-rate default.
  await AppPreferencesService.captureInstallFreshness();
}

Future<void> _startScheduledSync(int? runId) async {
  if (!_coreReady.isCompleted) await _coreReady.future;
  final container = _activeContainer;
  if (container == null) {
    await NetworkSyncScheduler.instance.notifyJobFinished(runId: runId);
    return;
  }
  try {
    await NetworkSyncScheduler.instance.runDueScheduledSync(
      container: container,
      runId: runId,
    );
  } catch (e) {
    devLog('Scheduled network sync failed to start: $e');
    await NetworkSyncScheduler.instance.notifyJobFinished(runId: runId);
  }
}

Future<void> _interruptScheduledSync() async {
  final container = _activeContainer;
  if (container == null) return;
  await NetworkSyncScheduler.instance.interruptForSystem(container: container);
}

void _requestUiAttach() {
  _uiStartRequested = true;
  unawaited(() async {
    if (!_coreReady.isCompleted) await _coreReady.future;
    final container = _activeContainer;
    if (container == null || _uiStarted) return;
    await _startUi(container);
  }());
}

Future<void> _startUi(ProviderContainer container) async {
  if (_uiStarted) return;
  final pending = _uiStartFuture;
  if (pending != null) return pending;
  final future = _runUi(container);
  _uiStartFuture = future;
  try {
    await future;
  } finally {
    _uiStartFuture = null;
  }
}

Future<void> _runUi(ProviderContainer container) async {
  // Query through the engine, including when Android Auto starts it headlessly.
  final tvListeningReady = TvListeningService.instance.initialize();

  await _ensureInstallFreshness();
  // Runs after the freshness snapshot so the migration's writes cannot make an
  // existing install look new.
  await AlbumColorModePreferenceService().migrateToVibrantDefault();

  // Configure artist grouping before the first database read so library
  // queries use the same separators the settings screen will show. This is a
  // preference read only; no audio files are touched.
  ArtistNameParser.configure(await ArtistSeparationPreferencesService().load());

  await AppLog.instance.initializePersistence();
  await Uac2PreferencesService().initializeDeveloperModeCache();
  await Uac2PreferencesService().initializeUsbPermissionPromptTimingCache();
  // Follows developer mode and installs the frame-timing callback only while
  // it is enabled, so normal use pays no per-frame collection cost.
  FrameTimingsMonitor.instance.start();

  // Resolve the UI language before anything can produce a user-visible string.
  // The global `l10n` accessor is a plain global (see lib/l10n/l10n.dart), so
  // service-layer strings need it pointed at the right locale from the start.
  await LocaleController.instance.load();
  LocaleController.instance.bindLocale(
    LocaleController.instance.effectiveLocale,
  );

  FlutterError.onError = (details) {
    AppLog.instance.add(
      '${details.exception}\n${details.stack}',
      source: LogSource.crash,
    );
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    AppLog.instance.add('$error\n$stack', source: LogSource.platform);
    return true;
  };

  await _ensureRustInitialized();
  _subscribeRustLogs();
  unawaited(ProcessExitDiagnosticsService().reportPreviousExits());

  await Database.init();
  // Offline downloads resume from persisted Isar jobs; this also loads saved
  // cache/storage/network preferences before any playback or sync work.
  unawaited(OfflineDownloadManager.instance.initialize());
  // Move legacy plaintext network secrets into Keystore-backed storage before
  // any startup network work reads them. A server's migration failure leaves
  // that row unchanged and does not prevent local playback.
  await NetworkCredentialMigration.run();
  if (!_coreReady.isCompleted) _coreReady.complete();
  // Remove rows left by the discontinued TIDAL integration.
  await TidalRemovalMigration.run();

  await tvListeningReady;
  if (!Uac2PreferencesService.isDeveloperModeEnabledSync &&
      TvListeningService.instance.blocksLocalPlayback) {
    try {
      await TvListeningService.instance.stop();
    } catch (e) {
      devLog('Failed to stop hidden TV Listening receiver: $e');
    }
  }
  final externalPlaybackHandled = await ExternalPlaybackService().initialize();
  if (!externalPlaybackHandled) {
    await _restoreLastPlayedSong();
  }
  // A car can start this engine with no activity. Its resume and queue
  // commands must see the restored playback context.
  CarBridge.instance.init();

  if (_uiStarted) return;
  _uiStarted = true;
  runZonedGuarded(
    () {
      runApp(
        UncontrolledProviderScope(
          container: container,
          child: const FlickPlayerApp(),
        ),
      );

      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_bootstrapAppAfterFirstFrame());
      });
    },
    (error, stack) {
      AppLog.instance.add('$error\n$stack', source: LogSource.zone);
    },
  );
}

void _subscribeRustLogs() {
  registerLogSink().listen(
    (msg) => AppLog.instance.add(msg, source: LogSource.rust),
    onError: (Object e) => AppLog.instance.add(
      'rust log stream error: $e',
      source: LogSource.rust,
    ),
  );
}

Future<void> _bootstrapAppAfterFirstFrame() async {
  unawaited(DisplayModeService().initialize());
  unawaited(NetworkSyncScheduler.instance.notifySchedulesChanged());
  unawaited(
    _requestNotificationPermission().catchError(
      (Object e) => devLog('Notification permission request failed: $e'),
    ),
  );
  unawaited(
    Uac2Service.instance.initializeAndroidRouteMonitoring().catchError(
      (Object e) => devLog('USB route probe failed: $e'),
    ),
  );
  unawaited(
    PlayerService().prepareForAppLaunch().catchError(
      (Object e) => devLog('Audio prewarm failed: $e'),
    ),
  );
  unawaited(
    runPlaybackCacheMaintenance().catchError(
      (Object e) => devLog('Playback cache maintenance failed: $e'),
    ),
  );
}

Future<void> _requestNotificationPermission() async {
  final permissionService = PermissionService();
  final hasPermission = await permissionService.hasNotificationPermission();
  if (!hasPermission) {
    await permissionService.requestNotificationPermission();
  }
}

Future<void> _restoreLastPlayedSong() async {
  try {
    final playerService = PlayerService();
    await playerService.restorePlaybackModes();
    await playerService.restoreLastPlayed();
  } catch (e) {
    devLog('Failed to restore last played song: $e');
  }
}
