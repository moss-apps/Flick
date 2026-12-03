import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flick/core/utils/log_redactor.dart';

/// Explicitly allowlisted metadata and counters, never raw platform payloads.
@immutable
class AppRouterSessionDiagnostics {
  AppRouterSessionDiagnostics.fromMap(Map<dynamic, dynamic> map)
    : _values = Map.unmodifiable({
        for (final entry in map.entries)
          if (_keys.contains(entry.key) &&
              _validValue(entry.key as String, entry.value))
            entry.key as String: entry.key == 'error' && entry.value is String
                ? redactSensitiveLogText(entry.value as String)
                : entry.value,
      });

  final Map<String, Object?> _values;

  int get elapsedMs => (_values['elapsedMs'] as num?)?.toInt() ?? 0;
  int? get underruns => (_values['underruns'] as num?)?.toInt();
  int? get droppedSamples => (_values['droppedSamples'] as num?)?.toInt();
  String? get dacProduct => _values['dacProduct'] as String?;
  String? get error => _values['error'] as String?;
  String? get stopReason => _values['stopReason'] as String?;
  bool get nativeStatsAvailable => _values['nativeStatsAvailable'] == true;

  Map<String, Object?> toJson() => _values;

  static bool _validValue(String key, Object? value) {
    if (value == null) return true;
    if (_strings.contains(key)) return value is String;
    if (_booleans.contains(key)) return value is bool;
    return value is num && value.isFinite;
  }

  static const _strings = {
    'phoneManufacturer',
    'phoneModel',
    'androidVersion',
    'flickVersion',
    'sourcePackage',
    'sourceLabel',
    'sourceVersion',
    'dacManufacturer',
    'dacProduct',
    'phase',
    'stopReason',
    'error',
  };
  static const _booleans = {
    'silencePhoneOutputRequested',
    'phoneOutputSilenced',
    'phoneOutputSilencedDuringSession',
    'nativeStatsAvailable',
    'transportUnverified',
  };

  static const _keys = {
    'phoneManufacturer',
    'phoneModel',
    'androidVersion',
    'androidApi',
    'flickVersion',
    'sourcePackage',
    'sourceLabel',
    'sourceVersion',
    'dacManufacturer',
    'dacProduct',
    'dacVendorId',
    'dacProductId',
    'silencePhoneOutputRequested',
    'startedAtUtcMs',
    'endedAtUtcMs',
    'observedAtUtcMs',
    'elapsedMs',
    'captureDurationMs',
    'phase',
    'captureSampleRate',
    'captureBitDepth',
    'captureChannels',
    'dacSampleRate',
    'usbPcmBitDepth',
    'usbChannels',
    'bufferFillMs',
    'bufferCapacityMs',
    'observedBufferMinMs',
    'observedBufferMaxMs',
    'underruns',
    'droppedSamples',
    'capturedSamples',
    'nonSilentSamples',
    'phoneOutputSilenced',
    'phoneOutputSilencedDuringSession',
    'nativeStatsAvailable',
    'transportUnverified',
    'stopReason',
    'error',
  };
}

@immutable
class AppRouterDiagnostics {
  const AppRouterDiagnostics({this.currentSession, this.lastSession});

  final AppRouterSessionDiagnostics? currentSession;
  final AppRouterSessionDiagnostics? lastSession;

  bool get hasSessions => currentSession != null || lastSession != null;

  factory AppRouterDiagnostics.fromMap(Map<dynamic, dynamic>? map) {
    AppRouterSessionDiagnostics? session(Object? value) =>
        value is Map ? AppRouterSessionDiagnostics.fromMap(value) : null;
    return AppRouterDiagnostics(
      currentSession: session(map?['currentSession']),
      lastSession: session(map?['lastSession']),
    );
  }

  /// Stable JSON keys stay language-independent for troubleshooting.
  /// Clipboard access is deliberately left to the user's explicit UI action.
  String toReport() => const JsonEncoder.withIndent('  ').convert({
    'report': 'Flick App Router',
    'schemaVersion': 1,
    'sourceFidelity': 'unverified',
    'bufferObservations': 'status_queries_and_before_usb_teardown',
    'currentSession': currentSession?.toJson(),
    'lastSession': lastSession?.toJson(),
  });
}
