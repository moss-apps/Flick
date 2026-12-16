import 'dart:math' as math;

import '../../core/constants/metadata_constants.dart';
import '../../core/constants/metadata_inspection.dart';
import '../../data/entities/song_entity.dart';
import '../music_folder_service.dart';

enum MetadataAction { skip, useIndexed, technicalProbe, fullExtraction }

enum MetadataEngine { none, android, rust }

enum MetadataSkipReason {
  none,
  unchangedVerified,
  unchangedIndexed,
  legacyAdopted,
  failedAwaitingRetry,
}

/// The answer to "what metadata work does this file need?".
class MetadataPlan {
  const MetadataPlan({
    required this.action,
    required this.engine,
    required this.requestedGroups,
    required this.reason,
    this.technicalOnly = false,
    this.skipReason,
  });

  final MetadataAction action;
  final MetadataEngine engine;
  final Set<MetadataInspectionGroup> requestedGroups;
  final String reason;
  final bool technicalOnly;
  final MetadataSkipReason? skipReason;

  bool get needsExtraction =>
      action == MetadataAction.technicalProbe ||
      action == MetadataAction.fullExtraction;

  bool get isRustExtraction => needsExtraction && engine == MetadataEngine.rust;

  bool requestsGroup(MetadataInspectionGroup group) =>
      requestedGroups.contains(group);

  static const _allGroups = {
    MetadataInspectionGroup.technical,
    MetadataInspectionGroup.tags,
    MetadataInspectionGroup.totals,
    MetadataInspectionGroup.nativeArtists,
  };

  static const _coreGroups = {
    MetadataInspectionGroup.technical,
    MetadataInspectionGroup.tags,
    MetadataInspectionGroup.totals,
  };

  static const _technicalGroup = {MetadataInspectionGroup.technical};
}

/// Pure, format-aware metadata eligibility planner.
///
/// This decides whether indexed metadata is sufficient, whether a targeted
/// technical probe is needed, or whether a full extraction is warranted. It
/// never opens files and never mutates entities.
class MetadataPlanner {
  MetadataPlanner._();

  static const _rustPreferredExtensions = {'wv', 'dsf', 'dff'};

  /// Extensions where a missing bit depth means the stream layout is not yet
  /// established. Lossy codecs legitimately have no PCM bit depth.
  static const _losslessBitDepthExtensions = {
    'flac',
    'wav',
    'wave',
    'aif',
    'aiff',
    'alac',
    'ape',
    'wv',
    'dsf',
    'dff',
  };

  static const _defaultFailedRetryLimit = 3;
  static const _baseRetryDelay = Duration(hours: 1);

  static String normalizedExtension(String? extensionOrPath) {
    var value = (extensionOrPath ?? '').trim().toLowerCase();
    final query = value.indexOf('?');
    if (query >= 0) value = value.substring(0, query);
    final slash = value.lastIndexOf('/');
    if (slash >= 0) value = value.substring(slash + 1);
    final dot = value.lastIndexOf('.');
    if (dot >= 0 && dot < value.length - 1) {
      value = value.substring(dot + 1);
    }
    return value;
  }

  static bool isRustPreferredFormat(String? extension) =>
      _rustPreferredExtensions.contains(normalizedExtension(extension));

  static bool requiresVerifiedBitDepth(String? extension) =>
      _losslessBitDepthExtensions.contains(normalizedExtension(extension));

  static MetadataPlan fullExtractionFor(String? extension) {
    return MetadataPlan(
      action: MetadataAction.fullExtraction,
      engine: isRustPreferredFormat(extension)
          ? MetadataEngine.rust
          : MetadataEngine.android,
      requestedGroups: MetadataPlan._allGroups,
      reason: 'full metadata extraction requested',
    );
  }

  static MetadataPlan fullAndroidExtractionFor(String? extension) {
    return const MetadataPlan(
      action: MetadataAction.fullExtraction,
      engine: MetadataEngine.android,
      requestedGroups: MetadataPlan._allGroups,
      reason: 'full metadata extraction requested',
    );
  }

  static MetadataPlan technicalProbeFor(String? extension) {
    return MetadataPlan(
      action: MetadataAction.technicalProbe,
      engine: isRustPreferredFormat(extension)
          ? MetadataEngine.rust
          : MetadataEngine.android,
      requestedGroups: MetadataPlan._technicalGroup,
      reason: 'technical metadata probe requested',
      technicalOnly: true,
    );
  }

  static bool isTechnicalMetadataSufficient(
    AudioFileInfo file, {
    bool requireMetadataRead = false,
  }) {
    if (requireMetadataRead && !file.metadataRead) return false;
    return isTechnicalFieldsSufficient(
      durationMs: file.duration,
      sampleRate: file.sampleRate,
      bitDepth: file.bitDepth,
      extension: file.extension,
    );
  }

  static bool isTechnicalFieldsSufficient({
    required int? durationMs,
    required int? sampleRate,
    required int? bitDepth,
    required String? extension,
  }) {
    if ((durationMs ?? 0) <= 0 || (sampleRate ?? 0) <= 0) return false;
    if (requiresVerifiedBitDepth(extension) && (bitDepth ?? 0) <= 0) {
      return false;
    }
    return true;
  }

  static bool _legacyAdopted(SongEntity song) =>
      song.metadataInspection == 0 &&
      song.metadataComplete &&
      song.metadataVersion >= kCurrentTrackMetadataVersion &&
      (song.durationMs ?? 0) > 0 &&
      (song.sampleRate ?? 0) > 0;

  static int effectiveInspectionMask(SongEntity song) {
    if (song.metadataInspection != 0) return song.metadataInspection;
    // Legacy rows were marked complete by the previous scanner version. Adopt
    // them without forcing a full-library reparse, but only when they carry
    // the indexed technical fields the old quick-skip path required.
    if (_legacyAdopted(song)) {
      return metadataInspectionMaskForAll(MetadataInspectionState.verified);
    }
    return 0;
  }

  static bool _hasUsableIndexedTags(AudioFileInfo file) {
    return (file.title?.trim().isNotEmpty ?? false) ||
        (file.artist?.trim().isNotEmpty ?? false) ||
        (file.album?.trim().isNotEmpty ?? false);
  }

  static bool _existingNeedsTechnicalRepair(SongEntity song) {
    if ((song.durationMs ?? 0) <= 0 || (song.sampleRate ?? 0) <= 0) {
      return true;
    }
    if (requiresVerifiedBitDepth(song.fileType) && (song.bitDepth ?? 0) <= 0) {
      return true;
    }
    return false;
  }

  static Set<MetadataInspectionGroup> _neededCoreGroups(SongEntity song) {
    final mask = effectiveInspectionMask(song);
    final needed = <MetadataInspectionGroup>{};
    for (final group in MetadataPlan._coreGroups) {
      final state = metadataInspectionState(mask, group);
      if (group == MetadataInspectionGroup.technical &&
          state == MetadataInspectionState.indexed &&
          _existingNeedsTechnicalRepair(song)) {
        needed.add(group);
        continue;
      }
      if (state != MetadataInspectionState.indexed &&
          state != MetadataInspectionState.verified) {
        needed.add(group);
      }
    }
    return needed;
  }

  static bool _hasFailedGroup(
    SongEntity song,
    Set<MetadataInspectionGroup> groups,
  ) {
    final mask = effectiveInspectionMask(song);
    for (final group in groups) {
      if (metadataInspectionState(mask, group) ==
          MetadataInspectionState.failed) {
        return true;
      }
    }
    return song.metadataInspection == 0 && song.metadataFailureCount > 0;
  }

  static bool _failedRetryAllowed(
    SongEntity song, {
    DateTime? now,
    required bool allowFailedRetry,
  }) {
    if (!allowFailedRetry) return false;
    if (song.metadataFailureCount >= _defaultFailedRetryLimit) return false;
    final last = song.metadataLastAttempt;
    if (last == null) return true;
    final exponent = song.metadataFailureCount <= 1
        ? 0
        : song.metadataFailureCount - 1;
    final delay = _baseRetryDelay * math.pow(2, exponent);
    return (now ?? DateTime.now()).difference(last) >= delay;
  }

  static MetadataPlan planForExisting(
    SongEntity song, {
    bool forceFull = false,
    bool allowFailedRetry = false,
    DateTime? now,
  }) {
    if (forceFull) {
      return MetadataPlan(
        action: MetadataAction.fullExtraction,
        engine: isRustPreferredFormat(song.fileType)
            ? MetadataEngine.rust
            : MetadataEngine.android,
        requestedGroups: MetadataPlan._allGroups,
        reason: 'full scan requires authoritative metadata',
      );
    }

    if (_legacyAdopted(song)) {
      return const MetadataPlan(
        action: MetadataAction.skip,
        engine: MetadataEngine.none,
        requestedGroups: {},
        reason: 'legacy completed metadata adopted',
        skipReason: MetadataSkipReason.legacyAdopted,
      );
    }

    final outdated = song.metadataVersion < kCurrentTrackMetadataVersion;
    final needed = _neededCoreGroups(song);
    if (outdated) {
      needed.addAll(MetadataPlan._coreGroups);
    }
    if (needed.isEmpty) {
      final mask = effectiveInspectionMask(song);
      final technicalState = metadataInspectionState(
        mask,
        MetadataInspectionGroup.technical,
      );
      final verified = technicalState == MetadataInspectionState.verified;
      return MetadataPlan(
        action: MetadataAction.skip,
        engine: MetadataEngine.none,
        requestedGroups: const {},
        reason: verified
            ? 'unchanged verified metadata'
            : 'unchanged indexed metadata sufficient',
        skipReason: verified
            ? MetadataSkipReason.unchangedVerified
            : MetadataSkipReason.unchangedIndexed,
      );
    }

    if (_hasFailedGroup(song, needed) &&
        !_failedRetryAllowed(
          song,
          now: now,
          allowFailedRetry: allowFailedRetry,
        )) {
      return const MetadataPlan(
        action: MetadataAction.skip,
        engine: MetadataEngine.none,
        requestedGroups: {},
        reason: 'extraction failed and retry is not due',
        skipReason: MetadataSkipReason.failedAwaitingRetry,
      );
    }

    if (outdated) {
      return MetadataPlan(
        action: MetadataAction.fullExtraction,
        engine: isRustPreferredFormat(song.fileType)
            ? MetadataEngine.rust
            : MetadataEngine.android,
        requestedGroups: MetadataPlan._allGroups,
        reason: 'metadata version is outdated',
      );
    }

    if (needed.length == 1 &&
        needed.contains(MetadataInspectionGroup.technical)) {
      return MetadataPlan(
        action: MetadataAction.technicalProbe,
        engine: isRustPreferredFormat(song.fileType)
            ? MetadataEngine.rust
            : MetadataEngine.android,
        requestedGroups: MetadataPlan._technicalGroup,
        reason: 'only technical metadata needs inspection',
        technicalOnly: true,
      );
    }

    return MetadataPlan(
      action: MetadataAction.fullExtraction,
      engine: isRustPreferredFormat(song.fileType)
          ? MetadataEngine.rust
          : MetadataEngine.android,
      requestedGroups: MetadataPlan._allGroups,
      reason: 'existing row needs ${needed.map((g) => g.name).join(', ')}',
    );
  }

  static MetadataPlan planForDiscovered({
    required AudioFileInfo file,
    SongEntity? existing,
    required bool fingerprintMatches,
    bool forceFull = false,
    bool includeRust = true,
  }) {
    final extension = file.extension.isNotEmpty
        ? file.extension
        : normalizedExtension(file.filePath ?? file.uri);
    final rustPreferred = isRustPreferredFormat(extension);

    if (forceFull) {
      return MetadataPlan(
        action: MetadataAction.fullExtraction,
        engine: rustPreferred && includeRust
            ? MetadataEngine.rust
            : MetadataEngine.android,
        requestedGroups: MetadataPlan._allGroups,
        reason: 'full scan requires authoritative metadata',
      );
    }

    if (existing != null && fingerprintMatches) {
      final existingPlan = planForExisting(existing, allowFailedRetry: false);
      if (!existingPlan.needsExtraction) {
        return existingPlan;
      }
      if (existingPlan.skipReason == MetadataSkipReason.failedAwaitingRetry) {
        return existingPlan;
      }

      final mask = effectiveInspectionMask(existing);
      final technicalState = metadataInspectionState(
        mask,
        MetadataInspectionGroup.technical,
      );
      final needed = _neededCoreGroups(existing);
      final outdated = existing.metadataVersion < kCurrentTrackMetadataVersion;
      final onlyTechnicalNeedsWork =
          !outdated &&
          needed.isNotEmpty &&
          needed.every((group) => group == MetadataInspectionGroup.technical);
      final technicalAlreadyComplete =
          technicalState == MetadataInspectionState.verified ||
          (technicalState == MetadataInspectionState.indexed &&
              !_existingNeedsTechnicalRepair(existing));
      final tagsAndTotalsComplete = needed.every(
        (group) => group == MetadataInspectionGroup.technical,
      );

      if (!rustPreferred &&
          !outdated &&
          tagsAndTotalsComplete &&
          isTechnicalMetadataSufficient(file)) {
        if (onlyTechnicalNeedsWork || technicalAlreadyComplete) {
          return const MetadataPlan(
            action: MetadataAction.useIndexed,
            engine: MetadataEngine.none,
            requestedGroups: {},
            reason: 'indexed metadata now supplies missing technical fields',
          );
        }
      }
      return existingPlan;
    }

    if (rustPreferred && includeRust) {
      return const MetadataPlan(
        action: MetadataAction.fullExtraction,
        engine: MetadataEngine.rust,
        requestedGroups: MetadataPlan._allGroups,
        reason: 'format requires Rust extractor',
      );
    }

    if (isTechnicalMetadataSufficient(file)) {
      return const MetadataPlan(
        action: MetadataAction.useIndexed,
        engine: MetadataEngine.none,
        requestedGroups: {},
        reason: 'indexed metadata covers required technical fields',
      );
    }

    if (_hasUsableIndexedTags(file)) {
      return MetadataPlan(
        action: MetadataAction.technicalProbe,
        engine: MetadataEngine.android,
        requestedGroups: MetadataPlan._technicalGroup,
        reason: 'indexed tags usable; only technical fields are missing',
        technicalOnly: true,
      );
    }

    return const MetadataPlan(
      action: MetadataAction.fullExtraction,
      engine: MetadataEngine.android,
      requestedGroups: MetadataPlan._allGroups,
      reason: 'missing technical and descriptive metadata',
    );
  }
}
