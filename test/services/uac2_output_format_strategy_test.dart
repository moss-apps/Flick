import 'package:flutter_test/flutter_test.dart';
import 'package:flick/services/uac2_service.dart';

const _fullCapabilities = Uac2DeviceCapabilities(
  supportedSampleRates: [44100, 48000, 96000, 192000],
  supportedBitDepths: [16, 24, 32],
  supportedChannels: [2],
  deviceType: 'usb',
);

const _limitedCapabilities = Uac2DeviceCapabilities(
  supportedSampleRates: [48000, 96000],
  supportedBitDepths: [16, 24],
  supportedChannels: [2],
  deviceType: 'usb',
);

const _source = Uac2AudioFormat(sampleRate: 44100, bitDepth: 16, channels: 2);

void main() {
  group('Direct USB output format strategy', () {
    test('custom 24-bit/192 kHz is requested and pinned when supported', () {
      final plan = Uac2Service.resolveAndroidDirectUsbOutputFormat(
        sourceFormat: _source,
        strategy: DirectUsbOutputStrategy.custom,
        customFormat: const Uac2AudioFormat(
          sampleRate: 192000,
          bitDepth: 24,
          channels: 2,
        ),
        capabilities: _fullCapabilities,
      );

      expect(plan.strategy, DirectUsbOutputStrategy.custom);
      expect(plan.requestedFormat.sampleRate, 192000);
      expect(plan.requestedFormat.bitDepth, 24);
      expect(plan.outputFormat.sampleRate, 192000);
      expect(plan.outputFormat.bitDepth, 24);
      expect(plan.fixedSampleRate, isTrue);
      expect(plan.fallbackReason, isNull);
    });

    test('unsupported custom format falls back and reports why', () {
      final plan = Uac2Service.resolveAndroidDirectUsbOutputFormat(
        sourceFormat: _source,
        strategy: DirectUsbOutputStrategy.custom,
        customFormat: const Uac2AudioFormat(
          sampleRate: 192000,
          bitDepth: 24,
          channels: 2,
        ),
        capabilities: _limitedCapabilities,
      );

      expect(plan.requestedFormat.sampleRate, 192000);
      expect(plan.outputFormat.sampleRate, 48000);
      expect(plan.outputFormat.bitDepth, 24);
      expect(plan.fixedSampleRate, isTrue);
      expect(plan.fallbackReason, contains('192000 Hz'));
      expect(plan.fallbackReason, contains('48000 Hz'));
    });

    test('highest quality picks the DAC maximum and pins it', () {
      final plan = Uac2Service.resolveAndroidDirectUsbOutputFormat(
        sourceFormat: _source,
        strategy: DirectUsbOutputStrategy.highestQuality,
        capabilities: _fullCapabilities,
      );

      expect(plan.requestedFormat.sampleRate, 192000);
      expect(plan.requestedFormat.bitDepth, 32);
      expect(plan.outputFormat.sampleRate, 192000);
      expect(plan.outputFormat.bitDepth, 32);
      expect(plan.fixedSampleRate, isTrue);
      expect(plan.fallbackReason, isNull);
    });

    test('highest quality skips disallowed sample rates', () {
      final plan = Uac2Service.resolveAndroidDirectUsbOutputFormat(
        sourceFormat: _source,
        strategy: DirectUsbOutputStrategy.highestQuality,
        capabilities: _fullCapabilities,
        disallowedSampleRates: {192000},
      );

      expect(plan.requestedFormat.sampleRate, 96000);
      expect(plan.outputFormat.sampleRate, 96000);
      expect(plan.fixedSampleRate, isTrue);
    });

    test('compatibility pins 48 kHz/16-bit', () {
      final plan = Uac2Service.resolveAndroidDirectUsbOutputFormat(
        sourceFormat: const Uac2AudioFormat(
          sampleRate: 192000,
          bitDepth: 24,
          channels: 2,
        ),
        strategy: DirectUsbOutputStrategy.compatibility,
        capabilities: _fullCapabilities,
      );

      expect(plan.requestedFormat.sampleRate, 48000);
      expect(plan.requestedFormat.bitDepth, 16);
      expect(plan.outputFormat.sampleRate, 48000);
      expect(plan.outputFormat.bitDepth, 16);
      expect(plan.fixedSampleRate, isTrue);
      expect(plan.fallbackReason, isNull);
    });

    test('match source follows the song without pinning', () {
      final plan = Uac2Service.resolveAndroidDirectUsbOutputFormat(
        sourceFormat: const Uac2AudioFormat(
          sampleRate: 96000,
          bitDepth: 24,
          channels: 2,
        ),
        strategy: DirectUsbOutputStrategy.matchSource,
        capabilities: _fullCapabilities,
      );

      expect(plan.requestedFormat.sampleRate, 96000);
      expect(plan.outputFormat.sampleRate, 96000);
      expect(plan.outputFormat.bitDepth, 24);
      expect(plan.fixedSampleRate, isFalse);
      expect(plan.fallbackReason, isNull);
    });

    test('match source reports unsupported source format without pinning', () {
      final plan = Uac2Service.resolveAndroidDirectUsbOutputFormat(
        sourceFormat: const Uac2AudioFormat(
          sampleRate: 44100,
          bitDepth: 32,
          channels: 2,
        ),
        strategy: DirectUsbOutputStrategy.matchSource,
        capabilities: _limitedCapabilities,
      );

      expect(plan.outputFormat.sampleRate, 48000);
      expect(plan.fixedSampleRate, isFalse);
      expect(plan.fallbackReason, isNotNull);
    });

    test('highest quality without capabilities falls back to source', () {
      final plan = Uac2Service.resolveAndroidDirectUsbOutputFormat(
        sourceFormat: _source,
        strategy: DirectUsbOutputStrategy.highestQuality,
        capabilities: null,
      );

      expect(plan.strategy, DirectUsbOutputStrategy.matchSource);
      expect(plan.outputFormat.sampleRate, 44100);
      expect(plan.fixedSampleRate, isFalse);
      expect(plan.fallbackReason, contains('capabilities'));
    });

    test('custom without saved format uses compatibility format', () {
      final plan = Uac2Service.resolveAndroidDirectUsbOutputFormat(
        sourceFormat: _source,
        strategy: DirectUsbOutputStrategy.custom,
        capabilities: _fullCapabilities,
      );

      expect(plan.requestedFormat.sampleRate, 48000);
      expect(plan.requestedFormat.bitDepth, 16);
      expect(plan.fixedSampleRate, isTrue);
      expect(plan.fallbackReason, contains('No custom format'));
    });

    test('DSD source follows DSD output mode and never pins PCM rate', () {
      const dsd = Uac2AudioFormat(
        sampleRate: 352800,
        bitDepth: 8,
        channels: 2,
        isNativeDsd: true,
      );
      final plan = Uac2Service.resolveAndroidDirectUsbOutputFormat(
        sourceFormat: dsd,
        strategy: DirectUsbOutputStrategy.custom,
        customFormat: const Uac2AudioFormat(
          sampleRate: 192000,
          bitDepth: 24,
          channels: 2,
        ),
        capabilities: _fullCapabilities,
      );

      expect(plan.strategy, DirectUsbOutputStrategy.matchSource);
      expect(plan.fixedSampleRate, isFalse);
    });
  });
}
