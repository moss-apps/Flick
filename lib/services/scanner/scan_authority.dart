import 'package:flutter/foundation.dart';

/// How aggressively a completed directory scan snapshot may be reused.
///
/// Reuse is opt-in and provider-specific. Until a provider's invalidation
/// behaviour is verified on real devices, scans only persist snapshots
/// ([observeOnly]) and never skip traversal.
enum DirectoryCacheMode {
  /// Do not read or write directory snapshots.
  disabled,

  /// Persist completed snapshots and telemetry, but always enumerate fully.
  observeOnly,

  /// Reuse subtrees only when the policy verifies every identity and freshness
  /// condition. Reserved for providers verified on device.
  verifiedReuse,
}

/// Inputs checked before a cached subtree could stand in for a traversal.
class DirectoryCacheEligibility {
  final DirectoryCacheMode mode;
  final bool fullScan;
  final bool deepScan;
  final bool providerVerified;
  final bool rootIdentityMatches;
  final bool permissionGrantMatches;
  final bool generationMatches;
  final bool directoryTimestampPresent;
  final bool providerReportsStableDirectoryTimestamps;

  const DirectoryCacheEligibility({
    required this.mode,
    required this.fullScan,
    required this.deepScan,
    required this.providerVerified,
    required this.rootIdentityMatches,
    required this.permissionGrantMatches,
    required this.generationMatches,
    required this.directoryTimestampPresent,
    required this.providerReportsStableDirectoryTimestamps,
  });

  /// Conservative decision used by the scanner. Any uncertainty falls back to
  /// a normal enumeration.
  bool get canReuseSubtree {
    if (mode != DirectoryCacheMode.verifiedReuse) return false;
    if (fullScan || deepScan) return false;
    return providerVerified &&
        rootIdentityMatches &&
        permissionGrantMatches &&
        generationMatches &&
        directoryTimestampPresent &&
        providerReportsStableDirectoryTimestamps;
  }
}

/// A single scan's authority over one normalized folder root.
class ScanToken {
  ScanToken._(
    this._authority,
    this.rootKey,
    this.generation,
    this.owner,
  );

  final ScanAuthority _authority;
  final String rootKey;
  final int generation;
  final String owner;

  bool _invalidated = false;
  bool _cancelled = false;
  bool _authoritative = false;
  String? _invalidatedReason;

  bool get isInvalidated => _invalidated;
  bool get isCancelled => _cancelled;
  bool get markedAuthoritative => _authoritative;
  String? get invalidatedReason => _invalidatedReason;

  bool get isCurrent => _authority.isCurrent(this);

  /// Records that this scan completed a full, unfiltered traversal and may
  /// publish a new snapshot. Callers must still check [isCurrent] and their
  /// own cancellation state before deleting rows or persisting the snapshot.
  void markAuthoritative() {
    if (isCurrent) _authoritative = true;
  }
}

class _RootAuthorityState {
  int generation = 0;
  int lastAuthoritativeGeneration = 0;
  int invalidationCount = 0;
  String? lastInvalidationReason;
  DateTime? lastInvalidatedAt;
  ScanToken? active;
}

/// Application-wide scan generations shared by every scanner instance,
/// observer, and folder-management entry point.
///
/// Keeping this shared prevents a debounced observer rescan from running
/// concurrently with a manual scan and lets an external invalidation stop an
/// in-flight scan from making stale deletion or snapshot decisions.
class ScanAuthority {
  ScanAuthority({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  static final ScanAuthority instance = ScanAuthority();

  final DateTime Function() _clock;
  final Map<String, _RootAuthorityState> _roots = {};

  _RootAuthorityState _state(String rootKey) =>
      _roots.putIfAbsent(rootKey, _RootAuthorityState.new);

  ScanToken? tryBegin(String rootKey, {String owner = 'scanner'}) {
    final state = _state(rootKey);
    if (state.active != null) return null;
    final token = ScanToken._(this, rootKey, ++state.generation, owner);
    state.active = token;
    return token;
  }

  bool isCurrent(ScanToken token) {
    final state = _roots[token.rootKey];
    return !token._invalidated &&
        !token._cancelled &&
        state != null &&
        identical(state.active, token) &&
        state.generation == token.generation;
  }

  bool hasActiveScan(String rootKey) => _state(rootKey).active != null;

  int currentGeneration(String rootKey) => _state(rootKey).generation;

  int lastAuthoritativeGeneration(String rootKey) =>
      _state(rootKey).lastAuthoritativeGeneration;

  /// Called when a scan finishes. A token that was invalidated, cancelled, or
  /// never marked authoritative cannot advance the authoritative generation.
  void finish(ScanToken token, {required bool authoritative}) {
    final state = _roots[token.rootKey];
    if (state == null || !identical(state.active, token)) return;
    if (authoritative &&
        token._authoritative &&
        !token._invalidated &&
        !token._cancelled &&
        isCurrent(token)) {
      state.lastAuthoritativeGeneration = token.generation;
    }
    state.active = null;
  }

  /// Explicitly stops an in-flight scan. Any later row deletion or snapshot
  /// persistence gated on the token will be skipped.
  void cancel(ScanToken token, {String reason = 'cancelled'}) {
    if (!isCurrent(token)) return;
    token._cancelled = true;
    token._invalidated = true;
    token._invalidatedReason = reason;
    final state = _roots[token.rootKey]!;
    state.generation++;
    state.active = null;
    state.invalidationCount++;
    state.lastInvalidationReason = reason;
    state.lastInvalidatedAt = _clock();
  }

  /// Invalidates cached scan state for one root and stops any active scan from
  /// publishing deletions or a snapshot until it starts again.
  void invalidateRoot(String rootKey, {String reason = 'external_change'}) {
    final state = _state(rootKey);
    state.generation++;
    state.invalidationCount++;
    state.lastInvalidationReason = reason;
    state.lastInvalidatedAt = _clock();
    final active = state.active;
    if (active != null) {
      active._invalidated = true;
      active._invalidatedReason = reason;
    }
  }

  /// Volume mount/unmount/permission events apply to every root because a
  /// removed volume can contain multiple watched trees.
  void invalidateAll({String reason = 'storage_change'}) {
    final keys = _roots.keys.toList(growable: false);
    for (final key in keys) {
      invalidateRoot(key, reason: reason);
    }
  }

  int invalidationCount(String rootKey) => _state(rootKey).invalidationCount;

  String? lastInvalidationReason(String rootKey) =>
      _state(rootKey).lastInvalidationReason;

  @visibleForTesting
  void resetForTesting() {
    _roots.clear();
  }
}
