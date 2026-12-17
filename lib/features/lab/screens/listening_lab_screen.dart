import 'dart:async';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/utils/app_haptics.dart';
import 'package:flick/features/insights/data/insights_data.dart';
import 'package:flick/features/insights/screens/insights_screen.dart';
import 'package:flick/features/lab/lab_song_support.dart';
import 'package:flick/features/lab/widgets/lab_song_picker_sheet.dart';
import 'package:flick/features/settings/widgets/settings_widgets.dart';
import 'package:flick/l10n/settings_l10n.dart';
import 'package:flick/models/song.dart';
import 'package:flick/providers/player_provider.dart';
import 'package:flick/services/rust_audio_service.dart';
import 'package:flick/src/rust/api/lab_api.dart';

enum _LabPhase { setup, prepared, testing, result }

enum _LabMode { song, versions }

enum _LabExperiment { lossy, sampleRate, bitDepth, eq, loudness }

extension on _LabExperiment {
  String get rustKey => switch (this) {
    _LabExperiment.lossy => 'lossy',
    _LabExperiment.sampleRate => 'sample_rate',
    _LabExperiment.bitDepth => 'bit_depth',
    _LabExperiment.eq => 'eq',
    _LabExperiment.loudness => 'loudness',
  };

  String get insightId => switch (this) {
    _LabExperiment.lossy => 'lossless',
    _LabExperiment.sampleRate => 'sample_rates',
    _LabExperiment.bitDepth => 'bit_depth',
    _LabExperiment.eq => 'eq',
    _LabExperiment.loudness => 'loudness',
  };
}

/// Offline, local-only blind comparison on one controlled excerpt.
class ListeningLabScreen extends ConsumerStatefulWidget {
  const ListeningLabScreen({super.key, this.initialSong});

  final Song? initialSong;

  @override
  ConsumerState<ListeningLabScreen> createState() => _ListeningLabScreenState();
}

class _ListeningLabScreenState extends ConsumerState<ListeningLabScreen> {
  static const _minLengthSeconds = 5;
  static const _maxLengthSeconds = 60;
  static const _lossyKbpsOptions = <int>[64, 96, 128, 160, 192, 256];
  static const _eqDbOptions = <int>[3, 6];
  static const _loudnessDbOptions = <int>[2, 3, 6];

  final TextEditingController _startController = TextEditingController(
    text: '0',
  );

  _LabPhase _phase = _LabPhase.setup;
  _LabMode _mode = _LabMode.song;
  _LabExperiment _experiment = _LabExperiment.eq;

  Song? _song;
  Song? _versionSongA;
  Song? _versionSongB;
  String? _filePathA;
  String? _filePathB;
  String? _fileNameA;
  String? _fileNameB;

  int _lossyKbps = 128;
  int? _targetSampleRate;
  int? _targetBitDepth;
  int _eqDb = 3;
  int _loudnessDb = 3;

  int _lengthSeconds = 15;
  int _startSeconds = 0;
  bool _busy = false;
  String? _error;
  LabPrepareInfo? _info;
  LabResult? _result;
  String? _preferred;
  int _trial = 1;
  String _selected = 'a';
  bool _answered = false;
  bool _playing = false;
  double _position = 0.0;
  bool _labMode = false;
  String? _previewChoice;
  Timer? _progressTimer;

  _LabExperiment _preparedExperiment = _LabExperiment.eq;
  int _preparedParameter = 0;
  bool _preparedSongMode = true;
  String _preparedTitle = '';
  String _preparedOriginalMeta = '';
  String _preparedNameA = '';
  String _preparedNameB = '';
  String _preparedVariantSummary = '';
  String _preparedVariantDescription = '';
  String _preparedInsightId = 'eq';

  @override
  void initState() {
    super.initState();
    final initial = widget.initialSong;
    if (initial != null && labSongEligible(initial)) {
      _song = initial;
    } else {
      final current = ref.read(currentSongProvider);
      if (current != null && labSongEligible(current)) {
        _song = current;
      }
    }
    _selectDefaultExperiment();
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    _startController.dispose();
    unawaited(_exitLabMode());
    super.dispose();
  }

  void _setError(String? message) {
    if (!mounted) return;
    setState(() => _error = message);
  }

  List<int> _sampleRateOptions() {
    final source = _song?.sampleRate;
    if (source == null || source <= 32000) return const [];
    const candidates = <int>[22050, 32000, 44100, 48000, 88200];
    final lower = candidates.where((rate) => rate < source).toList();
    if (lower.isEmpty) return const [];
    if (source > 48000) {
      return lower.where((rate) => rate >= 44100).toList();
    }
    return lower.sublist(math.max(0, lower.length - 2));
  }

  List<int> _bitDepthOptions() {
    final source = _song?.bitDepth;
    if (source == null || source <= 8) return const [];
    const candidates = <int>[8, 12, 16];
    return candidates.where((bits) => bits < source).toList();
  }

  bool _isExperimentAvailable(_LabExperiment experiment) {
    final song = _song;
    if (song == null || !labSongEligible(song)) return false;
    return switch (experiment) {
      _LabExperiment.lossy => labSongIsClearlyLossless(song),
      _LabExperiment.sampleRate => _sampleRateOptions().isNotEmpty,
      _LabExperiment.bitDepth => _bitDepthOptions().isNotEmpty,
      _LabExperiment.eq => true,
      _LabExperiment.loudness => true,
    };
  }

  List<_LabExperiment> _availableExperiments() {
    return _LabExperiment.values.where(_isExperimentAvailable).toList();
  }

  void _selectDefaultExperiment() {
    final available = _availableExperiments();
    if (available.isEmpty) {
      _experiment = _LabExperiment.eq;
      return;
    }
    _experiment = available.contains(_LabExperiment.lossy)
        ? _LabExperiment.lossy
        : available.first;
    _syncExperimentParameters();
  }

  void _syncExperimentParameters() {
    final rates = _sampleRateOptions();
    if (rates.isNotEmpty &&
        (_targetSampleRate == null || !rates.contains(_targetSampleRate))) {
      _targetSampleRate = rates.last;
    }
    final depths = _bitDepthOptions();
    if (depths.isNotEmpty &&
        (_targetBitDepth == null || !depths.contains(_targetBitDepth))) {
      _targetBitDepth = depths.last;
    }
    if (!_lossyKbpsOptions.contains(_lossyKbps)) _lossyKbps = 128;
    if (!_eqDbOptions.contains(_eqDb)) _eqDb = 3;
    if (!_loudnessDbOptions.contains(_loudnessDb)) _loudnessDb = 3;
  }

  int get _currentParameter => switch (_experiment) {
    _LabExperiment.lossy => _lossyKbps,
    _LabExperiment.sampleRate => _targetSampleRate ?? 44100,
    _LabExperiment.bitDepth => _targetBitDepth ?? 16,
    _LabExperiment.eq => _eqDb,
    _LabExperiment.loudness => _loudnessDb,
  };

  List<int> _experimentParameterOptions(_LabExperiment experiment) {
    return switch (experiment) {
      _LabExperiment.lossy => _lossyKbpsOptions,
      _LabExperiment.sampleRate => _sampleRateOptions(),
      _LabExperiment.bitDepth => _bitDepthOptions(),
      _LabExperiment.eq => _eqDbOptions,
      _LabExperiment.loudness => _loudnessDbOptions,
    };
  }

  void _setExperimentParameter(int value) {
    setState(() {
      switch (_experiment) {
        case _LabExperiment.lossy:
          _lossyKbps = value;
        case _LabExperiment.sampleRate:
          _targetSampleRate = value;
        case _LabExperiment.bitDepth:
          _targetBitDepth = value;
        case _LabExperiment.eq:
          _eqDb = value;
        case _LabExperiment.loudness:
          _loudnessDb = value;
      }
    });
  }

  String _rateText(int rate) {
    final khz = rate % 1000 == 0
        ? (rate ~/ 1000).toString()
        : (rate / 1000).toStringAsFixed(1);
    return l10n.labKhz(khz);
  }

  String _parameterLabel(_LabExperiment experiment, int value) {
    return switch (experiment) {
      _LabExperiment.lossy => l10n.labKbps(value),
      _LabExperiment.sampleRate => _rateText(value),
      _LabExperiment.bitDepth => l10n.labBits(value),
      _LabExperiment.eq => l10n.labDb(value),
      _LabExperiment.loudness => l10n.labDb(value),
    };
  }

  String _experimentTitle(_LabExperiment experiment) {
    return switch (experiment) {
      _LabExperiment.lossy => l10n.labExperimentLossy,
      _LabExperiment.sampleRate => l10n.labExperimentSampleRate,
      _LabExperiment.bitDepth => l10n.labExperimentBitDepth,
      _LabExperiment.eq => l10n.labExperimentEq,
      _LabExperiment.loudness => l10n.labExperimentLoudness,
    };
  }

  String _experimentDescription(_LabExperiment experiment) {
    return switch (experiment) {
      _LabExperiment.lossy => l10n.labExperimentLossyDesc,
      _LabExperiment.sampleRate => l10n.labExperimentSampleRateDesc,
      _LabExperiment.bitDepth => l10n.labExperimentBitDepthDesc,
      _LabExperiment.eq => l10n.labExperimentEqDesc,
      _LabExperiment.loudness => l10n.labExperimentLoudnessDesc,
    };
  }

  String? _experimentUnavailableReason(_LabExperiment experiment) {
    return switch (experiment) {
      _LabExperiment.lossy => l10n.labUnavailableLossy,
      _LabExperiment.sampleRate => l10n.labUnavailableSampleRate,
      _LabExperiment.bitDepth => l10n.labUnavailableBitDepth,
      _LabExperiment.eq => null,
      _LabExperiment.loudness => null,
    };
  }

  String _experimentSettingTitle(_LabExperiment experiment) {
    return switch (experiment) {
      _LabExperiment.lossy => l10n.labBitrate,
      _LabExperiment.sampleRate => l10n.labSampleRateSetting,
      _LabExperiment.bitDepth => l10n.labBitDepthSetting,
      _LabExperiment.eq => l10n.labEqSetting,
      _LabExperiment.loudness => l10n.labLoudnessSetting,
    };
  }

  IconData _experimentIcon(_LabExperiment experiment) {
    return switch (experiment) {
      _LabExperiment.lossy => LucideIcons.audioLines,
      _LabExperiment.sampleRate => LucideIcons.waves,
      _LabExperiment.bitDepth => LucideIcons.layers,
      _LabExperiment.eq => LucideIcons.slidersHorizontal,
      _LabExperiment.loudness => LucideIcons.volume2,
    };
  }

  String _songMeta(Song song) {
    final parts = <String>[song.fileType.toUpperCase()];
    if (song.sampleRate != null) {
      parts.add(_rateText(song.sampleRate!));
    }
    if (song.bitDepth != null) {
      parts.add(l10n.labBits(song.bitDepth!));
    }
    return parts.join(' · ');
  }

  double _primaryDurationSeconds() {
    if (_mode == _LabMode.song) {
      return _song == null ? 0 : labSongDurationSeconds(_song!);
    }
    final durations = <double>[
      if (_versionSongA != null) labSongDurationSeconds(_versionSongA!),
      if (_versionSongB != null) labSongDurationSeconds(_versionSongB!),
    ];
    if (durations.isEmpty) return 0;
    return durations.reduce(math.min);
  }

  bool get _hasStartSlider => _primaryDurationSeconds() > 0;

  int get _maxStartSeconds {
    final max = _primaryDurationSeconds().floor() - _lengthSeconds;
    return math.max(0, max);
  }

  void _clampStart() {
    if (_hasStartSlider && _startSeconds > _maxStartSeconds) {
      _startSeconds = _maxStartSeconds;
    }
  }

  double _commonStartSeconds() {
    if (_hasStartSlider) return _startSeconds.toDouble();
    final parsed = double.tryParse(_startController.text.trim()) ?? 0.0;
    return parsed.isFinite && parsed >= 0 ? parsed : 0.0;
  }

  double _requestedDurationSeconds() {
    var duration = _lengthSeconds.toDouble();
    final commonStart = _commonStartSeconds();
    final songs = _mode == _LabMode.song
        ? <Song>[?_song]
        : <Song>[?_versionSongA, ?_versionSongB];
    for (final song in songs) {
      final remaining = labSongDurationSeconds(song) - commonStart;
      if (remaining > 0) {
        duration = math.min(duration, remaining);
      }
    }
    return duration.clamp(1.0, _maxLengthSeconds.toDouble()).toDouble();
  }

  bool _sameVersionSelection() {
    final keyA = _versionSongA != null
        ? 'song:${_versionSongA!.id}'
        : _filePathA != null
        ? 'file:$_filePathA'
        : null;
    final keyB = _versionSongB != null
        ? 'song:${_versionSongB!.id}'
        : _filePathB != null
        ? 'file:$_filePathB'
        : null;
    return keyA != null && keyA == keyB;
  }

  bool get _canPrepare {
    if (_busy) return false;
    if (_mode == _LabMode.song) {
      return _song != null && _isExperimentAvailable(_experiment);
    }
    final hasA = _versionSongA != null || _filePathA != null;
    final hasB = _versionSongB != null || _filePathB != null;
    return hasA && hasB && !_sameVersionSelection();
  }

  Future<void> _exitLabMode() async {
    if (!_labMode) return;
    _labMode = false;
    _progressTimer?.cancel();
    _progressTimer = null;
    try {
      await labDispose();
    } catch (_) {
      // Releasing the UI must still hand control back to the player.
    }
    RustAudioService().endLabMode();
  }

  Future<void> _pickFile({required bool isA}) async {
    if (_busy) return;
    try {
      final result = await FilePicker.pickFiles(type: FileType.audio);
      final file = result?.files.single;
      if (file == null) return;
      if (file.path == null) {
        _setError(l10n.labErrorPrepare);
        return;
      }
      if (!mounted) return;
      setState(() {
        if (isA) {
          _filePathA = file.path;
          _fileNameA = file.name;
          _versionSongA = null;
        } else {
          _filePathB = file.path;
          _fileNameB = file.name;
          _versionSongB = null;
        }
        _error = null;
        _clampStart();
      });
    } catch (_) {
      _setError(l10n.labErrorPrepare);
    }
  }

  Future<void> _chooseSong() async {
    if (_busy) return;
    final picked = await showLabSongPickerSheet(
      context,
      title: l10n.labChooseSong,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _song = picked;
      _error = null;
      _clampStart();
      _selectDefaultExperiment();
    });
  }

  Future<void> _chooseVersionSong({required bool isA}) async {
    if (_busy) return;
    final otherSong = isA ? _versionSongB : _versionSongA;
    final picked = await showLabSongPickerSheet(
      context,
      exclude: otherSong,
      suggestionFor: otherSong,
      title: l10n.labUseLibrary,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isA) {
        _versionSongA = picked;
        _filePathA = null;
        _fileNameA = null;
      } else {
        _versionSongB = picked;
        _filePathB = null;
        _fileNameB = null;
      }
      _error = null;
      _clampStart();
    });
  }

  String _prepareError(Object error) {
    final text = error.toString().toLowerCase();
    if (text.contains('casting') ||
        text.contains('owns audio output') ||
        text.contains('before starting')) {
      return l10n.labErrorAudioBusy;
    }
    if (text.contains('network_source') || text.contains('network')) {
      return l10n.labErrorNetwork;
    }
    if (text.contains('missing_file') ||
        text.contains('empty_excerpt') ||
        text.contains('invalid_start') ||
        text.contains('invalid_duration')) {
      return l10n.labErrorFile;
    }
    if (text.contains('invalid_parameter') ||
        text.contains('unsupported_experiment')) {
      return l10n.labErrorParameter;
    }
    if (text.contains('unsupported_format') ||
        text.contains('unsupported_bit_depth')) {
      return l10n.labErrorUnsupported;
    }
    return l10n.labErrorPrepare;
  }

  String _variantSummary(_LabExperiment experiment, int parameter) {
    return '${_experimentTitle(experiment)} · '
        '${_parameterLabel(experiment, parameter)}';
  }

  Future<void> _prepare() async {
    if (!_canPrepare) return;
    final startCommon = _commonStartSeconds();
    if (!startCommon.isFinite || startCommon < 0) {
      _setError(l10n.labErrorPrepare);
      return;
    }
    final duration = _requestedDurationSeconds();
    AppHaptics.tap();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final player = ref.read(playerServiceProvider);
      await player.prepareForListeningLab();
      RustAudioService().beginLabMode();
      _labMode = true;

      final LabPrepareInfo info;
      if (_mode == _LabMode.song) {
        final song = _song!;
        final path = await player.resolvePathForListeningLab(song);
        final start = startCommon + labSongBaseOffsetSeconds(song);
        final parameter = _currentParameter;
        info = await labPrepareExperiment(
          path: path,
          startSecs: start,
          durationSecs: duration,
          experiment: _experiment.rustKey,
          parameter: parameter.toDouble(),
        );
        _preparedExperiment = _experiment;
        _preparedParameter = parameter;
        _preparedSongMode = true;
        _preparedTitle = song.title;
        _preparedOriginalMeta = _songMeta(song);
        _preparedVariantSummary = _variantSummary(_experiment, parameter);
        _preparedVariantDescription = _experimentDescription(_experiment);
        _preparedInsightId = _experiment.insightId;
      } else {
        final songA = _versionSongA;
        final songB = _versionSongB;
        final pathA = songA != null
            ? await player.resolvePathForListeningLab(songA)
            : _filePathA!;
        final pathB = songB != null
            ? await player.resolvePathForListeningLab(songB)
            : _filePathB!;
        final startA = songA != null
            ? startCommon + labSongBaseOffsetSeconds(songA)
            : startCommon;
        final startB = songB != null
            ? startCommon + labSongBaseOffsetSeconds(songB)
            : startCommon;
        info = await labPrepareVersions(
          pathA: pathA,
          pathB: pathB,
          startASecs: startA,
          startBSecs: startB,
          durationSecs: duration,
        );
        _preparedExperiment = _LabExperiment.lossy;
        _preparedParameter = 0;
        _preparedSongMode = false;
        _preparedTitle = l10n.labModeVersions;
        _preparedNameA = songA?.title ?? _fileNameA ?? l10n.labFileA;
        _preparedNameB = songB?.title ?? _fileNameB ?? l10n.labFileB;
        _preparedInsightId = songA != null && labSongIsClearlyLossless(songA)
            ? 'lossless'
            : 'loudness';
      }
      if (!mounted) return;
      setState(() {
        _info = info;
        _phase = _LabPhase.prepared;
        _previewChoice = null;
        _position = 0.0;
        _playing = false;
        _preferred = null;
        _result = null;
      });
    } catch (error) {
      await _exitLabMode();
      _setError(_prepareError(error));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  void _startProgressTimer() {
    _progressTimer?.cancel();
    _progressTimer = Timer.periodic(
      const Duration(milliseconds: 150),
      (_) => _tick(),
    );
  }

  void _stopProgressTimer() {
    _progressTimer?.cancel();
    _progressTimer = null;
  }

  void _tick() {
    final progress = labGetProgress();
    if (!mounted) return;
    if (_phase == _LabPhase.prepared &&
        _previewChoice != null &&
        !progress.playing) {
      _stopProgressTimer();
      setState(() {
        _previewChoice = null;
        _position = 0.0;
        _playing = false;
      });
      return;
    }
    setState(() {
      _position = progress.positionSecs;
      _playing = progress.playing;
    });
  }

  Future<void> _preview(String choice) async {
    if (_busy) return;
    AppHaptics.tap();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await labPreview(choice: choice);
      if (!mounted) return;
      setState(() => _previewChoice = choice);
      _startProgressTimer();
      _tick();
    } catch (_) {
      _setError(l10n.labErrorPlayback);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _stopPreview() async {
    if (_busy) return;
    AppHaptics.tap();
    try {
      await labPreviewStop();
      _stopProgressTimer();
      if (!mounted) return;
      setState(() {
        _previewChoice = null;
        _playing = false;
        _position = 0.0;
      });
    } catch (_) {
      _setError(l10n.labErrorPlayback);
    }
  }

  Future<void> _startTest() async {
    if (_busy) return;
    AppHaptics.tap();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_previewChoice != null) {
        await labPreviewStop();
      }
      _stopProgressTimer();
      await labStart();
      if (!mounted) return;
      setState(() {
        _phase = _LabPhase.testing;
        _trial = 1;
        _selected = 'a';
        _answered = false;
        _result = null;
        _preferred = null;
        _error = null;
        _position = 0.0;
        _previewChoice = null;
      });
      _startProgressTimer();
      _tick();
    } catch (_) {
      _setError(l10n.labErrorPlayback);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _startPreference() async {
    if (_busy) return;
    AppHaptics.tap();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_previewChoice != null) {
        await labPreviewStop();
      }
      _stopProgressTimer();
      await labStartPreference();
      if (!mounted) return;
      setState(() {
        _phase = _LabPhase.testing;
        _selected = 'a';
        _answered = false;
        _result = null;
        _preferred = null;
        _error = null;
        _position = 0.0;
        _previewChoice = null;
      });
      _startProgressTimer();
      _tick();
    } catch (_) {
      _setError(l10n.labErrorPlayback);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _select(String choice) async {
    if (_busy || _answered) return;
    AppHaptics.tap();
    setState(() {
      _selected = choice;
      _error = null;
    });
    try {
      await labSelect(choice: choice);
      final progress = labGetProgress();
      if (!progress.playing) {
        await labReplay();
      }
      _tick();
    } catch (_) {
      _setError(l10n.labErrorPlayback);
    }
  }

  Future<void> _replay() async {
    if (_busy || _answered) return;
    AppHaptics.tap();
    try {
      await labReplay();
      _tick();
    } catch (_) {
      _setError(l10n.labErrorPlayback);
    }
  }

  Future<void> _finishPreference(String choice) async {
    if (_busy) return;
    AppHaptics.tap();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await labFinishPreference();
      _stopProgressTimer();
      if (!mounted) return;
      setState(() {
        _preferred = choice;
        _phase = _LabPhase.result;
        _playing = false;
        _position = 0.0;
      });
    } catch (_) {
      _setError(l10n.labErrorAnswer);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _answer(String choice) async {
    if (_busy || _answered) return;
    AppHaptics.tap();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await labAnswer(choice: choice);
      if (!mounted) return;
      setState(() {
        _answered = true;
        _result = result;
        if (result != null) {
          _phase = _LabPhase.result;
          _playing = false;
          _stopProgressTimer();
        }
      });
    } catch (_) {
      _setError(l10n.labErrorAnswer);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _nextTrial() async {
    if (_busy || !_answered) return;
    AppHaptics.tap();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await labNextTrial();
      if (!mounted) return;
      setState(() {
        _trial += 1;
        _selected = 'a';
        _answered = false;
        _error = null;
        _position = 0.0;
      });
      _tick();
    } catch (_) {
      _setError(l10n.labErrorPlayback);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _backToSetup() async {
    AppHaptics.tap();
    _stopProgressTimer();
    await _exitLabMode();
    if (!mounted) return;
    setState(() {
      _phase = _LabPhase.setup;
      _info = null;
      _result = null;
      _preferred = null;
      _answered = false;
      _playing = false;
      _position = 0.0;
      _previewChoice = null;
      _error = null;
      _busy = false;
    });
  }

  Future<void> _done() async {
    AppHaptics.tap();
    _stopProgressTimer();
    await _exitLabMode();
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  String _formatTime(num seconds) {
    final total = seconds.isFinite && seconds > 0 ? seconds.round() : 0;
    final minutes = total ~/ 60;
    final secs = (total % 60).toString().padLeft(2, '0');
    return '$minutes:$secs';
  }

  void _setMode(_LabMode mode) {
    if (_busy || _mode == mode) return;
    AppHaptics.tap();
    setState(() {
      _mode = mode;
      _error = null;
      _clampStart();
    });
  }

  void _setLength(int seconds) {
    setState(() {
      _lengthSeconds = seconds;
      _clampStart();
    });
  }

  @override
  Widget build(BuildContext context) {
    return SettingsScaffold(
      title: l10n.listeningLab,
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: _phase == _LabPhase.setup ? 960 : 600,
          ),
          child: Padding(
            padding: const EdgeInsets.only(
              bottom: AppConstants.navBarHeight + 40,
            ),
            child: switch (_phase) {
              _LabPhase.setup => _buildSetup(context),
              _LabPhase.prepared => _buildPrepared(context),
              _LabPhase.testing => _buildTesting(context),
              _LabPhase.result => _buildResult(context),
            },
          ),
        ),
      ),
    );
  }

  Widget _buildIntro(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppConstants.spacingXs),
      child: Text(
        l10n.labIntro,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: context.adaptiveTextSecondary,
          height: 1.45,
        ),
      ),
    );
  }

  Widget _buildModeSelector(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.onSurface.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(AppConstants.radiusLg),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final mode in _LabMode.values)
                Expanded(
                  child: Semantics(
                    selected: _mode == mode,
                    button: true,
                    child: Material(
                      color: _mode == mode
                          ? colors.primary
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusMd,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: ValueKey('lab-mode-${mode.name}'),
                        onTap: _busy ? null : () => _setMode(mode),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 48),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.all(8),
                          child: Text(
                            mode == _LabMode.song
                                ? l10n.labModeSong
                                : l10n.labModeVersions,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  color: _mode == mode
                                      ? colors.onPrimary
                                      : context.adaptiveTextSecondary,
                                ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSongTile(BuildContext context) {
    final song = _song;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const ValueKey('lab-song-tile'),
        onTap: _busy ? null : _chooseSong,
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingMd),
          child: Row(
            children: [
              const SettingsIcon(icon: LucideIcons.music),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song?.title ?? l10n.labChooseSong,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: context.adaptiveTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      song != null
                          ? '${song.artist} · ${_songMeta(song)}'
                          : l10n.labSong,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              Tooltip(
                message: song == null ? l10n.labChooseSong : l10n.labChangeSong,
                child: Icon(
                  LucideIcons.chevronRight,
                  size: 20,
                  color: context.adaptiveTextTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVersionTile({required BuildContext context, required bool isA}) {
    final song = isA ? _versionSongA : _versionSongB;
    final filePath = isA ? _filePathA : _filePathB;
    final fileName = isA ? _fileNameA : _fileNameB;
    final label = isA ? l10n.labFileA : l10n.labFileB;
    final subtitle = song != null
        ? '${song.title} · ${_songMeta(song)}'
        : filePath != null
        ? fileName ?? filePath
        : l10n.labUseLibrary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: ValueKey(isA ? 'lab-version-a-tile' : 'lab-version-b-tile'),
        onTap: _busy ? null : () => _chooseVersionSong(isA: isA),
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingMd),
          child: Row(
            children: [
              SettingsIcon(
                icon: isA ? LucideIcons.fileAudio : LucideIcons.fileAudio2,
              ),
              const SizedBox(width: AppConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: context.adaptiveTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _busy ? null : () => _pickFile(isA: isA),
                tooltip: l10n.labPickFileFromDevice,
                icon: Icon(
                  LucideIcons.folderOpen,
                  size: 20,
                  color: context.adaptiveTextTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExperimentRow(BuildContext context, _LabExperiment experiment) {
    final available = _isExperimentAvailable(experiment);
    final selected = _experiment == experiment;
    return Material(
      color: selected
          ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.10)
          : Colors.transparent,
      child: InkWell(
        key: ValueKey('lab-experiment-${experiment.name}'),
        onTap: available && !_busy
            ? () => setState(() {
                _experiment = experiment;
                _syncExperimentParameters();
                _error = null;
              })
            : null,
        child: Opacity(
          opacity: available ? 1.0 : 0.55,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.spacingMd,
              vertical: AppConstants.spacingSm,
            ),
            child: Row(
              children: [
                Icon(
                  _experimentIcon(experiment),
                  size: 21,
                  color: selected
                      ? Theme.of(context).colorScheme.primary
                      : context.adaptiveTextSecondary,
                ),
                const SizedBox(width: AppConstants.spacingSm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _experimentTitle(experiment),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(color: context.adaptiveTextPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        available
                            ? _experimentDescription(experiment)
                            : _experimentUnavailableReason(experiment) ??
                                  l10n.labExperimentUnavailable,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.adaptiveTextSecondary,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppConstants.spacingSm),
                if (selected)
                  Icon(
                    LucideIcons.circleCheck,
                    size: 20,
                    color: Theme.of(context).colorScheme.primary,
                  )
                else
                  Icon(
                    LucideIcons.circle,
                    size: 20,
                    color: context.adaptiveTextTertiary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExperimentSection(BuildContext context) {
    final available = _availableExperiments();
    if (_song == null || available.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppConstants.spacingLg),
        SettingsSectionHeader(l10n.labExperiment),
        SettingsCard(
          children: [
            for (var i = 0; i < _LabExperiment.values.length; i++) ...[
              if (i > 0) const Divider(height: 1, indent: 49, endIndent: 16),
              _buildExperimentRow(context, _LabExperiment.values[i]),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildParameters(BuildContext context) {
    final options = _experimentParameterOptions(_experiment);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsSectionHeader(_experimentSettingTitle(_experiment)),
        Wrap(
          spacing: AppConstants.spacingXs,
          runSpacing: 4,
          children: [
            for (final option in options)
              ChoiceChip(
                key: ValueKey('lab-param-$option'),
                showCheckmark: false,
                label: Text(_parameterLabel(_experiment, option)),
                selected: _currentParameter == option,
                onSelected: _busy
                    ? null
                    : (_) => _setExperimentParameter(option),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildStartControl(BuildContext context) {
    if (_hasStartSlider) {
      final max = _maxStartSeconds;
      return SliderSetting(
        key: const ValueKey('lab-start-slider'),
        icon: LucideIcons.play,
        title: l10n.labStartPosition,
        subtitle: _formatTime(max),
        value: math.min(_startSeconds, max).toDouble(),
        displayValue: _formatTime(_startSeconds),
        min: 0,
        max: math.max(1, max).toDouble(),
        divisions: math.max(1, max),
        onChanged: _busy || max <= 0
            ? null
            : (value) => setState(() {
                _startSeconds = value.round().clamp(0, max);
              }),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      child: TextField(
        controller: _startController,
        enabled: !_busy,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: Theme.of(
          context,
        ).textTheme.bodyLarge?.copyWith(color: context.adaptiveTextPrimary),
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          prefixIcon: const Icon(LucideIcons.play, size: 18),
          labelText: l10n.labStartSeconds,
          labelStyle: TextStyle(color: context.adaptiveTextSecondary),
        ),
      ),
    );
  }

  Widget _buildSetup(BuildContext context) {
    final source = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_mode == _LabMode.song)
          SettingsCard(children: [_buildSongTile(context)])
        else
          SettingsCard(
            children: [
              _buildVersionTile(context: context, isA: true),
              const SettingsDivider(),
              _buildVersionTile(context: context, isA: false),
            ],
          ),
        if (_mode == _LabMode.song) _buildExperimentSection(context),
      ],
    );
    final controls = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_mode == _LabMode.song &&
            _song != null &&
            _availableExperiments().isNotEmpty) ...[
          _buildParameters(context),
          const SizedBox(height: AppConstants.spacingMd),
        ],
        SettingsCard(
          children: [
            if (_mode == _LabMode.versions || _song != null) ...[
              _buildStartControl(context),
              const SettingsDivider(),
            ],
            SliderSetting(
              key: const ValueKey('lab-length-slider'),
              icon: LucideIcons.timer,
              title: l10n.labLength,
              subtitle:
                  '${l10n.labSeconds(_minLengthSeconds)} – '
                  '${l10n.labSeconds(_maxLengthSeconds)}',
              value: _lengthSeconds.toDouble(),
              displayValue: l10n.labSeconds(_lengthSeconds),
              min: _minLengthSeconds.toDouble(),
              max: _maxLengthSeconds.toDouble(),
              divisions: _maxLengthSeconds - _minLengthSeconds,
              onChanged: _busy ? null : (value) => _setLength(value.round()),
            ),
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: AppConstants.spacingMd),
          _ErrorText(message: _error!),
        ],
        const SizedBox(height: AppConstants.spacingLg),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
            onPressed: _canPrepare ? _prepare : null,
            icon: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(LucideIcons.ear),
            label: Text(_busy ? l10n.labPreparing : l10n.labPrepare),
          ),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildIntro(context),
        const SizedBox(height: AppConstants.spacingMd),
        _buildModeSelector(context),
        const SizedBox(height: AppConstants.spacingMd),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 720) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  source,
                  const SizedBox(height: AppConstants.spacingMd),
                  controls,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: source),
                const SizedBox(width: AppConstants.spacingLg),
                Expanded(child: controls),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildPreviewCard(BuildContext context) {
    final duration = _info?.durationSecs ?? 0.0;
    final previewing = _previewChoice != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsSectionHeader(l10n.labPreview),
        SettingsCard(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppConstants.spacingLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (previewing || _position > 0) ...[
                    LinearProgressIndicator(
                      value: duration > 0
                          ? (_position / duration).clamp(0.0, 1.0)
                          : 0.0,
                    ),
                    const SizedBox(height: AppConstants.spacingSm),
                    Text(
                      '${_formatTime(_position)} / ${_formatTime(duration)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingSm),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _busy ? null : () => _preview('a'),
                          child: Text(l10n.labPreviewA),
                        ),
                      ),
                      const SizedBox(width: AppConstants.spacingSm),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _busy ? null : () => _preview('b'),
                          child: Text(l10n.labPreviewB),
                        ),
                      ),
                    ],
                  ),
                  if (previewing) ...[
                    const SizedBox(height: AppConstants.spacingSm),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : _stopPreview,
                        icon: const Icon(LucideIcons.square, size: 16),
                        label: Text(l10n.labPreviewStop),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPrepared(BuildContext context) {
    final isLoudness =
        _preparedSongMode && _preparedExperiment == _LabExperiment.loudness;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsCard(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppConstants.spacingLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const SettingsIcon(icon: LucideIcons.check),
                      const SizedBox(width: AppConstants.spacingSm),
                      Expanded(
                        child: Text(
                          l10n.labReadyTitle,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(color: context.adaptiveTextPrimary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spacingSm),
                  Text(
                    isLoudness
                        ? l10n.labLoudnessBiasInfo(_preparedParameter)
                        : l10n.labReadyDetail,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.adaptiveTextSecondary,
                      height: 1.45,
                    ),
                  ),
                  if (_info != null) ...[
                    const SizedBox(height: AppConstants.spacingSm),
                    Text(
                      '${_formatTime(_info!.durationSecs)} · '
                      '${_rateText(_info!.sampleRate)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spacingLg),
        _buildPreviewCard(context),
        if (_error != null) ...[
          const SizedBox(height: AppConstants.spacingMd),
          _ErrorText(message: _error!),
        ],
        const SizedBox(height: AppConstants.spacingLg),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _busy
                ? null
                : (isLoudness ? _startPreference : _startTest),
            icon: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(LucideIcons.play),
            label: Text(
              isLoudness ? l10n.labStartPreference : l10n.labStartTest,
            ),
          ),
        ),
        const SizedBox(height: AppConstants.spacingSm),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: _busy ? null : _backToSetup,
            child: Text(l10n.labChangeFiles),
          ),
        ),
      ],
    );
  }

  Widget _buildChoiceButton({
    required BuildContext context,
    required String label,
    required String value,
  }) {
    final selected = _selected == value;
    return Expanded(
      child: OutlinedButton(
        onPressed: _answered || _busy ? null : () => _select(value),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: AppConstants.spacingLg),
          textStyle: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          ),
          backgroundColor: selected
              ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.2)
              : null,
          side: BorderSide(
            color: selected
                ? Theme.of(context).colorScheme.primary
                : context.adaptiveTextTertiary.withValues(alpha: 0.4),
          ),
        ),
        child: Text(label),
      ),
    );
  }

  Widget _buildProgressCard(BuildContext context, {required String hint}) {
    final duration = _info?.durationSecs ?? 0.0;
    return SettingsCard(
      children: [
        Padding(
          padding: const EdgeInsets.all(AppConstants.spacingLg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LinearProgressIndicator(
                value: duration > 0
                    ? (_position / duration).clamp(0.0, 1.0)
                    : 0.0,
              ),
              const SizedBox(height: AppConstants.spacingSm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formatTime(_position),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.adaptiveTextTertiary,
                    ),
                  ),
                  Text(
                    _formatTime(duration),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.adaptiveTextTertiary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spacingSm),
              Text(
                hint,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.adaptiveTextTertiary,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPreferenceTesting(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsSectionHeader(l10n.labExperimentLoudness),
        Text(
          l10n.labPreferenceHint,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: context.adaptiveTextSecondary,
            height: 1.45,
          ),
        ),
        const SizedBox(height: AppConstants.spacingLg),
        _buildProgressCard(context, hint: l10n.labListenHint),
        const SizedBox(height: AppConstants.spacingMd),
        Row(
          children: [
            _buildChoiceButton(
              context: context,
              label: l10n.labButtonA,
              value: 'a',
            ),
            const SizedBox(width: AppConstants.spacingSm),
            _buildChoiceButton(
              context: context,
              label: l10n.labButtonB,
              value: 'b',
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spacingMd),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _busy || _playing ? null : _replay,
            icon: const Icon(LucideIcons.rotateCcw, size: 18),
            label: Text(l10n.labReplay),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: AppConstants.spacingMd),
          _ErrorText(message: _error!),
        ],
        const SizedBox(height: AppConstants.spacingLg),
        Row(
          children: [
            Expanded(
              child: FilledButton.tonal(
                onPressed: _busy ? null : () => _finishPreference('a'),
                child: Text(l10n.labPreferA),
              ),
            ),
            const SizedBox(width: AppConstants.spacingSm),
            Expanded(
              child: FilledButton.tonal(
                onPressed: _busy ? null : () => _finishPreference('b'),
                child: Text(l10n.labPreferB),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAbxTesting(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsSectionHeader(l10n.labTrialLabel(_trial, 10)),
        Row(
          spacing: 4,
          children: [
            for (var i = 1; i <= 10; i++)
              Expanded(
                child: Container(
                  height: 5,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3),
                    color: i <= _trial
                        ? Theme.of(context).colorScheme.primary
                        : context.adaptiveTextTertiary.withValues(alpha: 0.25),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppConstants.spacingMd),
        Text(
          l10n.labTestHint,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: context.adaptiveTextSecondary,
            height: 1.45,
          ),
        ),
        const SizedBox(height: AppConstants.spacingLg),
        _buildProgressCard(context, hint: l10n.labListenHint),
        const SizedBox(height: AppConstants.spacingMd),
        Row(
          children: [
            _buildChoiceButton(
              context: context,
              label: l10n.labButtonA,
              value: 'a',
            ),
            const SizedBox(width: AppConstants.spacingSm),
            _buildChoiceButton(
              context: context,
              label: l10n.labButtonB,
              value: 'b',
            ),
            const SizedBox(width: AppConstants.spacingSm),
            _buildChoiceButton(
              context: context,
              label: l10n.labButtonX,
              value: 'x',
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spacingMd),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _busy || _answered || _playing ? null : _replay,
            icon: const Icon(LucideIcons.rotateCcw, size: 18),
            label: Text(l10n.labReplay),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: AppConstants.spacingMd),
          _ErrorText(message: _error!),
        ],
        const SizedBox(height: AppConstants.spacingLg),
        if (!_answered) ...[
          Text(
            l10n.labAnswerPrompt,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: context.adaptiveTextPrimary,
            ),
          ),
          const SizedBox(height: AppConstants.spacingSm),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonal(
                  onPressed: _busy ? null : () => _answer('a'),
                  child: Text(l10n.labXWasA),
                ),
              ),
              const SizedBox(width: AppConstants.spacingSm),
              Expanded(
                child: FilledButton.tonal(
                  onPressed: _busy ? null : () => _answer('b'),
                  child: Text(l10n.labXWasB),
                ),
              ),
            ],
          ),
        ] else ...[
          Text(
            l10n.labTrialAnswered,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: context.adaptiveTextSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _busy ? null : _nextTrial,
              child: Text(l10n.labNextTrial),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTesting(BuildContext context) {
    final isLoudness =
        _preparedSongMode && _preparedExperiment == _LabExperiment.loudness;
    if (isLoudness) return _buildPreferenceTesting(context);
    return _buildAbxTesting(context);
  }

  Widget _buildWhatCompared(BuildContext context) {
    final info = _info;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsSectionHeader(l10n.labWhatCompared),
        SettingsCard(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppConstants.spacingLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_preparedSongMode) ...[
                    Text(
                      _preparedTitle,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: context.adaptiveTextPrimary,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingSm),
                    Text(
                      l10n.labOriginal,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                    Text(
                      _preparedOriginalMeta,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.adaptiveTextSecondary,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingSm),
                    Text(
                      l10n.labTransformed,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                    Text(
                      _preparedVariantSummary,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.adaptiveTextSecondary,
                      ),
                    ),
                    if (_preparedVariantDescription.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        _preparedVariantDescription,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.adaptiveTextTertiary,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ] else ...[
                    Text(
                      _preparedNameA,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.adaptiveTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _preparedNameB,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.adaptiveTextSecondary,
                      ),
                    ),
                  ],
                  if (info != null) ...[
                    const SizedBox(height: AppConstants.spacingSm),
                    Text(
                      '${_formatTime(info.durationSecs)} · '
                      '${_rateText(info.sampleRate)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextTertiary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _preparedSongMode &&
                              _preparedExperiment == _LabExperiment.loudness
                          ? l10n.labLoudnessBiasInfo(_preparedParameter)
                          : info.loudnessMatched
                          ? l10n.labLoudnessMatched(
                              info.loudnessTargetLufs.toStringAsFixed(1),
                            )
                          : l10n.labReadyDetail,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextTertiary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildInsightLink(BuildContext context) {
    final topic = insightTopicById(_preparedInsightId);
    if (topic == null) return const SizedBox.shrink();
    return Column(
      children: [
        const SizedBox(height: AppConstants.spacingLg),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () {
              AppHaptics.tap();
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => InsightDetailScreen(topic: topic),
                ),
              );
            },
            child: Text(l10n.labOpenInsight),
          ),
        ),
      ],
    );
  }

  Widget _buildResult(BuildContext context) {
    final isLoudness =
        _preparedSongMode && _preparedExperiment == _LabExperiment.loudness;
    final result = _result;
    if (!isLoudness && result == null) return const SizedBox.shrink();
    final ratio = result == null || result.total == 0
        ? 0.0
        : result.identified / result.total;
    final interpretation = ratio >= 0.9
        ? l10n.labResultStrong
        : ratio >= 0.6
        ? l10n.labResultMixed
        : l10n.labResultNoStrong;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsSectionHeader(l10n.labDone),
        SettingsCard(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppConstants.spacingLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isLoudness) ...[
                    Text(
                      l10n.labPreferenceResult(_preferred == 'a' ? 'A' : 'B'),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: context.adaptiveTextPrimary,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingSm),
                    Text(
                      l10n.labPreferenceReveal(_preparedParameter),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.adaptiveTextSecondary,
                        height: 1.45,
                      ),
                    ),
                  ] else ...[
                    Text(
                      l10n.labResultIdentified(
                        result!.identified,
                        result.total,
                      ),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: context.adaptiveTextPrimary,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    LinearProgressIndicator(
                      value: ratio,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(3),
                    ),
                    const SizedBox(height: AppConstants.spacingSm),
                    Text(
                      interpretation,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.adaptiveTextSecondary,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacingSm),
                    Text(
                      l10n.labResultNote,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.adaptiveTextTertiary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spacingLg),
        _buildWhatCompared(context),
        _buildInsightLink(context),
        const SizedBox(height: AppConstants.spacingLg),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _busy ? null : _backToSetup,
            child: Text(l10n.labTryAnother),
          ),
        ),
        const SizedBox(height: AppConstants.spacingSm),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: _busy ? null : _done,
            child: Text(l10n.labDone),
          ),
        ),
      ],
    );
  }
}

class _ErrorText extends StatelessWidget {
  const _ErrorText({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppConstants.spacingXs),
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.error,
          height: 1.4,
        ),
      ),
    );
  }
}
