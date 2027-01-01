import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../core/utils/string_sort_utils.dart';
import '../data/repositories/song_repository.dart';
import '../models/song.dart';
import 'album_art_service.dart';
import 'metadata_editor_service.dart';
import 'player_service.dart';
import 'sources/network_source_service.dart';
import 'package:flick/l10n/english_l10n.dart';

enum AlbumArtMatchQuality { exact, edition, broader }

class AlbumArtImportException implements Exception {
  const AlbumArtImportException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AlbumArtCandidate {
  const AlbumArtCandidate({
    required this.previewUrl,
    required this.imageUrl,
    required this.title,
    required this.artist,
    required this.sourceLabel,
    this.releaseDate,
    this.matchQuality = AlbumArtMatchQuality.exact,
  });

  final String previewUrl;
  final String imageUrl;
  final String title;
  final String artist;
  final String sourceLabel;
  final String? releaseDate;
  final AlbumArtMatchQuality matchQuality;
}

enum AlbumArtScope { wholeAlbum, songOnly }

class AlbumArtUpdateResult {
  const AlbumArtUpdateResult({
    required this.albumName,
    required this.albumArtist,
    required this.albumArtPath,
    required this.filePaths,
  });

  final String albumName;
  final String albumArtist;
  final String? albumArtPath;
  final List<String> filePaths;
}

class AlbumArtImportService {
  AlbumArtImportService({SongRepository? songRepository, http.Client? client})
    : _songRepository = songRepository ?? SongRepository(),
      _client = client ?? http.Client();

  static final AlbumArtImportService instance = AlbumArtImportService();
  static const String _customArtworkDirectoryName = 'album_art_overrides';
  static const Duration _requestTimeout = Duration(seconds: 12);
  static const String _musicBrainzHost = 'musicbrainz.org';
  static const String _coverArtHost = 'coverartarchive.org';

  final SongRepository _songRepository;
  final http.Client _client;
  final _cache =
      <(String, String, String, String, int?), List<AlbumArtCandidate>>{};
  final _cooldowns = <String, DateTime>{};
  DateTime? _nextMusicBrainzRequest;

  bool isCustomArtworkPath(String? path) {
    if (path == null || path.isEmpty) {
      return false;
    }

    final normalized = path.replaceAll('\\', '/');
    return normalized.contains('/$_customArtworkDirectoryName/');
  }

  /// Emit a warm snapshot synchronously, then publish each successful lookup.
  /// A failed refresh must never replace known results with a negative entry.
  Future<void> searchOnlineCandidates({
    required String album,
    required String artist,
    required void Function(List<AlbumArtCandidate>) onResults,
    required bool Function() isCurrent,
    String? title,
    String? trackArtist,
    int? year,
  }) async {
    if (album.isEmpty) return;
    final key = (
      _normalizeForSearch(album),
      _normalizeForSearch(artist),
      _normalizeForSearch(title ?? ''),
      _normalizeForSearch(trackArtist ?? ''),
      year,
    );
    final cached = _cache[key] ?? const <AlbumArtCandidate>[];
    if (cached.isNotEmpty) onResults(cached);
    final fresh = <String, _ScoredCandidate>{};
    Object? failure;
    var hadSuccess = false;

    _ScoredCandidate? evaluate(
      AlbumArtCandidate candidate, {
      bool trustedTrack = false,
    }) {
      return _evaluateCandidate(
        candidate,
        expectedAlbum: album,
        expectedArtist: artist,
        trustedArtist: trustedTrack && trackArtist != null ? trackArtist : null,
        expectedYear: year,
        trustedTrack: trustedTrack,
      );
    }

    bool hasExactMatch() =>
        fresh.values.any((item) => item.quality == AlbumArtMatchQuality.exact);

    void publish({bool includeCache = true}) {
      if (!isCurrent()) return;
      final merged = <String, _ScoredCandidate>{
        if (includeCache)
          for (final c in cached)
            _artworkIdentity(c.imageUrl): _ScoredCandidate(
              c,
              _qualityPriority(c.matchQuality) * 100,
            ),
      };
      for (final item in fresh.values) {
        final identity = _artworkIdentity(item.candidate.imageUrl);
        final previous = merged[identity];
        if (previous == null || item.compareTo(previous) > 0) {
          merged[identity] = item;
        }
      }
      final ranked = merged.values.toList()..sort((a, b) => b.compareTo(a));
      final primary = ranked
          .where((item) => item.quality != AlbumArtMatchQuality.broader)
          .take(12);
      final broader = ranked
          .where((item) => item.quality == AlbumArtMatchQuality.broader)
          .take(12);
      final snapshot = List<AlbumArtCandidate>.unmodifiable([
        for (final item in primary) item.candidate,
        for (final item in broader) item.candidate,
      ]);
      if (snapshot.isNotEmpty) {
        _cache.remove(key);
        _cache[key] = snapshot;
        if (_cache.length > 64) _cache.remove(_cache.keys.first);
      }
      if (snapshot.isNotEmpty || cached.isNotEmpty) onResults(snapshot);
    }

    Future<void> collect(
      Future<List<AlbumArtCandidate>> request, {
      bool trustedTrack = false,
    }) async {
      try {
        final items = await request;
        hadSuccess = true;
        if (!isCurrent()) return;
        for (final item in items) {
          final evaluated = evaluate(item, trustedTrack: trustedTrack);
          if (evaluated == null) continue;
          final identity = _artworkIdentity(item.imageUrl);
          final previous = fresh[identity];
          if (previous == null || evaluated.compareTo(previous) > 0) {
            fresh[identity] = evaluated;
          }
        }
        if (items.isNotEmpty) publish();
      } catch (error) {
        failure ??= error;
      }
    }

    Future<void> archive(String queryAlbum, String queryArtist) async {
      for (final group in [true, false]) {
        if (!isCurrent() ||
            fresh.values
                    .where(
                      (item) => item.quality != AlbumArtMatchQuality.broader,
                    )
                    .length >=
                12) {
          return;
        }
        try {
          final matches = await _searchMusicBrainz(
            entityType: group ? 'release-group' : 'release',
            titleField: group ? 'releasegroup' : 'release',
            album: queryAlbum,
            artist: queryArtist,
            expectedAlbum: album,
            expectedArtist: artist,
            expectedYear: year,
            isCurrent: isCurrent,
          );
          if (!isCurrent()) return;
          await Future.wait(
            matches
                .take(4)
                .map(
                  (match) => collect(_loadCoverArtCandidatesForMatch(match)),
                ),
          );
        } catch (error) {
          failure ??= error;
          if (error is TimeoutException ||
              _cooldowns.containsKey(_musicBrainzHost)) {
            return;
          }
        }
      }
    }

    final executedQueries = <String>{};

    Future<void> runAlbumWave(
      String queryAlbum,
      String queryArtist, {
      bool includeArchive = true,
    }) async {
      if (!isCurrent()) return;
      final signature =
          'album:${_normalizeForSearch(queryAlbum)}:'
          '${_normalizeForSearch(queryArtist)}:${includeArchive ? 1 : 0}';
      if (!executedQueries.add(signature)) return;
      await Future.wait([
        if (includeArchive) archive(queryAlbum, queryArtist),
        collect(_searchITunes(album: queryAlbum, artist: queryArtist)),
        collect(_searchDeezer(album: queryAlbum, artist: queryArtist)),
      ]);
    }

    Future<void> runTrackWave(String queryTitle, String queryArtist) async {
      if (!isCurrent() || queryTitle.trim().isEmpty) return;
      final signature =
          'track:${_normalizeForSearch(queryTitle)}:'
          '${_normalizeForSearch(queryArtist)}';
      if (!executedQueries.add(signature)) return;
      await Future.wait([
        collect(
          _searchITunesTracks(title: queryTitle, artist: queryArtist),
          trustedTrack: true,
        ),
        collect(
          _searchDeezerTracks(title: queryTitle, artist: queryArtist),
          trustedTrack: true,
        ),
      ]);
    }

    await runAlbumWave(album, artist);
    if (!isCurrent()) return;

    final cleanedAlbum = _cleanAlbumForSearch(album);
    final cleanedArtist = _cleanArtistForSearch(artist);
    final trackSearchArtist = (trackArtist?.trim().isNotEmpty ?? false)
        ? _cleanArtistForSearch(trackArtist!.trim())
        : cleanedArtist;
    if (!hasExactMatch() &&
        (cleanedAlbum != album || cleanedArtist != artist)) {
      await runAlbumWave(cleanedAlbum, cleanedArtist);
    }
    if (!isCurrent()) return;

    if (!hasExactMatch() && title != null && title.trim().isNotEmpty) {
      await runTrackWave(_cleanTrackForSearch(title), trackSearchArtist);
    }
    if (!isCurrent()) return;

    // A compilation or incorrect artist tag can exclude the right album. Only
    // relax the artist constraint after the precise searches have failed.
    if (!hasExactMatch() && cleanedArtist.isNotEmpty) {
      await runAlbumWave(cleanedAlbum, '', includeArchive: false);
    }
    if (!isCurrent()) return;
    if (fresh.isEmpty && failure != null && !hadSuccess) {
      throw _asImportException(failure!);
    }
    if (cached.isNotEmpty && failure == null) {
      if (fresh.isEmpty) _cache.remove(key);
      publish(includeCache: false);
    } else if (fresh.isEmpty) {
      publish();
    }
  }

  Future<AlbumArtUpdateResult> applyOnlineCandidate({
    required Song song,
    required AlbumArtCandidate candidate,
  }) async {
    final response = await _client
        .get(Uri.parse(candidate.imageUrl), headers: _downloadHeaders())
        .timeout(_requestTimeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AlbumArtImportException(
        l10n.failedToDownloadAlbumArt(response.statusCode),
      );
    }

    return applyImageBytes(song: song, bytes: response.bodyBytes);
  }

  Future<AlbumArtUpdateResult> applyOnlineCandidateToSong({
    required Song song,
    required AlbumArtCandidate candidate,
  }) async {
    final response = await _client
        .get(Uri.parse(candidate.imageUrl), headers: _downloadHeaders())
        .timeout(_requestTimeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AlbumArtImportException(
        l10n.failedToDownloadAlbumArt(response.statusCode),
      );
    }

    return applyImageBytesToSong(song: song, bytes: response.bodyBytes);
  }

  Future<AlbumArtUpdateResult> applyImageBytes({
    required Song song,
    required Uint8List bytes,
  }) async {
    if (!_looksLikeImage(bytes)) {
      throw AlbumArtImportException(l10n.selectedFileIsNotASupported);
    }

    final group = await _resolveAlbumGroup(song);
    final filePaths = _albumFilePaths(group);
    final file = await _writeCustomArtwork(group.key, bytes, filePaths);

    return AlbumArtUpdateResult(
      albumName: group.albumName,
      albumArtist: group.albumArtist,
      albumArtPath: file.path,
      filePaths: filePaths,
    );
  }

  /// Permanently embeds [bytes] as the front cover of [song]'s audio file,
  /// then records the same bytes as that song's Flick artwork. Only local
  /// FLAC/MP3 songs are eligible; callers must obtain the user's explicit
  /// confirmation that they have the right to use the image.
  Future<AlbumArtUpdateResult> applyEmbeddedImageBytesToSong({
    required Song song,
    required Uint8List bytes,
  }) async {
    if (!_looksLikeImage(bytes)) {
      throw AlbumArtImportException(l10n.selectedFileIsNotASupported);
    }
    final write = await MetadataEditorService.instance.embedFrontCover(
      song,
      bytes,
    );
    if (!write.verified) {
      throw AlbumArtImportException(
        write.message ?? l10n.englishForFilipino.couldNotEmbedArtwork,
      );
    }
    return applyImageBytesToSong(song: song, bytes: bytes);
  }

  Future<AlbumArtUpdateResult> removeCustomArtwork(Song song) async {
    final group = await _resolveAlbumGroup(song);
    final filePaths = _albumFilePaths(group);
    final customPaths = group.songs
        .map((entry) => entry.albumArt)
        .whereType<String>()
        .where(isCustomArtworkPath)
        .toSet();

    if (customPaths.isEmpty) {
      throw AlbumArtImportException(l10n.noCustomAlbumArtIsSet);
    }

    await _songRepository.updateAlbumArtPaths(filePaths, null);

    await _cleanOverrides(customPaths);

    return AlbumArtUpdateResult(
      albumName: group.albumName,
      albumArtist: group.albumArtist,
      albumArtPath: null,
      filePaths: filePaths,
    );
  }

  Future<AlbumArtUpdateResult> applyImageBytesToSong({
    required Song song,
    required Uint8List bytes,
  }) async {
    if (!_looksLikeImage(bytes)) {
      throw AlbumArtImportException(l10n.selectedFileIsNotASupported);
    }

    final filePath = song.filePath;
    if (filePath == null || filePath.isEmpty) {
      throw AlbumArtImportException(l10n.songHasNoFilePath);
    }

    final file = await _writeCustomArtwork(filePath, bytes, [filePath]);

    return AlbumArtUpdateResult(
      albumName: song.album ?? song.title,
      albumArtist: song.albumArtist ?? song.artist,
      albumArtPath: file.path,
      filePaths: [filePath],
    );
  }

  Future<AlbumArtUpdateResult> removeCustomArtworkForSong(Song song) async {
    final filePath = song.filePath;
    if (filePath == null || filePath.isEmpty) {
      throw AlbumArtImportException(l10n.songHasNoFilePath);
    }

    final currentPath = song.albumArt;
    if (currentPath == null || !isCustomArtworkPath(currentPath)) {
      throw AlbumArtImportException(l10n.noCustomAlbumArtIsSet);
    }

    await _songRepository.updateAlbumArtPath(filePath, null);

    await _cleanOverrides({currentPath});

    return AlbumArtUpdateResult(
      albumName: song.album ?? song.title,
      albumArtist: song.albumArtist ?? song.artist,
      albumArtPath: null,
      filePaths: [filePath],
    );
  }

  /// Clears auto-resolved artwork for an album and re-derives it from the
  /// files themselves. Custom (user-picked) artwork is left untouched.
  Future<AlbumArtUpdateResult> resetArtwork(Song song) async {
    final group = await _resolveAlbumGroup(song);
    return _resetArtworkEntries(
      albumName: group.albumName,
      albumArtist: group.albumArtist,
      songs: group.songs,
    );
  }

  /// Like [resetArtwork] but only for [song].
  Future<AlbumArtUpdateResult> resetArtworkForSong(Song song) async {
    return _resetArtworkEntries(
      albumName: song.album ?? song.title,
      albumArtist: song.albumArtist ?? song.artist,
      songs: [song],
    );
  }

  Future<AlbumArtUpdateResult> _resetArtworkEntries({
    required String albumName,
    required String albumArtist,
    required List<Song> songs,
  }) async {
    final filePaths = <String>[];
    for (final entry in songs) {
      final path = entry.filePath;
      if (path == null || path.isEmpty) continue;
      if (isCustomArtworkPath(entry.albumArt)) continue;
      // Network songs keep their server cover marker in the DB; re-resolving
      // without it would drop the artwork instead of refreshing it.
      if (isSupportedNetworkProtocol(Uri.tryParse(path)?.scheme)) continue;
      filePaths.add(path);
    }

    if (filePaths.isEmpty) {
      throw AlbumArtImportException(l10n.noLibraryFilesForThisAlbum);
    }

    for (final path in filePaths) {
      await _songRepository.updateAlbumArtPath(path, null);
    }

    // Drop stale in-memory artwork first so a reset is visible immediately,
    // then re-derive per file (a successful resolve syncs on its own).
    PlayerService().syncAlbumArtPaths(filePaths: filePaths, albumArtPath: null);

    final artService = AlbumArtService.instance;
    for (final path in filePaths) {
      artService.evictFolderCoverCache(path);
      try {
        await artService.resolveArtworkPath(audioSourcePath: path);
      } catch (_) {
        // Best effort: CachedImageWidget retries on the next build.
      }
    }

    return AlbumArtUpdateResult(
      albumName: albumName,
      albumArtist: albumArtist,
      albumArtPath: null,
      filePaths: filePaths,
    );
  }

  Future<List<_MusicBrainzMatch>> _searchMusicBrainz({
    required String entityType,
    required String titleField,
    required String album,
    required String artist,
    required String expectedAlbum,
    required String expectedArtist,
    required int? expectedYear,
    required bool Function() isCurrent,
  }) async {
    // Serialize MusicBrainz starts, including searches from reopened sheets.
    while (_nextMusicBrainzRequest?.isAfter(DateTime.now()) ?? false) {
      await Future<void>.delayed(
        _nextMusicBrainzRequest!.difference(DateTime.now()),
      );
      if (!isCurrent()) return const [];
    }
    _nextMusicBrainzRequest = DateTime.now().add(const Duration(seconds: 1));
    final query = _buildMusicBrainzQuery(
      titleField: titleField,
      album: album,
      artist: artist,
    );
    final response = await _getJson(
      Uri.https(_musicBrainzHost, '/ws/2/$entityType', {
        'query': query,
        'fmt': 'json',
        'limit': '8',
      }),
    );

    final listKey = entityType == 'release-group'
        ? 'release-groups'
        : 'releases';
    final entries = response[listKey];
    if (entries is! List) {
      return const [];
    }

    final matches = <_MusicBrainzMatch>[];
    for (final entry in entries) {
      if (entry is! Map<String, dynamic>) {
        continue;
      }

      final id = (entry['id'] as String?)?.trim();
      final title = (entry['title'] as String?)?.trim();
      if (id == null || id.isEmpty || title == null || title.isEmpty) {
        continue;
      }

      final resultArtist = _artistCreditLabel(entry['artist-credit']);
      final releaseDate =
          ((entry['first-release-date'] ?? entry['date']) as String?)?.trim();
      final primaryType = (entry['primary-type'] as String?)?.trim();
      final evaluation = _evaluateFields(
        albumTitle: title,
        candidateArtist: resultArtist,
        candidateDate: releaseDate,
        expectedAlbum: expectedAlbum,
        expectedArtist: expectedArtist,
        expectedYear: expectedYear,
      );
      if (evaluation == null) continue;

      matches.add(
        _MusicBrainzMatch(
          id: id,
          entityType: entityType,
          title: title,
          artist: resultArtist,
          releaseDate: releaseDate,
          score:
              evaluation.score +
              (primaryType?.toLowerCase() == 'album' ? 5 : 0),
        ),
      );
    }

    matches.sort((a, b) {
      final scoreCompare = b.score.compareTo(a.score);
      if (scoreCompare != 0) {
        return scoreCompare;
      }
      return compareCaseInsensitive(a.title, b.title);
    });

    return matches;
  }

  Future<List<AlbumArtCandidate>> _searchITunes({
    required String album,
    required String artist,
  }) async {
    final query = '$album $artist'.trim();
    final response = await _getJson(
      Uri.https('itunes.apple.com', '/search', {
        'term': query,
        'entity': 'album',
        'limit': '10',
        'country': 'US',
      }),
    );

    final results = response['results'];
    if (results is! List || results.isEmpty) {
      return const [];
    }

    final candidates = <AlbumArtCandidate>[];
    for (final result in results.take(8)) {
      if (result is! Map<String, dynamic>) {
        continue;
      }

      final title = (result['collectionName'] as String?)?.trim();
      if (title == null || title.isEmpty) {
        continue;
      }

      final itunesArtist = (result['artistName'] as String?)?.trim() ?? '';
      final releaseDate = (result['releaseDate'] as String?)?.trim();
      final artworkUrl = (result['artworkUrl100'] as String?)?.trim();
      if (artworkUrl == null || artworkUrl.isEmpty) {
        continue;
      }

      final previewUrl = artworkUrl.replaceAll('100x100bb', '600x600bb');
      final imageUrl = artworkUrl.replaceAll('100x100bb', '3000x3000bb');

      candidates.add(
        AlbumArtCandidate(
          previewUrl: previewUrl,
          imageUrl: imageUrl,
          title: title,
          artist: itunesArtist,
          sourceLabel: 'iTunes',
          releaseDate: releaseDate,
        ),
      );
    }

    return candidates;
  }

  Future<List<AlbumArtCandidate>> _searchDeezer({
    required String album,
    required String artist,
  }) async {
    final query = [
      'album:"${_escapeQueryValue(album)}"',
      if (artist.isNotEmpty) 'artist:"${_escapeQueryValue(artist)}"',
    ].join(' ');
    final response = await _getJson(
      Uri.https('api.deezer.com', '/search/album', {'q': query, 'limit': '10'}),
    );

    if (response['error'] != null) {
      throw AlbumArtImportException(l10n.failedToSearchAlbumArtOnline);
    }
    final data = response['data'];
    if (data is! List || data.isEmpty) {
      return const [];
    }

    final candidates = <AlbumArtCandidate>[];
    for (final item in data.take(8)) {
      if (item is! Map<String, dynamic>) {
        continue;
      }

      final title = (item['title'] as String?)?.trim();
      if (title == null || title.isEmpty) {
        continue;
      }

      final deezerArtist = item['artist'] is Map<String, dynamic>
          ? ((item['artist'] as Map<String, dynamic>)['name'] as String?)
                    ?.trim() ??
                ''
          : '';
      final releaseDate = (item['release_date'] as String?)?.trim();
      final coverUrl = (item['cover_big'] as String?)?.trim();
      if (coverUrl == null || coverUrl.isEmpty) {
        continue;
      }

      candidates.add(
        AlbumArtCandidate(
          previewUrl: coverUrl,
          imageUrl: coverUrl,
          title: title,
          artist: deezerArtist,
          sourceLabel: 'Deezer',
          releaseDate: releaseDate,
        ),
      );
    }

    return candidates;
  }

  Future<List<AlbumArtCandidate>> _searchITunesTracks({
    required String title,
    required String artist,
  }) async {
    final response = await _getJson(
      Uri.https('itunes.apple.com', '/search', {
        'term': '$title $artist'.trim(),
        'entity': 'song',
        'limit': '10',
        'country': 'US',
      }),
    );
    final results = response['results'];
    if (results is! List) return const [];
    final candidates = <AlbumArtCandidate>[];
    for (final result in results.take(8)) {
      if (result is! Map<String, dynamic>) continue;
      final trackName = (result['trackName'] as String?)?.trim() ?? '';
      if (!_sameTrackTitle(title, trackName)) continue;
      final album = (result['collectionName'] as String?)?.trim() ?? '';
      final artworkUrl = (result['artworkUrl100'] as String?)?.trim() ?? '';
      if (album.isEmpty || artworkUrl.isEmpty) continue;
      candidates.add(
        AlbumArtCandidate(
          previewUrl: artworkUrl.replaceAll('100x100bb', '600x600bb'),
          imageUrl: artworkUrl.replaceAll('100x100bb', '3000x3000bb'),
          title: album,
          artist: (result['artistName'] as String?)?.trim() ?? '',
          sourceLabel: 'iTunes',
          releaseDate: (result['releaseDate'] as String?)?.trim(),
        ),
      );
    }
    return candidates;
  }

  Future<List<AlbumArtCandidate>> _searchDeezerTracks({
    required String title,
    required String artist,
  }) async {
    final query = [
      'track:"${_escapeQueryValue(title)}"',
      if (artist.isNotEmpty) 'artist:"${_escapeQueryValue(artist)}"',
    ].join(' ');
    final response = await _getJson(
      Uri.https('api.deezer.com', '/search', {'q': query, 'limit': '10'}),
    );
    if (response['error'] != null) {
      throw AlbumArtImportException(l10n.failedToSearchAlbumArtOnline);
    }
    final data = response['data'];
    if (data is! List) return const [];
    final candidates = <AlbumArtCandidate>[];
    for (final item in data.take(8)) {
      if (item is! Map<String, dynamic>) continue;
      if (!_sameTrackTitle(title, (item['title'] as String?)?.trim() ?? '')) {
        continue;
      }
      final album = item['album'];
      if (album is! Map<String, dynamic>) continue;
      final albumTitle = (album['title'] as String?)?.trim() ?? '';
      final coverUrl =
          (album['cover_big'] as String?)?.trim() ??
          (album['cover_medium'] as String?)?.trim() ??
          '';
      if (albumTitle.isEmpty || coverUrl.isEmpty) continue;
      final resultArtist = item['artist'];
      candidates.add(
        AlbumArtCandidate(
          previewUrl: coverUrl,
          imageUrl: coverUrl,
          title: albumTitle,
          artist: resultArtist is Map<String, dynamic>
              ? (resultArtist['name'] as String?)?.trim() ?? ''
              : '',
          sourceLabel: 'Deezer',
          releaseDate:
              (item['release_date'] as String?)?.trim() ??
              (album['release_date'] as String?)?.trim(),
        ),
      );
    }
    return candidates;
  }

  Future<List<AlbumArtCandidate>> _loadCoverArtCandidatesForMatch(
    _MusicBrainzMatch match,
  ) async {
    try {
      final response = await _getJson(
        Uri.https(_coverArtHost, '/${match.entityType}/${match.id}'),
      );
      final images = response['images'];
      if (images is! List || images.isEmpty) {
        return const [];
      }

      final frontImages = images.whereType<Map<String, dynamic>>().where((
        image,
      ) {
        return image['front'] == true;
      }).toList();
      final preferredImages = frontImages.isNotEmpty
          ? frontImages
          : images.whereType<Map<String, dynamic>>().take(1).toList();

      final candidates = <AlbumArtCandidate>[];
      for (final image in preferredImages.take(2)) {
        final imageUrl = (image['image'] as String?)?.trim();
        if (imageUrl == null || imageUrl.isEmpty) {
          continue;
        }

        final thumbnails = image['thumbnails'];
        final previewUrl = thumbnails is Map<String, dynamic>
            ? ((thumbnails['500'] ?? thumbnails['250']) as String?)?.trim() ??
                  imageUrl
            : imageUrl;

        candidates.add(
          AlbumArtCandidate(
            previewUrl: previewUrl,
            imageUrl: imageUrl,
            title: match.title,
            artist: match.artist,
            sourceLabel: match.entityType == 'release-group'
                ? 'MusicBrainz release group'
                : 'MusicBrainz release',
            releaseDate: match.releaseDate,
          ),
        );
      }

      return candidates;
    } on _AlbumArtHttpException catch (error) {
      if (error.statusCode == 404) {
        return const [];
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    if (_cooldowns[uri.host]?.isAfter(DateTime.now()) ?? false) {
      throw AlbumArtImportException(l10n.artworkLookupTemporarilyUnavailable);
    }
    _cooldowns.remove(uri.host);
    final response = await _client
        .get(uri, headers: _jsonHeaders())
        .timeout(_requestTimeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode == 429 || response.statusCode == 503) {
        final retry = response.headers['retry-after'] ?? '';
        _cooldowns[uri.host] = DateTime.now().add(
          Duration(seconds: int.tryParse(retry) ?? 30),
        );
      }
      throw _AlbumArtHttpException(
        statusCode: response.statusCode,
        message: 'HTTP ${response.statusCode}',
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw AlbumArtImportException(l10n.artworkLookupInvalidData);
    }

    return decoded;
  }

  Map<String, String> _jsonHeaders() {
    return const {
      'Accept': 'application/json',
      'User-Agent': 'FlickPlayer/0.12.0 (album-art-lookup)',
    };
  }

  Map<String, String> _downloadHeaders() {
    return const {'User-Agent': 'FlickPlayer/0.12.0 (album-art-lookup)'};
  }

  Future<AlbumGroup> _resolveAlbumGroup(Song song) async {
    final group = await _songRepository.getAlbumGroupForSong(song);
    if (group == null || group.songs.isEmpty) {
      throw AlbumArtImportException(l10n.couldNotResolveTheAlbum);
    }
    return group;
  }

  List<String> _albumFilePaths(AlbumGroup group) {
    final filePaths = group.songs
        .map((entry) => entry.filePath)
        .whereType<String>()
        .where((path) => path.isNotEmpty)
        .toSet()
        .toList();
    if (filePaths.isEmpty) {
      throw AlbumArtImportException(l10n.noLibraryFilesForThisAlbum);
    }
    return filePaths;
  }

  Future<void> _cleanOverrides(Set<String> paths) async {
    final overrides = paths.where(isCustomArtworkPath).toSet();
    if (overrides.isEmpty) return;
    try {
      overrides.removeAll(await _songRepository.getReferencedAlbumArtPaths());
      for (final path in overrides) {
        await File(path).delete();
      }
    } catch (_) {
      // Cleanup is best effort after a successful commit.
    }
  }

  Future<File> _writeCustomArtwork(
    String albumKey,
    Uint8List bytes,
    List<String> paths,
  ) async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final artworkDirectory = Directory(
      '${documentsDirectory.path}${Platform.pathSeparator}$_customArtworkDirectoryName',
    );
    if (!await artworkDirectory.exists()) {
      await artworkDirectory.create(recursive: true);
    }

    // A new path keeps the previous file intact until Isar commits and gives
    // the player and Flutter image cache a fresh identity for replacements.
    final digest = md5
        .convert(
          utf8.encode('$albumKey:${DateTime.now().microsecondsSinceEpoch}'),
        )
        .toString();
    final file = File(
      '${artworkDirectory.path}${Platform.pathSeparator}$digest.cover',
    );
    await file.create(exclusive: true);
    try {
      await file.writeAsBytes(bytes, flush: true);
      final previous = await _songRepository.replaceArtwork(paths, file.path);
      await _cleanOverrides(previous);
    } catch (_) {
      try {
        await file.delete();
      } on FileSystemException {
        // Preserve the original failure.
      }
      rethrow;
    }
    return file;
  }

  String _buildMusicBrainzQuery({
    required String titleField,
    required String album,
    required String artist,
  }) {
    final clauses = <String>['$titleField:"${_escapeQueryValue(album)}"'];
    if (artist.trim().isNotEmpty) {
      clauses.add('artist:"${_escapeQueryValue(artist)}"');
    }
    return clauses.join(' AND ');
  }

  String _escapeQueryValue(String value) {
    return value.replaceAll('"', ' ').trim();
  }

  String _artistCreditLabel(Object? artistCredit) {
    if (artistCredit is! List) {
      return '';
    }

    final parts = <String>[];
    for (final item in artistCredit) {
      if (item is! Map<String, dynamic>) {
        continue;
      }

      final name = (item['name'] as String?)?.trim();
      if (name != null && name.isNotEmpty) {
        parts.add(name);
      }

      final joinPhrase = item['joinphrase'] as String?;
      if (joinPhrase != null && joinPhrase.isNotEmpty) {
        parts.add(joinPhrase);
      }
    }

    return parts.join();
  }

  _ScoredCandidate? _evaluateCandidate(
    AlbumArtCandidate candidate, {
    required String expectedAlbum,
    required String expectedArtist,
    String? trustedArtist,
    int? expectedYear,
    bool trustedTrack = false,
  }) {
    final evaluation = _evaluateFields(
      albumTitle: candidate.title,
      candidateArtist: candidate.artist,
      candidateDate: candidate.releaseDate,
      expectedAlbum: expectedAlbum,
      expectedArtist: trustedTrack && trustedArtist != null
          ? trustedArtist
          : expectedArtist,
      expectedYear: expectedYear,
      trustedTrack: trustedTrack,
    );
    if (evaluation == null) return null;
    return _ScoredCandidate(
      AlbumArtCandidate(
        previewUrl: candidate.previewUrl,
        imageUrl: candidate.imageUrl,
        title: candidate.title,
        artist: candidate.artist,
        sourceLabel: candidate.sourceLabel,
        releaseDate: candidate.releaseDate,
        matchQuality: evaluation.quality,
      ),
      evaluation.score,
    );
  }

  _MatchEvaluation? _evaluateFields({
    required String albumTitle,
    required String candidateArtist,
    required String? candidateDate,
    required String expectedAlbum,
    required String expectedArtist,
    required int? expectedYear,
    bool trustedTrack = false,
  }) {
    final album = _albumRelation(expectedAlbum, albumTitle);
    final artist = _artistRelation(expectedArtist, candidateArtist);
    if (album == null) {
      if (trustedTrack &&
          expectedArtist.trim().isNotEmpty &&
          (artist == _ArtistRelation.exact ||
              artist == _ArtistRelation.compatible)) {
        return _MatchEvaluation(
          AlbumArtMatchQuality.exact,
          9500 + (artist == _ArtistRelation.exact ? 120 : 60),
        );
      }
      if (artist == _ArtistRelation.exact ||
          artist == _ArtistRelation.compatible) {
        return _MatchEvaluation(
          AlbumArtMatchQuality.broader,
          1000 + (artist == _ArtistRelation.exact ? 120 : 60),
        );
      }
      return null;
    }

    final AlbumArtMatchQuality quality;
    var score = album.score;
    if (expectedArtist.trim().isEmpty) {
      quality = album.relation == _AlbumRelation.exact
          ? AlbumArtMatchQuality.exact
          : AlbumArtMatchQuality.edition;
      score += 10000;
    } else if (artist == _ArtistRelation.exact ||
        artist == _ArtistRelation.compatible) {
      quality = album.relation == _AlbumRelation.exact
          ? AlbumArtMatchQuality.exact
          : AlbumArtMatchQuality.edition;
      score += quality == AlbumArtMatchQuality.exact ? 10000 : 7000;
      score += artist == _ArtistRelation.exact ? 120 : 60;
    } else {
      quality = AlbumArtMatchQuality.broader;
      score += 1000;
    }

    final candidateYear = _parseYear(candidateDate);
    if (expectedYear != null && candidateYear != null) {
      final difference = (candidateYear - expectedYear).abs();
      if (difference == 0) {
        score += 20;
      } else if (difference <= 1) {
        score += 10;
      }
    }
    return _MatchEvaluation(quality, score);
  }

  ({_AlbumRelation relation, int score})? _albumRelation(
    String expected,
    String candidate,
  ) {
    final expectedRaw = _normalizeText(expected);
    final candidateRaw = _normalizeText(candidate);
    if (expectedRaw.isEmpty || candidateRaw.isEmpty) return null;
    if (expectedRaw == candidateRaw) {
      return (relation: _AlbumRelation.exact, score: 50);
    }

    final expectedClean = _normalizeText(_cleanAlbumForSearch(expected));
    final candidateClean = _normalizeText(_cleanAlbumForSearch(candidate));
    if (expectedClean.isEmpty || candidateClean.isEmpty) return null;
    if (expectedClean == candidateClean) {
      return (relation: _AlbumRelation.edition, score: 35);
    }

    final expectedTokens = expectedClean.split(' ');
    final candidateTokens = candidateClean.split(' ');
    if (expectedTokens.length > candidateTokens.length &&
        _containsPhrase(expectedTokens, candidateTokens) &&
        _onlyEditionTokens(_difference(expectedTokens, candidateTokens))) {
      return (relation: _AlbumRelation.edition, score: 20);
    }
    if (candidateTokens.length > expectedTokens.length &&
        _containsPhrase(candidateTokens, expectedTokens) &&
        _onlyEditionTokens(_difference(candidateTokens, expectedTokens))) {
      return (relation: _AlbumRelation.edition, score: 20);
    }
    return null;
  }

  // Returns tokens in [outer] that are not present in [inner] in order.
  List<String> _difference(List<String> outer, List<String> inner) {
    final result = <String>[];
    var innerIndex = 0;
    for (final token in outer) {
      if (innerIndex < inner.length && token == inner[innerIndex]) {
        innerIndex++;
      } else {
        result.add(token);
      }
    }
    return innerIndex == inner.length ? result : outer;
  }

  bool _containsPhrase(List<String> haystack, List<String> needle) {
    if (needle.isEmpty || needle.length > haystack.length) return false;
    for (var start = 0; start <= haystack.length - needle.length; start++) {
      var matches = true;
      for (var i = 0; i < needle.length; i++) {
        if (haystack[start + i] != needle[i]) {
          matches = false;
          break;
        }
      }
      if (matches) return true;
    }
    return false;
  }

  bool _onlyEditionTokens(List<String> tokens) {
    if (tokens.isEmpty) return false;
    return tokens.every(_editionTokens.contains);
  }

  _ArtistRelation _artistRelation(String expected, String candidate) {
    final expectedNormalized = _normalizeArtist(expected);
    final candidateNormalized = _normalizeArtist(candidate);
    if (expectedNormalized.isEmpty || candidateNormalized.isEmpty) {
      return _ArtistRelation.unknown;
    }
    if (expectedNormalized == candidateNormalized) {
      return _ArtistRelation.exact;
    }
    if (_isArtistCompatible(expectedNormalized, candidateNormalized) ||
        _isArtistCompatible(candidateNormalized, expectedNormalized)) {
      return _ArtistRelation.compatible;
    }
    return _ArtistRelation.mismatch;
  }

  bool _isArtistCompatible(String longer, String shorter) {
    if (longer.startsWith('$shorter and ') ||
        longer.startsWith('$shorter with ')) {
      return true;
    }
    if (longer.contains(' $shorter ') &&
        shorter.length / longer.length >= 0.7) {
      return true;
    }
    return false;
  }

  String _normalizeArtist(String value) {
    var normalized = _normalizeText(_cleanArtistForSearch(value));
    if (normalized.startsWith('the ')) {
      normalized = normalized.substring(4);
    }
    return normalized;
  }

  String _cleanArtistForSearch(String value) {
    var result = value.replaceAll(
      RegExp(
        r'\s*[\(\[][^\)\]]*(?:feat\.?|ft\.?|featuring|with)[^\)\]]*[\)\]]',
        caseSensitive: false,
        unicode: true,
      ),
      ' ',
    );
    result = result.replaceAll(
      RegExp(
        r'\s+(?:feat\.?|ft\.?|featuring)\s+.*$',
        caseSensitive: false,
        unicode: true,
      ),
      '',
    );
    return result.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  String _cleanTrackForSearch(String value) {
    return _cleanArtistForSearch(_cleanAlbumForSearch(value));
  }

  bool _sameTrackTitle(String expected, String candidate) {
    final a = _normalizeText(_cleanTrackForSearch(expected));
    final b = _normalizeText(_cleanTrackForSearch(candidate));
    return a.isNotEmpty && a == b;
  }

  String _cleanAlbumForSearch(String value) {
    var result = value.replaceAllMapped(_bracketed, (match) {
      final inside = match.group(1) ?? '';
      return _isEditionDecoration(inside) ? ' ' : match.group(0)!;
    });
    final suffix = RegExp(r'\s+[-–—]\s+.*$', unicode: true).firstMatch(result);
    if (suffix != null && _isEditionDecoration(suffix.group(0)!)) {
      result = result.substring(0, suffix.start);
    }
    return result.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  bool _isEditionDecoration(String value) {
    return _editionPattern.hasMatch(value.toLowerCase());
  }

  int? _parseYear(String? value) {
    if (value == null) return null;
    final match = RegExp(r'\b(19|20)\d{2}\b').firstMatch(value);
    return match == null ? null : int.tryParse(match.group(0)!);
  }

  String _normalizeForSearch(String value) => _normalizeText(value);

  String _normalizeText(String value) {
    var result = value.toLowerCase();
    result = result.replaceAll('&', ' and ');
    for (final entry in _accentReplacements.entries) {
      result = result.replaceAll(entry.key, entry.value);
    }
    result = result.replaceAll(_combiningMarks, '');
    return result.replaceAll(_punctuation, ' ').replaceAll(_spaces, ' ').trim();
  }

  String _artworkIdentity(String imageUrl) {
    var result = imageUrl.trim();
    if (result.contains('mzstatic.com') ||
        result.contains('itunes.apple.com')) {
      result = result.replaceAll(
        RegExp(r'/\d+x\d+bb\.', caseSensitive: false),
        '/bb.',
      );
    }
    if (result.contains('dzcdn.net')) {
      result = result.replaceAll(
        RegExp(r'(/images/cover/[^/]+/)[^/]+$', caseSensitive: false),
        r'$1cover',
      );
    }
    return result;
  }

  static const _editionTokens = {
    'deluxe',
    'edition',
    'standard',
    'remaster',
    'remastered',
    'bonus',
    'expanded',
    'anniversary',
    'special',
    'collector',
    'collectors',
    'explicit',
    'clean',
    'japanese',
    'international',
    'mono',
    'stereo',
    'disc',
    'reissue',
    'limited',
    'tour',
    'soundtrack',
    'live',
    'acoustic',
    'instrumental',
    'karaoke',
    'version',
    'flac',
    'dsd',
    'bit',
    'khz',
    'resolution',
  };
  static final _bracketed = RegExp(r'[\(\[\{]([^\)\]\}]*)[\)\]\}]');
  static final _editionPattern = RegExp(
    r"\b(?:deluxe|edition|standard|remaster(?:ed)?|bonus|expanded|anniversary|"
    r"special|collector'?s?|explicit|clean|japan(?:ese)?|international|mono|"
    r"stereo|disc|reissue|limited|tour|soundtrack|motion picture|live|"
    r"acoustic|instrumental|karaoke|version|flac|hi[- ]?res|dsd|"
    r"\d+\s?bit|\d+(?:\.\d+)?\s?khz)\b",
    caseSensitive: false,
    unicode: true,
  );
  static final _combiningMarks = RegExp(r'\p{M}+', unicode: true);
  static final _punctuation = RegExp(r'[^\p{L}\p{N}]+', unicode: true);
  static final _spaces = RegExp(r'\s+');
  static const _accentReplacements = <String, String>{
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ä': 'a',
    'ã': 'a',
    'å': 'a',
    'ā': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'ē': 'e',
    'í': 'i',
    'ì': 'i',
    'î': 'i',
    'ï': 'i',
    'ī': 'i',
    'ó': 'o',
    'ò': 'o',
    'ô': 'o',
    'ö': 'o',
    'õ': 'o',
    'ø': 'o',
    'ō': 'o',
    'ú': 'u',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ū': 'u',
    'ñ': 'n',
    'ç': 'c',
    'ý': 'y',
    'ÿ': 'y',
    'ł': 'l',
    'ß': 'ss',
  };

  bool _looksLikeImage(Uint8List bytes) {
    if (bytes.isEmpty) {
      return false;
    }

    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return true;
    }

    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return true;
    }

    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return true;
    }

    if (bytes.length >= 6 &&
        bytes[0] == 0x47 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46) {
      return true;
    }

    if (bytes.length >= 2 && bytes[0] == 0x42 && bytes[1] == 0x4D) {
      return true;
    }

    return false;
  }

  AlbumArtImportException _asImportException(Object error) {
    if (error is AlbumArtImportException) {
      return error;
    }
    if (error is _AlbumArtHttpException) {
      if (error.statusCode == 503 || error.statusCode == 429) {
        return AlbumArtImportException(
          l10n.artworkLookupTemporarilyUnavailable,
        );
      }
      return AlbumArtImportException(
        l10n.artworkLookupFailed(error.statusCode),
      );
    }
    return AlbumArtImportException(l10n.failedToSearchAlbumArtOnline);
  }
}

enum _AlbumRelation { exact, edition }

enum _ArtistRelation { exact, compatible, mismatch, unknown }

class _MatchEvaluation {
  const _MatchEvaluation(this.quality, this.score);

  final AlbumArtMatchQuality quality;
  final int score;
}

class _ScoredCandidate {
  const _ScoredCandidate(this.candidate, this.score);

  final AlbumArtCandidate candidate;
  final int score;

  AlbumArtMatchQuality get quality => candidate.matchQuality;

  int compareTo(_ScoredCandidate other) {
    final qualityCompare = _qualityPriority(
      quality,
    ).compareTo(_qualityPriority(other.quality));
    if (qualityCompare != 0) return qualityCompare;
    final scoreCompare = score.compareTo(other.score);
    if (scoreCompare != 0) return scoreCompare;
    return other.candidate.imageUrl.compareTo(candidate.imageUrl);
  }
}

int _qualityPriority(AlbumArtMatchQuality quality) {
  switch (quality) {
    case AlbumArtMatchQuality.exact:
      return 3;
    case AlbumArtMatchQuality.edition:
      return 2;
    case AlbumArtMatchQuality.broader:
      return 1;
  }
}

class _MusicBrainzMatch {
  const _MusicBrainzMatch({
    required this.id,
    required this.entityType,
    required this.title,
    required this.artist,
    required this.releaseDate,
    required this.score,
  });

  final String id;
  final String entityType;
  final String title;
  final String artist;
  final String? releaseDate;
  final int score;
}

class _AlbumArtHttpException implements Exception {
  const _AlbumArtHttpException({
    required this.statusCode,
    required this.message,
  });

  final int statusCode;
  final String message;

  @override
  String toString() => message;
}
