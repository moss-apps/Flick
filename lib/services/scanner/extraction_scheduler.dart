import 'dart:async';
import 'dart:math' as math;

/// Priority classes for work admitted by [ExtractionScheduler].
///
/// P0 is reserved for visible/interactive work (a tile asking for artwork or a
/// file being opened). Lower-value background work yields to it.
enum ExtractionPriority {
  interactive(0),
  foreground(1),
  enrichment(2),
  maintenance(3),
  automatic(4);

  const ExtractionPriority(this.rank);
  final int rank;
}

/// Coarse storage classes used to pick a concurrency tier.
enum ScanStorageClass { internal, removable, saf, unknown }

enum ExtractionWorkType {
  metadata,
  rustMetadata,
  rustScan,
  artwork,
  staging,
  preloadAnalysis,
  replayGain,
  folderProducer,
  other,
}

/// Device facts reported by Android (or supplied by tests).
class ScanDeviceProfile {
  final bool lowRam;
  final int memoryClassMb;
  final int sdkInt;

  const ScanDeviceProfile({
    this.lowRam = false,
    this.memoryClassMb = 256,
    this.sdkInt = 0,
  });

  static const ScanDeviceProfile unknown = ScanDeviceProfile();

  factory ScanDeviceProfile.fromMap(Map<dynamic, dynamic> map) {
    final memoryClass = (map['memoryClassMb'] as num?)?.toInt() ?? 256;
    final lowRam =
        map['lowRam'] == true ||
        map['isLowRamDevice'] == true ||
        memoryClass < 192;
    return ScanDeviceProfile(
      lowRam: lowRam,
      memoryClassMb: memoryClass,
      sdkInt: (map['sdkInt'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, Object?> toJson() => {
    'lowRam': lowRam,
    'memoryClassMb': memoryClassMb,
    'sdkInt': sdkInt,
  };
}

class ExtractionCancelledException implements Exception {
  const ExtractionCancelledException([this.reason = 'cancelled']);
  final String reason;
  @override
  String toString() => 'ExtractionCancelledException($reason)';
}

class ExtractionQueueFullException implements Exception {
  const ExtractionQueueFullException();
  @override
  String toString() => 'ExtractionQueueFullException';
}

/// Generation-scoped cancellation token. Cancelling a token removes queued
/// jobs immediately; running native work keeps its capacity until the native
/// future settles (its late result is discarded).
class ExtractionCancellationToken {
  bool _cancelled = false;
  final Set<void Function()> _listeners = <void Function()>{};

  bool get isCancelled => _cancelled;

  void throwIfCancelled() {
    if (_cancelled) throw const ExtractionCancelledException();
  }

  /// Returns false when already cancelled.
  bool addListener(void Function() listener) {
    if (_cancelled) return false;
    _listeners.add(listener);
    return true;
  }

  void removeListener(void Function() listener) {
    _listeners.remove(listener);
  }

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    final listeners = List<void Function()>.of(_listeners);
    _listeners.clear();
    for (final listener in listeners) {
      try {
        listener();
      } catch (_) {
        // Cancellation listeners must not prevent other jobs from cancelling.
      }
    }
  }
}

class ExtractionPermit {
  ExtractionPermit({
    required this.requestId,
    required this.workers,
    required this.type,
    required this.priority,
    required this.token,
  });

  /// Stable id passed to native cancellation channels.
  final String requestId;

  /// How many native workers this job may use (1..requested).
  final int workers;
  final ExtractionWorkType type;
  final ExtractionPriority priority;
  final ExtractionCancellationToken? token;

  bool get isCancelled => token?.isCancelled ?? false;
  void throwIfCancelled() => token?.throwIfCancelled();
}

class ExtractionSchedulerMetrics {
  ExtractionSchedulerMetrics({
    required this.budget,
    required this.storageClass,
    required this.playbackThrottled,
    required this.memoryPressureThrottled,
    required this.activeCost,
    required this.activeJobs,
    required this.queued,
    required this.peakActiveCost,
    required this.peakQueued,
    required this.peakFolderProducers,
    required this.totalAdmitted,
    required this.totalCompleted,
    required this.totalFailed,
    required this.totalRejected,
    required this.cancelledQueued,
    required this.cancelledRunning,
    required this.lateResults,
    required this.nativeCancelRequests,
    required this.queueWaitMsTotal,
    required this.maxQueueWaitMs,
    required this.executionMsTotal,
    required this.playbackThrottleEvents,
    required this.memoryPressureEvents,
    required this.activeByWork,
  });

  final int budget;
  final ScanStorageClass storageClass;
  final bool playbackThrottled;
  final bool memoryPressureThrottled;
  final int activeCost;
  final int activeJobs;
  final int queued;
  final int peakActiveCost;
  final int peakQueued;
  final int peakFolderProducers;
  final int totalAdmitted;
  final int totalCompleted;
  final int totalFailed;
  final int totalRejected;
  final int cancelledQueued;
  final int cancelledRunning;
  final int lateResults;
  final int nativeCancelRequests;
  final int queueWaitMsTotal;
  final int maxQueueWaitMs;
  final int executionMsTotal;
  final int playbackThrottleEvents;
  final int memoryPressureEvents;
  final Map<String, int> activeByWork;

  Map<String, Object?> toJson() => {
    'budget': budget,
    'storageClass': storageClass.name,
    'activeCost': activeCost,
    'activeJobs': activeJobs,
    'queued': queued,
    'peakActiveCost': peakActiveCost,
    'peakQueued': peakQueued,
    'peakFolderProducers': peakFolderProducers,
    'admitted': totalAdmitted,
    'completed': totalCompleted,
    'failed': totalFailed,
    'rejected': totalRejected,
    'cancelledQueued': cancelledQueued,
    'cancelledRunning': cancelledRunning,
    'lateResults': lateResults,
    'nativeCancelRequests': nativeCancelRequests,
    'queueWaitMsTotal': queueWaitMsTotal,
    'maxQueueWaitMs': maxQueueWaitMs,
    'executionMsTotal': executionMsTotal,
    'playbackThrottled': playbackThrottled,
    'memoryPressureThrottled': memoryPressureThrottled,
    'playbackThrottleEvents': playbackThrottleEvents,
    'memoryPressureEvents': memoryPressureEvents,
    'activeByWork': activeByWork,
  };
}

class _ScheduledJob<T> {
  _ScheduledJob({
    required this.id,
    required this.type,
    required this.priority,
    required this.requestedCost,
    required this.task,
    required this.completer,
    required this.enqueuedAtMs,
    required this.detachOnCancel,
    this.token,
    this.onCancel,
  });

  final int id;
  final ExtractionWorkType type;
  final ExtractionPriority priority;
  final int requestedCost;
  final Future<T> Function(ExtractionPermit permit) task;
  final Completer<T> completer;
  final int enqueuedAtMs;
  final bool detachOnCancel;
  final ExtractionCancellationToken? token;
  final void Function(ExtractionPermit permit)? onCancel;

  ExtractionPermit? permit;
  bool started = false;
  bool cancelled = false;
  bool finished = false;
  int startedAtMs = 0;
  void Function()? tokenListener;
}

class _FolderProducerJob<T> {
  _FolderProducerJob({
    required this.priority,
    required this.task,
    required this.completer,
    required this.enqueuedAtMs,
    required this.detachOnCancel,
    this.token,
  });

  final ExtractionPriority priority;
  final Future<T> Function() task;
  final Completer<T> completer;
  final int enqueuedAtMs;
  final bool detachOnCancel;
  final ExtractionCancellationToken? token;
  bool started = false;
  bool cancelled = false;
  void Function()? tokenListener;
}

/// Shared application-wide extraction scheduler.
///
/// All extraction work (Kotlin metadata probes, Rust metadata, artwork,
/// staging, preload/ReplayGain analysis) acquires a permit here. The scheduler
/// starts from deterministic concurrency tiers instead of CPU core counts:
/// 4 on normal internal storage, 2 on low-RAM or removable/SAF, 1 on low-RAM
/// removable/SAF, and 2 when the storage class is unknown. Playback and memory
/// pressure lower the cap (never below 1) and restore it after a settle delay.
class ExtractionScheduler {
  ExtractionScheduler({
    ScanDeviceProfile profile = ScanDeviceProfile.unknown,
    Duration playbackSettleDelay = const Duration(milliseconds: 1500),
    Duration memoryPressureSettleDelay = const Duration(seconds: 3),
    Duration agingInterval = const Duration(seconds: 15),
    int? queueCapacity,
    int Function()? nowMs,
  }) : _profile = profile,
       _playbackSettleDelay = playbackSettleDelay,
       _memoryPressureSettleDelay = memoryPressureSettleDelay,
       _agingInterval = agingInterval,
       _queueCapacityOverride = queueCapacity,
       _nowMs = nowMs ?? _monotonicMs;

  static final ExtractionScheduler instance = ExtractionScheduler();

  ScanDeviceProfile _profile;
  final Duration _playbackSettleDelay;
  final Duration _memoryPressureSettleDelay;
  final Duration _agingInterval;
  final int? _queueCapacityOverride;
  final int Function() _nowMs;

  bool _playbackActive = false;
  bool _playbackRestorePending = false;
  Timer? _playbackSettleTimer;
  bool _memoryPressureActive = false;
  bool _memoryPressureRestorePending = false;
  Timer? _memoryPressureSettleTimer;
  final Map<ScanStorageClass, int> _storageContexts =
      <ScanStorageClass, int>{};

  final List<_ScheduledJob<dynamic>> _queue = <_ScheduledJob<dynamic>>[];
  final Set<_ScheduledJob<dynamic>> _running =
      <_ScheduledJob<dynamic>>{};
  final Map<ExtractionWorkType, int> _activeByWork =
      <ExtractionWorkType, int>{};
  int _activeCost = 0;
  int _activeJobs = 0;
  int _nextJobId = 1;

  final List<_FolderProducerJob<dynamic>> _folderQueue =
      <_FolderProducerJob<dynamic>>[];
  int _activeFolderProducers = 0;

  int _peakActiveCost = 0;
  int _peakQueued = 0;
  int _peakFolderProducers = 0;
  int _totalAdmitted = 0;
  int _totalCompleted = 0;
  int _totalFailed = 0;
  int _totalRejected = 0;
  int _cancelledQueued = 0;
  int _cancelledRunning = 0;
  int _lateResults = 0;
  int _nativeCancelRequests = 0;
  int _queueWaitMsTotal = 0;
  int _maxQueueWaitMs = 0;
  int _executionMsTotal = 0;
  int _playbackThrottleEvents = 0;
  int _memoryPressureEvents = 0;

  static int _monotonicMs() => DateTime.now().millisecondsSinceEpoch;

  ScanDeviceProfile get profile => _profile;

  void updateProfile(ScanDeviceProfile profile) {
    _profile = profile;
    _dispatchMore();
  }

  int get queueCapacity =>
      _queueCapacityOverride ?? (_profile.lowRam ? 8 : 32);

  /// Maximum folder scans/diff producers allowed to run concurrently.
  int get maxFolderProducers => 2;

  int baseBudgetFor(ScanStorageClass storageClass) {
    if (_profile.lowRam) {
      return storageClass == ScanStorageClass.removable ||
              storageClass == ScanStorageClass.saf
          ? 1
          : 2;
    }
    switch (storageClass) {
      case ScanStorageClass.internal:
        return 4;
      case ScanStorageClass.removable:
      case ScanStorageClass.saf:
        return 2;
      case ScanStorageClass.unknown:
        return 2;
    }
  }

  ScanStorageClass get _effectiveStorageClass {
    if (_storageContexts.isEmpty) return ScanStorageClass.internal;
    // Pick the most restrictive active class.
    final order = <ScanStorageClass>[
      ScanStorageClass.unknown,
      ScanStorageClass.removable,
      ScanStorageClass.saf,
      ScanStorageClass.internal,
    ];
    for (final candidate in order) {
      if ((_storageContexts[candidate] ?? 0) > 0) return candidate;
    }
    return ScanStorageClass.internal;
  }

  int get baseBudget => baseBudgetFor(_effectiveStorageClass);

  bool get playbackThrottled => _playbackActive || _playbackRestorePending;
  bool get memoryPressureThrottled =>
      _memoryPressureActive || _memoryPressureRestorePending;

  int get effectiveBudget {
    var budget = baseBudget;
    if (playbackThrottled) {
      budget = math.min(
        budget,
        _profile.lowRam || memoryPressureThrottled ? 1 : 2,
      );
    }
    if (memoryPressureThrottled) {
      budget = math.min(budget, _profile.lowRam ? 1 : 2);
    }
    return math.max(1, budget);
  }

  /// Registers a folder scan's storage class. Dispose the returned callback to
  /// release it. Multiple scans use the most restrictive active tier.
  void Function() beginStorageContext(ScanStorageClass storageClass) {
    _storageContexts[storageClass] =
        (_storageContexts[storageClass] ?? 0) + 1;
    _dispatchMore();
    var released = false;
    return () {
      if (released) return;
      released = true;
      final next = (_storageContexts[storageClass] ?? 1) - 1;
      if (next <= 0) {
        _storageContexts.remove(storageClass);
      } else {
        _storageContexts[storageClass] = next;
      }
      _dispatchMore();
    };
  }

  void setPlaybackActive(bool active) {
    if (active == _playbackActive) return;
    _playbackActive = active;
    if (active) {
      _playbackSettleTimer?.cancel();
      _playbackSettleTimer = null;
      _playbackRestorePending = false;
      _playbackThrottleEvents++;
    } else {
      _playbackRestorePending = true;
      _playbackSettleTimer?.cancel();
      _playbackSettleTimer = Timer(_playbackSettleDelay, () {
        _playbackSettleTimer = null;
        _playbackRestorePending = false;
        _dispatchMore();
      });
    }
    _dispatchMore();
  }

  void setMemoryPressure(bool pressure) {
    if (pressure == _memoryPressureActive) return;
    _memoryPressureActive = pressure;
    if (pressure) {
      _memoryPressureSettleTimer?.cancel();
      _memoryPressureSettleTimer = null;
      _memoryPressureRestorePending = false;
      _memoryPressureEvents++;
    } else {
      _memoryPressureRestorePending = true;
      _memoryPressureSettleTimer?.cancel();
      _memoryPressureSettleTimer = Timer(_memoryPressureSettleDelay, () {
        _memoryPressureSettleTimer = null;
        _memoryPressureRestorePending = false;
        _dispatchMore();
      });
    }
    _dispatchMore();
  }

  /// One-shot OS memory-pressure signal (`WidgetsBindingObserver`). Keeps the
  /// reduced budget for the settle window, then restores it automatically.
  void reportMemoryPressure() {
    final wasReduced = memoryPressureThrottled;
    _memoryPressureActive = true;
    _memoryPressureRestorePending = false;
    _memoryPressureSettleTimer?.cancel();
    if (!wasReduced) _memoryPressureEvents++;
    _memoryPressureSettleTimer = Timer(_memoryPressureSettleDelay, () {
      _memoryPressureSettleTimer = null;
      _memoryPressureActive = false;
      _memoryPressureRestorePending = false;
      _dispatchMore();
    });
    _dispatchMore();
  }

  int maxActiveFor(ExtractionWorkType type) {
    switch (type) {
      case ExtractionWorkType.staging:
        return 1;
      case ExtractionWorkType.artwork:
        return 2;
      case ExtractionWorkType.preloadAnalysis:
      case ExtractionWorkType.replayGain:
        return _profile.lowRam ? 1 : 2;
      default:
        return 64;
    }
  }

  /// How many metadata slices to keep in flight from a sequential producer.
  /// The scheduler itself enforces the global budget.
  int recommendedInFlight(ExtractionWorkType type) {
    final cap = maxActiveFor(type);
    final budget = effectiveBudget;
    final byWork = math.min(cap, 8);
    return math.max(1, math.min(byWork, math.max(budget + 2, 2)));
  }

  /// Run one extraction job. When the queue is full, low-priority work is
  /// rejected (or a worst-priority queued job is evicted to make room for a
  /// higher-priority job).
  Future<T> run<T>({
    required ExtractionWorkType type,
    required ExtractionPriority priority,
    required Future<T> Function(ExtractionPermit permit) task,
    ExtractionCancellationToken? token,
    void Function(ExtractionPermit permit)? onCancel,
    int cost = 1,
    bool detachOnCancel = false,
  }) {
    if (token?.isCancelled == true) {
      return Future<T>.error(const ExtractionCancelledException());
    }
    final now = _nowMs();
    final completer = Completer<T>();
    final job = _ScheduledJob<T>(
      id: _nextJobId++,
      type: type,
      priority: priority,
      requestedCost: math.max(1, cost),
      task: task,
      completer: completer,
      enqueuedAtMs: now,
      detachOnCancel: detachOnCancel,
      token: token,
      onCancel: onCancel,
    );

    if (_queue.length >= queueCapacity) {
      final worst = _findWorstQueued();
      final canEvict =
          worst != null &&
          priority.rank < worst.priority.rank &&
          _queue.length >= queueCapacity;
      if (canEvict) {
        _queue.remove(worst);
        _rejectQueued(worst);
      } else {
        _totalRejected++;
        return Future<T>.error(const ExtractionQueueFullException());
      }
    }

    _totalAdmitted++;
    _queue.add(job);
    _peakQueued = math.max(_peakQueued, _queue.length);
    if (token != null) {
      job.tokenListener = () => _cancelQueuedJob(job);
      if (!token.addListener(job.tokenListener!)) {
        _queue.remove(job);
        _cancelQueuedJob(job);
        return completer.future;
      }
    }
    _dispatchMore();
    return completer.future;
  }

  _ScheduledJob<dynamic>? _findWorstQueued() {
    if (_queue.isEmpty) return null;
    final now = _nowMs();
    _ScheduledJob<dynamic>? worst;
    for (final job in _queue) {
      if (worst == null) {
        worst = job;
        continue;
      }
      final cmp = _compareJobs(job, worst, now);
      if (cmp > 0) worst = job;
    }
    return worst;
  }

  void _rejectQueued(_ScheduledJob<dynamic> job) {
    _removeQueuedTokenListener(job);
    _totalRejected++;
    if (!job.completer.isCompleted) {
      job.completer.completeError(const ExtractionQueueFullException());
    }
  }

  int _effectiveScore(_ScheduledJob<dynamic> job, int nowMs) {
    final waited = math.max(0, nowMs - job.enqueuedAtMs);
    final intervalMs = math.max(1, _agingInterval.inMilliseconds);
    // Aging may promote at most two classes so interactive/foreground work is
    // never overtaken by long-waiting background work.
    final boost = math.min(2, waited ~/ intervalMs);
    return math.max(0, job.priority.rank - boost);
  }

  int _compareJobs(
    _ScheduledJob<dynamic> a,
    _ScheduledJob<dynamic> b,
    int nowMs,
  ) {
    final scoreCmp = _effectiveScore(a, nowMs).compareTo(
      _effectiveScore(b, nowMs),
    );
    if (scoreCmp != 0) return scoreCmp;
    final priorityCmp = a.priority.rank.compareTo(b.priority.rank);
    if (priorityCmp != 0) return priorityCmp;
    final ageCmp = a.enqueuedAtMs.compareTo(b.enqueuedAtMs);
    if (ageCmp != 0) return ageCmp;
    return a.id.compareTo(b.id);
  }

  void _dispatchMore() {
    if (_queue.isEmpty) return;
    var startedAny = true;
    while (startedAny && _queue.isNotEmpty) {
      startedAny = false;
      if (_activeCost >= effectiveBudget) break;
      final now = _nowMs();
      final ordered = List<_ScheduledJob<dynamic>>.of(_queue)
        ..sort((a, b) => _compareJobs(a, b, now));
      for (final job in ordered) {
        if (_activeCost >= effectiveBudget) break;
        final activeOfType = _activeByWork[job.type] ?? 0;
        if (activeOfType >= maxActiveFor(job.type)) continue;
        _queue.remove(job);
        _startJob(job);
        startedAny = true;
        break;
      }
    }
  }

  void _startJob(_ScheduledJob<dynamic> job) {
    _removeQueuedTokenListener(job);
    job.started = true;
    job.startedAtMs = _nowMs();
    final waitMs = math.max(0, job.startedAtMs - job.enqueuedAtMs);
    _queueWaitMsTotal += waitMs;
    _maxQueueWaitMs = math.max(_maxQueueWaitMs, waitMs);

    final remainingBudget = effectiveBudget - _activeCost;
    final grantedCost = math.max(
      1,
      math.min(job.requestedCost, remainingBudget),
    );
    _activeCost += grantedCost;
    _activeJobs++;
    _activeByWork[job.type] = (_activeByWork[job.type] ?? 0) + 1;
    _peakActiveCost = math.max(_peakActiveCost, _activeCost);
    _running.add(job);

    final permit = ExtractionPermit(
      requestId: 'ext-${job.id}',
      workers: grantedCost,
      type: job.type,
      priority: job.priority,
      token: job.token,
    );
    job.permit = permit;

    if (job.token != null) {
      job.tokenListener = () => _requestRunningCancel(job);
      if (!job.token!.addListener(job.tokenListener!)) {
        _requestRunningCancel(job);
      }
    }

    Future<dynamic> work;
    try {
      work = Future<dynamic>.sync(() => job.task(permit));
    } catch (error, stackTrace) {
      work = Future<dynamic>.error(error, stackTrace);
    }

    work.then(
      (value) {
        final wasCancelled = job.cancelled;
        if (job.startedAtMs > 0) {
          _executionMsTotal += math.max(
            0,
            _nowMs() - job.startedAtMs,
          );
        }
        if (wasCancelled) {
          _lateResults++;
          if (!job.completer.isCompleted) {
            job.completer.completeError(
              const ExtractionCancelledException('late result discarded'),
            );
          }
        } else {
          _totalCompleted++;
          if (!job.completer.isCompleted) {
            job.completer.complete(value as dynamic);
          }
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (job.startedAtMs > 0) {
          _executionMsTotal += math.max(
            0,
            _nowMs() - job.startedAtMs,
          );
        }
        if (job.cancelled) {
          if (!job.completer.isCompleted) {
            job.completer.completeError(
              const ExtractionCancelledException(),
            );
          }
        } else {
          _totalFailed++;
          if (!job.completer.isCompleted) {
            job.completer.completeError(error, stackTrace);
          }
        }
      },
    ).whenComplete(() {
      if (job.finished) return;
      job.finished = true;
      _removeRunningTokenListener(job);
      _running.remove(job);
      _activeCost = math.max(0, _activeCost - grantedCost);
      _activeJobs = math.max(0, _activeJobs - 1);
      final next = (_activeByWork[job.type] ?? 1) - 1;
      if (next <= 0) {
        _activeByWork.remove(job.type);
      } else {
        _activeByWork[job.type] = next;
      }
      _dispatchMore();
    });
  }

  void _requestRunningCancel(_ScheduledJob<dynamic> job) {
    if (job.cancelled || job.finished) return;
    job.cancelled = true;
    _cancelledRunning++;
    _removeRunningTokenListener(job);
    final permit = job.permit;
    if (permit != null && job.onCancel != null) {
      try {
        job.onCancel!(permit);
      } catch (_) {
        // Cancellation hooks are best effort; capacity is still held until
        // the running task settles.
      }
    }
    if (job.detachOnCancel && !job.completer.isCompleted) {
      job.completer.completeError(const ExtractionCancelledException());
    }
  }

  void _cancelQueuedJob(_ScheduledJob<dynamic> job) {
    if (job.cancelled) return;
    job.cancelled = true;
    _removeQueuedTokenListener(job);
    _queue.remove(job);
    _cancelledQueued++;
    if (!job.completer.isCompleted) {
      job.completer.completeError(const ExtractionCancelledException());
    }
  }

  void _removeQueuedTokenListener(_ScheduledJob<dynamic> job) {
    final listener = job.tokenListener;
    if (listener != null) {
      job.token?.removeListener(listener);
      job.tokenListener = null;
    }
  }

  void _removeRunningTokenListener(_ScheduledJob<dynamic> job) {
    final listener = job.tokenListener;
    if (listener != null) {
      job.token?.removeListener(listener);
      job.tokenListener = null;
    }
  }

  /// Cancels all queued/running jobs in [token] (usually a scan generation).
  void cancelToken(ExtractionCancellationToken token) {
    token.cancel();
  }

  void recordNativeCancelRequest() {
    _nativeCancelRequests++;
  }

  /// Runs a folder producer (folder scan/diff stream). These are limited
  /// separately from the extraction budget because producers spend most of
  /// their time awaiting DB/storage I/O and spawn extraction jobs themselves.
  Future<T> runFolderProducer<T>({
    required ExtractionPriority priority,
    required Future<T> Function() task,
    ExtractionCancellationToken? token,
    bool detachOnCancel = false,
  }) {
    if (token?.isCancelled == true) {
      return Future<T>.error(const ExtractionCancelledException());
    }
    final completer = Completer<T>();
    final job = _FolderProducerJob<T>(
      priority: priority,
      task: task,
      completer: completer,
      enqueuedAtMs: _nowMs(),
      detachOnCancel: detachOnCancel,
      token: token,
    );
    if (_folderQueue.length >= 32 && _activeFolderProducers >= maxFolderProducers) {
      _totalRejected++;
      return Future<T>.error(const ExtractionQueueFullException());
    }
    _folderQueue.add(job);
    if (token != null) {
      job.tokenListener = () => _cancelQueuedFolderJob(job);
      if (!token.addListener(job.tokenListener!)) {
        _folderQueue.remove(job);
        _cancelQueuedFolderJob(job);
        return completer.future;
      }
    }
    _dispatchFolderProducers();
    return completer.future;
  }

  void _dispatchFolderProducers() {
    while (_folderQueue.isNotEmpty &&
        _activeFolderProducers < maxFolderProducers) {
      final now = _nowMs();
      _folderQueue.sort((a, b) {
        final scoreA = math.max(
          0,
          a.priority.rank -
              math.min(2, math.max(0, now - a.enqueuedAtMs) ~/ math.max(1, _agingInterval.inMilliseconds)),
        );
        final scoreB = math.max(
          0,
          b.priority.rank -
              math.min(2, math.max(0, now - b.enqueuedAtMs) ~/ math.max(1, _agingInterval.inMilliseconds)),
        );
        final cmp = scoreA.compareTo(scoreB);
        if (cmp != 0) return cmp;
        final age = a.enqueuedAtMs.compareTo(b.enqueuedAtMs);
        if (age != 0) return age;
        return a.completer.hashCode.compareTo(b.completer.hashCode);
      });
      final job = _folderQueue.removeAt(0);
      final listener = job.tokenListener;
      if (listener != null) {
        job.token?.removeListener(listener);
        job.tokenListener = null;
      }
      job.started = true;
      _activeFolderProducers++;
      _peakFolderProducers = math.max(
        _peakFolderProducers,
        _activeFolderProducers,
      );
      if (job.token != null) {
        job.tokenListener = () => _requestRunningFolderCancel(job);
        if (!job.token!.addListener(job.tokenListener!)) {
          _requestRunningFolderCancel(job);
        }
      }
      Future<dynamic> work;
      try {
        work = Future<dynamic>.sync(job.task);
      } catch (error, stackTrace) {
        work = Future<dynamic>.error(error, stackTrace);
      }
      work.then(
        (value) {
          if (job.cancelled) {
            if (!job.completer.isCompleted) {
              job.completer.completeError(
                const ExtractionCancelledException('late producer result'),
              );
            }
          } else {
            _totalCompleted++;
            if (!job.completer.isCompleted) {
              job.completer.complete(value as dynamic);
            }
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          if (job.cancelled) {
            if (!job.completer.isCompleted) {
              job.completer.completeError(
                const ExtractionCancelledException(),
              );
            }
          } else {
            _totalFailed++;
            if (!job.completer.isCompleted) {
              job.completer.completeError(error, stackTrace);
            }
          }
        },
      ).whenComplete(() {
        final listener = job.tokenListener;
        if (listener != null) {
          job.token?.removeListener(listener);
          job.tokenListener = null;
        }
        _activeFolderProducers = math.max(0, _activeFolderProducers - 1);
        _dispatchFolderProducers();
      });
    }
  }

  void _requestRunningFolderCancel(_FolderProducerJob<dynamic> job) {
    if (job.cancelled) return;
    job.cancelled = true;
    _cancelledRunning++;
    final listener = job.tokenListener;
    if (listener != null) {
      job.token?.removeListener(listener);
      job.tokenListener = null;
    }
    if (job.detachOnCancel && !job.completer.isCompleted) {
      job.completer.completeError(const ExtractionCancelledException());
    }
  }

  void _cancelQueuedFolderJob(_FolderProducerJob<dynamic> job) {
    if (job.cancelled) return;
    job.cancelled = true;
    _folderQueue.remove(job);
    _cancelledQueued++;
    if (!job.completer.isCompleted) {
      job.completer.completeError(const ExtractionCancelledException());
    }
  }

  ExtractionSchedulerMetrics metricsSnapshot() {
    return ExtractionSchedulerMetrics(
      budget: effectiveBudget,
      storageClass: _effectiveStorageClass,
      playbackThrottled: playbackThrottled,
      memoryPressureThrottled: memoryPressureThrottled,
      activeCost: _activeCost,
      activeJobs: _activeJobs,
      queued: _queue.length,
      peakActiveCost: _peakActiveCost,
      peakQueued: _peakQueued,
      peakFolderProducers: _peakFolderProducers,
      totalAdmitted: _totalAdmitted,
      totalCompleted: _totalCompleted,
      totalFailed: _totalFailed,
      totalRejected: _totalRejected,
      cancelledQueued: _cancelledQueued,
      cancelledRunning: _cancelledRunning,
      lateResults: _lateResults,
      nativeCancelRequests: _nativeCancelRequests,
      queueWaitMsTotal: _queueWaitMsTotal,
      maxQueueWaitMs: _maxQueueWaitMs,
      executionMsTotal: _executionMsTotal,
      playbackThrottleEvents: _playbackThrottleEvents,
      memoryPressureEvents: _memoryPressureEvents,
      activeByWork: Map<String, int>.fromEntries(
        _activeByWork.entries.map(
          (e) => MapEntry(e.key.name, e.value),
        ),
      ),
    );
  }

  /// Testing hook: cancels settle timers so tests do not keep timers alive.
  void dispose() {
    _playbackSettleTimer?.cancel();
    _memoryPressureSettleTimer?.cancel();
  }
}
