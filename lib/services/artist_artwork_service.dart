import 'dart:async';
import 'dart:collection';
import 'dart:io';

import '../core/utils/dev_log.dart';
import '../data/entities/artist_entity.dart';
import '../data/repositories/artist_repository.dart';
import '../models/song.dart';
import 'album_art_service.dart';
import 'artwork/artwork_disk_store.dart';
import 'sources/network_source_service.dart';

export '../data/entities/artist_entity.dart' show ArtistArtSource;

/// Resolves artist pictures, preferring explicitly tagged embedded portraits
/// over album covers and online fallbacks.
class ArtistArtworkService {
  ArtistArtworkService._();

  static final ArtistArtworkService instance = ArtistArtworkService._();

  /// Re-check tags that had no portrait after a week, so a library update can
  /// surface newly added artwork without rescanning on every page open.
  static const Duration _retryAfter = Duration(days: 7);

  /// Tag parsing is I/O heavy; keep background tile lookups from saturating
  /// the disk while the user scrolls.
  static const int _maxConcurrentSearches = 2;

  late final ArtistRepository _artistRepository = ArtistRepository();
  final Map<(String, bool, int), Future<String?>> _inFlight = {};
  final Queue<Completer<void>> _searchQueue = Queue();
  int _activeSearches = 0;

  /// Return the best local artist picture for [artistName].
  ///
  /// Existing embedded/custom/online art short-circuits. Otherwise the songs'
  /// tags are searched for picture types 7, 8 or 10. When [thorough] is false
  /// only the first playable track is checked (used by list tiles); a miss is
  /// not cached so the detail page can still do the exhaustive pass.
  Future<String?> resolveForArtist({
    required String artistName,
    required List<Song> songs,
    bool thorough = true,
  }) async {
    if (artistName.isEmpty) return null;

    final generation = AlbumArtService.instance.cacheGeneration;
    final key = (artistName.toLowerCase(), thorough, generation);
    final pending = _inFlight[key];
    if (pending != null) return pending;

    final future =
        _resolveForArtist(
          artistName: artistName,
          songs: songs,
          thorough: thorough,
          generation: generation,
        ).catchError((Object error) {
          devLog('Artist artwork resolution failed for $artistName: $error');
          return null;
        });
    _inFlight[key] = future;
    try {
      return await future;
    } finally {
      _inFlight.remove(key);
    }
  }

  Future<String?> _resolveForArtist({
    required String artistName,
    required List<Song> songs,
    required bool thorough,
    required int generation,
  }) async {
    bool isCurrent() => generation == AlbumArtService.instance.cacheGeneration;
    final record = await _artistRepository.getByName(artistName);
    final artPath = record?.artPath;
    final source = record?.artSource;
    final hasArt = await _hasArtwork(artPath);
    if (!isCurrent()) return null;
    // An evicted managed cache file is not authoritative even when its source
    // is embeddedArtist; re-resolve on demand instead of waiting for the
    // weekly retry window or dropping the artwork.
    final managedMissing =
        !hasArt && AlbumArtService.isManagedArtworkPath(artPath);

    if (hasArt &&
        (source == ArtistArtSource.embeddedArtist ||
            source == ArtistArtSource.appleMusic ||
            source == ArtistArtSource.custom)) {
      return artPath;
    }

    final checkedAt = record?.artCheckedAt;
    if (!managedMissing &&
        checkedAt != null &&
        DateTime.now().difference(checkedAt) < _retryAfter) {
      return hasArt ? artPath : null;
    }

    final recoveringEmbedded =
        managedMissing && source == ArtistArtSource.embeddedArtist;
    final origin = record?.artworkAudioSourcePath;
    final digest = recoveringEmbedded && origin == null && artPath != null
        ? ArtworkDiskStore.v4DigestOf(artPath) ??
              ArtworkDiskStore.parseV3Key(artPath)?.digest
        : null;
    final resolved = await _withSearchSlot(
      () => _findEmbeddedArtistArt(
        artistName,
        record,
        songs,
        thorough: thorough || digest != null,
        generation: generation,
        requiredDigest: digest,
      ),
    );
    if (!isCurrent()) return null;
    if (resolved != null) return resolved;

    if (thorough && !managedMissing) {
      // Remember the miss so the next page open does not parse every tag again.
      // The existing path/source is preserved as the album-cover fallback.
      final saved = await _artistRepository.setArtIfUnchanged(
        artistName,
        hasArt ? artPath : null,
        expected: record,
        isCurrent: isCurrent,
        checkedAt: DateTime.now(),
      );
      if (saved) return isCurrent() && hasArt ? artPath : null;
    }
    // Keep missing managed pointers recoverable, and honor any concurrent
    // artwork selection made while the tags were being read.
    final current = await _artistRepository.getByName(artistName);
    final currentPath = current?.artPath;
    return await _hasArtwork(currentPath) && isCurrent() ? currentPath : null;
  }

  Future<bool> _hasArtwork(String? path) async =>
      path != null &&
      path.isNotEmpty &&
      (path.startsWith('http') || await File(path).exists());

  Future<String?> _findEmbeddedArtistArt(
    String artistName,
    ArtistEntity? record,
    List<Song> songs, {
    required bool thorough,
    required int generation,
    required String? requiredDigest,
  }) async {
    final origin = record?.artworkAudioSourcePath;
    final candidates = <String>{?origin};

    for (final song in songs) {
      final path = song.filePath;
      if (path == null || path.isEmpty) continue;

      final scheme = Uri.tryParse(path)?.scheme;
      if (isSupportedNetworkProtocol(scheme)) continue;

      // List tiles stay cheap; the detail page does the exhaustive pass.
      if (candidates.add(path) && !thorough) break;
    }

    for (final path in candidates) {
      if (generation != AlbumArtService.instance.cacheGeneration) break;
      try {
        final art = await AlbumArtService.instance.resolveArtistArtworkPath(
          artistName: artistName,
          expected: record,
          audioSourcePath: path,
          expectedCacheGeneration: generation,
          requiredDigest: requiredDigest,
        );
        if (art != null && art.isNotEmpty) return art;
      } catch (error) {
        devLog('Embedded artist artwork failed for $path: $error');
      }
    }
    return null;
  }

  Future<T> _withSearchSlot<T>(Future<T> Function() action) async {
    if (_activeSearches >= _maxConcurrentSearches) {
      final waiter = Completer<void>();
      _searchQueue.add(waiter);
      await waiter.future;
    }

    _activeSearches++;
    try {
      return await action();
    } finally {
      _activeSearches--;
      if (_searchQueue.isNotEmpty) {
        _searchQueue.removeFirst().complete();
      }
    }
  }
}
