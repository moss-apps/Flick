import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flick/models/audio_engine_type.dart';
import 'package:flick/models/song.dart';
import 'package:flick/src/rust/api/audio_api.dart' as rust_audio;
import 'package:flick/src/rust/api/uac2_api.dart' as rust_uac2;
import 'package:flick/services/uac2_preferences_service.dart';
import 'package:flick/services/usb_dac_volume_restore.dart';
import 'package:flick/services/uac2_exception.dart';
import 'package:flick/core/utils/dev_log.dart';
import 'package:flick/l10n/l10n.dart';

const Object _unset = Object();

enum Uac2State { idle, connecting, connected, prewarming, streaming, error }

enum Uac2RouteType { internalDac, externalUsb, wired, bluetooth, dock, unknown }

enum Uac2VolumeMode { system, hardware, software, unavailable }

class Uac2AudioFormat {
  final int sampleRate;
  final int bitDepth;
  final int channels;
  final bool isDop;
  final bool isNativeDsd;

  const Uac2AudioFormat({
    required this.sampleRate,
    required this.bitDepth,
    required this.channels,
    this.isDop = false,
    this.isNativeDsd = false,
  });

  Map<String, dynamic> toJson() => {
    'sampleRate': sampleRate,
    'bitDepth': bitDepth,
    'channels': channels,
    'isDop': isDop,
    'isNativeDsd': isNativeDsd,
  };

  factory Uac2AudioFormat.fromJson(Map<String, dynamic> json) {
    return Uac2AudioFormat(
      sampleRate: json['sampleRate'] as int,
      bitDepth: json['bitDepth'] as int,
      channels: json['channels'] as int,
      isDop: (json['isDop'] as bool?) ?? false,
      isNativeDsd: (json['isNativeDsd'] as bool?) ?? false,
    );
  }

  /// True when this format represents a DSD stream in a byte/carrier-rate
  /// domain (native: sampleRate is the byte rate; DoP: the PCM carrier).
  bool get isDsdStream => isNativeDsd || isDop;

  /// The 1-bit DSD bit rate in Hz. Native DSD stores the byte rate
  /// (bit rate / 8); DoP stores the PCM carrier rate (bit rate / 16).
  int get dsdBitRateHz => isNativeDsd
      ? sampleRate * 8
      : isDop
      ? sampleRate * 16
      : sampleRate;

  /// DoP carrier for this native DSD byte-rate format. Native DSD stores one
  /// byte per eight DSD bits; DoP packs two DSD bits per PCM sample, so the
  /// carrier rate is half the native byte rate.
  Uac2AudioFormat? get dopCarrierFormat {
    if (!isNativeDsd || sampleRate < 2) return null;
    return Uac2AudioFormat(
      sampleRate: sampleRate ~/ 2,
      bitDepth: 24,
      channels: channels,
      isDop: true,
    );
  }

  /// SACD-style rate label (mirrors Song.dsdRateLabel thresholds).
  String get dsdRateLabel {
    final bitRate = dsdBitRateHz;
    if (bitRate >= 90316800) return 'DSD2048';
    if (bitRate >= 45158400) return 'DSD1024';
    if (bitRate >= 22579200) return 'DSD512';
    if (bitRate >= 11289600) return 'DSD256';
    if (bitRate >= 5644800) return 'DSD128';
    if (bitRate >= 2822400) return 'DSD64';
    return 'DSD';
  }

  /// Human label for the format's rate: DSD streams show the 1-bit domain
  /// (e.g. '5.6 MHz · DSD128'); PCM falls back to kHz.
  String get displayRateLabel {
    if (isDsdStream) {
      return '${_dsdMHzLabel()} · $dsdRateLabel';
    }
    return '${sampleRate ~/ 1000}kHz';
  }

  /// Compact chip label: 'DSD128 5.6MHz' for DSD, '705kHz' for PCM.
  String get compactRateLabel => isDsdStream
      ? '$dsdRateLabel $_dsdMHzLabel()'
      : '${sampleRate ~/ 1000}kHz';

  String _dsdMHzLabel() {
    final mhz = dsdBitRateHz / 1000000.0;
    if (mhz >= 1.0) return '${mhz.toStringAsFixed(1)}MHz';
    return '${(dsdBitRateHz / 1000.0).toStringAsFixed(0)}kHz';
  }

  /// Human label for the depth: DSD is 1-bit; PCM shows its depth.
  String get bitDepthLabel => isDsdStream ? '1-bit (DSD)' : '${bitDepth}bit';
}

enum DirectUsbOutputStrategy {
  matchSource,
  highestQuality,
  compatibility,
  custom,
}

/// Dart-side record of the requested Direct USB format and the format sent
/// to the engine. The live USB state reports what the DAC accepted.
class DirectUsbOutputFormatPlan {
  final DirectUsbOutputStrategy strategy;
  final Uac2AudioFormat sourceFormat;
  final Uac2AudioFormat requestedFormat;
  final Uac2AudioFormat outputFormat;
  final bool fixedSampleRate;
  final String? fallbackReason;

  const DirectUsbOutputFormatPlan({
    required this.strategy,
    required this.sourceFormat,
    required this.requestedFormat,
    required this.outputFormat,
    required this.fixedSampleRate,
    this.fallbackReason,
  });
}

String describeUac2Format(Uac2AudioFormat format) {
  final mode = format.isNativeDsd
      ? 'native DSD'
      : format.isDop
      ? 'DoP'
      : '${format.bitDepth}-bit';
  return '${format.sampleRate} Hz / $mode / ${format.channels}ch';
}

class Uac2UsbSampleRateRange {
  final int min;
  final int max;
  final int res;

  const Uac2UsbSampleRateRange({
    required this.min,
    required this.max,
    required this.res,
  });

  bool supports(int rate) =>
      rate >= min && rate <= max && (res == 0 || (rate - min) % res == 0);
}

/// One Direct USB alternate setting as discovered from the Rust descriptor
/// parser. Flat rate/depth lists cannot describe which format can carry which
/// wire rate, especially for native DSD subslot widths.
class Uac2UsbAltSetting {
  final int interfaceNumber;
  final int altSetting;
  final int endpointAddress;
  final int endpointInterval;
  final int serviceIntervalUs;
  final int maxPacketBytes;
  final String formatTag;
  final int formatBits;
  final int formatType;
  final bool isUac1;
  final int channels;
  final int subslotSize;
  final int bitResolution;
  final List<int> sampleRates;
  final List<Uac2UsbSampleRateRange> sampleRateRanges;
  final String usageType;

  const Uac2UsbAltSetting({
    required this.interfaceNumber,
    required this.altSetting,
    required this.endpointAddress,
    required this.endpointInterval,
    required this.serviceIntervalUs,
    required this.maxPacketBytes,
    required this.formatTag,
    required this.formatBits,
    required this.formatType,
    required this.isUac1,
    required this.channels,
    required this.subslotSize,
    required this.bitResolution,
    required this.sampleRates,
    required this.sampleRateRanges,
    required this.usageType,
  });

  bool supportsSampleRate(int rate) {
    if (sampleRateRanges.isNotEmpty) {
      return sampleRateRanges.any((range) => range.supports(rate));
    }
    return sampleRates.isEmpty || sampleRates.contains(rate);
  }

  bool get isOutDataEndpoint =>
      endpointInterval > 0 &&
      maxPacketBytes > 0 &&
      serviceIntervalUs > 0 &&
      (usageType == 'data' ||
          usageType == 'feedback' ||
          usageType == 'feedback-data');

  /// Whether this alternate explicitly advertises raw DSD at `dsdBitRateHz`
  /// and its endpoint can carry the resulting wire frames.
  bool canCarryNativeDsd(int dsdBitRateHz) {
    if (formatTag != 'DSD' ||
        subslotSize <= 0 ||
        channels <= 0 ||
        bitResolution > subslotSize * 8 ||
        !isOutDataEndpoint) {
      return false;
    }
    final bitsPerFrame = 8 * subslotSize;
    if (dsdBitRateHz <= 0 || dsdBitRateHz % bitsPerFrame != 0) return false;
    final wireRate = dsdBitRateHz ~/ bitsPerFrame;
    if (!supportsSampleRate(wireRate)) return false;
    final maxFrames = ((wireRate * serviceIntervalUs) + 999999) ~/ 1000000;
    final requiredBytes = maxFrames * subslotSize * channels;
    return maxPacketBytes >= requiredBytes;
  }
}

class Uac2DeviceCapabilities {
  final List<int> supportedSampleRates;
  final List<int> supportedBitDepths;
  final List<int> supportedChannels;
  final String deviceType;
  final List<Uac2UsbAltSetting> availableAltSettings;

  const Uac2DeviceCapabilities({
    required this.supportedSampleRates,
    required this.supportedBitDepths,
    required this.supportedChannels,
    required this.deviceType,
    this.availableAltSettings = const <Uac2UsbAltSetting>[],
  });
}

class Uac2DeviceStatus {
  final Uac2DeviceInfo device;
  final Uac2State state;
  final String? errorMessage;
  final String? warningMessage;
  final String? compatibilityNotice;
  final Uac2AudioFormat? currentFormat;
  final Uac2RouteType routeType;
  final String? routeLabel;
  final bool isExternalRoute;
  final bool directUsbRegistered;
  final Uac2VolumeMode volumeMode;
  final bool hasVolumeControl;
  final bool volumeControlWritable;
  final int? hardwareVolumeGeneration;
  final double hardwareVolumeSliderFloor;
  final double? volume;
  final bool? muted;

  const Uac2DeviceStatus({
    required this.device,
    required this.state,
    this.errorMessage,
    this.warningMessage,
    this.compatibilityNotice,
    this.currentFormat,
    this.routeType = Uac2RouteType.unknown,
    this.routeLabel,
    this.isExternalRoute = false,
    this.directUsbRegistered = false,
    this.volumeMode = Uac2VolumeMode.unavailable,
    this.hasVolumeControl = false,
    this.volumeControlWritable = true,
    this.hardwareVolumeGeneration,
    this.hardwareVolumeSliderFloor = 0.0,
    this.volume,
    this.muted,
  });

  /// Native route capabilities, not the player's software-volume policy.
  factory Uac2DeviceStatus.fromAndroidRoute({
    required Map<String, dynamic> routeStatus,
    required Uac2DeviceInfo device,
    required Uac2State state,
    Uac2AudioFormat? currentFormat,
  }) {
    final routeType = _routeTypeFromString(routeStatus['routeType'] as String?);
    final preferredUsbDetected =
        routeStatus['preferredUsbDeviceDetected'] == true;
    final directUsbRegistered = routeStatus['directUsbRegistered'] == true;
    final volumeMode = _volumeModeFromString(
      routeStatus['volumeMode'] as String?,
    );
    final hasVolumeControl =
        volumeMode != Uac2VolumeMode.unavailable &&
        routeStatus['hasVolumeControl'] == true;
    final volume = (routeStatus['volume'] as num?)?.toDouble();
    final sliderFloor = (routeStatus['hardwareVolumeSliderFloor'] as num?)
        ?.toDouble();

    return Uac2DeviceStatus(
      device: device,
      state: state,
      currentFormat: currentFormat,
      routeType: routeType,
      routeLabel: routeStatus['routeLabel'] as String?,
      isExternalRoute:
          routeStatus['isExternal'] == true ||
          preferredUsbDetected ||
          directUsbRegistered,
      directUsbRegistered: directUsbRegistered,
      warningMessage: _androidRouteWarningMessage(
        routeType,
        preferredUsbDetected: preferredUsbDetected,
        directUsbRegistered: directUsbRegistered,
      ),
      compatibilityNotice: _deviceCompatibilityNotice(
        routeDevice: device,
        routeType: routeType,
        hasVolumeControl: hasVolumeControl,
        directUsbRegistered: directUsbRegistered,
      ),
      volumeMode: volumeMode,
      hasVolumeControl: hasVolumeControl,
      volumeControlWritable:
          hasVolumeControl && routeStatus['volumeControlWritable'] != false,
      hardwareVolumeGeneration: routeStatus['hardwareVolumeGeneration'] as int?,
      hardwareVolumeSliderFloor:
          sliderFloor != null &&
              sliderFloor.isFinite &&
              sliderFloor >= 0 &&
              sliderFloor < 1
          ? sliderFloor
          : 0.0,
      volume: hasVolumeControl && volume != null && volume.isFinite
          ? volume.clamp(0.0, 1.0)
          : null,
      muted: hasVolumeControl ? routeStatus['muted'] as bool? : null,
    );
  }

  Uac2DeviceStatus copyWith({
    Uac2DeviceInfo? device,
    Uac2State? state,
    Object? errorMessage = _unset,
    Object? warningMessage = _unset,
    Object? compatibilityNotice = _unset,
    Object? currentFormat = _unset,
    Uac2RouteType? routeType,
    Object? routeLabel = _unset,
    bool? isExternalRoute,
    bool? directUsbRegistered,
    Uac2VolumeMode? volumeMode,
    bool? hasVolumeControl,
    bool? volumeControlWritable,
    Object? hardwareVolumeGeneration = _unset,
    double? hardwareVolumeSliderFloor,
    Object? volume = _unset,
    Object? muted = _unset,
  }) {
    return Uac2DeviceStatus(
      device: device ?? this.device,
      state: state ?? this.state,
      errorMessage: identical(errorMessage, _unset)
          ? this.errorMessage
          : errorMessage as String?,
      warningMessage: identical(warningMessage, _unset)
          ? this.warningMessage
          : warningMessage as String?,
      compatibilityNotice: identical(compatibilityNotice, _unset)
          ? this.compatibilityNotice
          : compatibilityNotice as String?,
      currentFormat: identical(currentFormat, _unset)
          ? this.currentFormat
          : currentFormat as Uac2AudioFormat?,
      routeType: routeType ?? this.routeType,
      routeLabel: identical(routeLabel, _unset)
          ? this.routeLabel
          : routeLabel as String?,
      isExternalRoute: isExternalRoute ?? this.isExternalRoute,
      directUsbRegistered: directUsbRegistered ?? this.directUsbRegistered,
      volumeMode: volumeMode ?? this.volumeMode,
      hasVolumeControl: hasVolumeControl ?? this.hasVolumeControl,
      volumeControlWritable:
          volumeControlWritable ?? this.volumeControlWritable,
      hardwareVolumeGeneration: identical(hardwareVolumeGeneration, _unset)
          ? this.hardwareVolumeGeneration
          : hardwareVolumeGeneration as int?,
      hardwareVolumeSliderFloor:
          hardwareVolumeSliderFloor ?? this.hardwareVolumeSliderFloor,
      volume: identical(volume, _unset) ? this.volume : volume as double?,
      muted: identical(muted, _unset) ? this.muted : muted as bool?,
    );
  }
}

class Uac2Service {
  Uac2Service._();

  static final Uac2Service instance = Uac2Service._();

  static const _channel = MethodChannel('com.mossapps.flick/uac2');

  final _preferencesService = Uac2PreferencesService();
  final _hardwareVolumeRestore = UsbDacVolumeRestore();
  Future<void> _bitPerfectChangeQueue = Future<void>.value();
  final ValueNotifier<bool> bitPerfectEnabledNotifier = ValueNotifier(false);
  final ValueNotifier<bool> volumeOnlyEnabledNotifier = ValueNotifier(false);
  final ValueNotifier<bool> dapBitPerfectEnabledNotifier = ValueNotifier(true);

  Future<void> syncKillIsochronousUsbOnQuitToNative() async {
    if (!Platform.isAndroid) return;
    final enabled = Uac2PreferencesService.isKillIsochronousUsbOnQuitSync;
    try {
      await _channel.invokeMethod<bool>('setKillIsochronousUsbOnQuit', {
        'enabled': enabled,
      });
    } catch (e) {
      devLog('Uac2Service.syncKillIsochronousUsbOnQuitToNative failed: $e');
    }
  }

  Future<void> syncDeveloperModeToNative() async {
    if (!Platform.isAndroid) return;
    final enabled = Uac2PreferencesService.isDeveloperModeEnabledSync;
    try {
      await _channel.invokeMethod<bool>('setDeveloperMode', {
        'enabled': enabled,
      });
    } catch (e) {
      devLog('Uac2Service.syncDeveloperModeToNative failed: $e');
    }
  }

  Uac2DeviceStatus? _currentDeviceStatus;
  final List<ValueChanged<Uac2DeviceStatus?>> _statusListeners = [];
  final StreamController<String?> _deviceDetachedController =
      StreamController<String?>.broadcast();
  Stream<String?> get deviceDetachedEvents => _deviceDetachedController.stream;
  final StreamController<void> _deviceAttachedController =
      StreamController<void>.broadcast();
  Stream<void> get deviceAttachedEvents => _deviceAttachedController.stream;
  bool _androidChannelConfigured = false;
  Future<void>? _initializeInFlight;
  Uac2AudioFormat? _lastKnownFormat;
  bool _lastKnownIsPlaying = false;
  bool _lastKnownHasSong = false;
  bool? _lastDirectUsbPlaybackActive;
  int _playbackStatusSyncGeneration = 0;
  Timer? _androidRouteRefreshDebounceTimer;

  Uac2DeviceStatus? get currentDeviceStatus => _currentDeviceStatus;

  DirectUsbOutputFormatPlan? _lastOutputFormatPlan;
  DirectUsbOutputFormatPlan? get lastOutputFormatPlan => _lastOutputFormatPlan;

  /// True once this app has registered and claimed a direct-USB DAC. Android's
  /// audio route stops looking like USB after the force-claim detaches the
  /// platform driver, so engine selection must use this instead.
  bool get hasClaimedDirectUsbDac {
    final status = _currentDeviceStatus;
    if (status == null || !status.directUsbRegistered) return false;
    return switch (status.state) {
      Uac2State.connected ||
      Uac2State.prewarming ||
      Uac2State.streaming => true,
      _ => false,
    };
  }

  Uac2AudioFormat? get lastKnownFormat => _lastKnownFormat;
  bool get isBitPerfectEnabledSync => bitPerfectEnabledNotifier.value;
  bool get isVolumeOnlyEnabledSync => volumeOnlyEnabledNotifier.value;
  bool get isDapBitPerfectEnabledSync => dapBitPerfectEnabledNotifier.value;
  bool get shouldFreezeAndroidDirectUsbSessionQueries =>
      _hasFrozenAndroidDirectUsbSession();

  bool get isAvailable {
    if (Platform.isAndroid) return true;
    return rust_uac2.uac2IsAvailable();
  }

  void addStatusListener(ValueChanged<Uac2DeviceStatus?> listener) {
    _statusListeners.add(listener);
  }

  void removeStatusListener(ValueChanged<Uac2DeviceStatus?> listener) {
    _statusListeners.remove(listener);
  }

  void _notifyStatusListeners() {
    for (final listener in _statusListeners) {
      listener(_currentDeviceStatus);
    }
  }

  Future<void> initialize() async {
    final inFlight = _initializeInFlight;
    if (inFlight != null) {
      await inFlight;
      return;
    }

    final future = _initializeInternal();
    _initializeInFlight = future;
    try {
      await future;
    } finally {
      _initializeInFlight = null;
    }
  }

  /// Re-query the Android route after native has discovered the DAC's
  /// hardware volume control. Callers restoring a saved level need this
  /// before deciding whether the hardware or software tier is active.
  Future<void> refreshAndroidRouteStatus({
    Uac2AudioFormat? formatOverride,
    bool? isPlaying,
    bool? hasActiveSong,
  }) async {
    if (!Platform.isAndroid) return;
    await _refreshAndroidRouteStatus(
      formatOverride: formatOverride ?? _lastKnownFormat,
      isPlaying: isPlaying ?? _lastKnownIsPlaying,
      hasActiveSong: hasActiveSong ?? _lastKnownHasSong,
    );
  }

  Future<void> _initializeInternal() async {
    if (Platform.isAndroid) {
      _configureAndroidChannel();
      await _refreshAndroidRouteStatus(
        formatOverride: _lastKnownFormat,
        isPlaying: _lastKnownIsPlaying,
        hasActiveSong: _lastKnownHasSong,
      );
    }

    final bitPerfectEnabled = await _preferencesService.getBitPerfectEnabled();
    bitPerfectEnabledNotifier.value = bitPerfectEnabled;
    volumeOnlyEnabledNotifier.value = await _preferencesService
        .getUsbVolumeOnlyEnabled();
    final dapBitPerfectEnabled = await _preferencesService
        .getDapBitPerfectEnabled();
    dapBitPerfectEnabledNotifier.value = dapBitPerfectEnabled;
    await syncKillIsochronousUsbOnQuitToNative();
    // Claiming can detach Android's audio driver. Enumeration on launch
    // must not take that route away from Android-managed playback.
    if (Platform.isAndroid) return;
    final savedDevice = await _preferencesService.loadSelectedDevice();
    if (savedDevice != null) await selectDevice(savedDevice);
  }

  /// Boot-time probe: publish route status without activating devices or
  /// starting the engine, so a DAC attached at launch surfaces (and can be
  /// offered the bit-perfect prompt) before first play. Safe to call any time.
  Future<void> initializeAndroidRouteMonitoring() async {
    if (!Platform.isAndroid) return;
    _configureAndroidChannel();
    // Hydrate before publishing status or the prompt gate misfires for
    // users who already have bit-perfect on.
    bitPerfectEnabledNotifier.value = await _preferencesService
        .getBitPerfectEnabled();
    volumeOnlyEnabledNotifier.value = await _preferencesService
        .getUsbVolumeOnlyEnabled();
    _scheduleAndroidRouteRefresh();
  }

  void _configureAndroidChannel() {
    if (_androidChannelConfigured) return;
    _androidChannelConfigured = true;
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'onDeviceAttached':
          _hardwareVolumeRestore.reset();
          _deviceAttachedController.add(null);
          _scheduleAndroidRouteRefresh();
          return;
        case 'onDeviceDetached':
          final deviceName = call.arguments as String?;
          if (deviceName == null ||
              deviceName == _currentDeviceStatus?.device.deviceName) {
            _hardwareVolumeRestore.reset();
          }
          _deviceDetachedController.add(deviceName);
          _scheduleAndroidRouteRefresh();
          return;
        case 'onVolumeChanged':
          final args = call.arguments as Map<dynamic, dynamic>?;
          if (args == null) return;
          final volume = (args['volume'] as num?)?.toDouble();
          final muted = args['muted'] as bool?;
          final status = _currentDeviceStatus;
          if (status != null &&
              status.hardwareVolumeGeneration ==
                  args['hardwareVolumeGeneration'] &&
              (volume != null || muted != null)) {
            _updateStatus(
              status.copyWith(
                volume: volume ?? status.volume,
                muted: muted ?? status.muted,
              ),
            );
          }
          return;
        default:
          return;
      }
    });
  }

  void _scheduleAndroidRouteRefresh() {
    _androidRouteRefreshDebounceTimer?.cancel();
    _androidRouteRefreshDebounceTimer = Timer(
      const Duration(milliseconds: 250),
      () => unawaited(
        _refreshAndroidRouteStatus(
          formatOverride: _lastKnownFormat,
          isPlaying: _lastKnownIsPlaying,
          hasActiveSong: _lastKnownHasSong,
        ),
      ),
    );
  }

  Future<List<Uac2DeviceInfo>> listDevices({bool refresh = false}) async {
    if (Platform.isAndroid) {
      final currentPlaybackDevice = _currentAndroidPlaybackDeviceIfReusable(
        requireActivatableDeviceName: false,
      );
      if (!refresh && currentPlaybackDevice != null) {
        devLog(
          'Uac2Service.listDevices (Android): reusing frozen direct USB device '
          '${_describeAndroidDevice(currentPlaybackDevice)}',
        );
        return [currentPlaybackDevice];
      }
      return _listDevicesAndroid(refresh: refresh);
    }
    if (!rust_uac2.uac2IsAvailable()) return [];
    try {
      return rust_uac2.uac2ListDevices();
    } catch (e) {
      devLog('Uac2Service.listDevices failed: $e');
      throw Uac2Exception.fromMessage(e.toString());
    }
  }

  Future<List<Uac2DeviceInfo>> _listDevicesAndroid({
    bool refresh = false,
  }) async {
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>('listDevices', {
        'refresh': refresh,
      });
      if (raw == null) {
        devLog(
          'Uac2Service.listDevices (Android): no UsbManager devices returned',
        );
        return [];
      }
      final devices = raw.map((e) {
        final m = Map<String, dynamic>.from(e as Map<dynamic, dynamic>);
        final deviceName = m['deviceName'] as String?;
        return Uac2DeviceInfo(
          vendorId: (m['vendorId'] as num?)?.toInt() ?? 0,
          productId: (m['productId'] as num?)?.toInt() ?? 0,
          serial: m['serial'] as String?,
          productName: m['productName'] as String? ?? 'USB Audio Device',
          manufacturer: m['manufacturer'] as String? ?? '',
          deviceName: deviceName,
        );
      }).toList();
      devLog(
        'Uac2Service.listDevices (Android): ${devices.length} candidate(s): '
        '${devices.map((device) => '${device.productName}@${device.deviceName}').join(', ')}',
      );
      return devices;
    } catch (e) {
      devLog('Uac2Service.listDevices (Android) failed: $e');
      return [];
    }
  }

  Future<bool> hasPermission(String deviceName) async {
    if (!Platform.isAndroid) return true;
    try {
      final result = await _channel.invokeMethod<bool>('hasPermission', {
        'deviceName': deviceName,
      });
      return result ?? false;
    } catch (e) {
      devLog('Uac2Service.hasPermission failed: $e');
      return false;
    }
  }

  Future<bool> requestPermission(String deviceName) async {
    if (!Platform.isAndroid) return true;
    try {
      final result = await _channel.invokeMethod<bool>('requestPermission', {
        'deviceName': deviceName,
      });
      return result ?? false;
    } catch (e) {
      devLog('Uac2Service.requestPermission failed: $e');
      return false;
    }
  }

  Future<Uac2DeviceCapabilities?> getDeviceCapabilities(
    Uac2DeviceInfo device,
  ) async {
    if (Platform.isAndroid) {
      final debugState = await getAndroidPlaybackDebugState();
      final rustAudioState = debugState?['rustAudioState'];
      final directUsbState = rustAudioState is Map
          ? (rustAudioState['direct_usb'] ?? rustAudioState['directUsb'])
          : null;
      if (directUsbState is! Map) {
        return null;
      }

      List<int> intList(dynamic value) {
        if (value is List) {
          return value.whereType<num>().map((entry) => entry.toInt()).toList();
        }
        return const [];
      }

      dynamic pick(Map<dynamic, dynamic> map, String snake, String camel) =>
          map[snake] ?? map[camel];

      List<Uac2UsbAltSetting> altSettings(dynamic value) {
        if (value is! List) return const <Uac2UsbAltSetting>[];
        final result = <Uac2UsbAltSetting>[];
        for (final entry in value) {
          if (entry is! Map) continue;
          final ranges = <Uac2UsbSampleRateRange>[];
          final rawRanges = pick(
            entry,
            'sample_rate_ranges',
            'sampleRateRanges',
          );
          if (rawRanges is List) {
            for (final range in rawRanges) {
              if (range is! Map) continue;
              ranges.add(
                Uac2UsbSampleRateRange(
                  min: (range['min'] as num?)?.toInt() ?? 0,
                  max: (range['max'] as num?)?.toInt() ?? 0,
                  res: (range['res'] as num?)?.toInt() ?? 0,
                ),
              );
            }
          }
          result.add(
            Uac2UsbAltSetting(
              interfaceNumber:
                  (pick(entry, 'interface_number', 'interfaceNumber') as num?)
                      ?.toInt() ??
                  0,
              altSetting:
                  (pick(entry, 'alt_setting', 'altSetting') as num?)?.toInt() ??
                  0,
              endpointAddress:
                  (pick(entry, 'endpoint_address', 'endpointAddress') as num?)
                      ?.toInt() ??
                  0,
              endpointInterval:
                  (pick(entry, 'endpoint_interval', 'endpointInterval') as num?)
                      ?.toInt() ??
                  0,
              serviceIntervalUs:
                  (pick(entry, 'service_interval_us', 'serviceIntervalUs')
                          as num?)
                      ?.toInt() ??
                  0,
              maxPacketBytes:
                  (pick(entry, 'max_packet_bytes', 'maxPacketBytes') as num?)
                      ?.toInt() ??
                  0,
              formatTag:
                  (pick(entry, 'format_tag', 'formatTag') as String?) ?? '',
              formatBits:
                  (pick(entry, 'format_bits', 'formatBits') as num?)?.toInt() ??
                  0,
              formatType:
                  (pick(entry, 'format_type', 'formatType') as num?)?.toInt() ??
                  0,
              isUac1: (pick(entry, 'is_uac1', 'isUac1') as bool?) ?? false,
              channels: (entry['channels'] as num?)?.toInt() ?? 0,
              subslotSize:
                  (pick(entry, 'subslot_size', 'subslotSize') as num?)
                      ?.toInt() ??
                  0,
              bitResolution:
                  (pick(entry, 'bit_resolution', 'bitResolution') as num?)
                      ?.toInt() ??
                  0,
              sampleRates: intList(pick(entry, 'sample_rates', 'sampleRates')),
              sampleRateRanges: ranges,
              usageType:
                  (pick(entry, 'usage_type', 'usageType') as String?) ?? '',
            ),
          );
        }
        return result;
      }

      return Uac2DeviceCapabilities(
        supportedSampleRates: intList(
          directUsbState['supported_sample_rates'] ??
              directUsbState['supportedSampleRates'],
        ),
        supportedBitDepths: intList(
          directUsbState['supported_bit_depths'] ??
              directUsbState['supportedBitDepths'],
        ),
        supportedChannels: intList(
          directUsbState['supported_channels'] ??
              directUsbState['supportedChannels'],
        ),
        deviceType: 'Direct USB DAC',
        availableAltSettings: altSettings(
          directUsbState['available_alt_settings'] ??
              directUsbState['availableAltSettings'],
        ),
      );
    }
    if (!rust_uac2.uac2IsAvailable()) return null;
    try {
      return const Uac2DeviceCapabilities(
        supportedSampleRates: [
          44100,
          48000,
          88200,
          96000,
          176400,
          192000,
          352800,
          384000,
        ],
        supportedBitDepths: [16, 24, 32],
        supportedChannels: [2],
        deviceType: 'DAC',
      );
    } catch (e) {
      devLog('Uac2Service.getDeviceCapabilities failed: $e');
      return null;
    }
  }

  // Android uses the current USB path as a stand-in when a serial is absent
  // or hidden before permission. The path can change and can be reused.
  static String? usbReconnectSerial(Uac2DeviceInfo device) {
    final serial = device.serial;
    if (serial == null ||
        serial.trim().isEmpty ||
        serial == device.deviceName ||
        serial.startsWith('/dev/')) {
      return null;
    }
    return serial;
  }

  static bool sameUsbReconnectDevice(
    Uac2DeviceInfo expected,
    Uac2DeviceInfo actual,
  ) =>
      expected.vendorId == actual.vendorId &&
      expected.productId == actual.productId &&
      usbReconnectSerial(expected) != null &&
      usbReconnectSerial(expected) == usbReconnectSerial(actual);

  /// Re-enumerate rather than reuse the frozen playback device. Permission
  /// may reveal the serial of a single candidate, but never claim by model.
  Future<Uac2DeviceInfo?> findAndroidUsbReconnectDevice(
    Uac2DeviceInfo previous, {
    required bool Function() isCurrent,
  }) async {
    if (usbReconnectSerial(previous) == null) return null;
    final devices = await listDevices(refresh: true);
    if (!isCurrent()) return null;
    final model = devices
        .where(
          (device) =>
              (device.deviceName?.isNotEmpty ?? false) &&
              device.vendorId == previous.vendorId &&
              device.productId == previous.productId,
        )
        .toList();
    final known = model
        .where((device) => sameUsbReconnectDevice(previous, device))
        .toList();
    if (known.length == 1) return known.single;
    if (known.isNotEmpty ||
        model.length != 1 ||
        usbReconnectSerial(model.single) != null) {
      return null;
    }
    final name = model.single.deviceName!;
    if (!await hasPermission(name)) {
      if (!isCurrent() || !await requestPermission(name)) return null;
    }
    if (!isCurrent()) return null;
    final refreshed = await listDevices(refresh: true);
    final verified = refreshed
        .where((device) => sameUsbReconnectDevice(previous, device))
        .toList();
    return isCurrent() &&
            verified.length == 1 &&
            verified.single.deviceName == name
        ? verified.single
        : null;
  }

  Future<bool> selectDevice(
    Uac2DeviceInfo device, {
    bool? bitPerfectOverride,
    bool throwOnVolumeRestoreFailure = false,
  }) => _selectDevice(
    device,
    bitPerfectOverride: bitPerfectOverride,
    throwOnVolumeRestoreFailure: throwOnVolumeRestoreFailure,
  );

  @visibleForTesting
  static Uac2DeviceStatus? connectingStatusForSelection(
    Uac2DeviceStatus? current,
    Uac2DeviceInfo device, {
    required bool reconnecting,
  }) {
    if (!reconnecting &&
        current != null &&
        current.directUsbRegistered &&
        current.state != Uac2State.error &&
        (device.deviceName?.isNotEmpty ?? false) &&
        device.deviceName == current.device.deviceName &&
        device.vendorId == current.device.vendorId &&
        device.productId == current.device.productId &&
        device.serial == current.device.serial) {
      // Preparing another format on the same claim keeps the DAC's hardware
      // volume authority. The native activation and route refresh still run.
      return null;
    }
    return Uac2DeviceStatus(device: device, state: Uac2State.connecting);
  }

  Future<bool> _selectDevice(
    Uac2DeviceInfo device, {
    bool? bitPerfectOverride,
    required bool throwOnVolumeRestoreFailure,
    bool Function()? reconnectIsCurrent,
  }) async {
    try {
      if (reconnectIsCurrent?.call() == false) return false;
      final resolvedDevice = Platform.isAndroid
          ? reconnectIsCurrent != null
                ? device
                : await _resolveConnectedAndroidDevice(device)
          : device;

      final connecting = connectingStatusForSelection(
        _currentDeviceStatus,
        resolvedDevice ?? device,
        reconnecting: reconnectIsCurrent != null,
      );
      if (connecting != null) _updateStatus(connecting);

      if (Platform.isAndroid) {
        final androidDevice = resolvedDevice;
        final deviceIdentifier = androidDevice?.deviceName;
        if (androidDevice == null ||
            deviceIdentifier == null ||
            deviceIdentifier.isEmpty) {
          _updateStatus(
            Uac2DeviceStatus(
              device: _sanitizeAndroidDeviceForLookup(device),
              state: Uac2State.error,
              errorMessage: 'USB device not found',
            ),
          );
          return false;
        }

        final hasPermission = await this.hasPermission(deviceIdentifier);
        // A reconnect target was already freshly enumerated and authorized.
        // Never let the normal resolver replace it with a model match.
        if (reconnectIsCurrent != null &&
            (!hasPermission || usbReconnectSerial(device) == null)) {
          return false;
        }
        if (!hasPermission) {
          final granted = await requestPermission(deviceIdentifier);
          if (!granted) {
            _updateStatus(
              Uac2DeviceStatus(
                device: androidDevice,
                state: Uac2State.error,
                errorMessage: 'Permission denied',
              ),
            );
            return false;
          }
        }

        // Android can hide the real serial until USB permission is granted.
        final authorizedDevice = hasPermission
            ? androidDevice
            : await _resolveConnectedAndroidDevice(androidDevice) ??
                  androidDevice;
        final bitPerfectEnabled =
            bitPerfectOverride ??
            await _preferencesService.getBitPerfectEnabled();
        if (reconnectIsCurrent?.call() == false) return false;
        final activated = await _channel.invokeMethod<bool>(
          'activateDirectUsb',
          {
            'deviceName': deviceIdentifier,
            if (reconnectIsCurrent != null) ...{
              'expectedSerial': usbReconnectSerial(device),
              'expectedVendorId': device.vendorId,
              'expectedProductId': device.productId,
            },
          },
        );
        if (activated != true) {
          _updateStatus(
            Uac2DeviceStatus(
              device: androidDevice,
              state: Uac2State.error,
              errorMessage: 'Failed to activate direct USB DAC',
            ),
          );
          return false;
        }

        // Await the same restore for cold activation and an already registered
        // DAC. Native stages it before startup, or writes/readbacks immediately
        // on a prepared backend. DSP-only PCM must not be attenuated twice.
        if (reconnectIsCurrent?.call() == false) return false;
        if (bitPerfectEnabled) {
          await _restoreAndroidDirectUsbHardwareVolume(authorizedDevice);
        }

        await _channel.invokeMethod<bool>('setExclusiveDacMode', {
          'enabled': bitPerfectEnabled,
        });

        if (reconnectIsCurrent?.call() == false) return false;
        await _preferencesService.saveSelectedDevice(authorizedDevice);
        await _refreshAndroidRouteStatus(
          preferredDevice: authorizedDevice,
          formatOverride: _lastKnownFormat,
          isPlaying: _lastKnownIsPlaying,
          hasActiveSong: _lastKnownHasSong,
        );
        return true;
      }

      // For non-Android platforms, check if Rust UAC2 is available
      if (!rust_uac2.uac2IsAvailable()) {
        _updateStatus(
          Uac2DeviceStatus(
            device: device,
            state: Uac2State.error,
            errorMessage: 'UAC2 not available',
          ),
        );
        return false;
      }

      await _preferencesService.saveSelectedDevice(device);
      _updateStatus(
        Uac2DeviceStatus(device: device, state: Uac2State.connected),
      );
      return true;
    } catch (e) {
      devLog('Uac2Service.selectDevice failed: $e');
      final volumeRestoreFailed = e is UsbDacVolumeRestoreError;
      _updateStatus(
        Uac2DeviceStatus(
          device: device,
          state: Uac2State.error,
          errorMessage: volumeRestoreFailed
              ? l10n.exclusiveUsbIsStillUnavailableCheck
              : e is PlatformException && e.code == 'DIRECT_USB_CLAIM_FAILED'
              ? e.message ?? e.toString()
              : e.toString(),
        ),
      );
      // Playback must remain stopped on a volume safety refusal, not silently
      // fall back to an Android output at an unrelated system volume.
      if (volumeRestoreFailed && throwOnVolumeRestoreFailure) rethrow;
      return false;
    }
  }

  /// Resolves the requested Direct USB format from the user's format strategy
  /// against the DAC's advertised capabilities. Pure and testable.
  static DirectUsbOutputFormatPlan resolveAndroidDirectUsbOutputFormat({
    required Uac2AudioFormat sourceFormat,
    required DirectUsbOutputStrategy strategy,
    Uac2AudioFormat? customFormat,
    Uac2DeviceCapabilities? capabilities,
    Set<int> disallowedSampleRates = const <int>{},
  }) {
    var effectiveStrategy = strategy;
    var requested = sourceFormat;
    var fixed = false;
    String? fallback;

    if (sourceFormat.isDsdStream) {
      // DSD transport is selected by the DSD output mode, not PCM sample-rate
      // resampling. Match the DSD format so DSD playback stays intact.
      effectiveStrategy = DirectUsbOutputStrategy.matchSource;
    } else if (effectiveStrategy != DirectUsbOutputStrategy.matchSource) {
      switch (effectiveStrategy) {
        case DirectUsbOutputStrategy.matchSource:
          break;
        case DirectUsbOutputStrategy.highestQuality:
          final rates =
              (capabilities?.supportedSampleRates ?? const <int>[])
                  .where(
                    (rate) => rate > 0 && !disallowedSampleRates.contains(rate),
                  )
                  .toList()
                ..sort();
          final depths =
              (capabilities?.supportedBitDepths ?? const <int>[])
                  .where((depth) => depth > 0)
                  .toList()
                ..sort();
          final channels =
              (capabilities?.supportedChannels ?? const <int>[])
                  .where((value) => value > 0)
                  .toList()
                ..sort();
          if (rates.isEmpty || depths.isEmpty) {
            effectiveStrategy = DirectUsbOutputStrategy.matchSource;
            fallback =
                'DAC capabilities are unavailable; matched the source format instead of pinning a highest-quality format';
          } else {
            requested = Uac2AudioFormat(
              sampleRate: rates.last,
              bitDepth: depths.last,
              channels: channels.contains(2)
                  ? 2
                  : (channels.isNotEmpty ? channels.first : 2),
            );
            fixed = true;
          }
        case DirectUsbOutputStrategy.compatibility:
          requested = const Uac2AudioFormat(
            sampleRate: 48000,
            bitDepth: 16,
            channels: 2,
          );
          fixed = true;
        case DirectUsbOutputStrategy.custom:
          if (customFormat == null) {
            requested = const Uac2AudioFormat(
              sampleRate: 48000,
              bitDepth: 16,
              channels: 2,
            );
            fallback =
                'No custom format is saved; using the 48 kHz / 16-bit compatibility format';
          } else {
            requested = customFormat;
          }
          fixed = true;
      }
    }

    final output =
        chooseAndroidExperimentalUsbOutputFormat(
          requested,
          capabilities,
          disallowedSampleRates: disallowedSampleRates,
        ) ??
        requested;
    final changed =
        output.sampleRate != requested.sampleRate ||
        output.bitDepth != requested.bitDepth ||
        output.channels != requested.channels ||
        output.isDop != requested.isDop ||
        output.isNativeDsd != requested.isNativeDsd;
    if (changed) {
      final detail = effectiveStrategy == DirectUsbOutputStrategy.matchSource
          ? 'Source ${describeUac2Format(sourceFormat)} is not supported by this DAC; using ${describeUac2Format(output)}'
          : 'Requested ${describeUac2Format(requested)} is not supported by this DAC; using ${describeUac2Format(output)}';
      fallback = fallback == null ? detail : '$fallback; $detail';
    }

    return DirectUsbOutputFormatPlan(
      strategy: effectiveStrategy,
      sourceFormat: sourceFormat,
      requestedFormat: requested,
      outputFormat: output,
      fixedSampleRate: fixed,
      fallbackReason: fallback,
    );
  }

  Future<DirectUsbOutputFormatPlan> resolveAndroidDirectUsbOutputPlan({
    required Uac2AudioFormat sourceFormat,
    required DirectUsbOutputStrategy strategy,
    Uac2AudioFormat? customFormat,
    Set<int> disallowedSampleRates = const <int>{},
  }) async {
    final device =
        currentDeviceStatus?.device ??
        await _resolvePreferredAndroidActivationDevice(null);
    final capabilities = device == null
        ? null
        : await getDeviceCapabilities(device);
    return resolveAndroidDirectUsbOutputFormat(
      sourceFormat: sourceFormat,
      strategy: strategy,
      customFormat: customFormat,
      capabilities: capabilities,
      disallowedSampleRates: disallowedSampleRates,
    );
  }

  Future<bool> prepareAndroidExperimentalUsbPlayback({
    required Uac2AudioFormat format,
    Set<int> disallowedSampleRates = const <int>{},
    ({Uac2DeviceInfo device, bool Function() isCurrent})? reconnect,
    DirectUsbOutputStrategy? outputStrategy,
    Uac2AudioFormat? customFormat,
    bool fixedSampleRate = false,
  }) async {
    if (!Platform.isAndroid) {
      return false;
    }

    await initialize();
    final resolvedDevice =
        reconnect?.device ??
        await _resolvePreferredAndroidActivationDevice(null);
    if (resolvedDevice == null ||
        !(resolvedDevice.deviceName?.isNotEmpty ?? false)) {
      devLog(
        'Uac2Service.prepareAndroidExperimentalUsbPlayback: no activatable '
        'USB DAC was resolved',
      );
      return false;
    }

    final selected = await _selectDevice(
      resolvedDevice,
      throwOnVolumeRestoreFailure: true,
      reconnectIsCurrent: reconnect?.isCurrent,
    );
    if (!selected) {
      return false;
    }

    final capabilities = await getDeviceCapabilities(resolvedDevice);
    DirectUsbOutputFormatPlan? plan;
    Uac2AudioFormat? selectedFormat;
    var pinOutputFormat = fixedSampleRate && !format.isDsdStream;
    if (outputStrategy != null) {
      plan = resolveAndroidDirectUsbOutputFormat(
        sourceFormat: format,
        strategy: outputStrategy,
        customFormat: customFormat,
        capabilities: capabilities,
        disallowedSampleRates: disallowedSampleRates,
      );
      selectedFormat = plan.outputFormat;
      pinOutputFormat = plan.fixedSampleRate;
    } else {
      selectedFormat = chooseAndroidExperimentalUsbOutputFormat(
        format,
        capabilities,
        disallowedSampleRates: disallowedSampleRates,
      );
      final changed =
          selectedFormat != null &&
          (selectedFormat.sampleRate != format.sampleRate ||
              selectedFormat.bitDepth != format.bitDepth ||
              selectedFormat.channels != format.channels ||
              selectedFormat.isDop != format.isDop ||
              selectedFormat.isNativeDsd != format.isNativeDsd);
      plan = selectedFormat == null
          ? null
          : DirectUsbOutputFormatPlan(
              strategy: DirectUsbOutputStrategy.matchSource,
              sourceFormat: format,
              requestedFormat: format,
              outputFormat: selectedFormat,
              fixedSampleRate: pinOutputFormat,
              fallbackReason: changed
                  ? 'Source ${describeUac2Format(format)} is not supported by this DAC; using ${describeUac2Format(selectedFormat)}'
                  : null,
            );
    }
    if (selectedFormat == null) {
      devLog(
        'Uac2Service.prepareAndroidExperimentalUsbPlayback: no compatible '
        'direct USB output format could be selected for requested '
        '${format.sampleRate}Hz/${format.bitDepth}-bit/${format.channels}ch',
      );
      return false;
    }
    if (plan?.fallbackReason != null) {
      devLog(
        'Uac2Service.prepareAndroidExperimentalUsbPlayback: '
        '${plan!.fallbackReason}',
      );
    }
    if (capabilities != null && !selectedFormat.isNativeDsd) {
      // Native DSD was already validated against an explicit DSD alternate:
      // its API sampleRate is the byte rate (bit rate / 8), while the flat
      // capability lists contain wire rates and subslot bit resolutions.
      final sampleRateSupported =
          capabilities.supportedSampleRates.isEmpty ||
          capabilities.supportedSampleRates.contains(selectedFormat.sampleRate);
      final bitDepthSupported =
          capabilities.supportedBitDepths.isEmpty ||
          capabilities.supportedBitDepths.contains(selectedFormat.bitDepth);
      final channelCountSupported =
          capabilities.supportedChannels.isEmpty ||
          capabilities.supportedChannels.contains(selectedFormat.channels);
      if (!sampleRateSupported ||
          !bitDepthSupported ||
          !channelCountSupported) {
        devLog(
          'Uac2Service.prepareAndroidExperimentalUsbPlayback: requested '
          '${selectedFormat.sampleRate}Hz/${selectedFormat.bitDepth}-bit/'
          '${selectedFormat.channels}ch '
          'is not advertised by the selected DAC capabilities',
        );
        return false;
      }
    }

    if (reconnect?.isCurrent() == false) return false;
    try {
      final applied = await _channel
          .invokeMethod<bool>('setDirectUsbPlaybackFormat', {
            'sampleRate': selectedFormat.sampleRate,
            'bitDepth': selectedFormat.bitDepth,
            'channels': selectedFormat.channels,
            'isDop': selectedFormat.isDop,
            'isNativeDsd': selectedFormat.isNativeDsd,
            'fixedSampleRate': pinOutputFormat,
          });
      if (applied != true) {
        devLog(
          'Uac2Service.setDirectUsbPlaybackFormat returned false for '
          '${selectedFormat.sampleRate}Hz/${selectedFormat.bitDepth}-bit/'
          '${selectedFormat.channels}ch',
        );
        return false;
      }
    } catch (e) {
      devLog('Uac2Service.setDirectUsbPlaybackFormat failed: $e');
      return false;
    }

    if (reconnect?.isCurrent() == false) return false;
    _lastOutputFormatPlan = plan;
    await _refreshAndroidRouteStatus(
      preferredDevice: resolvedDevice,
      formatOverride: selectedFormat,
      isPlaying: false,
      hasActiveSong: true,
    );
    return true;
  }

  Future<Uac2AudioFormat?> suggestAndroidExperimentalUsbOutputFormat({
    required Uac2AudioFormat requested,
    Set<int> disallowedSampleRates = const <int>{},
  }) async {
    if (!Platform.isAndroid) {
      return requested;
    }

    final device =
        currentDeviceStatus?.device ??
        await _resolvePreferredAndroidActivationDevice(null);
    final capabilities = device == null
        ? null
        : await getDeviceCapabilities(device);
    return chooseAndroidExperimentalUsbOutputFormat(
      requested,
      capabilities,
      disallowedSampleRates: disallowedSampleRates,
    );
  }

  static Uac2AudioFormat? chooseAndroidExperimentalUsbOutputFormat(
    Uac2AudioFormat requested,
    Uac2DeviceCapabilities? capabilities, {
    Set<int> disallowedSampleRates = const <int>{},
  }) {
    final supportedSampleRates =
        (capabilities?.supportedSampleRates ?? const <int>[])
            .where((rate) => !disallowedSampleRates.contains(rate))
            .toSet()
            .toList()
          ..sort();
    final supportedBitDepths =
        (capabilities?.supportedBitDepths ?? const <int>[]).toSet().toList()
          ..sort();
    final supportedChannels =
        (capabilities?.supportedChannels ?? const <int>[]).toSet().toList()
          ..sort();

    if (requested.isNativeDsd) {
      final native = _chooseAndroidExperimentalUsbNativeFormat(
        requested,
        capabilities?.availableAltSettings ?? const <Uac2UsbAltSetting>[],
        disallowedSampleRates,
      );
      if (native != null) return native;
      devLog(
        'Uac2Service: no explicit native DSD alternate can carry '
        '${requested.sampleRate}Hz/${requested.bitDepth}-bit/'
        '${requested.channels}ch; trying DoP carrier',
      );
      final carrier = _chooseAndroidExperimentalUsbDopCarrier(
        requested,
        supportedSampleRates,
        supportedBitDepths,
        supportedChannels,
      );
      if (carrier != null) return carrier;
      devLog(
        'Uac2Service: no DoP carrier for native DSD '
        '${requested.sampleRate}Hz/${requested.bitDepth}-bit/'
        '${requested.channels}ch; falling back to PCM selection',
      );
    }

    // A native request without a native or DoP alternate needs a PCM hint.
    // Its byte rate and bit depth describe DSD.
    final fallbackRequest = requested.isNativeDsd
        ? Uac2AudioFormat(
            sampleRate: Song.dsdToPcmRate(requested.dsdBitRateHz) ?? 48000,
            bitDepth: 32,
            channels: requested.channels,
          )
        : requested;
    final sampleRate = switch (supportedSampleRates.isEmpty) {
      true when disallowedSampleRates.contains(fallbackRequest.sampleRate) =>
        _preferredAndroidUsbFallbackRates(
          fallbackRequest.sampleRate,
        ).cast<int?>().firstWhere(
          (rate) => rate != null && !disallowedSampleRates.contains(rate),
          orElse: () => null,
        ),
      true => fallbackRequest.sampleRate,
      false when supportedSampleRates.contains(fallbackRequest.sampleRate) =>
        fallbackRequest.sampleRate,
      false =>
        _preferredAndroidUsbFallbackRates(
          fallbackRequest.sampleRate,
        ).firstWhere(
          supportedSampleRates.contains,
          orElse: () => supportedSampleRates.first,
        ),
    };

    if (sampleRate == null) {
      return null;
    }

    final bitDepth = supportedBitDepths.isEmpty
        ? fallbackRequest.bitDepth
        : supportedBitDepths.contains(fallbackRequest.bitDepth)
        ? fallbackRequest.bitDepth
        : supportedBitDepths.last;
    final channels = supportedChannels.isEmpty
        ? fallbackRequest.channels
        : supportedChannels.contains(fallbackRequest.channels)
        ? fallbackRequest.channels
        : supportedChannels.contains(2)
        ? 2
        : supportedChannels.first;

    final exactFormat =
        sampleRate == fallbackRequest.sampleRate &&
        bitDepth == fallbackRequest.bitDepth &&
        channels == fallbackRequest.channels;
    // Only preserve an explicit DoP request at its original carrier format.
    // Native DSD can only be selected by the alternate-setting check above.
    return Uac2AudioFormat(
      sampleRate: sampleRate,
      bitDepth: bitDepth,
      channels: channels,
      isDop: exactFormat && fallbackRequest.isDop,
    );
  }

  static Uac2AudioFormat? _chooseAndroidExperimentalUsbNativeFormat(
    Uac2AudioFormat requested,
    List<Uac2UsbAltSetting> altSettings,
    Set<int> disallowedSampleRates,
  ) {
    if (!requested.isNativeDsd) return null;
    final dsdBitRate = requested.dsdBitRateHz;
    for (final alt in altSettings) {
      if (alt.channels != requested.channels) continue;
      if (!alt.canCarryNativeDsd(dsdBitRate)) continue;
      final wireRate = dsdBitRate ~/ (8 * alt.subslotSize);
      if (disallowedSampleRates.contains(wireRate)) continue;
      devLog(
        'Uac2Service: selected native DSD alternate '
        'interface=${alt.interfaceNumber} alt=${alt.altSetting} '
        'subslot=${alt.subslotSize} wire=${wireRate}Hz '
        'formatBits=0x${alt.formatBits.toRadixString(16)}',
      );
      return requested;
    }
    return null;
  }

  static Uac2AudioFormat? _chooseAndroidExperimentalUsbDopCarrier(
    Uac2AudioFormat requested,
    List<int> supportedSampleRates,
    List<int> supportedBitDepths,
    List<int> supportedChannels,
  ) {
    final carrier = requested.dopCarrierFormat;
    if (carrier == null || !supportedSampleRates.contains(carrier.sampleRate)) {
      return null;
    }
    final bitDepth = supportedBitDepths.contains(24)
        ? 24
        : supportedBitDepths.contains(32)
        ? 32
        : null;
    if (bitDepth == null) return null;
    final channels = supportedChannels.isEmpty
        ? carrier.channels
        : supportedChannels.contains(carrier.channels)
        ? carrier.channels
        : supportedChannels.contains(2)
        ? 2
        : supportedChannels.first;
    return Uac2AudioFormat(
      sampleRate: carrier.sampleRate,
      bitDepth: bitDepth,
      channels: channels,
      isDop: true,
    );
  }

  static List<int> _preferredAndroidUsbFallbackRates(int requestedSampleRate) {
    final preferred = <int>[
      48000,
      96000,
      192000,
      384000,
      44100,
      88200,
      176400,
      352800,
      requestedSampleRate,
    ];
    final deduped = <int>{};
    for (final rate in preferred) {
      deduped.add(rate);
    }
    return deduped.toList();
  }

  Future<bool> resetAndroidDirectUsbPath({
    Uac2AudioFormat? format,
    bool fixedSampleRate = false,
  }) async {
    if (!Platform.isAndroid) {
      return false;
    }

    final resolvedDevice = await _resolvePreferredAndroidActivationDevice(null);
    if (resolvedDevice == null ||
        !(resolvedDevice.deviceName?.isNotEmpty ?? false)) {
      return false;
    }

    final previousPlan = _lastOutputFormatPlan;
    await releaseAndroidDirectUsbRuntime();
    final selected = await selectDevice(resolvedDevice);
    if (!selected) {
      return false;
    }

    if (format != null) {
      final pinOutputFormat = fixedSampleRate && !format.isDsdStream;
      try {
        final applied = await _channel
            .invokeMethod<bool>('setDirectUsbPlaybackFormat', {
              'sampleRate': format.sampleRate,
              'bitDepth': format.bitDepth,
              'channels': format.channels,
              'isDop': format.isDop,
              'isNativeDsd': format.isNativeDsd,
              'fixedSampleRate': pinOutputFormat,
            });
        if (applied != true) {
          devLog(
            'Uac2Service.resetAndroidDirectUsbPath format apply returned '
            'false for ${format.sampleRate}Hz/${format.bitDepth}-bit/'
            '${format.channels}ch',
          );
          return false;
        }
      } catch (e) {
        devLog('Uac2Service.resetAndroidDirectUsbPath format apply failed: $e');
        return false;
      }
      if (previousPlan != null) {
        _lastOutputFormatPlan = DirectUsbOutputFormatPlan(
          strategy: previousPlan.strategy,
          sourceFormat: previousPlan.sourceFormat,
          requestedFormat: previousPlan.requestedFormat,
          outputFormat: format,
          fixedSampleRate: pinOutputFormat,
          fallbackReason:
              'DAC clock setup failed at ${previousPlan.outputFormat.sampleRate} Hz; using ${describeUac2Format(format)}',
        );
      }
    }

    await _refreshAndroidRouteStatus(
      preferredDevice: resolvedDevice,
      formatOverride: format ?? _lastKnownFormat,
      isPlaying: false,
      hasActiveSong: _lastKnownHasSong,
    );
    return true;
  }

  Future<void> releaseAndroidDirectUsbRuntime() async {
    if (!Platform.isAndroid) {
      return;
    }

    _lastOutputFormatPlan = null;
    _hardwareVolumeRestore.reset();
    final preferredDevice = await _resolvePreferredAndroidDevice(null);
    await _setAndroidDirectUsbPlaybackActive(false);
    try {
      await _channel.invokeMethod<bool>('clearDirectUsbPlaybackFormat');
    } catch (e) {
      devLog('Uac2Service.clearDirectUsbPlaybackFormat failed: $e');
    }
    try {
      await _channel.invokeMethod<bool>('deactivateDirectUsb');
    } catch (e) {
      devLog('Uac2Service.deactivateDirectUsb failed: $e');
    }

    await _refreshAndroidRouteStatus(
      preferredDevice: preferredDevice,
      formatOverride: _lastKnownFormat,
      isPlaying: false,
      hasActiveSong: _lastKnownHasSong,
    );
  }

  Future<void> markAndroidDirectUsbFallback(String reason) async {
    if (!Platform.isAndroid) {
      return;
    }

    try {
      await _channel.invokeMethod<bool>('markDirectUsbFallback', {
        'reason': reason,
      });
    } catch (e) {
      devLog('Uac2Service.markAndroidDirectUsbFallback failed: $e');
    }
  }

  Future<void> startPriorityAnchor() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('startPriorityAnchor');
    } catch (e) {
      devLog('Uac2Service.startPriorityAnchor failed: $e');
    }
  }

  Future<void> stopPriorityAnchor() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('stopPriorityAnchor');
    } catch (e) {
      devLog('Uac2Service.stopPriorityAnchor failed: $e');
    }
  }

  Future<bool> startStreaming(Uac2AudioFormat format) async {
    if (_currentDeviceStatus == null) return false;
    if (_currentDeviceStatus!.state != Uac2State.connected) return false;

    try {
      if (Platform.isAndroid) {
        _lastKnownFormat = format;
        _lastKnownIsPlaying = true;
        _lastKnownHasSong = true;
        await _refreshAndroidRouteStatus(
          formatOverride: format,
          isPlaying: true,
          hasActiveSong: true,
        );
        return true;
      }

      if (!rust_uac2.uac2IsAvailable()) {
        return false;
      }

      _updateStatus(
        _currentDeviceStatus!.copyWith(
          state: Uac2State.streaming,
          currentFormat: format,
        ),
      );
      return true;
    } catch (e) {
      devLog('Uac2Service.startStreaming failed: $e');
      _updateStatus(
        _currentDeviceStatus!.copyWith(
          state: Uac2State.error,
          errorMessage: e.toString(),
        ),
      );
      return false;
    }
  }

  Future<bool> stopStreaming() async {
    if (_currentDeviceStatus == null) return false;

    try {
      if (Platform.isAndroid) {
        _lastKnownFormat = null;
        _lastKnownIsPlaying = false;
        _lastKnownHasSong = false;
        await _refreshAndroidRouteStatus(
          formatOverride: null,
          isPlaying: false,
          hasActiveSong: false,
        );
        return true;
      }

      if (!rust_uac2.uac2IsAvailable()) {
        return false;
      }

      _updateStatus(
        _currentDeviceStatus!.copyWith(
          state: Uac2State.connected,
          currentFormat: null,
        ),
      );
      return true;
    } catch (e) {
      devLog('Uac2Service.stopStreaming failed: $e');
      return false;
    }
  }

  Future<void> disconnect() async {
    if (_currentDeviceStatus == null) return;

    try {
      if (!Platform.isAndroid && rust_uac2.uac2IsAvailable()) {
        await rust_uac2.uac2Disconnect();
      }
      await _preferencesService.clearSelectedDevice();
    } catch (e) {
      devLog('Uac2Service.disconnect failed: $e');
    } finally {
      if (Platform.isAndroid) {
        await _setAndroidDirectUsbPlaybackActive(false);
        try {
          await _channel.invokeMethod<bool>('deactivateDirectUsb');
        } catch (e) {
          devLog('Uac2Service.deactivateDirectUsb failed: $e');
        }
        await _refreshAndroidRouteStatus(
          formatOverride: _lastKnownFormat,
          isPlaying: _lastKnownIsPlaying,
          hasActiveSong: _lastKnownHasSong,
          preferredDevice: null,
        );
      } else {
        _updateStatus(null);
      }
    }
  }

  /// Set the active route volume.
  ///
  /// [persist] is false for startup restoration: a remembered level is being
  /// replayed, not chosen by the user, and must not overwrite the preference.
  /// [hardwareSliderCurve] interprets only a live DAC gesture on the audible
  /// portion of the range. Stored levels and returned readback remain linear.
  Future<bool> setVolume(
    double volume, {
    bool persist = true,
    bool hardwareSliderCurve = false,
    int? expectedHardwareGeneration,
  }) async {
    final status = _currentDeviceStatus;
    if (status == null || !volume.isFinite) return false;
    if (volume < 0.0 || volume > 1.0) return false;
    if (Platform.isAndroid &&
        _currentDeviceStatus!.hasVolumeControl &&
        !_currentDeviceStatus!.volumeControlWritable) {
      return false;
    }

    try {
      if (Platform.isAndroid) {
        final hardwareOnly = status.volumeMode == Uac2VolumeMode.hardware;
        if (hardwareSliderCurve &&
            (!hardwareOnly || expectedHardwareGeneration == null)) {
          return false;
        }
        if (expectedHardwareGeneration != null &&
            status.hardwareVolumeGeneration != expectedHardwareGeneration) {
          return false;
        }
        final result = await _channel.invokeMethod<bool>('setRouteVolume', {
          'volume': volume,
          ..._routeVolumeArguments(status),
          if (hardwareSliderCurve) 'hardwareSliderCurve': true,
        });
        if (result != true || !_isCurrentVolumeStatus(status)) {
          return false;
        }
        // Native success includes GET_CUR verification. Display that actual,
        // quantized level, not the slider's unachievable requested value.
        final actual = await getVolume();
        if (!_isCurrentVolumeStatus(status)) return false;
        if (hardwareOnly) await getMute();
        if (!_isCurrentVolumeStatus(status)) return false;
        if (hardwareOnly && persist && actual != null) {
          await _preferencesService.setUsbVolumeForDevice(
            status.device,
            actual,
            authority: UsbVolumeAuthority.hardware,
          );
        }
        return actual != null;
      }
      if (hardwareSliderCurve) return false;
      if (!rust_uac2.uac2IsAvailable()) return false;
      await rust_uac2.uac2SetVolume(volume: volume);
      _updateStatus(_currentDeviceStatus!.copyWith(volume: volume));
      return true;
    } catch (e) {
      devLog('Uac2Service.setVolume failed: $e');
      return false;
    }
  }

  Map<String, Object?> _routeVolumeArguments(Uac2DeviceStatus status) {
    final hardwareOnly = status.volumeMode == Uac2VolumeMode.hardware;
    return {
      'hardwareOnly': hardwareOnly,
      if (hardwareOnly) 'deviceName': status.device.deviceName,
      'hardwareVolumeGeneration': ?status.hardwareVolumeGeneration,
    };
  }

  bool _isCurrentVolumeStatus(Uac2DeviceStatus status) {
    final current = _currentDeviceStatus;
    if (current == null ||
        current.volumeMode != status.volumeMode ||
        current.hardwareVolumeGeneration != status.hardwareVolumeGeneration) {
      return false;
    }
    return current.device == status.device ||
        (status.hardwareVolumeGeneration != null &&
            current.device.deviceName == status.device.deviceName);
  }

  /// Refresh the actual DAC level through GET_CUR. A physical button change is
  /// healthy, not evidence that the DAC ignored a previous write.
  ///
  /// A native success is authoritative: the cached Android route snapshot can
  /// lag a stream reopen, so a null route-volume read must not be reported as
  /// a DAC control failure. Returns `false` only when the native control
  /// transfer fails; DSD must not fall back to software. Returns `null` if the
  /// check cannot be performed (no device, not Android).
  Future<bool?> verifyHardwareVolumeHealth() async {
    if (!Platform.isAndroid) return null;
    try {
      return await evaluateHardwareVolumeHealth(
        readNativeResult: () =>
            _channel.invokeMethod<int>('verifyHardwareVolumeHealth'),
        readVolume: getVolume,
        refreshRouteStatus: refreshAndroidRouteStatus,
        readMute: getMute,
        log: devLog,
      );
    } catch (e) {
      devLog('Uac2Service.verifyHardwareVolumeHealth failed: $e');
      return null;
    }
  }

  /// Applies the hardware-volume health policy without depending on the
  /// Android method channel so the stale-route behavior is testable on host.
  @visibleForTesting
  static Future<bool?> evaluateHardwareVolumeHealth({
    required Future<int?> Function() readNativeResult,
    required Future<double?> Function() readVolume,
    required Future<void> Function() refreshRouteStatus,
    required Future<void> Function() readMute,
    required void Function(String message) log,
  }) async {
    final result = await readNativeResult();
    if (result == null) return null;
    if (result == 0) return false;
    if (result != 1) return null;

    var volume = await readVolume();
    if (volume == null) {
      // The native GET_CUR succeeded. Resync the cached route generation and
      // retry the UI read, but keep the native verdict.
      await refreshRouteStatus();
      volume = await readVolume();
      if (volume == null) {
        log(
          'Uac2Service.verifyHardwareVolumeHealth: native control healthy, '
          'route volume unavailable',
        );
      }
    }
    // Mute may be absent or fail independently of a healthy volume control.
    await readMute();
    return true;
  }

  Future<double?> getVolume() async {
    final status = _currentDeviceStatus;
    if (status == null) return null;

    try {
      if (Platform.isAndroid) {
        final volume = await _channel.invokeMethod<double>(
          'getRouteVolume',
          _routeVolumeArguments(status),
        );
        if (volume == null ||
            !volume.isFinite ||
            !_isCurrentVolumeStatus(status)) {
          return null;
        }
        final actual = volume.clamp(0.0, 1.0).toDouble();
        _updateStatus(_currentDeviceStatus!.copyWith(volume: actual));
        return actual;
      }
      if (!rust_uac2.uac2IsAvailable()) return null;
      return rust_uac2.uac2GetVolume();
    } catch (e) {
      devLog('Uac2Service.getVolume failed: $e');
      return null;
    }
  }

  Future<bool> setMute(bool muted) async {
    final status = _currentDeviceStatus;
    if (status == null) return false;
    if (Platform.isAndroid &&
        _currentDeviceStatus!.hasVolumeControl &&
        !_currentDeviceStatus!.volumeControlWritable) {
      return false;
    }

    try {
      if (Platform.isAndroid) {
        final result = await _channel.invokeMethod<bool>('setRouteMuted', {
          'muted': muted,
          ..._routeVolumeArguments(status),
        });
        if (!_isCurrentVolumeStatus(status)) return false;
        // A failed mute write can still produce a fresh (possibly unknown)
        // snapshot. Do not leave the previous mute state displayed as verified.
        final actual = await getMute();
        return result == true &&
            actual == muted &&
            _isCurrentVolumeStatus(status);
      }
      if (!rust_uac2.uac2IsAvailable()) return false;
      await rust_uac2.uac2SetMute(muted: muted);
      _updateStatus(_currentDeviceStatus!.copyWith(muted: muted));
      return true;
    } catch (e) {
      devLog('Uac2Service.setMute failed: $e');
      return false;
    }
  }

  Future<bool?> getMute() async {
    final status = _currentDeviceStatus;
    if (status == null) return null;

    try {
      if (Platform.isAndroid) {
        final muted = await _channel.invokeMethod<bool>(
          'getRouteMuted',
          _routeVolumeArguments(status),
        );
        if (!_isCurrentVolumeStatus(status)) return null;
        _updateStatus(_currentDeviceStatus!.copyWith(muted: muted));
        return muted;
      }
      if (!rust_uac2.uac2IsAvailable()) return null;
      return rust_uac2.uac2GetMute();
    } catch (e) {
      devLog('Uac2Service.getMute failed: $e');
      if (Platform.isAndroid && _isCurrentVolumeStatus(status)) {
        _updateStatus(_currentDeviceStatus!.copyWith(muted: null));
      }
      return null;
    }
  }

  Future<Uac2VolumeRange?> getVolumeRange() async {
    if (_currentDeviceStatus == null) return null;

    try {
      if (Platform.isAndroid) {
        return null;
      }
      if (!rust_uac2.uac2IsAvailable()) return null;
      return await rust_uac2.uac2GetVolumeRange();
    } catch (e) {
      devLog('Uac2Service.getVolumeRange failed: $e');
      return null;
    }
  }

  Future<bool> setSamplingFrequency(int frequency) async {
    if (_currentDeviceStatus == null) return false;

    try {
      if (Platform.isAndroid) {
        return false;
      }
      if (!rust_uac2.uac2IsAvailable()) return false;
      await rust_uac2.uac2SetSamplingFrequency(frequency: frequency);
      return true;
    } catch (e) {
      devLog('Uac2Service.setSamplingFrequency failed: $e');
      return false;
    }
  }

  Future<int?> getSamplingFrequency() async {
    if (_currentDeviceStatus == null) return null;

    try {
      if (Platform.isAndroid) {
        return null;
      }
      if (!rust_uac2.uac2IsAvailable()) return null;
      return rust_uac2.uac2GetSamplingFrequency();
    } catch (e) {
      devLog('Uac2Service.getSamplingFrequency failed: $e');
      return null;
    }
  }

  Future<Uac2ConnectionState?> getConnectionState() async {
    try {
      if (Platform.isAndroid) {
        return null;
      }
      if (!rust_uac2.uac2IsAvailable()) return null;
      return rust_uac2.uac2GetConnectionState();
    } catch (e) {
      devLog('Uac2Service.getConnectionState failed: $e');
      return null;
    }
  }

  Future<bool> setAutoReconnect(bool enabled) async {
    try {
      if (Platform.isAndroid) {
        return false;
      }
      if (!rust_uac2.uac2IsAvailable()) return false;
      await rust_uac2.uac2SetAutoReconnect(enabled: enabled);
      return true;
    } catch (e) {
      devLog('Uac2Service.setAutoReconnect failed: $e');
      return false;
    }
  }

  Future<bool> attemptReconnect() async {
    try {
      if (Platform.isAndroid) {
        return false;
      }
      if (!rust_uac2.uac2IsAvailable()) return false;
      return await rust_uac2.uac2AttemptReconnect();
    } catch (e) {
      devLog('Uac2Service.attemptReconnect failed: $e');
      return false;
    }
  }

  Future<Uac2FallbackInfo?> getFallbackInfo() async {
    try {
      if (Platform.isAndroid) {
        return null;
      }
      if (!rust_uac2.uac2IsAvailable()) return null;
      return rust_uac2.uac2GetFallbackInfo();
    } catch (e) {
      devLog('Uac2Service.getFallbackInfo failed: $e');
      return null;
    }
  }

  Future<bool> activateFallback() async {
    try {
      if (Platform.isAndroid) {
        return false;
      }
      if (!rust_uac2.uac2IsAvailable()) return false;
      return await rust_uac2.uac2ActivateFallback();
    } catch (e) {
      devLog('Uac2Service.activateFallback failed: $e');
      return false;
    }
  }

  Future<bool> deactivateFallback() async {
    try {
      if (Platform.isAndroid) {
        return false;
      }
      if (!rust_uac2.uac2IsAvailable()) return false;
      await rust_uac2.uac2DeactivateFallback();
      return true;
    } catch (e) {
      devLog('Uac2Service.deactivateFallback failed: $e');
      return false;
    }
  }

  Future<void> syncPlaybackStatus({
    Song? song,
    required bool isPlaying,
    Uac2AudioFormat? formatOverride,
    AudioEngineType? playbackMode,
  }) async {
    final syncGeneration = ++_playbackStatusSyncGeneration;
    final hasActiveSong = song != null;
    _lastKnownFormat = formatOverride;
    _lastKnownIsPlaying = isPlaying;
    _lastKnownHasSong = hasActiveSong;

    if (Platform.isAndroid) {
      final usingExperimentalUsb =
          playbackMode == AudioEngineType.usbDacExperimental;
      final shouldMarkDirectPlaybackActive =
          _shouldKeepAndroidDirectUsbPlaybackActive(
            usingExperimentalUsb: usingExperimentalUsb,
            isPlaying: isPlaying,
            hasActiveSong: hasActiveSong,
          );
      Uac2DeviceInfo? resolvedPreferredDevice;
      if (usingExperimentalUsb) {
        resolvedPreferredDevice =
            _currentAndroidPlaybackDeviceIfReusable(
              requireActivatableDeviceName: true,
            ) ??
            await _resolvePreferredAndroidActivationDevice(null);
        if (!_isCurrentPlaybackStatusSync(syncGeneration)) {
          return;
        }
      } else {
        resolvedPreferredDevice = await _resolvePreferredAndroidDevice(null);
        if (!_isCurrentPlaybackStatusSync(syncGeneration)) {
          return;
        }
      }

      // Caller should pass isPlaying=true while Rust holds the live USB stream
      // (including buffering), and a non-null [song] whenever a track is loaded
      // so we do not abandon direct USB audio focus mid-stream.
      await _setAndroidDirectUsbPlaybackActive(shouldMarkDirectPlaybackActive);
      if (!_isCurrentPlaybackStatusSync(syncGeneration)) {
        return;
      }

      if (_canReuseActiveAndroidDirectPlaybackStatus(
        preferredDevice: resolvedPreferredDevice,
        directPlaybackActive: shouldMarkDirectPlaybackActive,
        hasActiveSong: hasActiveSong,
      )) {
        _updateStatus(
          _currentDeviceStatus!.copyWith(
            state: isPlaying
                ? Uac2State.streaming
                : _currentDeviceStatus!.state,
            errorMessage: null,
            currentFormat: formatOverride ?? _lastKnownFormat,
          ),
        );
        return;
      }

      await _refreshAndroidRouteStatus(
        preferredDevice: resolvedPreferredDevice,
        formatOverride: formatOverride,
        isPlaying: isPlaying,
        hasActiveSong: hasActiveSong,
        syncGeneration: syncGeneration,
      );
      return;
    }

    if (_currentDeviceStatus == null) return;
    _updateStatus(
      _currentDeviceStatus!.copyWith(
        state: isPlaying ? Uac2State.streaming : Uac2State.connected,
        currentFormat: formatOverride,
        errorMessage: null,
      ),
    );
  }

  Future<void> _refreshAndroidRouteStatus({
    Uac2DeviceInfo? preferredDevice,
    Uac2AudioFormat? formatOverride,
    bool? isPlaying,
    bool? hasActiveSong,
    int? syncGeneration,
  }) async {
    final resolvedPreferredDevice = await _resolvePreferredAndroidDevice(
      preferredDevice,
    );
    if (syncGeneration != null &&
        !_isCurrentPlaybackStatusSync(syncGeneration)) {
      return;
    }
    final routeStatus = await _getAndroidRouteStatus(
      preferredDevice: resolvedPreferredDevice,
    );
    if (syncGeneration != null &&
        !_isCurrentPlaybackStatusSync(syncGeneration)) {
      return;
    }
    final effectiveFormat = formatOverride ?? _lastKnownFormat;
    final effectiveIsPlaying = isPlaying ?? _lastKnownIsPlaying;
    final effectiveHasSong = hasActiveSong ?? _lastKnownHasSong;

    if (routeStatus == null) {
      if (!effectiveHasSong && !effectiveIsPlaying) {
        _updateStatus(null);
        return;
      }

      final fallbackDevice =
          resolvedPreferredDevice ??
          _currentDeviceStatus?.device ??
          _buildSyntheticAndroidDevice(
            routeType: Uac2RouteType.unknown,
            routeLabel: 'Audio route unavailable',
          );
      _updateStatus(
        Uac2DeviceStatus(
          device: fallbackDevice,
          state: Uac2State.error,
          errorMessage: 'Audio route unavailable',
          warningMessage: null,
          currentFormat: effectiveFormat,
        ),
      );
      return;
    }

    final routeType = _routeTypeFromString(routeStatus['routeType'] as String?);
    final isExternal = routeStatus['isExternal'] == true;
    final preferredUsbDetected =
        routeStatus['preferredUsbDeviceDetected'] == true;
    final directUsbRegistered = routeStatus['directUsbRegistered'] == true;

    if (!effectiveHasSong &&
        !effectiveIsPlaying &&
        !isExternal &&
        !preferredUsbDetected &&
        !directUsbRegistered) {
      _updateStatus(null);
      return;
    }

    final usbDeviceAvailable =
        routeType == Uac2RouteType.externalUsb ||
        preferredUsbDetected ||
        directUsbRegistered;
    final routeDevice = _deviceFromAndroidRoute(
      routeStatus,
      preferredDevice: usbDeviceAvailable ? resolvedPreferredDevice : null,
    );

    final isStreamingState = _isAndroidStreamingRoute(
      routeType,
      preferredUsbDetected: preferredUsbDetected,
      directUsbRegistered: directUsbRegistered,
    );

    // Prewarming is transient: if we're not streaming on the next refresh,
    // the device is simply connected. Making it sticky leaves the indicator
    // stuck on "Prewarming" forever when playback fails to start.
    final resolvedState = effectiveIsPlaying && isStreamingState
        ? Uac2State.streaming
        : Uac2State.connected;

    _updateStatus(
      Uac2DeviceStatus.fromAndroidRoute(
        routeStatus: routeStatus,
        device: routeDevice,
        state: resolvedState,
        currentFormat: effectiveFormat,
      ),
    );
  }

  Future<rust_audio.AudioCapabilityInfo> getAndroidAudioCapabilityInfo() async {
    if (!Platform.isAndroid) {
      return const rust_audio.AudioCapabilityInfo(
        capabilities: [rust_audio.AudioCapabilityType.standard],
        routeType: 'unknown',
        routeLabel: null,
        maxSampleRate: null,
      );
    }

    final frozenCapabilityInfo = _frozenAndroidAudioCapabilityInfo();
    if (frozenCapabilityInfo != null) {
      return frozenCapabilityInfo;
    }

    final resolvedPreferredDevice = await _resolvePreferredAndroidDevice(null);
    try {
      final raw = await _channel
          .invokeMapMethod<dynamic, dynamic>('getAudioCapabilities', {
            'deviceName': resolvedPreferredDevice?.deviceName,
            'productName': resolvedPreferredDevice?.productName,
            'vendorId': resolvedPreferredDevice?.vendorId,
            'productId': resolvedPreferredDevice?.productId,
            'serial': resolvedPreferredDevice?.serial,
          });

      if (raw == null) {
        return const rust_audio.AudioCapabilityInfo(
          capabilities: [rust_audio.AudioCapabilityType.standard],
          routeType: 'unknown',
          routeLabel: null,
          maxSampleRate: null,
        );
      }

      final map = raw.map((key, value) => MapEntry(key.toString(), value));
      final rawCapabilities =
          (map['capabilities'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<String>()
              .toList();
      final capabilities = rawCapabilities.isEmpty
          ? const [rust_audio.AudioCapabilityType.standard]
          : rawCapabilities
                .map(_audioCapabilityTypeFromString)
                .toSet()
                .toList();

      return rust_audio.AudioCapabilityInfo(
        capabilities: capabilities,
        routeType: map['routeType'] as String? ?? 'unknown',
        routeLabel: map['routeLabel'] as String?,
        maxSampleRate: (map['maxSupportedSampleRate'] as num?)?.toInt(),
      );
    } catch (e) {
      devLog('Uac2Service.getAndroidAudioCapabilityInfo failed: $e');
      return const rust_audio.AudioCapabilityInfo(
        capabilities: [rust_audio.AudioCapabilityType.standard],
        routeType: 'unknown',
        routeLabel: null,
        maxSampleRate: null,
      );
    }
  }

  rust_audio.AudioCapabilityInfo? _frozenAndroidAudioCapabilityInfo() {
    if (!_hasFrozenAndroidDirectUsbSession()) {
      return null;
    }

    final currentStatus = _currentDeviceStatus!;

    return rust_audio.AudioCapabilityInfo(
      capabilities: const [rust_audio.AudioCapabilityType.usbDac],
      routeType: 'usb',
      routeLabel: currentStatus.routeLabel ?? currentStatus.device.productName,
      maxSampleRate:
          currentStatus.currentFormat?.sampleRate ??
          _lastKnownFormat?.sampleRate,
    );
  }

  /// Scope the native play guard to this automatic resume, including any
  /// HTTP-to-file retry. Cancel without disarming until the request returns.
  Future<bool> setAndroidUsbReconnectTarget(
    String? deviceName, {
    bool cancel = false,
  }) async {
    if (!Platform.isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('setDirectUsbReconnectTarget', {
            'deviceName': deviceName,
            'cancel': cancel,
          }) ??
          false;
    } catch (e) {
      devLog('Uac2Service.setAndroidUsbReconnectTarget failed: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>?> getAndroidPlaybackDebugState() async {
    if (!Platform.isAndroid) {
      return null;
    }

    try {
      final raw = await _channel.invokeMapMethod<dynamic, dynamic>(
        'getDirectUsbDiagnostics',
      );
      if (raw == null) {
        return null;
      }

      final map = raw.map((key, value) => MapEntry(key.toString(), value));
      final rustJson = map['rustAudioStateJson'] as String?;
      if (rustJson != null && rustJson.isNotEmpty) {
        try {
          final parsed = jsonDecode(rustJson);
          if (parsed is Map<String, dynamic>) {
            map['rustAudioState'] = parsed;
          } else if (parsed is Map) {
            map['rustAudioState'] = parsed.map(
              (key, value) => MapEntry(key.toString(), value),
            );
          }
        } catch (e) {
          devLog('Uac2Service.getAndroidPlaybackDebugState JSON failed: $e');
        }
      }
      return map;
    } catch (e) {
      devLog('Uac2Service.getAndroidPlaybackDebugState failed: $e');
      return null;
    }
  }

  Future<Uac2DeviceInfo?> _resolvePreferredAndroidDevice(
    Uac2DeviceInfo? preferredDevice,
  ) async {
    return _resolvePreferredAndroidDeviceInternal(
      preferredDevice,
      requireActivatableDeviceName: false,
    );
  }

  Future<Uac2DeviceInfo?> _resolvePreferredAndroidActivationDevice(
    Uac2DeviceInfo? preferredDevice,
  ) async {
    return _resolvePreferredAndroidDeviceInternal(
      preferredDevice,
      requireActivatableDeviceName: true,
    );
  }

  Future<Uac2DeviceInfo?> _resolvePreferredAndroidDeviceInternal(
    Uac2DeviceInfo? preferredDevice, {
    required bool requireActivatableDeviceName,
  }) async {
    final currentPlaybackDevice = _currentAndroidPlaybackDeviceIfReusable(
      requireActivatableDeviceName: requireActivatableDeviceName,
    );
    if (currentPlaybackDevice != null &&
        (preferredDevice == null ||
            _isSameAndroidDevice(currentPlaybackDevice, preferredDevice))) {
      return currentPlaybackDevice;
    }

    final preferredRouteLabelHint =
        _currentDeviceStatus?.routeLabel ?? preferredDevice?.productName;

    if (_hasUsbLookupIdentity(preferredDevice)) {
      final resolvedPreferred = await _resolveConnectedAndroidDevice(
        preferredDevice,
      );
      if (_isUsableResolvedAndroidDevice(
        resolvedPreferred,
        requireActivatableDeviceName: requireActivatableDeviceName,
      )) {
        devLog(
          'Uac2Service._resolvePreferredAndroidDevice: using explicit '
          'preferred device ${_describeAndroidDevice(resolvedPreferred)}',
        );
        return resolvedPreferred;
      }
    }

    final currentDevice = _currentDeviceStatus;
    if (currentDevice != null && currentDevice.isExternalRoute) {
      final resolvedCurrentDevice = await _resolveConnectedAndroidDevice(
        currentDevice.device,
      );
      if (_isUsableResolvedAndroidDevice(
        resolvedCurrentDevice,
        requireActivatableDeviceName: requireActivatableDeviceName,
      )) {
        devLog(
          'Uac2Service._resolvePreferredAndroidDevice: using current route '
          'device ${_describeAndroidDevice(resolvedCurrentDevice)}',
        );
        return resolvedCurrentDevice;
      }
    }

    final storedDevice = await _preferencesService.loadSelectedDevice();
    final resolvedStoredDevice = await _resolveConnectedAndroidDevice(
      storedDevice,
    );
    if (_isUsableResolvedAndroidDevice(
      resolvedStoredDevice,
      requireActivatableDeviceName: requireActivatableDeviceName,
    )) {
      devLog(
        'Uac2Service._resolvePreferredAndroidDevice: using stored device '
        '${_describeAndroidDevice(resolvedStoredDevice)}',
      );
      return resolvedStoredDevice;
    }

    final discoveredDevice = await _discoverDefaultAndroidUsbDevice(
      routeLabelHint: preferredRouteLabelHint,
    );
    if (_isUsableResolvedAndroidDevice(
      discoveredDevice,
      requireActivatableDeviceName: requireActivatableDeviceName,
    )) {
      devLog(
        'Uac2Service._resolvePreferredAndroidDevice: discovered default '
        'device ${_describeAndroidDevice(discoveredDevice)}',
      );
      return discoveredDevice;
    }

    devLog(
      'Uac2Service._resolvePreferredAndroidDevice: no usable Android USB '
      'device resolved (requireDeviceName=$requireActivatableDeviceName)',
    );
    return null;
  }

  Future<Uac2DeviceInfo?> _resolveConnectedAndroidDevice(
    Uac2DeviceInfo? preferredDevice,
  ) async {
    if (!Platform.isAndroid || preferredDevice == null) {
      return preferredDevice;
    }

    final currentPlaybackDevice = _currentAndroidPlaybackDeviceIfReusable(
      requireActivatableDeviceName: false,
    );
    if (currentPlaybackDevice != null &&
        (_isSameAndroidDevice(currentPlaybackDevice, preferredDevice) ||
            currentPlaybackDevice.deviceName == preferredDevice.deviceName ||
            _matchesAndroidIdentifierAlias(
              preferredDevice.serial,
              currentPlaybackDevice.deviceName,
            ) ||
            preferredDevice.serial == currentPlaybackDevice.serial)) {
      return currentPlaybackDevice;
    }

    final devices = await _listDevicesAndroid();

    final preferredDeviceName = preferredDevice.deviceName;
    if (preferredDeviceName?.isNotEmpty ?? false) {
      for (final device in devices) {
        if (device.deviceName == preferredDeviceName) {
          return device;
        }
      }
    }

    final preferredSerial = preferredDevice.serial;
    if (preferredSerial?.isNotEmpty ?? false) {
      for (final device in devices) {
        if (_matchesAndroidIdentifierAlias(
              preferredSerial,
              device.deviceName,
            ) ||
            preferredSerial == device.serial) {
          return device;
        }
      }
    }

    for (final device in devices) {
      if (_isSameAndroidDevice(device, preferredDevice)) {
        return device;
      }
    }

    if (!_hasUsbLookupIdentity(preferredDevice)) {
      return null;
    }

    return _sanitizeAndroidDeviceForLookup(preferredDevice);
  }

  bool _hasUsbLookupIdentity(Uac2DeviceInfo? device) {
    if (device == null) {
      return false;
    }

    return (device.deviceName?.isNotEmpty ?? false) ||
        device.vendorId != 0 ||
        device.productId != 0 ||
        (device.serial?.isNotEmpty ?? false);
  }

  bool _isUsableResolvedAndroidDevice(
    Uac2DeviceInfo? device, {
    required bool requireActivatableDeviceName,
  }) {
    if (device == null) {
      return false;
    }

    if (requireActivatableDeviceName) {
      return device.deviceName?.isNotEmpty ?? false;
    }

    return _hasUsbLookupIdentity(device) ||
        (device.productName.isNotEmpty && device.manufacturer.isNotEmpty);
  }

  String _describeAndroidDevice(Uac2DeviceInfo? device) {
    if (device == null) {
      return 'none';
    }

    return '${device.productName} '
        '[vid=${device.vendorId}, pid=${device.productId}, '
        'serial=${device.serial ?? 'none'}, '
        'deviceName=${device.deviceName ?? 'none'}]';
  }

  Uac2DeviceInfo _sanitizeAndroidDeviceForLookup(Uac2DeviceInfo device) {
    return Uac2DeviceInfo(
      vendorId: device.vendorId,
      productId: device.productId,
      serial: device.serial,
      productName: device.productName,
      manufacturer: device.manufacturer,
      deviceName: null,
    );
  }

  Future<Uac2DeviceInfo?> _discoverDefaultAndroidUsbDevice({
    String? routeLabelHint,
  }) async {
    if (!Platform.isAndroid) {
      return null;
    }

    final devices = await _listDevicesAndroid();
    if (devices.isEmpty) {
      devLog(
        'Uac2Service._discoverDefaultAndroidUsbDevice: no UsbManager audio devices found',
      );
      return null;
    }

    if (routeLabelHint != null && routeLabelHint.isNotEmpty) {
      final normalizedRouteLabel = routeLabelHint.toLowerCase();
      for (final device in devices) {
        final productName = device.productName.toLowerCase();
        final manufacturer = device.manufacturer.toLowerCase();
        if (normalizedRouteLabel.contains(productName) ||
            (manufacturer.isNotEmpty &&
                normalizedRouteLabel.contains(manufacturer))) {
          devLog(
            'Uac2Service._discoverDefaultAndroidUsbDevice matched route '
            'label "$routeLabelHint" to ${device.productName}',
          );
          return device;
        }
      }
    }

    devLog(
      'Uac2Service._discoverDefaultAndroidUsbDevice falling back to first '
      'UsbManager DAC candidate: ${devices.first.productName}',
    );
    return devices.first;
  }

  bool _shouldActivateAndroidDirectUsb(Uac2DeviceInfo preferredDevice) {
    final currentStatus = _currentDeviceStatus;
    if (currentStatus == null) {
      return true;
    }

    if (!_isSameAndroidDevice(currentStatus.device, preferredDevice)) {
      return true;
    }

    // Retry activation only after an explicit error. Do not use
    // !isExternalRoute: Android route labels flicker (e.g. internal codename vs
    // "USB-Audio - …") while the DAC is stable; syncPlaybackStatus would then
    // call selectDevice/activateDirectUsb again during libusb streaming and can
    // trigger libusb_handle_events I/O failures.
    return currentStatus.state == Uac2State.error;
  }

  Future<void> _restoreAndroidDirectUsbHardwareVolume(
    Uac2DeviceInfo device,
  ) async {
    if (_lastKnownIsPlaying) return;
    final generation = _hardwareVolumeRestore.connectionGeneration;
    final settings = await _preferencesService.getUsbVolumeSettingsForDevice(
      device,
    );
    if (generation != _hardwareVolumeRestore.connectionGeneration) {
      throw UsbDacVolumeRestoreError.routeChanged();
    }
    if (_lastKnownIsPlaying) return;
    final volume = settings.hardware;
    // Let Dart's pre-playback barrier select a low hardware default after
    // discovery. A legacy software percentage is not a hardware restore target.
    if (volume == null) return;
    final key = Uac2PreferencesService.usbDeviceVolumeKey(device);
    await _hardwareVolumeRestore.restoreHardwareVolume(
      key,
      loadVolume: () async => volume,
      writeVolume: (volume) async {
        if (_lastKnownIsPlaying ||
            generation != _hardwareVolumeRestore.connectionGeneration) {
          return false;
        }
        final deviceName = device.deviceName;
        if (deviceName == null || deviceName.isEmpty) return false;
        return await _channel.invokeMethod<bool>(
              'queueDirectUsbHardwareVolumeRestore',
              {'deviceName': deviceName, 'restoreVolume': volume},
            ) ==
            true;
      },
    );
  }

  Uac2DeviceInfo? _currentAndroidPlaybackDeviceIfReusable({
    required bool requireActivatableDeviceName,
  }) {
    final currentStatus = _currentDeviceStatus;
    if (currentStatus == null ||
        currentStatus.state == Uac2State.error ||
        !_hasFrozenAndroidDirectUsbSession()) {
      return null;
    }

    final device = currentStatus.device;
    if (requireActivatableDeviceName &&
        !(device.deviceName?.isNotEmpty ?? false)) {
      return null;
    }
    return device;
  }

  bool _canReuseActiveAndroidDirectPlaybackStatus({
    required Uac2DeviceInfo? preferredDevice,
    required bool directPlaybackActive,
    required bool hasActiveSong,
  }) {
    if (!directPlaybackActive || !hasActiveSong) {
      return false;
    }

    final currentStatus = _currentDeviceStatus;
    if (currentStatus == null ||
        currentStatus.state == Uac2State.error ||
        currentStatus.routeType != Uac2RouteType.externalUsb) {
      return false;
    }

    if (preferredDevice == null) {
      return true;
    }
    return _isSameAndroidDevice(currentStatus.device, preferredDevice);
  }

  bool _shouldKeepAndroidDirectUsbPlaybackActive({
    required bool usingExperimentalUsb,
    required bool isPlaying,
    required bool hasActiveSong,
  }) {
    if (!usingExperimentalUsb || !hasActiveSong) {
      return false;
    }
    if (isPlaying) {
      return true;
    }

    return _hasFrozenAndroidDirectUsbSession();
  }

  bool _hasFrozenAndroidDirectUsbSession() {
    if (!Platform.isAndroid) {
      return false;
    }

    final currentStatus = _currentDeviceStatus;
    if (currentStatus == null || currentStatus.state == Uac2State.error) {
      return false;
    }

    final looksLikeActiveUsbRoute =
        currentStatus.routeType == Uac2RouteType.externalUsb ||
        (currentStatus.isExternalRoute &&
            _hasUsbLookupIdentity(currentStatus.device));
    if (!looksLikeActiveUsbRoute) {
      return false;
    }

    return _lastDirectUsbPlaybackActive == true ||
        currentStatus.state == Uac2State.streaming;
  }

  bool _isCurrentPlaybackStatusSync(int generation) {
    return generation == _playbackStatusSyncGeneration;
  }

  Future<void> _setAndroidDirectUsbPlaybackActive(bool active) async {
    if (_lastDirectUsbPlaybackActive == active) {
      return;
    }

    try {
      await _channel.invokeMethod<bool>('setDirectUsbPlaybackActive', {
        'active': active,
      });
      _lastDirectUsbPlaybackActive = active;
    } catch (e) {
      devLog('Uac2Service.setDirectUsbPlaybackActive failed: $e');
    }
  }

  bool _isSameAndroidDevice(Uac2DeviceInfo a, Uac2DeviceInfo b) {
    final hasDeviceName =
        (a.deviceName?.isNotEmpty ?? false) &&
        (b.deviceName?.isNotEmpty ?? false);
    if (hasDeviceName) {
      return a.deviceName == b.deviceName;
    }

    if (_matchesAndroidIdentifierAlias(a.serial, b.deviceName) ||
        _matchesAndroidIdentifierAlias(b.serial, a.deviceName)) {
      return true;
    }

    final sameVendorProduct =
        a.vendorId == b.vendorId && a.productId == b.productId;
    if (!sameVendorProduct) {
      return false;
    }

    final serialA = a.serial;
    final serialB = b.serial;
    final hasSerial =
        (serialA?.isNotEmpty ?? false) && (serialB?.isNotEmpty ?? false);
    if (hasSerial) {
      if (serialA == serialB) {
        return true;
      }

      final serialALooksLikeDeviceName = _looksLikeAndroidUsbDeviceName(
        serialA,
      );
      final serialBLooksLikeDeviceName = _looksLikeAndroidUsbDeviceName(
        serialB,
      );
      if (!serialALooksLikeDeviceName && !serialBLooksLikeDeviceName) {
        return false;
      }
      if (serialALooksLikeDeviceName && serialBLooksLikeDeviceName) {
        return false;
      }
    }

    final sameProductName = a.productName == b.productName;
    final sameManufacturer =
        a.manufacturer.isNotEmpty &&
        b.manufacturer.isNotEmpty &&
        a.manufacturer == b.manufacturer;
    return sameProductName &&
        (sameManufacturer || a.manufacturer.isEmpty || b.manufacturer.isEmpty);
  }

  bool _matchesAndroidIdentifierAlias(String? first, String? second) {
    return (first?.isNotEmpty ?? false) &&
        (second?.isNotEmpty ?? false) &&
        first == second;
  }

  bool _looksLikeAndroidUsbDeviceName(String? value) {
    if (value == null || value.isEmpty) {
      return false;
    }
    return value.startsWith('/dev/bus/usb/');
  }

  Future<Map<String, dynamic>?> _getAndroidRouteStatus({
    Uac2DeviceInfo? preferredDevice,
  }) async {
    try {
      final raw = await _channel
          .invokeMapMethod<dynamic, dynamic>('getRouteStatus', {
            'deviceName': preferredDevice?.deviceName,
            'productName': preferredDevice?.productName,
            'vendorId': preferredDevice?.vendorId,
            'productId': preferredDevice?.productId,
            'serial': preferredDevice?.serial,
          });
      if (raw == null) return null;
      return raw.map((key, value) => MapEntry(key.toString(), value));
    } catch (e) {
      devLog('Uac2Service._getAndroidRouteStatus failed: $e');
      return null;
    }
  }

  Uac2DeviceInfo _deviceFromAndroidRoute(
    Map<String, dynamic> routeStatus, {
    Uac2DeviceInfo? preferredDevice,
  }) {
    final registeredName = routeStatus['directUsbDeviceName'] as String?;
    if (registeredName != null && registeredName.isNotEmpty) {
      // AudioManager describes its shared output, which can change names or
      // point to the speaker even while this app owns the same USB device.
      if (preferredDevice != null &&
          preferredDevice.deviceName == registeredName) {
        return preferredDevice;
      }
      final currentDevice = _currentDeviceStatus?.device;
      if (currentDevice != null && currentDevice.deviceName == registeredName) {
        return currentDevice;
      }
      preferredDevice = null;
    }
    final routeType = _routeTypeFromString(routeStatus['routeType'] as String?);
    final productName =
        routeStatus['productName'] as String? ??
        routeStatus['routeLabel'] as String? ??
        preferredDevice?.productName ??
        _defaultProductNameForRoute(routeType);

    return Uac2DeviceInfo(
      vendorId:
          (routeStatus['vendorId'] as num?)?.toInt() ??
          preferredDevice?.vendorId ??
          0,
      productId:
          (routeStatus['productId'] as num?)?.toInt() ??
          preferredDevice?.productId ??
          0,
      serial:
          routeStatus['serial'] as String? ??
          preferredDevice?.serial ??
          routeStatus['deviceName'] as String?,
      productName: productName,
      manufacturer:
          routeStatus['manufacturer'] as String? ??
          preferredDevice?.manufacturer ??
          '',
      deviceName:
          registeredName ??
          routeStatus['deviceName'] as String? ??
          preferredDevice?.deviceName,
    );
  }

  Uac2DeviceInfo _buildSyntheticAndroidDevice({
    required Uac2RouteType routeType,
    String? routeLabel,
  }) {
    return Uac2DeviceInfo(
      vendorId: 0,
      productId: 0,
      serial: null,
      productName: routeLabel ?? _defaultProductNameForRoute(routeType),
      manufacturer: 'Android',
      deviceName: null,
    );
  }

  void _updateStatus(Uac2DeviceStatus? status) {
    if (status == null ||
        status.state == Uac2State.error ||
        (_currentDeviceStatus?.directUsbRegistered == true &&
            !status.directUsbRegistered &&
            status.state != Uac2State.connecting)) {
      _hardwareVolumeRestore.reset();
    }
    _currentDeviceStatus = status;
    _notifyStatusListeners();
  }

  /// Mark the engine as prewarming (format change during active USB playback).
  /// Resets to [streaming] or [connected] by the next status refresh.
  void setPrewarming() {
    final current = _currentDeviceStatus;
    if (current == null) return;
    if (current.state != Uac2State.streaming &&
        current.state != Uac2State.connected &&
        current.state != Uac2State.prewarming) {
      return;
    }
    _updateStatus(current.copyWith(state: Uac2State.prewarming));
  }

  Future<bool> setBitPerfectEnabled(
    bool enabled, {
    bool persist = true,
    bool deferDeviceActivation = false,
  }) {
    final result = _bitPerfectChangeQueue.then(
      (_) => _setBitPerfectEnabled(
        enabled,
        persist: persist,
        deferDeviceActivation: deferDeviceActivation,
      ),
    );
    _bitPerfectChangeQueue = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace __) {},
    );
    return result;
  }

  Future<bool> _setBitPerfectEnabled(
    bool enabled, {
    required bool persist,
    required bool deferDeviceActivation,
  }) async {
    if (!Platform.isAndroid) {
      return false;
    }

    try {
      if (enabled && !deferDeviceActivation) {
        final preferredDevice = await _resolvePreferredAndroidActivationDevice(
          null,
        );
        if (preferredDevice != null &&
            (preferredDevice.deviceName?.isNotEmpty ?? false)) {
          if (_shouldActivateAndroidDirectUsb(preferredDevice) ||
              _currentDeviceStatus?.directUsbRegistered != true) {
            final selected = await selectDevice(
              preferredDevice,
              bitPerfectOverride: true,
            );
            if (!selected) return false;
          } else {
            await _restoreAndroidDirectUsbHardwareVolume(preferredDevice);
          }
        }
      } else if (!enabled) {
        _hardwareVolumeRestore.reset();
      }

      if (!enabled || !deferDeviceActivation) {
        final result = await _channel.invokeMethod<bool>(
          'setExclusiveDacMode',
          {'enabled': enabled},
        );
        if (result == false) return false;
      }
      // Publishing this flag releases software gain in PlayerService. Do not
      // expose unity-gain passthrough until the native restore has succeeded.
      if (persist) {
        await _preferencesService.setBitPerfectEnabled(enabled);
      }
      bitPerfectEnabledNotifier.value = enabled;
      await _refreshAndroidRouteStatus(
        formatOverride: _lastKnownFormat,
        isPlaying: _lastKnownIsPlaying,
        hasActiveSong: _lastKnownHasSong,
      );
      return true;
    } catch (e) {
      devLog('Uac2Service.setBitPerfectEnabled failed: $e');
      return false;
    }
  }

  Future<bool> isBitPerfectEnabled() async {
    final enabled = await _preferencesService.getBitPerfectEnabled();
    if (bitPerfectEnabledNotifier.value != enabled) {
      bitPerfectEnabledNotifier.value = enabled;
    }
    return enabled;
  }

  Future<bool> setVolumeOnlyEnabled(bool enabled, {bool persist = true}) async {
    if (persist) {
      await _preferencesService.setUsbVolumeOnlyEnabled(enabled);
    }
    volumeOnlyEnabledNotifier.value = enabled;
    return true;
  }

  Future<bool> isVolumeOnlyEnabled() async {
    final enabled = await _preferencesService.getUsbVolumeOnlyEnabled();
    if (volumeOnlyEnabledNotifier.value != enabled) {
      volumeOnlyEnabledNotifier.value = enabled;
    }
    return enabled;
  }

  Future<bool> setExclusiveDacModeEnabled(bool enabled, {bool persist = true}) {
    return setBitPerfectEnabled(enabled, persist: persist);
  }
}

String? _androidRouteWarningMessage(
  Uac2RouteType routeType, {
  required bool preferredUsbDetected,
  required bool directUsbRegistered,
}) {
  if (directUsbRegistered && routeType != Uac2RouteType.externalUsb) {
    return 'An experimental direct USB DAC is registered, but Android still reports ${routeType.name} as the current system route. Direct USB bypasses Android system volume and mixer controls, so the format shown below is requested content format, not verified hardware output.';
  }

  if (directUsbRegistered) {
    return l10n.directUsbFormatNotice;
  }

  if (preferredUsbDetected && routeType != Uac2RouteType.externalUsb) {
    return 'A preferred USB DAC is attached, but Android does not report it as the current shared route. Direct USB output is only confirmed when the experimental direct path becomes active.';
  }

  switch (routeType) {
    case Uac2RouteType.externalUsb:
      return 'External USB DAC route is active. The format shown below is the track format, not a confirmed DAC output rate. Confirm the DAC indicator because Android may still keep the device locked or resample the stream.';
    case Uac2RouteType.dock:
      return 'Dock audio route is active. The format shown below is the track format, not a confirmed DAC output rate. Confirm the actual output mode on the device.';
    case Uac2RouteType.internalDac:
    case Uac2RouteType.wired:
    case Uac2RouteType.bluetooth:
    case Uac2RouteType.unknown:
      return null;
  }
}

String? _deviceCompatibilityNotice({
  required Uac2DeviceInfo routeDevice,
  required Uac2RouteType routeType,
  required bool hasVolumeControl,
  required bool directUsbRegistered,
}) {
  final notices = <String>[];
  final name = routeDevice.productName.toLowerCase();
  final mfg = routeDevice.manufacturer.toLowerCase();
  final isUsb = routeType == Uac2RouteType.externalUsb || directUsbRegistered;

  if (!hasVolumeControl && isUsb) {
    notices.add(l10n.usbHardwareVolumeUnavailable);
  }

  final mayHaveInput =
      name.contains('mic') ||
      name.contains('microphone') ||
      name.contains('input') ||
      mfg.contains('venture') ||
      mfg.contains('odo');
  if (mayHaveInput && isUsb) {
    notices.add(
      'This device may have audio input capabilities. Android may show a '
      'recording permission prompt when connecting — this is expected and does '
      'not affect playback.',
    );
  }

  if (notices.isEmpty) return null;
  return notices.join(' ');
}

bool _isAndroidStreamingRoute(
  Uac2RouteType routeType, {
  required bool preferredUsbDetected,
  required bool directUsbRegistered,
}) {
  if (directUsbRegistered || preferredUsbDetected) {
    return true;
  }
  return routeType == Uac2RouteType.externalUsb;
}

Uac2RouteType _routeTypeFromString(String? value) {
  switch (value) {
    case 'internal':
      return Uac2RouteType.internalDac;
    case 'usb':
      return Uac2RouteType.externalUsb;
    case 'wired':
      return Uac2RouteType.wired;
    case 'bluetooth':
      return Uac2RouteType.bluetooth;
    case 'dock':
      return Uac2RouteType.dock;
    default:
      return Uac2RouteType.unknown;
  }
}

Uac2VolumeMode _volumeModeFromString(String? value) {
  switch (value) {
    case 'system':
      return Uac2VolumeMode.system;
    case 'hardware':
      return Uac2VolumeMode.hardware;
    case 'software':
      return Uac2VolumeMode.software;
    default:
      return Uac2VolumeMode.unavailable;
  }
}

String _defaultProductNameForRoute(Uac2RouteType routeType) {
  switch (routeType) {
    case Uac2RouteType.internalDac:
      return 'Device DAC';
    case Uac2RouteType.externalUsb:
      return 'USB DAC';
    case Uac2RouteType.wired:
      return 'Wired Output';
    case Uac2RouteType.bluetooth:
      return 'Bluetooth Output';
    case Uac2RouteType.dock:
      return 'Dock Audio';
    case Uac2RouteType.unknown:
      return 'Audio Output';
  }
}

rust_audio.AudioCapabilityType _audioCapabilityTypeFromString(String value) {
  switch (value) {
    case 'usbDac':
      return rust_audio.AudioCapabilityType.usbDac;
    case 'hiResInternal':
      return rust_audio.AudioCapabilityType.hiResInternal;
    default:
      return rust_audio.AudioCapabilityType.standard;
  }
}

typedef Uac2DeviceInfo = rust_uac2.Uac2DeviceInfo;
typedef Uac2VolumeRange = rust_uac2.Uac2VolumeRange;
typedef Uac2ConnectionState = rust_uac2.Uac2ConnectionState;
typedef Uac2FallbackInfo = rust_uac2.Uac2FallbackInfo;
