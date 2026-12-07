import 'package:flutter_test/flutter_test.dart';
import 'package:flick/services/uac2_service.dart';

const _dacCapabilities = Uac2DeviceCapabilities(
  supportedSampleRates: [44100, 48000, 88200, 96000, 176400, 352800, 705600],
  supportedBitDepths: [16, 24, 32],
  supportedChannels: [2],
  deviceType: 'usb',
);

Uac2AudioFormat _nativeDsd(int sampleRate) => Uac2AudioFormat(
  sampleRate: sampleRate,
  bitDepth: 8,
  channels: 2,
  isNativeDsd: true,
);

void main() {
  group('native DSD prewarm format', () {
    test('DSD64 maps to a 176400/24 DoP carrier', () {
      final selected = Uac2Service.chooseAndroidExperimentalUsbOutputFormat(
        _nativeDsd(352800),
        _dacCapabilities,
      );

      expect(selected, isNotNull);
      expect(selected!.sampleRate, 176400);
      expect(selected.bitDepth, 24);
      expect(selected.channels, 2);
      expect(selected.isDop, isTrue);
      expect(selected.isNativeDsd, isFalse);
    });

    test('DSD128 maps to a 352800/24 DoP carrier', () {
      final selected = Uac2Service.chooseAndroidExperimentalUsbOutputFormat(
        _nativeDsd(705600),
        _dacCapabilities,
      );

      expect(selected, isNotNull);
      expect(selected!.sampleRate, 352800);
      expect(selected.bitDepth, 24);
      expect(selected.channels, 2);
      expect(selected.isDop, isTrue);
      expect(selected.isNativeDsd, isFalse);
    });

    test('DSD256 maps to a 705600/24 DoP carrier', () {
      final selected = Uac2Service.chooseAndroidExperimentalUsbOutputFormat(
        _nativeDsd(1411200),
        _dacCapabilities,
      );

      expect(selected, isNotNull);
      expect(selected!.sampleRate, 705600);
      expect(selected.bitDepth, 24);
      expect(selected.channels, 2);
      expect(selected.isDop, isTrue);
      expect(selected.isNativeDsd, isFalse);
    });

    test('DoP carrier uses 32-bit when 24-bit is unavailable', () {
      final selected = Uac2Service.chooseAndroidExperimentalUsbOutputFormat(
        _nativeDsd(705600),
        const Uac2DeviceCapabilities(
          supportedSampleRates: [352800],
          supportedBitDepths: [16, 32],
          supportedChannels: [2],
          deviceType: 'usb',
        ),
      );

      expect(selected, isNotNull);
      expect(selected!.sampleRate, 352800);
      expect(selected.bitDepth, 32);
      expect(selected.isDop, isTrue);
      expect(selected.isNativeDsd, isFalse);
    });

    test('unsupported carrier keeps the existing PCM fallback', () {
      final selected = Uac2Service.chooseAndroidExperimentalUsbOutputFormat(
        _nativeDsd(705600),
        const Uac2DeviceCapabilities(
          supportedSampleRates: [48000, 96000],
          supportedBitDepths: [16, 32],
          supportedChannels: [2],
          deviceType: 'usb',
        ),
      );

      expect(selected, isNotNull);
      expect(selected!.sampleRate, 48000);
      expect(selected.bitDepth, 32);
      expect(selected.isDop, isFalse);
      expect(selected.isNativeDsd, isTrue);
    });

    test('PCM requests keep their format', () {
      const requested = Uac2AudioFormat(
        sampleRate: 44100,
        bitDepth: 16,
        channels: 2,
      );

      final selected = Uac2Service.chooseAndroidExperimentalUsbOutputFormat(
        requested,
        _dacCapabilities,
      );

      expect(selected, isNotNull);
      expect(selected!.sampleRate, 44100);
      expect(selected.bitDepth, 16);
      expect(selected.channels, 2);
      expect(selected.isDop, isFalse);
      expect(selected.isNativeDsd, isFalse);
    });
  });
}
