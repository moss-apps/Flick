import 'dart:convert';

import 'package:flick/models/app_router_diagnostics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('no session does not invent healthy stream statistics', () {
    final diagnostics = AppRouterDiagnostics.fromMap(null);
    expect(diagnostics.hasSessions, isFalse);
    final report = jsonDecode(diagnostics.toReport()) as Map;
    expect(report['currentSession'], isNull);
    expect(report['lastSession'], isNull);
    expect(report['sourceFidelity'], 'unverified');
  });

  test('live and last session export independent, allowlisted snapshots', () {
    final live = <String, Object?>{
      'sourcePackage': 'org.example.music',
      'sourceLabel': 'Music',
      'sourceVersion': '1.2',
      'phoneModel': 'Test phone',
      'androidApi': 36,
      'dacProduct': 'Test DAC',
      'captureSampleRate': 48000,
      'captureBitDepth': 16,
      'captureChannels': 2,
      'dacSampleRate': 48000,
      'bufferFillMs': 100,
      'bufferCapacityMs': 200,
      'observedBufferMinMs': 90,
      'observedBufferMaxMs': 110,
      'elapsedMs': 30000,
      'captureDurationMs': 29000,
      'underruns': 2,
      'droppedSamples': 4,
      'nativeStatsAvailable': true,
      'serialNumber': 'not-exported',
      'deviceName': '/dev/bus/usb/not-exported',
      'trackTitle': 'not-exported',
      'consent': 'not-exported',
      'pcm': [1, 2],
    };
    final diagnostics = AppRouterDiagnostics.fromMap({
      'currentSession': live,
      'lastSession': {
        'sourceLabel': 'Previous player',
        'stopReason': 'usb_disconnected',
        'error': 'USB DAC disconnected.',
        'endedAtUtcMs': 123456,
        'underruns': 9,
      },
    });
    live['underruns'] =
        999; // Platform input cannot mutate an exported snapshot.
    final report = jsonDecode(diagnostics.toReport()) as Map;
    expect(diagnostics.hasSessions, isTrue);
    expect(report['schemaVersion'], 1);
    expect(report['sourceFidelity'], 'unverified');
    expect(report['currentSession']['sourceVersion'], '1.2');
    expect(report['currentSession']['underruns'], 2);
    expect(report['currentSession']['observedBufferMaxMs'], 110);
    expect(report['lastSession']['stopReason'], 'usb_disconnected');
    expect(report['lastSession']['underruns'], 9);
    for (final excluded in [
      'serialNumber',
      'deviceName',
      'trackTitle',
      'consent',
      'pcm',
    ]) {
      expect((report['currentSession'] as Map).containsKey(excluded), isFalse);
    }
  });

  test(
    'metadata-only failed start reports unknown rather than zero counters',
    () {
      final diagnostics = AppRouterDiagnostics.fromMap({
        'lastSession': {
          'stopReason': 'consent_denied',
          'nativeStatsAvailable': false,
          'elapsedMs': 4000,
        },
      });
      final session = diagnostics.lastSession!;
      expect(session.elapsedMs, 4000);
      expect(session.nativeStatsAvailable, isFalse);
      expect(session.underruns, isNull);
      expect(session.droppedSamples, isNull);
      expect(session.stopReason, 'consent_denied');
      expect(session.toJson().containsKey('underruns'), isFalse);
    },
  );

  test('uses existing export redaction on free-form errors', () {
    final diagnostics = AppRouterDiagnostics.fromMap({
      'lastSession': {'error': 'Failed with token=private-value'},
    });
    expect(diagnostics.toReport(), isNot(contains('private-value')));
    expect(diagnostics.lastSession!.error, contains('<redacted>'));
  });

  test(
    'malformed values cannot turn an unknown counter into healthy telemetry',
    () {
      final diagnostics = AppRouterDiagnostics.fromMap({
        'currentSession': {
          'elapsedMs': double.nan,
          'underruns': '0',
          'droppedSamples': false,
          'error': 0,
          'nativeStatsAvailable': 'true',
          'sourceLabel': ['not metadata'],
        },
      });
      final session = diagnostics.currentSession!;
      expect(session.elapsedMs, 0);
      expect(session.underruns, isNull);
      expect(session.droppedSamples, isNull);
      expect(session.error, isNull);
      expect(session.nativeStatsAvailable, isFalse);
      expect(session.toJson(), isEmpty);
      expect(() => jsonDecode(diagnostics.toReport()), returnsNormally);
    },
  );
}
