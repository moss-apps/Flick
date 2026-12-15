import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Snapshot of the native TV Listening receiver.
@immutable
class TvListeningStatus {
  const TvListeningStatus({
    this.supported = false,
    this.phase = 'stopped',
    this.active = false,
    this.port = 0,
    this.token,
    this.addresses = const <String>[],
    this.peer,
    this.routeName,
    this.wiredOutputName,
    this.frames = 0,
    this.underruns = 0,
    this.bufferMs = 0,
    this.connectedSeconds = 0,
    this.error,
  });

  final bool supported;
  final String phase;
  final bool active;
  final int port;
  final String? token;
  final List<String> addresses;
  final String? peer;
  final String? routeName;
  final String? wiredOutputName;
  final int frames;
  final int underruns;
  final int bufferMs;
  final int connectedSeconds;
  final String? error;

  bool get isReceiving => active && phase == 'receiving';

  bool get needsWiredOutput =>
      wiredOutputName == null || wiredOutputName!.trim().isEmpty;

  String? get address => addresses.isEmpty ? null : addresses.first;

  String get endpoint => formatTvListeningEndpoint(address, port);

  String get pairingCode => formatTvPairingCode(token);

  factory TvListeningStatus.fromMap(Map<dynamic, dynamic> map) {
    return TvListeningStatus(
      supported: map['supported'] == true,
      phase: map['phase'] as String? ?? 'stopped',
      active: map['active'] == true,
      port: (map['port'] as num?)?.toInt() ?? 0,
      token: map['token'] as String?,
      addresses:
          (map['addresses'] as List?)?.whereType<String>().toList(
            growable: false,
          ) ??
          const <String>[],
      peer: map['peer'] as String?,
      routeName: map['routeName'] as String?,
      wiredOutputName: map['wiredOutputName'] as String?,
      frames: (map['frames'] as num?)?.toInt() ?? 0,
      underruns: (map['underruns'] as num?)?.toInt() ?? 0,
      bufferMs: (map['bufferMs'] as num?)?.toInt() ?? 0,
      connectedSeconds: (map['connectedSeconds'] as num?)?.toInt() ?? 0,
      error: map['error'] as String?,
    );
  }
}

String formatTvListeningEndpoint(String? host, int port) {
  if (host == null || host.isEmpty || port <= 0) return '';
  return host.contains(':') ? '[$host]:$port' : '$host:$port';
}

String formatTvPairingCode(String? token) {
  final value = token?.trim() ?? '';
  if (value.length != 8) return value;
  return '${value.substring(0, 4)} ${value.substring(4)}';
}

/// The native receiver did not publish a state after a start request.
class TvListeningStartException implements Exception {
  const TvListeningStartException();
}

/// Control/status only. PCM stays in the native foreground service and is
/// written to Android's wired output, so this channel never carries audio.
class TvListeningService {
  TvListeningService._()
    : _channel = const MethodChannel('com.mossapps.flick/tv_listening'),
      _monitorEnabled = true;

  @visibleForTesting
  TvListeningService.forTesting({required MethodChannel channel})
    : _channel = channel,
      _monitorEnabled = false;

  static final instance = TvListeningService._();

  final MethodChannel _channel;
  final bool _monitorEnabled;
  final status = ValueNotifier(const TvListeningStatus());
  Future<void>? _initializing;
  Future<void>? _refreshing;
  Future<void>? _starting;
  Timer? _monitor;
  bool _initialized = false;
  int _statusEpoch = 0;

  bool get blocksLocalPlayback => _starting != null || status.value.active;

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

  Future<void> _initialize() => refresh();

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
        'getTvListeningState',
      );
      if (epoch == _statusEpoch && map != null) {
        _publish(TvListeningStatus.fromMap(map));
      }
    } on MissingPluginException {
      // Older Android builds and unit tests do not expose the receiver.
      if (epoch == _statusEpoch && !status.value.active) {
        _publish(const TvListeningStatus());
      }
    } on PlatformException {
      // Fail closed: a failed query is not evidence that the receiver stopped.
    }
  }

  Future<void> start({
    required Future<void> Function() prepareLocalPlayback,
  }) async {
    final inFlight = _starting;
    if (inFlight != null) return inFlight;
    final future = _start(prepareLocalPlayback);
    _starting = future;
    try {
      await future;
    } finally {
      _starting = null;
    }
  }

  Future<void> _start(Future<void> Function() prepareLocalPlayback) async {
    await initialize();
    if (status.value.active) return;
    await prepareLocalPlayback();
    _invalidateStatusQuery();
    final map = await _channel.invokeMapMethod<dynamic, dynamic>(
      'startTvListening',
    );
    if (map == null) {
      await refresh();
      if (!status.value.active) throw const TvListeningStartException();
      return;
    }
    _invalidateStatusQuery();
    _publish(TvListeningStatus.fromMap(map));
  }

  Future<void> stop() async {
    await _starting;
    if (!status.value.active) return;
    _invalidateStatusQuery();
    try {
      final map = await _channel.invokeMapMethod<dynamic, dynamic>(
        'stopTvListening',
      );
      if (map != null) _publish(TvListeningStatus.fromMap(map));
    } finally {
      _invalidateStatusQuery();
      await refresh();
    }
  }

  void _invalidateStatusQuery() {
    ++_statusEpoch;
    _refreshing = null;
  }

  void _publish(TvListeningStatus next) {
    status.value = next;
    if (_monitorEnabled && next.active) {
      _monitor ??= Timer.periodic(
        const Duration(seconds: 1),
        (_) => unawaited(refresh()),
      );
    } else {
      _monitor?.cancel();
      _monitor = null;
    }
  }

  void dispose() {
    _monitor?.cancel();
    _monitor = null;
    status.dispose();
  }
}
