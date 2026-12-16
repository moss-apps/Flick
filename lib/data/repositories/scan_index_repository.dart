import 'package:isar_community/isar.dart';

import '../database.dart';

/// Bounded persistence for persistent directory scan snapshots.
///
/// The scanner treats this repository as optional: if Isar has not been opened
/// (for example in scanner unit tests or during early startup) every operation
/// is a no-op. Writes happen in bounded chunks inside one transaction and only
/// after a complete, authoritative scan.
class ScanIndexRepository {
  ScanIndexRepository({Isar? isar, int chunkSize = 500})
    : _isar = isar,
      _chunkSize = chunkSize;

  final Isar? _isar;
  final int _chunkSize;

  Isar? get _db {
    if (_isar != null) return _isar;
    if (!Database.isOpen) return null;
    return Database.instance;
  }

  bool get isAvailable => _db != null;

  Future<ScanRootEntity?> getRoot(String rootKey) async {
    final db = _db;
    if (db == null) return null;
    return db.scanRootEntitys.where().rootKeyEqualTo(rootKey).findFirst();
  }

  Future<List<ScanDirectoryEntity>> getDirectories(
    String rootKey, {
    int offset = 0,
    int limit = 500,
  }) async {
    final db = _db;
    if (db == null) return const [];
    final all = await db.scanDirectoryEntitys
        .filter()
        .rootKeyEqualTo(rootKey)
        .offset(offset)
        .limit(limit)
        .findAll();
    return all;
  }

  /// Replaces the root's directory snapshot with [directories] in bounded
  /// chunks. If [root] is complete, it is written in the same transaction as
  /// the directories so readers never observe a completed root with a partial
  /// snapshot.
  Future<void> saveSnapshot({
    required ScanRootEntity root,
    required List<ScanDirectoryEntity> directories,
  }) async {
    final db = _db;
    if (db == null) return;
    await db.writeTxn(() async {
      final existingRoot = await db.scanRootEntitys
          .where()
          .rootKeyEqualTo(root.rootKey)
          .findFirst();
      if (existingRoot != null) {
        root.id = existingRoot.id;
      }
      await db.scanDirectoryEntitys
          .filter()
          .rootKeyEqualTo(root.rootKey)
          .deleteAll();
      for (var i = 0; i < directories.length; i += _chunkSize) {
        final end = (i + _chunkSize).clamp(0, directories.length);
        await db.scanDirectoryEntitys.putAll(directories.sublist(i, end));
      }
      await db.scanRootEntitys.put(root);
    });
  }

  /// Marks a root snapshot unusable without deleting its diagnostic history.
  Future<void> invalidateRoot(
    String rootKey, {
    required String reason,
    int? generation,
    DateTime? at,
  }) async {
    final db = _db;
    if (db == null) return;
    await db.writeTxn(() async {
      final root = await db.scanRootEntitys
          .where()
          .rootKeyEqualTo(rootKey)
          .findFirst();
      if (root == null) return;
      root
        ..complete = false
        ..invalidationReason = reason
        ..invalidatedAt = at ?? DateTime.now();
      if (generation != null) {
        root.lastCompletedGeneration = generation;
      }
      await db.scanRootEntitys.put(root);
    });
  }

  /// Removes snapshot rows for a root (folder removal or explicit full verify).
  Future<void> clearRoot(String rootKey) async {
    final db = _db;
    if (db == null) return;
    await db.writeTxn(() async {
      await db.scanDirectoryEntitys
          .filter()
          .rootKeyEqualTo(rootKey)
          .deleteAll();
      await db.scanRootEntitys.where().rootKeyEqualTo(rootKey).deleteAll();
    });
  }
}
