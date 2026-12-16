import 'dart:io';

/// Structured timing, milestone, and memory trace for one folder scan.
///
/// Collection is intentionally cheap: it keeps a handful of maps and reads
/// RSS only at stage boundaries. The service decides whether to emit the
/// summary (currently developer mode only), so instrumentation itself does
/// not change scan behavior or persistence.
class ScanBaselineTrace {
  ScanBaselineTrace({
    required this.folderUri,
    required this.displayName,
    required this.mode,
    this.onComplete,
    DateTime Function()? clock,
    Duration Function()? elapsedReader,
    int Function()? currentRssReader,
    int Function()? maxRssReader,
  }) : _startedAt = (clock ?? DateTime.now)(),
       _elapsedReader = elapsedReader,
       _currentRssReader = currentRssReader,
       _maxRssReader = maxRssReader,
       _stopwatch = Stopwatch()..start() {
    _sampleMemory();
    _startRssBytes = _currentRssBytes;
    _peakObservedRssBytes = _currentRssBytes;
  }

  final String folderUri;
  final String displayName;
  final String mode;
  final void Function(ScanBaselineTrace trace)? onComplete;
  final DateTime _startedAt;
  final Duration Function()? _elapsedReader;
  final int Function()? _currentRssReader;
  final int Function()? _maxRssReader;
  final Stopwatch _stopwatch;

  final Map<String, Duration> _stageDurations = {};
  final Map<String, int> _stageItems = {};
  final Map<String, Duration> _backgroundDurations = {};
  final Map<String, int> _backgroundFailures = {};
  final Map<String, int> _activeBackground = {};
  final Set<String> _engines = {};
  final Map<String, int> _counters = {};
  Map<String, Object?>? _schedulerMetrics;

  int _startRssBytes = 0;
  int _currentRssBytes = 0;
  int _peakObservedRssBytes = 0;
  int _maxRssBytes = 0;
  int _pendingBackground = 0;

  Duration? _foregroundDuration;
  Duration? _firstTrackCommittedAt;
  Duration? _firstTrackAvailableAt;
  Duration? _firstBrowsableBatchAt;
  Duration? _enrichmentCompletedAt;
  int _availableTracks = 0;
  Duration? _cancelRequestedAt;
  Duration? _cancelledAt;
  int? _firstBatchSongs;
  String? _outcome;
  bool _foregroundFinished = false;
  bool _finalized = false;

  bool get isFinalized => _finalized;
  int get pendingBackgroundTasks => _pendingBackground;

  Duration get _elapsed => _elapsedReader?.call() ?? _stopwatch.elapsed;

  void markEngine(String engine) {
    if (engine.isNotEmpty) _engines.add(engine);
  }

  void setOutcome(String outcome) {
    _outcome ??= outcome;
  }

  void setCounter(String name, int value) {
    _counters[name] = value;
  }

  void addCounter(String name, [int delta = 1]) {
    _counters[name] = (_counters[name] ?? 0) + delta;
  }

  /// Attaches the latest scheduler budget/queue/cancellation snapshot. Kept
  /// separate from [counters] so existing baseline fixtures remain valid.
  void recordSchedulerMetrics(Map<String, Object?> metrics) {
    _schedulerMetrics = Map<String, Object?>.from(metrics);
  }

  void recordStage(String stage, Duration elapsed, {int? items}) {
    _stageDurations[stage] =
        (_stageDurations[stage] ?? Duration.zero) + elapsed;
    if (items != null) {
      _stageItems[stage] = (_stageItems[stage] ?? 0) + items;
    }
    _sampleMemory();
  }

  /// Records how many tracks are currently available to browse and play.
  ///
  /// This is independent of optional enrichment that may still be running in
  /// the background, so baselines can separate availability from completion.
  void markTracksAvailable(int count) {
    if (count <= _availableTracks) return;
    _availableTracks = count;
    _firstTrackAvailableAt ??= _elapsed;
    _sampleMemory();
  }

  /// Marks the first committed batch containing tracks from this scan.
  ///
  /// [availableTracks] is the cumulative number of tracks readable by the
  /// library at this point; when omitted, the committed batch size is used as
  /// a lower bound. The first browsable batch is inferred by the library
  /// revision refresh that follows the commit, so for now the milestones are
  /// recorded together while [firstTrackAvailableMs] tracks the data layer.
  void markBatchCommitted(int songsInBatch, {int? availableTracks}) {
    if (songsInBatch <= 0) return;
    final elapsed = _elapsed;
    _firstTrackCommittedAt ??= elapsed;
    markTracksAvailable(availableTracks ?? songsInBatch);
    if (_firstBrowsableBatchAt == null) {
      _firstBrowsableBatchAt = elapsed;
      _firstBatchSongs = songsInBatch;
    }
    _sampleMemory();
  }

  void markCancelRequested() {
    _cancelRequestedAt ??= _elapsed;
    if (!_foregroundFinished) _outcome = 'cancelled';
  }

  void markCancelledObserved() {
    _cancelledAt ??= _elapsed;
    if (!_foregroundFinished) _outcome = 'cancelled';
    _sampleMemory();
  }

  void backgroundStarted(String label) {
    _pendingBackground++;
    _activeBackground[label] = (_activeBackground[label] ?? 0) + 1;
    _sampleMemory();
  }

  void backgroundFinished(
    String label,
    Duration elapsed, {
    bool failed = false,
  }) {
    final active = _activeBackground[label] ?? 0;
    if (active <= 0) {
      return;
    }
    _activeBackground[label] = active - 1;
    _pendingBackground = (_pendingBackground - 1).clamp(0, 1 << 30);
    _backgroundDurations[label] =
        (_backgroundDurations[label] ?? Duration.zero) + elapsed;
    if (failed) {
      _backgroundFailures[label] = (_backgroundFailures[label] ?? 0) + 1;
    }
    _sampleMemory();
    _maybeComplete();
  }

  void completeForeground() {
    if (_foregroundFinished) return;
    _foregroundFinished = true;
    _foregroundDuration = _elapsed;
    _sampleMemory();
    _maybeComplete();
  }

  void _maybeComplete() {
    if (_finalized || !_foregroundFinished || _pendingBackground > 0) return;
    _finalized = true;
    _enrichmentCompletedAt = _elapsed;
    _sampleMemory();
    onComplete?.call(this);
  }

  void _sampleMemory() {
    _currentRssBytes = _readRss(_currentRssReader, _currentRss);
    if (_currentRssBytes > _peakObservedRssBytes) {
      _peakObservedRssBytes = _currentRssBytes;
    }
    final maxRss = _readRss(_maxRssReader, _maxRss);
    if (maxRss > _maxRssBytes) _maxRssBytes = maxRss;
  }

  static int _readRss(int Function()? reader, int Function() fallback) {
    try {
      return reader?.call() ?? fallback();
    } catch (_) {
      return 0;
    }
  }

  static int _currentRss() => ProcessInfo.currentRss;

  static int _maxRss() => ProcessInfo.maxRss;

  Map<String, Object?> toJson() {
    double? ms(Duration? value) => value == null ? null : _milliseconds(value);

    return {
      'schema': 1,
      'folder': displayName,
      'mode': mode,
      'engines': _engines.toList(growable: false),
      'outcome': _outcome ?? 'incomplete',
      'startedAt': _startedAt.toUtc().toIso8601String(),
      'foregroundMs': _milliseconds(_foregroundDuration ?? _elapsed),
      'durationMs': _milliseconds(
        _enrichmentCompletedAt ??
            (_foregroundFinished ? _foregroundDuration! : _elapsed),
      ),
      'stageMs': {
        for (final entry in _stageDurations.entries)
          entry.key: _milliseconds(entry.value),
      },
      if (_stageItems.isNotEmpty)
        'stageItems': Map<String, int>.from(_stageItems),
      'backgroundMs': {
        for (final entry in _backgroundDurations.entries)
          entry.key: _milliseconds(entry.value),
      },
      if (_backgroundFailures.isNotEmpty)
        'backgroundFailures': Map<String, int>.from(_backgroundFailures),
      'counters': Map<String, int>.from(_counters),
      if (_schedulerMetrics != null) 'scheduler': _schedulerMetrics,
      'firstTrackCommittedMs': ms(_firstTrackCommittedAt),
      'firstTrackAvailableMs': ms(_firstTrackAvailableAt),
      'firstBrowsableBatchMs': ms(_firstBrowsableBatchAt),
      'firstBatchSongs': _firstBatchSongs,
      'availableTracks': _availableTracks,
      'enrichmentCompletedMs': ms(_enrichmentCompletedAt),
      'cancelRequestedMs': ms(_cancelRequestedAt),
      'cancelledMs': ms(_cancelledAt),
      'memory': {
        'startRssBytes': _startRssBytes,
        'endRssBytes': _currentRssBytes,
        'peakObservedRssBytes': _peakObservedRssBytes,
        'processMaxRssBytes': _maxRssBytes,
      },
    };
  }

  static double _milliseconds(Duration duration) =>
      duration.inMicroseconds / 1000.0;
}
