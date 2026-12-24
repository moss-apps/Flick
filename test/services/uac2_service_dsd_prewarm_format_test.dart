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

Uac2UsbAltSetting _nativeAlt({
  int subslot = 4,
  int channels = 2,
  int bitResolution = 32,
  int maxPacketBytes = 1024,
  List<int> sampleRates = const [176400],
  List<Uac2UsbSampleRateRange> ranges = const [],
  String usageType = 'data',
  String formatTag = 'DSD',
}) => Uac2UsbAltSetting(
  interfaceNumber: 1,
  altSetting: 2,
  endpointAddress: 1,
  endpointInterval: 1,
  serviceIntervalUs: 125,
  maxPacketBytes: maxPacketBytes,
  formatTag: formatTag,
  formatBits: formatTag == 'DSD' ? 0x80000000 : 0x1,
  formatType: 1,
  isUac1: false,
  channels: channels,
  subslotSize: subslot,
  bitResolution: bitResolution,
  sampleRates: sampleRates,
  sampleRateRanges: ranges,
  usageType: usageType,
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

    test('DSD512 maps to a 1411200/24 DoP carrier', () {
      final selected = Uac2Service.chooseAndroidExperimentalUsbOutputFormat(
        _nativeDsd(2822400),
        const Uac2DeviceCapabilities(
          supportedSampleRates: [1411200],
          supportedBitDepths: [24, 32],
          supportedChannels: [2],
          deviceType: 'usb',
        ),
      );

      expect(selected, isNotNull);
      expect(selected!.sampleRate, 1411200);
      expect(selected.bitDepth, 24);
      expect(selected.isDop, isTrue);
      expect(selected.isNativeDsd, isFalse);
    });

    test('DSD1024 maps to a 2822400/24 DoP carrier', () {
      final selected = Uac2Service.chooseAndroidExperimentalUsbOutputFormat(
        _nativeDsd(5644800),
        const Uac2DeviceCapabilities(
          supportedSampleRates: [2822400],
          supportedBitDepths: [24, 32],
          supportedChannels: [2],
          deviceType: 'usb',
        ),
      );

      expect(selected, isNotNull);
      expect(selected!.sampleRate, 2822400);
      expect(selected.bitDepth, 24);
      expect(selected.isDop, isTrue);
      expect(selected.isNativeDsd, isFalse);
    });

    test('DSD2048 maps to a 5644800/24 DoP carrier', () {
      final selected = Uac2Service.chooseAndroidExperimentalUsbOutputFormat(
        _nativeDsd(11289600),
        const Uac2DeviceCapabilities(
          supportedSampleRates: [2822400, 5644800],
          supportedBitDepths: [24, 32],
          supportedChannels: [2],
          deviceType: 'usb',
        ),
      );

      expect(selected, isNotNull);
      expect(selected!.sampleRate, 5644800);
      expect(selected.bitDepth, 24);
      expect(selected.isDop, isTrue);
      expect(selected.isNativeDsd, isFalse);
    });

    test('unsupported carrier falls back to PCM without a DSD claim', () {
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
      expect(selected.isNativeDsd, isFalse);
    });

    test('missing capabilities use a PCM hint for a native request', () {
      final selected = Uac2Service.chooseAndroidExperimentalUsbOutputFormat(
        _nativeDsd(705600),
        null,
      );

      expect(selected, isNotNull);
      expect(selected!.sampleRate, 176400);
      expect(selected.bitDepth, 32);
      expect(selected.channels, 2);
      expect(selected.isDsdStream, isFalse);
    });

    test('explicit RAW_DATA alternate preserves native DSD request', () {
      final selected = Uac2Service.chooseAndroidExperimentalUsbOutputFormat(
        _nativeDsd(705600),
        Uac2DeviceCapabilities(
          supportedSampleRates: const [176400, 352800],
          supportedBitDepths: const [24, 32],
          supportedChannels: const [2],
          deviceType: 'usb',
          availableAltSettings: [_nativeAlt()],
        ),
      );

      expect(selected, isNotNull);
      expect(selected!.sampleRate, 705600);
      expect(selected.bitDepth, 8);
      expect(selected.isNativeDsd, isTrue);
      expect(selected.isDop, isFalse);
    });

    test('native alt uses advertised rate range for wire rate', () {
      final selected = Uac2Service.chooseAndroidExperimentalUsbOutputFormat(
        _nativeDsd(705600),
        Uac2DeviceCapabilities(
          supportedSampleRates: const [352800],
          supportedBitDepths: const [24, 32],
          supportedChannels: const [2],
          deviceType: 'usb',
          availableAltSettings: [
            _nativeAlt(
              sampleRates: const [176400],
              ranges: const [
                Uac2UsbSampleRateRange(min: 44100, max: 176400, res: 44100),
              ],
            ),
          ],
        ),
      );

      expect(selected, isNotNull);
      expect(selected!.isNativeDsd, isTrue);
      expect(selected.sampleRate, 705600);
    });

    test('native alt with insufficient bandwidth falls back to DoP', () {
      final selected = Uac2Service.chooseAndroidExperimentalUsbOutputFormat(
        _nativeDsd(705600),
        Uac2DeviceCapabilities(
          supportedSampleRates: const [352800],
          supportedBitDepths: const [24, 32],
          supportedChannels: const [2],
          deviceType: 'usb',
          availableAltSettings: [_nativeAlt(maxPacketBytes: 183)],
        ),
      );

      expect(selected, isNotNull);
      expect(selected!.isNativeDsd, isFalse);
      expect(selected.isDop, isTrue);
      expect(selected.sampleRate, 352800);
    });

    test('PCM-format alternate is not accepted as native DSD', () {
      final selected = Uac2Service.chooseAndroidExperimentalUsbOutputFormat(
        _nativeDsd(705600),
        Uac2DeviceCapabilities(
          supportedSampleRates: const [352800],
          supportedBitDepths: const [24, 32],
          supportedChannels: const [2],
          deviceType: 'usb',
          availableAltSettings: [_nativeAlt(formatTag: 'PCM')],
        ),
      );

      expect(selected, isNotNull);
      expect(selected!.isNativeDsd, isFalse);
      expect(selected.isDop, isTrue);
    });

    test('native alt with mismatched channels falls back to DoP', () {
      final selected = Uac2Service.chooseAndroidExperimentalUsbOutputFormat(
        _nativeDsd(705600),
        Uac2DeviceCapabilities(
          supportedSampleRates: const [352800],
          supportedBitDepths: const [24, 32],
          supportedChannels: const [2],
          deviceType: 'usb',
          availableAltSettings: [_nativeAlt(channels: 4)],
        ),
      );

      expect(selected, isNotNull);
      expect(selected!.isNativeDsd, isFalse);
      expect(selected.isDop, isTrue);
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
