import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/models/app_router_diagnostics.dart';
import 'package:flick/services/tv_listening_service.dart';
import 'package:flick/services/uac2_preferences_service.dart';

class AppRouterSource {
  const AppRouterSource({required this.packageName, required this.label});

  final String packageName;
  final String label;

  factory AppRouterSource.fromMap(Map<dynamic, dynamic> map) => AppRouterSource(
    packageName: map['packageName'] as String,
    label: map['label'] as String,
  );
}

@immutable
class AppRouterStatus {
  const AppRouterStatus({
    this.supported = false,
    this.phase = 'stopped',
    this.ownsUsb = false,
    this.active = false,
    this.sourceLabel,
    this.sourcePackage,
    this.deviceName,
    this.dacSampleRate = 0,
    this.bufferFillMs = 0,
    this.underruns = 0,
    this.droppedSamples = 0,
    this.capturedSamples = 0,
    this.nonSilentSamples = 0,
    this.phoneOutputSilenced = false,
    this.diagnostics = const AppRouterDiagnostics(),
    this.error,
  });

  final bool supported;
  final String phase;
  final bool ownsUsb;
  final bool active;
  final String? sourceLabel;
  final String? sourcePackage;
  final String? deviceName;
  final int dacSampleRate;
  final int bufferFillMs;
  final int underruns;
  final int droppedSamples;
  final int capturedSamples;
  final int nonSilentSamples;
  final bool phoneOutputSilenced;
  final AppRouterDiagnostics diagnostics;
  final String? error;

  factory AppRouterStatus.fromMap(Map<dynamic, dynamic> map) => AppRouterStatus(
    supported: map['supported'] == true,
    phase: map['phase'] as String? ?? 'stopped',
    ownsUsb: map['ownsUsb'] == true,
    active: map['active'] == true,
    sourceLabel: map['sourceLabel'] as String?,
    sourcePackage: map['sourcePackage'] as String?,
    deviceName: map['deviceName'] as String?,
    dacSampleRate: (map['dacSampleRate'] as num?)?.toInt() ?? 0,
    bufferFillMs: (map['bufferFillMs'] as num?)?.toInt() ?? 0,
    underruns: (map['underruns'] as num?)?.toInt() ?? 0,
    droppedSamples: (map['droppedSamples'] as num?)?.toInt() ?? 0,
    capturedSamples: (map['capturedSamples'] as num?)?.toInt() ?? 0,
    nonSilentSamples: (map['nonSilentSamples'] as num?)?.toInt() ?? 0,
    phoneOutputSilenced: map['phoneOutputSilenced'] == true,
    diagnostics: AppRouterDiagnostics.fromMap(
      map['diagnostics'] is Map ? map['diagnostics'] as Map : null,
    ),
    error: map['error'] as String?,
  );
}

/// Control/status only. Audio stays in the Android service and Rust USB engine.
/// This channel deliberately has no handler: Uac2Service owns its event handler.
class AppRouterService {
  AppRouterService._()
    : _channel = const MethodChannel('com.mossapps.flick/uac2'),
      _preferences = Uac2PreferencesService(),
      _monitorEnabled = true;

  @visibleForTesting
  AppRouterService.forTesting({
    required MethodChannel channel,
    Uac2PreferencesService? preferences,
  }) : _channel = channel,
       _preferences = preferences ?? Uac2PreferencesService(),
       _monitorEnabled = false;

  static final instance = AppRouterService._();

  final MethodChannel _channel;
  final Uac2PreferencesService _preferences;
  final bool _monitorEnabled;
  final enabled = ValueNotifier(false);
  final silencePhoneOutput = ValueNotifier(false);
  final status = ValueNotifier(const AppRouterStatus());
  final blocksPlayback = ValueNotifier(false);
  Future<void>? _initializing;
  Future<void>? _refreshing;
  bool _initialized = false;
  bool _starting = false;
  int _generation = 0;
  int _statusEpoch = 0;
  Timer? _monitor;

  bool get blocksLocalPlayback => blocksPlayback.value;

  Future<void> initialize() async {
    if (_initialized) return;
    final inFlight = _initializing;
    if (inFlight != null) return inFlight;
    final future = _initialize();
    _initializing = future;
    try {
      await future;
      _initialized = true;
    } finally {
      _initializing = null;
    }
  }

  Future<void> _initialize() async {
    enabled.value = await _preferences.getAppRouterEnabled();
    silencePhoneOutput.value = await _preferences
        .getAppRouterSilencePhoneOutput();
    await refresh();
  }

  Future<void> refresh() async {
    final inFlight = _refreshing;
    if (inFlight != null) return inFlight;
    final future = _refresh();
    _refreshing = future;
    try {
      await future;
    } finally {
      if (identical(_refreshing, future)) _refreshing = null;
    }
  }

  Future<void> _refresh() async {
    final epoch = _statusEpoch;
    try {
      final map = await _channel.invokeMapMethod<dynamic, dynamic>(
        'getAppRouterState',
      );
      if (epoch == _statusEpoch && map != null) {
        _publish(AppRouterStatus.fromMap(map));
      }
    } on MissingPluginException {
      // Older Android builds and local tests do not expose the router.
      if (epoch == _statusEpoch && !status.value.ownsUsb) {
        _publish(AppRouterStatus(diagnostics: status.value.diagnostics));
      }
    } on PlatformException {
      // Fail closed: a failed query is not evidence that USB was released.
    }
  }

  void _invalidateStatusQuery() {
    ++_statusEpoch;
    _refreshing = null;
  }

  void _publish(AppRouterStatus next) {
    status.value = next;
    blocksPlayback.value = _starting || next.ownsUsb;
    if (_monitorEnabled && next.ownsUsb) {
      _monitor ??= Timer.periodic(
        const Duration(seconds: 1),
        (_) => unawaited(refresh()),
      );
    } else {
      _monitor?.cancel();
      _monitor = null;
    }
  }

  Future<void> setEnabled(bool value) async {
    await _preferences.setAppRouterEnabled(value);
    enabled.value = value;
    if (!value) await stop();
  }

  Future<void> setSilencePhoneOutput(bool value) async {
    if (blocksLocalPlayback) {
      throw StateError(l10n.appRouterStopBeforeChanging);
    }
    await _preferences.setAppRouterSilencePhoneOutput(value);
    silencePhoneOutput.value = value;
  }

  Future<List<AppRouterSource>> listSources() async {
    await initialize();
    if (!status.value.supported) return [];
    final list = await _channel.invokeListMethod<dynamic>('listAppRouterApps');
    return (list ?? [])
        .map((entry) => AppRouterSource.fromMap(entry as Map))
        .toList();
  }

  Future<void> start({
    required AppRouterSource source,
    required String deviceName,
    required double hardwareVolume,
    required Future<void> Function() prepareLocalPlayback,
  }) async {
    await initialize();
    if (!enabled.value || !status.value.supported) {
      throw StateError(l10n.appRouterEnableRequired);
    }
    if (blocksLocalPlayback) {
      throw StateError(l10n.appRouterAlreadyRunning);
    }
    if (TvListeningService.instance.blocksLocalPlayback) {
      throw StateError(l10n.appRouterStopTvListening);
    }
    if (!hardwareVolume.isFinite || hardwareVolume < 0 || hardwareVolume > 1) {
      throw ArgumentError.value(hardwareVolume, 'hardwareVolume');
    }
    final generation = ++_generation;
    _invalidateStatusQuery();
    _starting =
        true; // Reserve before waiting for the serialized player handoff.
    _publish(
      AppRouterStatus(
        supported: true,
        phase: 'preparing',
        sourcePackage: source.packageName,
        sourceLabel: source.label,
        deviceName: deviceName,
        diagnostics: status.value.diagnostics,
      ),
    );
    try {
      await prepareLocalPlayback();
      if (!enabled.value || generation != _generation) return;
      _invalidateStatusQuery();
      // Until a new native snapshot proves release, even a failed channel call
      // must not allow local playback to compete with a possible native owner.
      _publish(
        AppRouterStatus(
          supported: true,
          phase: 'awaitingConsent',
          ownsUsb: true,
          sourcePackage: source.packageName,
          sourceLabel: source.label,
          deviceName: deviceName,
          diagnostics: status.value.diagnostics,
        ),
      );
      final map = await _channel
          .invokeMapMethod<dynamic, dynamic>('startAppRouter', {
            'packageName': source.packageName,
            'deviceName': deviceName,
            'restoreVolume': hardwareVolume,
          });
      _invalidateStatusQuery();
      if (map != null) _publish(AppRouterStatus.fromMap(map));
    } finally {
      _invalidateStatusQuery();
      _starting = false;
      await refresh();
      _publish(status.value);
    }
  }

  Future<void> stop() async {
    ++_generation; // Also cancels a start still handing off the local player.
    _invalidateStatusQuery();
    try {
      await _channel.invokeMethod<void>('stopAppRouter');
    } on MissingPluginException {
      if (status.value.ownsUsb) rethrow;
    } finally {
      _invalidateStatusQuery();
      await refresh();
    }
  }

  @visibleForTesting
  void dispose() {
    _monitor?.cancel();
    enabled.dispose();
    silencePhoneOutput.dispose();
    status.dispose();
    blocksPlayback.dispose();
  }
}
