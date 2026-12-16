import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Durable marker for an all-folder scan that was interrupted before it could
/// report a clean outcome. The checkpoint is advisory: scans remain idempotent
/// and safe to restart, and library rows already committed stay browsable.
class ScanRecoveryCheckpoint {
  const ScanRecoveryCheckpoint({
    required this.mode,
    required this.startedAt,
    this.availableTracks = 0,
    this.foldersCompleted = 0,
    this.foldersTotal = 0,
    this.lastFolder,
  });

  final String mode;
  final DateTime startedAt;
  final int availableTracks;
  final int foldersCompleted;
  final int foldersTotal;
  final String? lastFolder;

  bool get isFullScan => mode == 'full';

  ScanRecoveryCheckpoint copyWith({
    String? mode,
    DateTime? startedAt,
    int? availableTracks,
    int? foldersCompleted,
    int? foldersTotal,
    String? lastFolder,
  }) {
    return ScanRecoveryCheckpoint(
      mode: mode ?? this.mode,
      startedAt: startedAt ?? this.startedAt,
      availableTracks: availableTracks ?? this.availableTracks,
      foldersCompleted: foldersCompleted ?? this.foldersCompleted,
      foldersTotal: foldersTotal ?? this.foldersTotal,
      lastFolder: lastFolder ?? this.lastFolder,
    );
  }

  Map<String, Object?> toJson() => {
    'version': 1,
    'mode': mode,
    'startedAt': startedAt.toUtc().toIso8601String(),
    'availableTracks': availableTracks,
    'foldersCompleted': foldersCompleted,
    'foldersTotal': foldersTotal,
    'lastFolder': lastFolder,
  };

  static ScanRecoveryCheckpoint? fromJson(Object? value) {
    if (value is! Map) return null;
    final mode = value['mode'];
    if (mode != 'quick' && mode != 'full') return null;
    final startedRaw = value['startedAt'];
    final startedAt = startedRaw is String
        ? DateTime.tryParse(startedRaw)
        : null;
    if (startedAt == null) return null;

    int readCount(String key) {
      final raw = value[key];
      return raw is int && raw >= 0 ? raw : 0;
    }

    final lastFolder = value['lastFolder'];
    return ScanRecoveryCheckpoint(
      mode: mode as String,
      startedAt: startedAt,
      availableTracks: readCount('availableTracks'),
      foldersCompleted: readCount('foldersCompleted'),
      foldersTotal: readCount('foldersTotal'),
      lastFolder: lastFolder is String && lastFolder.trim().isNotEmpty
          ? lastFolder
          : null,
    );
  }
}

/// Persists the single interrupted all-folder scan checkpoint. Read/write
/// failures are logged and ignored so recovery bookkeeping can never block a
/// scan or startup.
class ScanRecoveryService {
  static const checkpointKey = 'library_scan_recovery_checkpoint';

  Future<void> _tail = Future<void>.value();

  Future<void> _serialize(Future<void> Function() operation) {
    final next = _tail.then((_) => operation());
    _tail = next.catchError((Object _) {});
    return next;
  }

  Future<ScanRecoveryCheckpoint?> load() async {
    await _tail;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(checkpointKey);
      if (raw == null) return null;
      final decoded = jsonDecode(raw);
      final checkpoint = ScanRecoveryCheckpoint.fromJson(decoded);
      if (checkpoint == null) {
        await prefs.remove(checkpointKey);
      }
      return checkpoint;
    } catch (error) {
      debugPrint('Could not read scan recovery checkpoint: $error');
      return null;
    }
  }

  Future<void> save(ScanRecoveryCheckpoint checkpoint) {
    return _serialize(() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(checkpointKey, jsonEncode(checkpoint.toJson()));
      } catch (error) {
        debugPrint('Could not save scan recovery checkpoint: $error');
      }
    });
  }

  Future<void> clear() {
    return _serialize(() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(checkpointKey);
      } catch (error) {
        debugPrint('Could not clear scan recovery checkpoint: $error');
      }
    });
  }
}
